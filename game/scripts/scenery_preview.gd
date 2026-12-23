extends SceneTree
## Headless camera and mesh checks. Pass an output PNG after -- to render
## the field atlas by projecting the game's triangle meshes on the CPU.
const Stage=preload("res://scripts/stage.gd")
const Atlas=preload("res://scripts/atlas.gd")
const Operation=preload("res://scripts/operations.gd")
const US=preload("res://scripts/usa.gd")
const Traffic=preload("res://scripts/traffic_bravo.gd")
const Cover=preload("res://scripts/cover_art.gd")
const Typeface=preload("res://fonts/GothicA1-SemiBold.ttf")
const Head=preload("res://fonts/BlackHanSans-Regular.ttf")
const WIDTH:=768
const HEIGHT:=432
const INK:=Color("081526")
const GOLD:=Color("ffbf71")
const CYAN:=Color("74e7de")
const PAPER:=Color("fff4dc")
const DIM:=Color("a1becf")
var sheet:Image
var image:Image
var depth:=PackedFloat32Array()
var errors:=0
var ts:=TextServerManager.get_primary_interface()

func _initialize()->void:
	call_deferred("_run")

func _check(ok:bool,where:String)->void:
	if not ok:
		errors+=1
		push_error(where)

func _map_check()->void:
	var cells:=US.states()
	var ids:={}
	var borders:={}
	for i in cells.size():
		var n:=int(cells[i])
		if n==0: continue
		ids[n]=true
		for neighbor in [cells[i-1],cells[i-US.WIDTH]]:
			if neighbor!=0 and neighbor!=n:
				borders[Vector2i(mini(n,neighbor),maxi(n,neighbor))]=true
	_check(ids.size()==49 and borders.size()==107,"Census raster lost regions or borders")
	for pair in [Vector2i(6,41),Vector2i(4,35),Vector2i(8,20),Vector2i(17,29),Vector2i(37,45),Vector2i(11,51),Vector2i(11,24)]:
		_check(borders.has(pair),"missing state boundary "+str(pair))
	var pins:=[]
	for i in 11:
		var pt:=Operation.location(i)-Operation.MAP_ORIGIN
		var fips:int=cells[int(pt.y)*US.WIDTH+int(pt.x)]
		_check(fips==[6,32,4,48,20,17,21,13,12,11,36][i],"sector pin "+str(i))
		var marker:Vector2=pt+Operation.PIN_OFFSETS[i]
		for other in pins: _check(marker.distance_to(other)>54,"map marker overlap")
		pins.append(marker)
	var craft:={}
	var vehicles:={}
	for row in Traffic.CAST:
		for i in 2: craft[row[i]]=true
		for i in [2,3,4]: vehicles[row[i]]=true
	_check(craft.size()==Traffic.AIR.size() and vehicles.size()==Traffic.ROAD.size(),"vehicle roster")
	for zone in range(1,15):
		for run in range(5):
			var parked:=0
			for j in range(16):
				if Cover.width(zone,run,j)>50: parked+=1
			_check(parked==(4 if zone>=4 else 0),"parked vehicle count")
	print("USA map ",ids.size()," regions / ",borders.size()," shared edges. Traffic ",craft.size()," air / ",vehicles.size()," land.")

