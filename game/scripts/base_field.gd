extends "res://scripts/battle.gd"
## Unarmed safe area. Shares the campaign's ground projection, character
## integrator, gear presentation, crouch, vault, roll, shadows and formation.
const Gate=preload("res://scripts/range_gate.gd")
const SPOTS:=[55,160,265,375,461,531,805]
const WIDTH:=920.
var door:=Gate.new()
var walk_to:=Vector2.INF
var use_at:=-1
var command:=Vector2.ZERO
var pan:=0.
var speaking:=-1

func _layout()->void:
	field.cached_key=801
	for c in [Vector2(90,19),Vector2(414,26),Vector2(655,-3)]:
		field.boxes.append(Rect2(c.x-20,GROUND+c.y-39,40,39))

func formation_limit()->float: return WIDTH

func _camera(dt:float)->void:
	zoom=1.
	view_width=640.
	var goal:=clampf(actors[active].x-320.,0,WIDTH-640)
	pan=lerpf(pan,goal,1.-exp(-dt*8.0))
	left=roundf(pan)
	view=Vector2(left,0)

func deploy(p:Dictionary,leader:int,index:int,font:Font)->void:
	var cfg:=p.duplicate(true)
	cfg.run={"lead":leader}
	cfg.tips=false
	if not started:
		start(1,cfg,font)
		if index<0: index=2
	else:
		_read_context(cfg)
		Mags.setup(actors[0],profile)
	active=leader
	cancel_walk()
	wing.reset()
	input_edges.clear()
	for h in actors:
		h.sockets=profile.sockets
		h.latch=false
		h.crouch=false
		h.dash=0
		h.vault=0
		h.vy=0
		h.vx=0
		h.vdepth=0
		h.y=GROUND
		h.cover=-1
		h.anim="idle"
		h.t=0.
		h.anchor=-1.
		h.defend=0.
	if index>=0:
		var h:=actors[active]
		var a:=actors[1-active]
		h.x=float(SPOTS[index])
		h.depth=-25. if index==6 else -16.
		a.x=h.x+(-109. if h.x>=139 else 109.)
		a.depth=15.
		h.face=-1 if index==6 else 1
		a.face=1 if h.x>a.x else -1
		for unit in actors:
			unit.stance=0
			unit.slot=0 if unit.id==0 else 3
			unit.switch_time=0.
			unit.pending_switch=-1
			unit.swapping=0.
			unit.inspect=0.
			unit.visual_aim=0.
			unit.aim=Vector2(unit.face,0)
		door.aperture=1. if index==6 else 0.
	_camera(1.)
	queue_redraw()

func near_station()->int:
	var h:=actors[active]
	if h.y<GROUND-.25 or h.dash>0 or h.vault>0: return -1
	if h.x>=760 and h.depth<28 and h.x>Gate.edge(GROUND+h.depth)-87: return 6
	if h.depth>0: return -1
	var closest:=-1
	var d:=45.
	for i in 6:
		if absf(h.x-SPOTS[i])<d:
			d=absf(h.x-SPOTS[i])
			closest=i
	return closest

func cancel_walk()->void:
	use_at=-1
	walk_to=Vector2.INF

func go_to_station(id:int)->void:
	if id<0 or id>=SPOTS.size(): return
	use_at=id
	walk_to=Vector2(SPOTS[id],-25. if id==6 else -36.)
	actors[active].latch=false

func go_to_point(pos:Vector2)->void:
	use_at=-1
	var z:=clampf(pos.y-GROUND,FAR,NEAR)
	walk_to=Vector2(clampf(pos.x+left,24,Gate.edge(GROUND+z)),z)

func _direct(h:Dictionary,intent:Dictionary)->void:
	intent.dir=signi(roundi(command.x*100))
	intent.depth=command.y
	intent.axis=command
	intent.jump=input_edges.has(KEY_SPACE)
	intent.dodge=input_edges.has(KEY_SHIFT)
	if profile.get("toggle_crouch",false):
		if input_edges.has(KEY_CTRL): h.latch=not h.latch
		intent.crouch=h.latch
	else: intent.crouch=Keys.held(profile,KEY_CTRL) or input_edges.has(KEY_CTRL)
	if input_edges.has(KEY_V):
		h.inspect=2.
		h.checking=true
	for key in [KEY_1,KEY_2,KEY_3]:
		if input_edges.has(key): _select(h,key-KEY_1)

