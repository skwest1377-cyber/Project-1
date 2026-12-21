extends RefCounted
## v4 IDs are the only persistent data. A visual key holds one weapon's
## validated choices, including the physical magazine currently in the well.
const Art=preload("res://scripts/attachment_layers.gd")
const ProfileArt=preload("res://scripts/mod_profiles.gd")
const Gear=preload("res://scripts/equipment.gd")
const KEYS=["","red_dot","acog","mag_default","pmag_30","extended_40","drum_50","stock_default","ctr","b5_tan","suppressor","flash_hider","compensator","peq15","","holosun","mag_default","mag_15","p_suppressor","","quad_v","p_laser"]
const DEFAULTS=[[0,3,7,-1,-1],[14,16,-1,-1]]
const WORLD=0
const CARD=1
const PANEL=2
static var artwork:={}
static var renders:={}
static var pieces:={}

static func loadout(slot:int,h:Dictionary,frame:=-1)->Array:
	if slot not in [0,1]: return []
	var mods:=Gear.mods(h,slot).duplicate()
	for i in mods.size():
		if not Gear.fits(slot,i,int(mods[i])): mods[i]=DEFAULTS[slot][i]
		else: mods[i]=int(mods[i])
	var cap=h.get("capacity",[])
	if cap is Array and cap.size()>slot:
		var capacity:=int(cap[slot])
		if frame>=7 and h.get("reserved_id",-1)>0 and h.has("mags"):
			for mag in h.mags[slot]:
				if mag.id==h.reserved_id:
					capacity=mag.capacity
					break
		var code:=Gear.mag_id(slot,capacity)
		if code>=0: mods[1]=code
	return mods

static func layer(tex:Texture2D)->Image:
	if not pieces.has(tex):
		var im:=tex.get_image()
		im.convert(Image.FORMAT_RGBA8)
		pieces[tex]=im
	return pieces[tex]

static func active_names(slot:int,items:Array,removed:bool)->Array:
	var out:=["base"]
	for i in items.size():
		var id:int=items[i]
		if i==1 and removed: continue
		if id>=0 and not KEYS[id].is_empty(): out.append(KEYS[id])
	if slot==0 and items[3]<0: out.append("muzzle_default")
	return out

static func compose(slot:int,selection:Array,size:=0,left:=false,removed:=false)->Image:
	var ids:Array=DEFAULTS[slot] if selection.is_empty() else selection
	var key:=[slot,ids,size,left,removed]
	if artwork.has(key): return artwork[key]
	var names:=active_names(slot,ids,removed)
	var bank:Dictionary=Art.TEXTURES[size][slot][int(left and size==WORLD)]
	var result:=Image.create_empty(Art.PIVOTS[size].x*2,Art.PIVOTS[size].y*2,false,Image.FORMAT_RGBA8)
	var area:=Rect2i(Vector2i.ZERO,result.get_size())
	for name in Art.ORDER[slot]:
		if name in names and name!="drum_50": result.blit_rect_mask(layer(bank[name]),layer(bank[name]),area,Vector2i.ZERO)
	# The actor renderer flips the entire completed sprite at the end.
	if left and size==WORLD: result.flip_x()
	if slot==0 and "drum_50" in names: ProfileArt.mount(result,true,size)
	if slot==1:
		if ids[2]==18: ProfileArt.mount(result,false,size)

		if ids[3]==21:
			var mount:Vector2i=[Vector2i(38,15),Vector2i(93,33),Vector2i(251,88)][size]
			_laser(result,mount,size)
	if artwork.size()>=180: artwork.erase(artwork.keys()[0])
	artwork[key.duplicate(true)]=result
	return result

