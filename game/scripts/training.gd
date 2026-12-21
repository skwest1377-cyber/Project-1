extends "res://scripts/battle.gd"
## Runs the normal battle loop on a disposable profile. No expedition
## milestones, checkpoint, payout, inventory or sector signals are connected.
const WIDTH:=800.0
const MODES:=["기본 튜토리얼","자유 훈련","60초 도전"]
const LESSONS:=["기동과 대시","실탄 사격","탄창 교체","엄폐와 넘기","대원 교대","근접전","종합 실습"]
const TYPES:=["I","B","K","M","IBKM"]
var mode:=0
var roster:=0
var quantity:=1
var lesson:=0
var spawn_clock:=0.0
var batch:=0
var moved:=0.0
var previous_pos:=Vector2.ZERO
var rounds:=0
var connects:=0
var sword_hits:=0
var own_damage:=0
var drill_damage:=0
var reloads_at_hit:=0
var vaults_before:=0
var strikes_before:=0
var elapsed_step:=0.0
var feedback:=0.0
var completed:=""

func formation_limit()->float: return WIDTH

func _camera(dt:float)->void:
	view_width=_magnify(WIDTH,dt)
	zoom=640./view_width
	var goal:=clampf(actors[active].x-view_width*.5+(pointer.x-320.)*.45,0.,WIDTH-view_width)
	left=clampf(lerpf(left,goal,1.-exp(-dt*14.)),0.,WIDTH-view_width)
	view=Vector2(left,GROUND-265./zoom)
	if profile.shake and shake>0:
		view+=Vector2(sin(seconds*139.),cos(seconds*166.))*shake*clampf(profile.get("shake_power",100)*.01,0.,1.25)
	camera_view.emit(left,GROUND-265./zoom,view_width)

func _layout()->void:
	rolls.seed=run_seed
	field.cached_key=4075
	for p in [Vector2(277,0),Vector2(589,-32)]:
		field.boxes.append(Rect2(p.x-23,GROUND+p.y-40,46,40))

func open(config:Dictionary,face_font:Font,kind:int,enemy:int,count:int)->void:
	mode=kind
	roster=enemy
	quantity=count
	config.tips=false
	start(1,config,face_font)
	actors[active].x=160.
	actors[1-active].x=66.
	actors[1-active].depth=32.
	previous_pos=_foot(actors[active])
	spawn_clock=.75
	notice_time=0.
	if mode==0: revives=0
	consume_ui_click()

func _draw_sites()->void:
	if mode==0 and lesson==3:
		for i in field.boxes.size():
			var g:=Vector2(field.boxes[i].get_center().x,GROUND+field.row(i))-view
			_zone(g,52,15,GOLD,true)
			_diamond(g-Vector2(0,54+sin(seconds*5)*3),5,GOLD)

func _hero(h:Dictionary,player:bool,dt:float,cursor:Vector2)->void:
	# During instruction only the trainee can satisfy a task.
	if mode==0 and not player and lesson<6:
		_timers(h,dt)
		if h.vault>0:
			_vault(h,dt)
			return
		h.vx=0
		h.vdepth=0
		h.vy=0
		h.y=GROUND
		h.peek=false
		h.crouch=false
		h.guard=false
		h.melee={}
		_animate(h,"idle",dt)
		return
	super._hero(h,player,dt,cursor)
	if h.x>WIDTH-24: h.vx=0
	h.x=clampf(h.x,24,WIDTH-24)
	if h.anchor>=0: h.anchor=minf(WIDTH-24,h.anchor)
	if h.point>=0: h.point=minf(WIDTH-24,h.point)

func _shot(h:Dictionary,aim:Vector2,slot:int,hit:int)->void:
	var before:int=stats.hits
	super._shot(h,aim,slot,hit)
	if h.id==active:
		rounds+=1
		if stats.hits>before: connects+=1

func _strike(h:Dictionary,e:Dictionary,n:int,tint:Color)->void:
	var before:int=stats.damage
	super._strike(h,e,n,tint)
	if h.id==active:
		own_damage+=stats.damage-before
		if h.id==1 and stats.damage>before: sword_hits+=1

