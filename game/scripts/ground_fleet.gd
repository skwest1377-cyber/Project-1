extends RefCounted
## Slots 4–8 retain the original emergency services. The remaining slots are
## stable keys from Ground V2. Only the last three entries of CAST are road IDs.
const Index = preload("res://scripts/ground_index.gd")
const ROAD := [
	"m1a2","m1126","m_atv","l_atv","Mondeo Police","Explorer Police Interceptor",
	"Tahoe","Durango","SWAT","m109a7","lav25","acv","m2_bradley","m977a4",
	"hmmwv","m939","m1126_desert","m923a2"
]
const CAST := [
	[2,7,5,4,8], [1,4,7,5,6], [0,8,14,2,16], [1,6,10,0,13],
	[0,5,9,3,15], [2,3,6,8,4], [1,8,17,6,5], [2,6,4,7,8],
	[1,7,7,5,4], [0,3,12,1,8], [2,4,8,11,6]
]
const ATLAS := {
	"far":preload("res://art/ground/Armor_far.png"),
	"mid":preload("res://art/ground/Armor_mid.png"),
	"near":preload("res://art/ground/Armor_near.png")
}
# Right-facing headlight in mid-frame pixels, measured on the hull, not
# the barrel, aerials or front bumper. Use the same point for lamp and spill.
const LIGHT := {
	"m1a2":Vector2(168,44), "m1126":Vector2(145,52), "m109a7":Vector2(153,50),
	"lav25":Vector2(131,39), "acv":Vector2(185,57), "m2_bradley":Vector2(130,58),
	"m977a4":Vector2(223,32), "hmmwv":Vector2(103,34), "l_atv":Vector2(129,56),
	"m_atv":Vector2(136,72), "m939":Vector2(165,34), "m1126_desert":Vector2(145,52),
	"m923a2":Vector2(165,34)
}
const TRACKED := ["m1a2","m109a7","m2_bradley"]
const Y_SCALE := 0.91 # stage.gd backdrop projection

static func military(t:int)->bool:
	return t>=0 and t<ROAD.size() and (t<4 or t>8)

static func cover_id(sector:int,roll:int)->String:
	var pool:Array=[]
	if sector>=4 and sector<=14:
		for i in [2,3,4]:
			var t:int=CAST[sector-4][i]
			if military(t): pool.append(ROAD[t])
	# The five police-only convoys still have the original parked military cover.
	if pool.is_empty(): pool=Index.NAMES.keys()
	return pool[roll%pool.size()]

static func stamp(t:int,face:int,moving:bool,x:float,y:float)->Dictionary:
	var tier:="far" if moving else "mid"
	var id:String=ROAD[t]
	var f:Array=Index.FRAMES[tier][id+("_R" if face==1 else "_L")]
	var size:=Vector2(f[2],f[3])
	var light:Vector2=LIGHT[id]
	if moving:
		# Both source tiers have a two pixel transparent border.
		var mid:Array=Index.FRAMES.mid[id+"_R"]
		light=(light-Vector2(2,2))*(size-Vector2(4,4))/(Vector2(mid[2],mid[3])-Vector2(4,4))+Vector2(2,2)
	if face<0: light.x=size.x-1-light.x
	var foot:=Vector2(x+face*(28 if moving else 40),y)
	var pos:=foot-Vector2(f[4],f[5]/Y_SCALE)
	var first:float=INF
	var last:float=-INF
	for j in f[6]:
		first=minf(first,j[0]-j[2])
		last=maxf(last,j[0]+j[2])
	return {"id":id,"tier":tier,"face":face,"pos":pos,"foot":foot,"frame":f,
		"lamp":pos+Vector2(roundf(light.x),roundf(light.y)/Y_SCALE),
		"left":pos.x+first,"right":pos.x+last}

# Add a pair of textured quads to the road's existing shadow band. Its three
# tiles share the same mesh, so animation, wrapping and zoom never drift.
static func submit(stage,items:Array,root:Node3D)->void:
	if items.is_empty(): return
	var atlas:Texture2D=ATLAS[items[0].tier]
	var points:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var colors:=PackedColorArray()
	var tint:=Color("b6bdca") if items[0].tier=="far" else Color("e0e4ed")
	for item in items:
		var f:Array=item.frame
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var local:Vector2=corner*Vector2(f[2],f[3])
			points.append(stage._v(item.pos.x+local.x,item.pos.y+local.y/Y_SCALE,stage._z+0.04))
			uvs.append((Vector2(f[0],f[1])+local)/atlas.get_size())
			colors.append(tint)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.albedo_texture=atlas
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold=0.5
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,material)
	for shadow in root.get_children():
		var vehicle:=MeshInstance3D.new()
		vehicle.mesh=mesh
		vehicle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vehicle.position.x=shadow.position.x
		root.add_child(vehicle)
	items.clear()

static func accent(stage,item:Dictionary,phase:int,dust:int)->void:
	var size:=2 if item.tier=="far" else 3
	var lamp:Vector2=item.lamp
	stage._rect(lamp.x-1,lamp.y,size,1.0/Y_SCALE,0xffe4ac)
	if item.tier!="far": return
	var dir:int=item.face
	var a:=Vector2.from_angle(dir*phase*PI*.5+.36)
	for joint in item.frame[6]:
		var offset:Vector2=(a*maxf(1,joint[2]*.45)).round()
		for signum in [-1,1]:
			var p:Vector2=Vector2(joint[0],joint[1])+offset*signum
			stage._rect(item.pos.x+p.x,item.pos.y+p.y/Y_SCALE,1,1.0/Y_SCALE,0xbaba9f if signum==1 else 0x292839)
	var y:float=item.foot.y
	if item.id in TRACKED:
		for u in range(3,int(item.right-item.left)-4,5):
			var x:float=item.left+u+(phase if dir<0 else 3-phase)
			stage._rect(x,y-2.0/Y_SCALE,2.0,1.0/Y_SCALE,0x897760)
	var rear:float=item.left if dir>0 else item.right
	for i in 4:
		var off:=(i*5+phase*2)%21
		stage._rect(rear-dir*(off+2),y-1-(off/5+i%2),2+i%2,1,dust)