func _run()->void:
	_map_check()
	var args:=OS.get_cmdline_user_args()
	var render:=not args.is_empty()
	var view:=SubViewport.new()
	root.add_child(view)
	var world:=Stage.new()
	view.add_child(world)
	if render:
		sheet=Image.create(1632,3080,false,Image.FORMAT_RGBA8)
		sheet.fill(INK)
		sheet.fill_rect(Rect2i(38,35,6,72),GOLD)
		_label("PACIFIC RIFT    /    SECTOR ATLAS",64,53,20,CYAN)
		_label("태평양의 균열    전장 일람",62,108,43,PAPER,true)
		_label("ALPHA    03",1171,70,25,CYAN,true)
		_label("BRAVO    11",1414,70,25,GOLD,true)
		_label("14개 섹터의 배경 미리보기",1225,104,19,DIM)
	for zone in 15:
		view.size=Vector2i(WIDTH,HEIGHT) if zone else Vector2i(640,360)
		var start:=Time.get_ticks_usec()
		world.setup(zone)
		var cam:=view.get_camera_3d()
		var ms:=(Time.get_ticks_usec()-start)/1000.0
		_check(cam!=null and world._bands.size()>=8,"stage build %d"%zone)
		for width in [640.0,768.0,896.5,1040.0]:
			var top:float=-32.0+width*0.01
			world.camera_view(16000.38,top,width)
			var p:=cam.unproject_position(Vector3(width*0.5,0.0,0.0))
			_check(absf(p.y-(284.0-top)*view.size.x/width)<0.03,"ground mismatch on %d"%zone)
			_check(absf(p.x-view.size.x*0.5)<0.03,"horizontal drift on %d"%zone)
		world.camera_view(0,-24,768)
		world._process(0.4)
		if zone>=4:
			for frame in range(4):
				var active:=0
				var accent_bands:=0
				for band in world._bands:
					if band.has("moving_car") or not band.has("fps"): continue
					accent_bands+=1
					if band.root.visible: active+=1
				# Rotor and parked lights. Moving wheels have their own clock.
				_check(world.road!=null and world.road.pool.size()>=7,"missing vehicle pool")
				_check(accent_bands==8 and active==2,"traffic animation layer mismatch in sector %d"%zone)
				world._process(0.25)
			world._elapsed=0.4
			world.move_to(0.0)
		print("sector ",zone,"    layers ",world._bands.size(),"    build %.1f ms"%ms)
		if not render or zone==0: continue
		_render(world,cam)
		var x:=36+((zone-1)%2)*792
		var y:=141+int((zone-1)/2)*414
		var accent:=CYAN if zone<=3 else GOLD
		sheet.fill_rect(Rect2i(x-1,y-1,770,396),Color("294560"))
		sheet.blit_rect(image,Rect2i(0,0,768,340),Vector2i(x,y))
		sheet.fill_rect(Rect2i(x,y+340,768,54),Color("10243a"))
		sheet.fill_rect(Rect2i(x,y+340,74,54),accent)
		_label(Atlas.code(zone),x+13,y+377,23,INK,true)
		_label(Atlas.AREAS[zone-1],x+93,y+377,25,PAPER,true)
		var subtitle:String=Atlas.CODES[zone-1]
		_label(subtitle,x+747-_measure(subtitle,17),y+374,17,DIM)
	view.free()
	if render:
		_label("PACIFIC RIFT     /     0.9.0",36,3056,16,DIM)
		_label("3D 배경 미리보기",1460,3056,16,DIM)
		_check(sheet.save_png(args[0])==OK,"cannot write atlas")
	print("SCENERY CHECK  errors = ",errors)
	quit(errors)

func _measure(text:String,size:int)->int:
	return roundi(Typeface.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)

func _label(text:String,x:int,base:int,size:int,color:Color,bold:=false)->void:
	var rid:RID=Head.get_rids()[0] if bold else Typeface.get_rids()[0]
	var v:=Vector2i(size,0)
	var start:=float(x)
	for i in text.length():
		var id:=ts.font_get_glyph_index(rid,size,text.unicode_at(i),0)
		ts.font_render_glyph(rid,v,id)
		var idx:=ts.font_get_glyph_texture_idx(rid,v,id)
		if idx>=0:
			var atlas:=ts.font_get_texture_image(rid,v,idx)
			var uv:=Rect2i(ts.font_get_glyph_uv_rect(rid,v,id))
			var off:=Vector2i(ts.font_get_glyph_offset(rid,v,id))
			if atlas!=null and uv.size.x>0:
				var rgba:=atlas.get_format() not in [Image.FORMAT_L8,Image.FORMAT_R8]
				for py in uv.size.y:
					for px in uv.size.x:
						var tex:=atlas.get_pixel(uv.position.x+px,uv.position.y+py)
						var a:=tex.a if rgba else tex.r
						if a<=0.02: continue
						var u:=roundi(start)+off.x+px
						var t:=base+off.y+py
						if u<0 or u>=sheet.get_width() or t<0 or t>=sheet.get_height(): continue
						sheet.set_pixel(u,t,sheet.get_pixel(u,t).lerp(color,a))
		start+=ts.font_get_glyph_advance(rid,size,id).x