# Under-barrel pistol emitter.
static func _laser(im:Image,p:Vector2i,size:int)->void:
	var box:Vector2i=[Vector2i(5,3),Vector2i(20,9),Vector2i(53,23)][size]
	var k:int=[1,1,3][size]
	var ink:=Color("0c101e")
	im.fill_rect(Rect2i(p,box),ink)
	im.fill_rect(Rect2i(p+Vector2i(k,k),box-Vector2i(2*k,2*k)),Color("414d63"))
	im.fill_rect(Rect2i(p+Vector2i(k,k),Vector2i(box.x-2*k,k)),Color("8291a9"))
	if size>0:
		im.fill_rect(Rect2i(p+Vector2i(2*k,3*k),box-Vector2i(5*k,4*k)),Color("20283e"))
		im.fill_rect(Rect2i(p+Vector2i(3*k,3*k),Vector2i(k,k)),Color("687b95"))
		im.fill_rect(Rect2i(p+Vector2i(box.x-4*k,k*2),Vector2i(k,box.y-3*k)),ink)
	if size==PANEL:
		im.fill_rect(Rect2i(p+Vector2i(5,3),Vector2i(42,2)),Color("9daac0"))
		im.fill_rect(Rect2i(p+Vector2i(6,6),Vector2i(29,2)),Color("15192d"))
		im.fill_rect(Rect2i(p+Vector2i(5,17),Vector2i(30,3)),Color("151b2d"))
		for x in [8,13,18,23]:
			im.fill_rect(Rect2i(p+Vector2i(x,10),Vector2i(3,6)),Color("374361"))
			im.fill_rect(Rect2i(p+Vector2i(x,10),Vector2i(2,1)),Color("667794"))
		for x in [31,45]:
			im.fill_rect(Rect2i(p+Vector2i(x-2,10),Vector2i(5,5)),ink)
			im.fill_rect(Rect2i(p+Vector2i(x-1,11),Vector2i(3,3)),Color("8795a9"))
			im.fill_rect(Rect2i(p+Vector2i(x,12),Vector2i(2,1)),Color("333a52"))
		im.fill_rect(Rect2i(p+Vector2i(49,7),Vector2i(4,9)),Color("4c172a"))
		im.fill_rect(Rect2i(p+Vector2i(49,9),Vector2i(3,6)),Color("d32f3b"))
		im.fill_rect(Rect2i(p+Vector2i(2,18),Vector2i(4,4)),ink)
		im.fill_rect(Rect2i(p+Vector2i(47,18),Vector2i(5,4)),ink)
	im.fill_rect(Rect2i(p+Vector2i(box.x-k,box.y/2),Vector2i(k,k)),Color("ff6748"))

static func draw_image(g,im:Image,center:Vector2,limits:Vector2,enlarge:=false)->void:
	if im==null: return
	if not renders.has(im):
		var rect:=im.get_used_rect()
		if rect.size.x<1: return
		if renders.size()>135: renders.erase(renders.keys()[0])
		renders[im]=ImageTexture.create_from_image(im.get_region(rect))
	var tx:Texture2D=renders[im]
	var size:=tx.get_size()
	var ratio:=minf(limits.x/size.x,limits.y/size.y)
	size=(size*(maxf(1.,floorf(ratio)) if enlarge and ratio>=1 else minf(1.,ratio))).round()
	g.draw_texture_rect(tx,Rect2((center-size*.5).round(),size),false)

static func weapon(g,slot:int,center:Vector2,ids:Array,big:bool)->void:
	var im:=compose(slot,ids,PANEL if big else CARD)
	draw_image(g,im,center,Vector2(401,143) if big else Vector2(114,55))

static var icons:={}
static func icon(id:int)->Image:
	if icons.has(id): return icons[id]
	var key:String=KEYS[id] if id>=0 else ""
	var im:Image
	if id==6:
		im=ProfileArt.piece(true,PANEL)
	elif Art.RECTS.has(key):
		im=layer(Art.ICONS).get_region(Art.RECTS[key])
	elif id==18:
		im=ProfileArt.piece(false,PANEL)
	elif id==21:
		im=Image.create_empty(53,23,false,Image.FORMAT_RGBA8)
		_laser(im,Vector2i.ZERO,PANEL)
	elif id in [3,7,16]:
		im=layer(Art.TEXTURES[PANEL][Gear.weapon(id)][0][key])
	else:
		return null
	icons[id]=im
	return im

static func badge(g,id:int,box:Rect2)->void:
	var im:=icon(id)
	if im!=null: draw_image(g,im,box.get_center(),box.size,true)
	elif id>=0:
		var p:=box.get_center().round()
		g.draw_arc(p,box.size.y*.30,0,TAU,18,Color("83969b"),2)
		g.draw_line(p,p+Vector2(0,box.size.y*.34),Color("e0e9e5"),2)

