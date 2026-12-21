extends RefCounted
## Pixel cutouts are authored against Pacific_Rift_120x96.png. These are the only
## clothing/body textures used by heroes, including their AI and menu variants.
## Source columns = stand, blink, run, jump, crouch. All parts keep cell space.
const FIELD = preload("res://art/heroes/field.png")
const MASK = preload("res://art/heroes/field_uniform_mask.png")
const CELL := Vector2i(120,96)
const PIVOT := Vector2i(60,90)
const STAND := 0
const RUN := 1
const AIR := 2
const LOW := 3
const INK := 0x0b0716
const CAMO := [0x2c2529,0x483a31,0x705b3c,0xa87750,0xc68c5f]
const MANTLE := [0x1c1237,0x221a49,0x29255e,0x424786]
static var field: Image
static var mask: Image
static var kits := {}

# Hero and pose specific outlines. Coordinates are inclusive.
const SKULL := [
	[[47,7,76,7,76,27,70,31,63,31,60,29,56,28,51,26,47,22],
	[58,16,87,16,87,39,81,42,77,42,68,39,64,38,58,34],
	[45,7,71,7,71,22,68,28,63,29,56,27,49,26,47,26],
	[53,29,82,29,82,51,77,54,70,54,63,52,55,50,53,46]],
	[[52,12,61,12,66,15,71,15,75,19,78,23,77,29,73,34,69,35,64,35,59,34,54,32,51,28],
	[59,16,71,16,76,23,80,24,86,29,86,37,79,44,74,44,68,41,66,40,62,38,60,34],
	[50,12,61,12,66,15,71,17,74,26,69,34,63,35,57,34,53,32,49,28],
	[59,37,67,37,70,40,76,37,83,42,82,52,75,57,66,57,60,56,56,53,56,47]]
]
const HAIR := [
	[21,8,64,8,64,18,57,25,52,35,50,38,47,42,48,44,46,48,42,46,40,56,23,56],
	[9,12,72,12,72,25,64,39,58,40,57,42,52,40,42,40,32,39,14,42,10,35],
	[10,6,60,6,60,19,52,30,47,36,42,36,39,35,35,35,31,33,19,33,19,35,10,32],
	[18,27,69,27,69,40,61,55,55,55,50,59,48,61,48,63,46,66,42,66,39,63,38,66,39,69,36,72,23,71,18,60]
]
const CAPE := [
	[17,39,54,39,56,58,49,66,46,70,44,73,40,76,34,92,17,92],
	[1,39,54,36,59,46,54,53,46,56,44,60,37,62,34,64,32,63,27,62,24,58,11,67,3,62],
	[12,32,40,33,50,37,52,49,43,53,46,57,40,61,26,61,19,54,12,53],
	[12,69,31,69,44,66,53,59,53,69,47,77,43,80,36,82,32,86,12,87]
]
const SLEEVE := [
	[[41,32,49,31,54,33,55,38,53,44,49,48,48,52,45,52,40,49],
	[47,48,51,42,56,38,61,38,63,41,60,48,56,51,54,55,49,54],
	[40,40,43,35,45,30,51,29,55,33,54,39,50,41,48,46,43,46],
	[40,67,44,58,49,54,55,53,58,58,54,63,51,64,48,69,43,69]],
	[[48,40,49,36,55,33,59,34,61,38,59,42,55,46,54,51,51,56,51,60,45,60,44,55,48,46],
	[41,51,46,46,52,41,59,40,64,39,68,42,68,47,60,46,55,48,48,53,44,55,41,54],
	[35,48,44,41,50,34,54,32,58,34,59,38,55,41,50,43,44,48,38,51,34,51],
	[50,61,51,58,56,55,60,55,63,59,60,64,58,70,54,74,53,79,48,79,46,76,49,67]]
]
const LOWER := [
	[[38,55,46,55,52,54,69,55,80,57,90,70,90,91,38,91],
	[22,55,44,55,58,60,68,60,75,61,96,80,96,91,22,91],
	[37,49,52,49,61,47,78,44,86,47,86,91,37,91],
	[28,70,56,70,64,71,81,66,96,68,96,91,28,91]],
	[[41,70,47,68,52,63,69,62,76,68,81,91,39,91],
	[22,61,44,61,48,61,54,64,60,65,65,65,67,64,73,67,94,84,94,91,22,91],
	[38,63,50,58,60,59,73,47,82,49,78,91,38,91],
	[30,81,47,80,56,76,65,74,72,65,94,72,94,91,30,91]]
]
# Far gauntlet and whole held prop are separated even during still frames.
const PROPS := [
	[[49,46,54,46,55,40,104,40,104,58,69,57,68,54,52,54,49,52],
	[55,50,59,49,60,46,104,46,104,62,72,62,70,60,65,60,56,55],
	[49,41,55,41,58,38,60,34,66,30,71,28,82,21,95,21,95,45,69,44,64,45,49,45],
	[49,64,56,64,56,61,63,60,66,55,104,55,104,68,76,68,75,73,70,73,68,70,49,70]],
	[[69,48,73,49,76,53,84,53,112,74,112,84,83,70,74,68,73,63,71,62,69,56],
	[71,55,73,54,81,57,84,55,114,70,114,83,89,78,79,68,79,63,74,62],
	[70,35,75,35,76,29,102,8,108,8,108,15,86,35,88,39,80,40,74,42,70,42],
	[71,60,76,60,79,57,113,58,113,71,79,68,79,66,74,66,71,67]]
]
const NECK := [[Vector2i(60,29),Vector2i(70,39),Vector2i(57,27),Vector2i(66,51)],
	[Vector2i(62,34),Vector2i(69,41),Vector2i(60,34),Vector2i(67,56)]]