func _render(world,cam:Camera3D)->void:
	image=Image.create(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
	image.fill(INK)
	depth.resize(WIDTH*HEIGHT)
	depth.fill(-20000)
	for band in world._bands:
		if not band.root.visible: continue
		for inst in band.root.get_children():
			var mesh:ArrayMesh=inst.mesh
			var off:Vector3=inst.global_position
			if mesh.get_aabb().position.x+off.x>WIDTH or mesh.get_aabb().end.x+off.x<0: continue
			var arrays:=mesh.surface_get_arrays(0)
			var vs:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			var material:StandardMaterial3D=mesh.surface_get_material(0)
			var glow:bool=material==world._light
			var art:Image=material.albedo_texture.get_image() if material.albedo_texture else null
			var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV] if art else PackedVector2Array()
			for i in range(0,vs.size(),3):
				var a:=vs[i]+off
				var b:=vs[i+1]+off
				var c:=vs[i+2]+off
				if minf(minf(a.x,b.x),c.x)>WIDTH or maxf(maxf(a.x,b.x),c.x)<0: continue
				var p:=cam.unproject_position(a)
				var q:=cam.unproject_position(b)
				var r:=cam.unproject_position(c)
				var denom:=(q-p).cross(r-p)
				if absf(denom)<0.01: continue
				var l:=maxi(0,int(minf(p.x,minf(q.x,r.x))))
				var right:=mini(WIDTH,ceili(maxf(p.x,maxf(q.x,r.x))))
				var top:=maxi(0,int(minf(p.y,minf(q.y,r.y))))
				var bottom:=mini(341,ceili(maxf(p.y,maxf(q.y,r.y))))
				var color:=colors[i]
				var db:=colors[i+1]-color
				var dc:=colors[i+2]-color
				for y in range(top,bottom):
					for x in range(l,right):
						var u:=Vector2(x+0.5,y+0.5)-p
						var w1:=u.cross(r-p)/denom
						var w2:=(q-p).cross(u)/denom
						if w1<-.00005 or w2<-.00005 or w1+w2>1.00005: continue
						var d:=a.z+(b.z-a.z)*w1+(c.z-a.z)*w2
						if d<=depth[x+WIDTH*y]: continue
						var paint:=color+db*w1+dc*w2
						if art:
							var at:Vector2=(uv[i]*(1-w1-w2)+uv[i+1]*w1+uv[i+2]*w2)*Vector2(art.get_size())
							var texel:=art.get_pixelv(Vector2i(at))
							if texel.a<.5: continue
							paint*=texel
						if glow:
							paint=image.get_pixel(x,y)+paint*paint.a
						else: depth[x+WIDTH*y]=d
						paint.a=1.0
						image.set_pixel(x,y,paint)
	var particles:MultiMesh=world._dust
	for i in world._dust_count:
		var t:Transform3D=world._particle_transform(i)
		var p:=Vector2i(cam.unproject_position(t.origin))
		var col:Color=particles.mesh.material.albedo_color
		var sand:bool=world._weather=="sand"
		var length:=roundi(t.basis.y.length()*(3.5 if sand else particles.mesh.size.y))
		for j in length:
			var x:=p.x+j if sand else p.x-int(j*0.29)
			var y:=p.y if sand else p.y+j
			if x>=0 and x<WIDTH and y>=0 and y<HEIGHT:
				image.set_pixel(x,y,image.get_pixel(x,y).lerp(Color(col,1.0),col.a))
