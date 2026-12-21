extends RefCounted
## One controller for the off-duty member of the pair. The goal survives
## cursor movement and the leader's short corrections. Orders override it.
var owner:=-1
var mark:=Vector2.ZERO
var reference:=Vector2.ZERO
var direction:=1
var velocity:=Vector2.ZERO
var traveling:=false
var catch_up:=false
var side:=1
var next_plan:=0.0
var last_turn:=-1.0
var escorting:=false
var track:=-1
var track_until:=0.0
var angle_key:=0
var has_key:=false

func reset()->void:
	owner=-1
	track=-1
	traveling=false
	catch_up=false
	has_key=false
	velocity=Vector2.ZERO
	last_turn=-1.
	next_plan=0.
	escorting=false

func goal(b,h:Dictionary,other:Dictionary)->Vector2:
	var leader:=Vector2(other.x,other.depth)
	if owner!=h.id:
		reset()
		owner=h.id
		direction=1 if other.vx>=0 else -1
		side=1 if other.depth< -6 else -1
		reference=leader
		mark=Vector2(h.x,h.depth)
	if absf(h.x-other.x)>320: catch_up=true
	elif absf(h.x-other.x)<198: catch_up=false
	var delta:=leader-reference
	var gap:float=absf(h.x-other.x)
	var crowd:=gap<76. and absf(other.depth-h.depth)<33.
	var fresh:=next_plan<=0 or crowd or delta.length()>64.
	if fresh and b.seconds>=next_plan:
		if absf(other.vx)>55: direction=signi(int(other.vx))
		# The swordswoman takes point. The gunner covers a separated rear angle.
		var flank:=direction if h.id==1 else -direction
		var space:=139.0 if h.id==1 else 167.0
		var ahead:=clampf(other.vx*.36,-58,58)
		var bound:float=b.formation_limit()
		var x:float=leader.x+flank*space+ahead
		escorting=absf(other.vx)>55
		if x<40 or x>bound-40:
			x=leader.x-flank*space
			escorting=false
		if leader.y>5: side=-1
		elif leader.y< -18: side=1
		var depth:=clampf(leader.y*.32+side*32.,b.FAR+5,b.NEAR-4)
		mark=Vector2(clampf(x,32,bound-32),depth)
		reference=leader
		next_plan=b.seconds+.32
	if catch_up: return Vector2(other.x,mark.y)
	# Carry the horizontal offset through a sustained run. Between planning
	# ticks the partner no longer brakes to a halt at every old waypoint.
	if escorting and other.vx*direction>54:
		return Vector2(clampf(mark.x+delta.x,32,b.formation_limit()-32),mark.y)
	return mark

func enemy(b,h:Dictionary,near:Dictionary)->Dictionary:
	if near.is_empty():
		track=-1
		return near
	if track==near.id: return near
	if b.seconds<track_until and b._dist(h,near)>42:
		for e in b.enemies:
			if e.id!=track or e.hp<=0 or not e.seen: continue
			if b._dist(h,e)<b._dist(h,near)+56: return e
	track=near.id
	track_until=b.seconds+.38
	return near

func firing_post(h:Dictionary,target:Dictionary,post:float)->float:
	# Clamp the firing post to our side of the contact. A fixed standoff
	# avoids switching from retreat to advance as soon as a threshold clears.
	if target.x>=h.x: return minf(post,target.x-113.)
	return maxf(post,target.x+113.)

func steer(b,h:Dictionary,intent:Dictionary,goal_pos:Vector2,combat:bool,dt:float)->void:
	var delta:=Vector2(goal_pos.x-h.x,(goal_pos.y-h.depth)/b.SIDE_SCALE)
	var distance:=delta.length()
	var stop:=4.0 if combat else 13.0
	if distance<=stop: traveling=false
	elif distance>(10.0 if combat else 39.0): traveling=true
	var target:=Vector2.ZERO
	if traveling:
		target=delta.normalized()*clampf((distance-stop+5.)/(23. if combat else 48.),.28,1.)
	if intent.dodge: velocity=target
	else: velocity=velocity.move_toward(target,dt*(12.0 if combat else 6.5))
	if not traveling and velocity.length()<.25: velocity=Vector2.ZERO
	intent.axis=velocity
	intent.dir=signi(roundi(velocity.x*20.0))
	intent.depth=velocity.y
	if combat:
		var gap:float=intent.aim.x-h.x
		if absf(gap)>12 and h.melee.is_empty() and b.seconds-last_turn>.23:
			h.face=signi(roundi(gap))
			last_turn=b.seconds
	else:
		var face:int=signi(intent.dir) if absf(velocity.x)>.33 else h.face
		if face!=h.face and b.seconds-last_turn>.23:
			h.face=face
			last_turn=b.seconds
		intent.aim=b._origin(h)+Vector2(h.face*170,0)

func gait(h:Dictionary)->int:
	var v:=Vector2(h.vx*h.face,h.vdepth/.78)
	if v.length()<5:
		has_key=false
		return -1
	var a:=v.angle()
	if not has_key or absf(angle_difference(angle_key*PI*.25,a))>PI*.16:
		angle_key=posmod(roundi(a*4./PI),8)
		has_key=true
	return angle_key