const SHOULDER := [[Vector2i(49,37),Vector2i(57,43),Vector2i(48,34),Vector2i(51,57)],
	[Vector2i(55,39),Vector2i(62,44),Vector2i(53,37),Vector2i(56,60)]]
const ELBOW := [Vector2i(51,49),Vector2i(56,53),Vector2i(51,43),Vector2i(52,67)]
const GRIP := [Vector2i(74,58),Vector2i(78,60),Vector2i(78,36),Vector2i(77,64)]
const MOUTH := [[Vector2i(67,27),Vector2i(79,38),Vector2i(64,26),Vector2i(73,50)],
	[Vector2i(68,32),Vector2i(77,41),Vector2i(65,32),Vector2i(73,55)]]
const BIB := [[59,43,60,40,66,39,70,41,75,43,74,47,71,50,64,50,60,48],
	[64,49,68,48,73,49,76,51,75,54,71,56,66,55],
	[58,39,64,38,69,40,70,44,68,46,61,47,58,44],
	[60,64,63,62,69,61,71,63,70,68,67,70,61,70]]

static func _dye(color:Color,hero:int,palette:int) -> Color:
	if palette == 0: return color
	if hero == 1:
		var value := clampf(color.v*(1.16 if palette == 1 else 1.12),0,1)
		return Color.from_hsv(0.976 if palette == 1 else 0.465,color.s,value,color.a)
	return Color.from_hsv(0.575,color.s*0.72,color.v,color.a) if palette==1 else Color.from_hsv(0.606,color.s*0.24,minf(1,color.v*1.30+0.09),color.a)

static func shades(hero:int,palette:int) -> Array:
	var result := []
	for rgb in MANTLE if hero==1 else CAMO:
		result.append(_dye(Color.hex((rgb<<8)|255),hero,palette).to_rgba32()>>8)
	return result

static func _source(hero:int,column:int,palette:int) -> Image:
	if not field:
		field=FIELD.get_image()
		field.convert(Image.FORMAT_RGBA8)
		mask=MASK.get_image()
		assert(field.get_size()==Vector2i(600,192) and mask.get_size()==field.get_size())
	var origin:=Vector2i(column,hero)*CELL
	var cell:=field.get_region(Rect2i(origin,CELL))
	if palette!=0:
		var area:=cell.get_used_rect()
		for y in range(area.position.y,area.end.y):
			for x in range(area.position.x,area.end.x):
				if mask.get_pixel(x+origin.x,y+origin.y).a>0:
					var ink:=cell.get_pixel(x,y)
					cell.set_pixel(x,y,_dye(ink,hero,palette))
	return cell

