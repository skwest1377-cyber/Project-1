extends RefCounted
## Cover art lives at the playable layer's native pixel resolution. The vehicle
## frame starts at the world box's top left and ends at the tire contact line.
const Fleet=preload("res://scripts/ground_fleet.gd")
const PATROL_ART=preload("res://art/ground/Police_near.png")
const PATROL:= {
	"Mondeo Police":Rect2(2,2,226,87),
	"Explorer Police Interceptor":Rect2(2,93,234,97),
	"Tahoe":Rect2(2,194,247,104),
	"Durango":Rect2(2,302,232,94),
	"SWAT":Rect2(2,400,292,143)
}
const LEFT_OFFSET:=296
# Head of light bar in right-facing images.
const BEACONS:={
	"Mondeo Police":Vector2(93,10), "Explorer Police Interceptor":Vector2(103,9),
	"Tahoe":Vector2(109,10), "Durango":Vector2(101,9), "SWAT":Vector2(179,29)
}
# Physical body edges (left, roof, right) in the right-facing source art.
# Ground contact uses the supplied pivot. Antennas, barrels, gun shields,
# mirrors and recovery tackle do not extend the side or end cover tests.
const HULL:={
	"m1a2":Vector3i(4,37,347), "m1126":Vector3i(9,71,301),
	"m1126_desert":Vector3i(9,71,301), "m109a7":Vector3i(48,53,325),
	"lav25":Vector3i(7,53,277), "acv":Vector3i(13,72,395),
	"m2_bradley":Vector3i(5,80,273), "m977a4":Vector3i(12,24,451),
	"hmmwv":Vector3i(8,33,212), "l_atv":Vector3i(8,55,262),
	"m_atv":Vector3i(9,85,279), "m939":Vector3i(8,43,343),
	"m923a2":Vector3i(8,43,343), "Mondeo Police":Vector3i(4,19,216),
	"Explorer Police Interceptor":Vector3i(4,18,225),
	"Tahoe":Vector3i(4,19,238), "Durango":Vector3i(5,18,223), "SWAT":Vector3i(7,37,278)
}

static func _frame(id:String,face:int)->Array:
	return Fleet.Index.FRAMES.near[id+("_R" if face==1 else "_L")]

static func region(id:String,face:int)->Rect2:
	if PATROL.has(id):
		var r:Rect2=PATROL[id]
		if face<0: r.position.x+=LEFT_OFFSET
		return r
	var f:=_frame(id,face)
	# Exclude two transparent packing rows below the wheel baseline.
	return Rect2(f[0],f[1],f[2],f[5])

static func pivot(id:String,face:int)->Vector2:
	if PATROL.has(id):
		var r:Rect2=PATROL[id]
		return Vector2(floorf(r.size.x*.5),r.size.y)
	var f:=_frame(id,face)
	return Vector2(f[4],f[5])

static func texture(id:String)->Texture2D:
	if PATROL.has(id): return PATROL_ART
	return Fleet.ATLAS.near

static func solid_rect(id:String,face:int)->Rect2:
	var edges:Vector3i=HULL[id]
	var size:=region(id,face).size
	return Rect2(edges.x if face>0 else size.x-edges.z,edges.y,edges.z-edges.x,size.y-edges.y)

static func opacity(box:Rect2,hull:Rect2,actors:Array,ground:float)->float:
	var alpha:=1.0
	var depth:=box.end.y-ground
	for actor in actors:
		# The painter draws a hero at the same depth after the vehicle.
		if actor.depth>=depth or actor.get('hp',1)<=0: continue
		var foot:=Vector2(actor.x,actor.y+actor.depth)
		var y:float=foot.y-(19 if actor.get('crouch',false) else 31)
		if y+29<hull.position.y: continue
		var dx:=maxf(hull.position.x-foot.x,foot.x-hull.end.x)
		if dx>=26: continue
		var inside:=smoothstep(26.0,0.0,dx)*smoothstep(hull.position.y-29,hull.position.y+4,y)
		alpha=minf(alpha,lerpf(1.0,.27,inside))
	return alpha

static func _beacon(b:Node2D,p:Vector2,id:String,face:int,width:int,alpha:float,index:int)->void:
	# Lights use the same origin, flip and fade as the body.
	var lamp:Vector2=BEACONS[id]
	var phase:=int(b.seconds*8+index)%8
	if phase in [1,3,5,7]: return
	var blue:=phase>=4
	var color:=Color("548bff") if blue else Color("fc4152")
	var x:=int(lamp.x)+(17 if blue else 2)
	if face<0: x=width-x-11
	var xy:=p+Vector2(x,lamp.y+1)
	b.draw_rect(Rect2(xy-Vector2(4,2),Vector2(19,8)),Color(color,.16*alpha))
	b.draw_rect(Rect2(xy,Vector2(11,4)),Color(color,alpha))
	b.draw_rect(Rect2(xy+Vector2(1,1),Vector2(7,1)),Color(Color.WHITE,alpha))

static func draw(b:Node2D,box:Rect2,view:Vector2,id:String,face:int,index:int)->void:
	var region_rect:=region(id,face)
	var p:Vector2=(box.position-view).round()
	var hull:=solid_rect(id,face)
	hull.position+=box.position
	var alpha:=opacity(box,hull,b.actors,b.GROUND)
	# Keep an approaching enemy readable through the vehicle as well. A
	# vehicle remains more opaque for enemies than for the player.
	if not b.enemies.is_empty():
		alpha=minf(alpha,maxf(.48,opacity(box,hull,b.enemies,b.GROUND)))
	var wheel_left:=p.x+hull.position.x-box.position.x+5
	var wheel_span:=hull.size.x-10
	var floor_y:=p.y+region_rect.size.y
	b.draw_rect(Rect2(wheel_left-4,floor_y-4,wheel_span+8,9),Color(.04,.04,.11,.24*alpha))
	b.draw_rect(Rect2(wheel_left+3,floor_y-3,wheel_span-6,7),Color(.04,.04,.11,.39*alpha))
	b.draw_rect(Rect2(wheel_left+8,floor_y-2,wheel_span-16,4),Color(.04,.04,.11,.55*alpha))
	b.draw_texture_rect_region(texture(id),Rect2(p,region_rect.size),region_rect,Color(1,1,1,alpha))
	if BEACONS.has(id): _beacon(b,p,id,face,int(region_rect.size.x),alpha,index)