func _brain(h:Dictionary,_player:bool,intent:Dictionary,dt:float)->void:
	var goal:=wing.goal(self,h,actors[active])
	goal.x=minf(goal.x,Gate.edge(GROUND+goal.y)-9.)
	wing.steer(self,h,intent,goal,false,dt)

func _step_base(dt:float,cursor:Vector2,axis:Vector2)->int:
	seconds+=dt
	combat_fx.tick(dt,profile)
	for i in range(fx.size()-1,-1,-1):
		fx[i].life-=dt
		if fx[i].life<=0: fx.remove_at(i)
	if input_edges.has(KEY_TAB):
		cancel_walk()
		_swap()
	var h:=actors[active]
	command=axis
	if not axis.is_zero_approx() or input_edges.has(KEY_SHIFT) or input_edges.has(KEY_SPACE) or input_edges.has(KEY_CTRL):
		cancel_walk()
	if walk_to!=Vector2.INF:
		var delta:=walk_to-Vector2(h.x,h.depth)
		delta.y/=SIDE_SCALE
		if delta.length()<3. and h.vault<=0 and h.y>=GROUND and h.dash<=0:
			var id:=use_at
			cancel_walk()
			if id>=0 and near_station()==id: return id
		else:
			command=delta.limit_length(1.)
	for unit in [h,actors[1-active]]:
		var old_x:float=unit.x
		_hero(unit,unit.id==active,dt,cursor+view)
		var wall:=Gate.edge(GROUND+unit.depth)
		if unit.x>wall:
			unit.x=wall
			unit.vx=(wall-old_x)/dt
			if absf(unit.vx)<1 and absf(unit.vdepth)<1 and unit.anim=="run": unit.anim="idle"
		unit.speaking=speaking==unit.id
	actors[1].cloth=garment.follow(actors[1],dt)
	door.aperture=move_toward(door.aperture,1. if near_station()==6 else 0.,dt*3.)
	_camera(dt)
	return -1

func advance(dt:float,cursor:Vector2)->int:
	var axis:=Keys.movement(profile,not radio_open)
	var remaining:=minf(dt,.1)
	while remaining>.000001:
		var dx:=minf(remaining,1./60.)
		var id:=_step_base(dx,cursor,axis)
		input_edges.clear()
		if id>=0: return id
		remaining-=dx
	queue_redraw()
	return -1

func _draw()->void:
	if not started: return
	_transform()
	if left>111.: door.draw(self,left)
	var near:=near_station()
	for i in SPOTS.size():
		var point:=Vector2(SPOTS[i]-left,GROUND+(-25 if i==6 else -36))
		if point.x< -40 or point.x>675: continue
		var tint:Color=CYAN if near==i else (GOLD if i==2 else Color("96c8c8"))
		if i==use_at or i==near: _zone(point,30,10,tint,true)
		else:
			_rect(point.x-9,point.y,18,1,Color(tint,.67))
			_rect(point.x-4,point.y-2,8,1,tint)
	if walk_to!=Vector2.INF and use_at<0:
		_diamond(walk_to-view+Vector2(0,GROUND),4,CYAN)
	combat_fx.ground(self)
	var layers:=[]
	for i in field.boxes.size(): layers.append([field.row(i),0,i])
	for i in [1-active,active]:
		_shadow(_foot(actors[i])-view,23)
		layers.append([actors[i].depth,1 if i!=active else 2,i])
	layers.sort_custom(func(a,b): return a[0]<b[0] if a[0]!=b[0] else a[1]<b[1])
	for row in layers:
		var i:int=row[2]
		if not row[1]: field.draw(self,view,i)
		else:
			var h:=actors[i]
			var stride:float=h.walk_cycle if h.anim=="switch" else -1.
			Actors.draw(self,h.kind,_at(h)-view,h.face,h.anim,h.t,profile.colors[i],1.,stride,h)
			if i==active:
				var pos:=_foot(h)-view
				_rect(pos.x-14,pos.y+2,28,1,CYAN)
				_rect(pos.x-7,pos.y+3,14,1,Color(CYAN,.53))
	combat_fx.air(self)
	for e in fx: _draw_effect(e,view)