# Scanline cut. Transferred pixels are removed from the working copy so an
# empty hand, head, or item cannot remain behind when a joint is displaced.
static func _cut(source:Image,poly:Array,keep:=false)->Image:
	var piece:=Image.create_empty(120,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		var edges: Array[int]=[]
		var j:=poly.size()-2
		for i in range(0,poly.size(),2):
			var a:int=poly[j+1]
			var b:int=poly[i+1]
			if (a<=y and b>y) or (b<=y and a>y):
				edges.append(roundi(poly[j]+(y+0.5-a)*(poly[i]-poly[j])/(b-a)))
			j=i
		edges.sort()
		for i in range(1,edges.size(),2):
			var row:=Rect2i(edges[i-1],y,maxi(1,edges[i]-edges[i-1]+1),1)
			piece.blit_rect(source,row,row.position)
			if not keep: source.fill_rect(row,Color.TRANSPARENT)
	return piece


static func parts(hero:int,pose:int,palette:int,closed:=false)->Dictionary:
	var column:= ([1,2,3,4] if closed else [0,2,3,4])[pose] as int
	var key:=Vector3i(hero,column,palette)
	if kits.has(key): return kits[key]
	var whole:=_source(hero,column,palette)
	var body:=whole.duplicate() as Image
	var layers:={"body":body,"whole":whole}
	layers.head=_cut(body,SKULL[hero][pose])
	if hero==1:
		layers.hair=_cut(body,HAIR[pose])
	layers.prop=_cut(body,PROPS[hero][pose])
	layers.sleeve=_cut(body,SLEEVE[hero][pose])
	if hero==1:
		layers.cape=_cut(body,CAPE[pose])
		layers.bib=_cut(body,BIB[pose])
		# The lining stays under the plate even at the two travel limits.
		var cloth:=Color.hex((shades(1,palette)[1]<<8)|255)
		var bounds:Rect2i=layers.bib.get_used_rect()
		for y in range(bounds.position.y,bounds.end.y):
			for x in range(bounds.position.x,bounds.end.x):
				if layers.bib.get_pixel(x,y).a>0: body.set_pixel(x,y,cloth)
	else:
		# Omit the thin old antenna baked into each outfit, including blink.
		var cut:Rect2i=[Rect2i(45,24,3,7),Rect2i(55,31,3,5),Rect2i(46,28,2,2),Rect2i(50,44,3,6)][pose]
		body.fill_rect(cut,Color.TRANSPARENT)
	layers.legs=_cut(body,LOWER[hero][pose])
	# Hands, folded sleeves and greaves use the same source pixels in all
	# stances. These cuts exclude straps of the original held equipment.
	if pose==STAND:
		if hero:
			layers.hand=_garment(whole,[46,54,51,55,51,60,46,61,44,58])
			layers.cuff=_garment(whole,[48,46,55,47,51,56,45,55,46,51])
			layers.glove=_garment(whole,[72,56,75,55,77,59,75,62,70,60])
			layers.sword=_garment(whole,[79,53,82,53,112,74,112,84,83,70,75,68,74,64,77,59])
			layers.shin=_garment(whole,[66,69,72,68,74,71,74,80,72,83,67,83,66,80])
			layers.foot=_garment(whole,[66,80,75,80,81,86,81,90,65,90])
			layers.thigh=_garment(whole,[54,60,60,62,59,66,54,72,49,70,50,66])
			layers.knee=_garment(whole,[49,68,54,68,56,70,55,74,49,75,47,72])
		else:
			layers.sleeve=_garment(whole,[44,34,47,32,51,32,54,34,55,38,53,43,50,46,48,52,45,52,41,50,40,45,42,40])
			layers.cuff=_garment(whole,[42,47,48,44,55,46,57,51,52,53,45,52,42,50])
			layers.glove=_garment(whole,[56,47,61,46,65,48,64,53,59,54,56,52])
			layers.shin=_garment(whole,[66,69,73,68,76,70,75,80,72,83,66,81,65,76])
			layers.foot=_garment(whole,[66,80,74,80,84,85,84,90,65,90])
			layers.thigh=_garment(whole,[63,58,73,58,76,63,74,68,70,70,66,69,62,64])
			layers.knee=_garment(whole,[49,67,53,65,57,66,58,70,55,74,50,74,47,72])
			layers.pouch=_garment(whole,[46,55,55,55,56,62,54,65,45,65,44,59])
		# Reuse a shaded copy of the same garment for the far leg.
		var far:={}
		for entry in ["thigh","shin","foot","knee"]:
			var patch:=layers[entry].duplicate() as Image
			var bounds:=patch.get_used_rect()
			for y in range(bounds.position.y,bounds.end.y):
				for x in range(bounds.position.x,bounds.end.x):
					var shade:=patch.get_pixel(x,y)
					if shade.a>0: patch.set_pixel(x,y,shade.darkened(.26))
			far[entry]=patch
		layers.far=far
	if pose==LOW:
		# Tiny residual pixels outside the prop and shoulder outlines belonged
		# to the old pose, not the sleeve or the articulated head.
		if hero:
			body.fill_rect(Rect2i(69,33,13,5),Color.TRANSPARENT)
			body.fill_rect(Rect2i(71,62,25,8),Color.TRANSPARENT)
			body.fill_rect(Rect2i(32,68,11,14),Color.TRANSPARENT)
			body.fill_rect(Rect2i(17,52,28,20),Color.TRANSPARENT)
			body.fill_rect(Rect2i(79,55,18,14),Color.TRANSPARENT)
		else:
			body.fill_rect(Rect2i(65,54,19,6),Color.TRANSPARENT)
			body.fill_rect(Rect2i(40,65,16,7),Color.TRANSPARENT)
	elif not hero:
		body.fill_rect(Rect2i(17,48 if pose==STAND else 49,29 if pose==STAND else 33,10),Color.TRANSPARENT)
		if pose==AIR: body.fill_rect(Rect2i(41,4,9,24),Color.TRANSPARENT)
		body.fill_rect(Rect2i(28,54 if pose==RUN else 52,23,5),Color.TRANSPARENT)
		if pose==STAND: body.fill_rect(Rect2i(52,49,32,8),Color.TRANSPARENT)
	elif pose==RUN:
		body.fill_rect(Rect2i(0,51,47,18),Color.TRANSPARENT)
		layers.cape.fill_rect(Rect2i(22,60,22,8),Color.TRANSPARENT)
		body.fill_rect(Rect2i(71,48,33,16),Color.TRANSPARENT)
	if pose==AIR:
		layers.left=_cut(layers.legs,[19,36,59,36,59,91,19,91],true)
		layers.right=_cut(layers.legs,[60,36,118,36,118,91,60,91],true)
	kits[key]=layers
	return layers

static func blit(target: Image, layer:Image, origin:Vector2i)->void:
	var crop:=layer.get_used_rect()
	target.blend_rect(layer,crop,origin+crop.position)

# Nearest-neighbour pivot rotation on the native grid. Scratch image size is
# bounded by the outline; the finished character is cached by Actors.draw().
static func turn(target:Image, layer:Image, pivot:Vector2i, dest:Vector2i, angle:float)->void:
	if absf(angle)<0.005:
		blit(target,layer,dest-pivot)
		return
	var crop:=layer.get_used_rect()
	var bounds:=Rect2(Vector2(crop.position-pivot).rotated(angle),Vector2.ZERO)
	for corner: Vector2i in [crop.end,Vector2i(crop.end.x,crop.position.y),Vector2i(crop.position.x,crop.end.y)]:
		bounds=bounds.expand(Vector2(corner-pivot).rotated(angle))
	var co:=cos(angle)
	var si:=sin(angle)
	for y in range(maxi(-dest.y,floori(bounds.position.y)-1),mini(target.get_height()-dest.y,ceili(bounds.end.y)+1)):
		for x in range(maxi(-dest.x,floori(bounds.position.x)-1),mini(target.get_width()-dest.x,ceili(bounds.end.x)+1)):
			var uv:=Vector2i(roundi(x*co+y*si),roundi(-x*si+y*co))+pivot
			if crop.has_point(uv):
				var pix:=layer.get_pixelv(uv)
				if pix.a>0: target.set_pixel(dest.x+x,dest.y+y,pix)

# Recover original ink on both sides of a cut. Layers include a few pixels
# under neighbouring plates, so motion never exposes a horizontal cut edge.
static func _garment(whole:Image,poly:Array)->Image:
	return _cut(whole,poly,true)

# Map a two-joint piece to its new bone, scaling only along the bone.
# Inverse mapping keeps every destination pixel covered, including at 45°.
static func fit(target:Image,block:Image,src:Vector2i,tip:Vector2i,start:Vector2i,end:Vector2i)->void:
	var bone:=Vector2(end-start)
	if bone.length_squared()<1.0: return
	var raw:=Vector2(tip-src)
	# Retain small native-pixel fabric clusters: articulated panels have a
	# finite set of inclinations and overlap at the solid joint beneath them.
	var long:=Vector2.from_angle(snappedf(bone.angle(),PI/24.0))
	var across:=long.orthogonal()
	var u:=raw.normalized()
	var v:=u.orthogonal()
	var scale:=snappedf(clampf(bone.length()/raw.length(),0.625,1.375),.125)
	var box:=block.get_used_rect()
	var world:=Rect2(Vector2.ZERO,Vector2.ZERO)
	for pt:Vector2i in [box.position,box.end,Vector2i(box.position.x,box.end.y),Vector2i(box.end.x,box.position.y)]:
		var d:=Vector2(pt-src)
		world=world.expand(long*d.dot(u)*scale+across*d.dot(v))
	var delta_x:=long.x*u/scale+across.x*v
	var delta_y:=long.y*u/scale+across.y*v
	var x0:=maxi(-start.x,floori(world.position.x)-1)
	var x1:=mini(target.get_width()-start.x,ceili(world.end.x)+1)
	for y in range(maxi(-start.y,floori(world.position.y)-1),mini(target.get_height()-start.y,ceili(world.end.y)+1)):
		var row:=Vector2(src)+delta_y*y
		for x in range(x0,x1):
			var uv:=Vector2i((row+delta_x*x).round())
			if box.has_point(uv):
				var color:=block.get_pixelv(uv)
				if color.a>0: target.set_pixel(start.x+x,start.y+y,color)

# The knee stays planted as the torso rises out of cover. Transport the
# upper part of each trouser/greave row with the hips, taper to zero at the
# ankle. This maintains native heel/toe contact at every elevation.
static func planted(target:Image,layer:Image,feet:Vector2i,delta:Vector2i,hip_y:int)->void:
	if delta==Vector2i.ZERO:
		blit(target,layer,feet)
		return
	var bounds:=layer.get_used_rect()
	var ankle:=82
	for y in range(bounds.position.y+delta.y,bounds.end.y):
		var portion:=clampf(float(ankle-y)/maxi(2,ankle-hip_y-delta.y),0,1)
		var source:=y-roundi(portion*delta.y)
		if source<bounds.position.y or source>=bounds.end.y: continue
		var line:=Rect2i(bounds.position.x,source,bounds.size.x,1)
		target.blend_rect(layer,line,feet+Vector2i(bounds.position.x+roundi(delta.x*portion),y))

# Rotating a one-pixel strand or buckle at native resolution occasionally
# rounds both sides away from each other. Limit cleanup to detached ink flecks.
# Entire limbs or accessories can never be dropped by this pass.
static func clean_edges(target:Image)->void:
	# Gather solid horizontal spans in the alpha mask. Join neighboring rows
	# with 8-connectivity, including islands inside the silhouette's holes.
	# Frames are cached by Actors. This runs only when generating a new pose.
	var stencil:=BitMap.new()
	stencil.create_from_image_alpha(target)
	var alpha:=stencil.convert_to_image().get_data()
	var w:=target.get_width()
	var start:=alpha.find(255)
	var parent:=PackedInt32Array()
	var mass:=PackedInt32Array()
	var spans:=PackedVector3Array()
	var prev:=0
	var row:=0
	var last_y:=-2
	while start>=0:
		var x:=start%w
		var y:=start/w
		var stop:=alpha.find(0,start)
		if stop<0 or stop>(y+1)*w: stop=(y+1)*w
		var end:=x+stop-start
		var id:=parent.size()
		if y!=last_y:
			prev=row if last_y==y-1 else id
			row=id
			last_y=y
		parent.append(id)
		mass.append(end-x)
		spans.append(Vector3(x,end,y))
		while prev<row and spans[prev].y<x: prev+=1
		var group:=id
		for k in range(prev,row):
			if spans[k].x>end: break
			var other:=k
			while parent[other]!=other: other=parent[other]
			if group==other: continue
			if mass[other]>mass[group]:
				var tmp:=group
				group=other
				other=tmp
			parent[other]=group
			mass[group]+=mass[other]
		start=alpha.find(255,stop)
	for i in spans.size():
		if spans[i].y-spans[i].x>8: continue
		var group:=i
		while parent[group]!=group: group=parent[group]
		if mass[group]<=8:
			target.fill_rect(Rect2i(int(spans[i].x),int(spans[i].z),int(spans[i].y-spans[i].x),1),Color.TRANSPARENT)