func _harm(h:Dictionary,n:int)->void:
	if mode==0 and h.id!=active: return
	var before:int=h.hp
	super._harm(h,n)
	if h.id==active: drill_damage+=maxi(0,before-h.hp)
	if mode!=2 and h.hp<=0:
		h.hp=h.maxhp
		h.immune=1.2
		_ring(h.x,GROUND+h.depth,CYAN,45)
		_say("훈련용 보호막 복구",1.1)

func _enemy(e:Dictionary,dt:float)->void:
	if mode==0 and lesson<6:
		e.hurt=maxf(0,e.hurt-dt)
		e.face=1 if actors[active].x>e.x else -1
		_animate(e,"hurt" if e.hurt>0 else "idle",dt)
		return
	super._enemy(e,dt)
	e.x=clampf(e.x,15,WIDTH-15)
	if e.wind>0: e.target=clampf(e.target,18,WIDTH-18)

func _target_dummy()->void:
	enemies.clear()
	var h:=actors[active]
	_spawn_group("I")
	var target:=enemies.back() as Dictionary
	var side:=1 if h.x<410 else -1
	target.x=h.x+118*side
	if lesson==1:
		# A trainee who finished a dash behind cover must be able to see
		# the target. Check the same ray the weapon uses, on both sides.
		var from:=Vector2(h.x,GROUND+h.depth-50)
		if field.barrier(from,Vector2(target.x,GROUND+h.depth-HEIGHT.imp))!=Vector2.INF:
			var back:float=h.x-118*side
			if back>=36 and back<=WIDTH-36: target.x=back
	target.depth=h.depth
	target.seen=true
	target.hp=10000
	target.maxhp=10000

func _wave()->void:
	var h:=actors[active]
	var side:=1 if h.x<WIDTH/2 else -1
	var many:=2 if mode==0 else quantity
	var pool:String="IK" if mode==0 else TYPES[roster]
	for i in many:
		_spawn_group(pool[(batch+i)%pool.length()],side)
		var e:=enemies.back() as Dictionary
		e.x=WIDTH-33-i*37 if side>0 else 33+i*37
		e.depth=[-40,23,-5][(batch+i)%3]
		e.seen=true
		e.grace=.7
		_ring(e.x,GROUND+e.depth,PURPLE,34)
	batch+=1

func _next()->void:
	lesson+=1
	feedback=.58
	elapsed_step=0
	sound.emit("loot")
	if lesson==1 or lesson==5:
		strikes_before=sword_hits
		_target_dummy()
	elif lesson==2:
		reloads_at_hit=stats.reloads
		enemies.clear()
	elif lesson==3:
		vaults_before=stats.vaults
	elif lesson==6:
		enemies.clear()
		_wave()

func _practice(dt:float)->void:
	elapsed_step+=dt
	var h:=actors[active]
	match lesson:
		0:
			moved+=previous_pos.distance_to(_foot(h))
			previous_pos=_foot(h)
			if active==0 and moved>46 and stats.dodges>0 and h.dash<=0: _next()
		1:
			if connects>0: _next()
			elif elapsed_step>7 or enemies.is_empty():
				elapsed_step=0
				_target_dummy()
		2:
			if active==0 and stats.reloads>reloads_at_hit: _next()
		3:
			if active==0 and stats.vaults>vaults_before and h.vault<=0 and actors[1].vault<=0: _next()
		4:
			if active==1: _next()
		5:
			if active==1 and sword_hits>strikes_before: _next()
			elif elapsed_step>6 or enemies.is_empty():
				elapsed_step=0
				_target_dummy()
		6:
			if _count()==0: _end(true)

func _input(event:InputEvent)->void:
	super._input(event)
	if not started or ui_open or waiting or done or delay>0 or autoplay: return
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.physical_keycode if event.physical_keycode else event.keycode
		if Keys.logical(profile,key)==KEY_G: input_edges[KEY_G]=true

func _advance(dt:float)->void:
	feedback=maxf(0,feedback-dt)
	# Manual practice supply. No changes to the loaded or reserved serial.
	var brad:=actors[0]
	if input_edges.has(KEY_G) and not ui_open and active==0 and brad.stance<2 and brad.reload_time<=0 and brad.switch_time<=0:
		var slot:int=brad.stance
		if brad.mags[slot].is_empty():
			Mags.issue(brad,slot,brad.issue_size[slot])
			sound.emit("loot")
			_say("훈련용 예비 탄창  +1    ·    "+_label(KEY_R)+"  장전",1.3)
	for i in range(bolts.size()-1,-1,-1):
		if bolts[i].p.x<0 or bolts[i].p.x>WIDTH: bolts.remove_at(i)
	if mode==0:
		_practice(dt)
		return
	if mode==2 and seconds>=60.:
		_end(true)
		return
	if _count()>0:
		spawn_clock=1.35
	else:
		spawn_clock-=dt
		if spawn_clock<=0:
			_wave()
			spawn_clock=1.35

func _end(success:bool)->void:
	if delay>0: return
	completed=("튜토리얼 수료" if mode==0 else "도전 완료") if success else "분대 전투 불능"
	won=success
	delay=.85
	_say(completed,1.)
	sound.emit("heal" if success else "down")

func _instruction()->String:
	var brad:=actors[0]
	if lesson<=3 and active!=0: return _label(KEY_TAB)+"  브래들리로 교대하세요"
	if lesson==5 and active!=1: return _label(KEY_TAB)+"  히카리로 교대하세요"
	if lesson in [1,2] and brad.stance>=2: return _label(KEY_1)+"  소총을 선택하세요"
	if lesson in [1,2] and brad.mags[brad.stance].is_empty() and (lesson==2 or brad.ammo[brad.stance]==0): return _label(KEY_G)+"  훈련 탄창 보급 후 장전"
	if lesson==1 and brad.ammo[brad.stance]==0: return _label(KEY_R)+"  장전 후 표적을 맞히세요"
	if lesson==2 and brad.ammo[brad.stance]==brad.capacity[brad.stance]: return "좌클릭 한 발 발사 후  "+_label(KEY_R)+"  장전"
	match lesson:
		0: return "이동 키나 방향키를 누른 채  "+_label(KEY_SHIFT)+"  대시"
		1: return "뿔 임프를 겨냥하고  좌클릭으로 명중"
		2: return _label(KEY_R)+"  새 탄창으로 장전 완료"
		3: return "노란 표시 옆에서  "+_label(KEY_CTRL)+"  엄폐 후  "+_label(KEY_SPACE)+"  넘기"
		4: return _label(KEY_TAB)+"  히카리로 교대"
		5: return "적과 같은 줄로 다가가  좌클릭으로 검 공격 명중"
	return "공격 범위를 피하면서 두 악마를 소탕하세요"

func _draw_hud()->void:
	if ui_open: return
	if mode==0:
		_caption(55,18,"기본 훈련    %02d / 07     %s"%[lesson+1,LESSONS[lesson]],CYAN if feedback>0 else GOLD,12,530)
		_caption(49,37,_instruction(),IVORY,13,542)
		for j in 7: _rect(219+j*29,44,26,2,CYAN if j<=lesson else DIM)
	else:
		var t:=ceili(maxf(0,60-seconds)) if mode==2 else floori(seconds)
		_caption(92,19,"%s     %02d:%02d     /     %d기 처치"%[MODES[mode],t/60,t%60,kills],GOLD,14,460)
		_caption(95,37,"개인 피해량 %d    ·    받은 피해 %d    ·    사격 명중률 %s"%[own_damage,drill_damage,accuracy()],IVORY,11,450)
	if notice_time>0: _caption(90,68,notice,IVORY,11,460)
	_caption(12,341,"ESC   훈련 메뉴      "+_label(KEY_I)+"   가방",CYAN,11,189,HORIZONTAL_ALIGNMENT_LEFT)
	var h:=actors[active]
	if active==0 and h.stance<2 and h.mags[h.stance].is_empty() and h.reload_time<=0:
		_caption(284,339,_label(KEY_G)+"   훈련 탄창 보급",GOLD,11,185)
	hud.tray(self)

func accuracy()->String:
	return "%d%%"%roundi(100.*connects/rounds) if rounds>0 else "—"
