extends Node2D

signal camera_view(left:float, top:float, width:float)
signal loot(event_id:String,kind:String)
signal speak(who:int,line:String)
signal scroll_changed(left: float)
signal finished(won: bool, kills: int, seconds: float)
signal sound(event: String)

const AttackArt=preload("res://scripts/attack_art.gd")
const Assault=preload("res://scripts/assault.gd")
var wing=preload("res://scripts/formation.gd").new()
var garment=preload("res://scripts/garment_motion.gd").new()
const Actors = preload("res://scripts/actors.gd")
const Keys = preload("res://scripts/keys.gd")
const Equipment = preload("res://scripts/equipment.gd")
const Terrain = preload("res://scripts/combat_field.gd")
const HUD = preload("res://scripts/hud.gd")
const Sights=preload("res://scripts/sights.gd")
const Mags=preload("res://scripts/magazines.gd")
const Depot=preload("res://scripts/depot.gd")
var station:=-1
var depots:=[]
const Route=preload("res://scripts/combat_route.gd")
const Atlas=preload("res://scripts/atlas.gd")
const GROUND := 284.0
const FAR := Assault.BACK
const NEAR := Assault.FRONT
const SIDE_SCALE:=0.78
const FX=preload("res://scripts/combat_fx.gd")
var combat_fx=FX.new()

# X and depth form the walkable plane. y alone records jumping / flying.
func _at(a:Dictionary) -> Vector2:
	return Vector2(a.x,a.y+float(a.get("depth",0.0)))

func _foot(a:Dictionary)->Vector2:
	return Vector2(a.x,GROUND+float(a.get("depth",0.0)))

func _dist(a:Dictionary,b:Dictionary)->float:
	return Vector2(a.x-b.x,(a.depth-b.depth)/SIDE_SCALE).length()

func depot_depth(i:int)->float:
	return float([0,-19,17,-12,21][i%5])

func _site_depth()->float:
	if extracting: return 0.0
	var t:=_task()
	if t.is_empty() or t.kind=="rift" or t.kind=="mirror": return 0.0
	return [-16.0,13.0,0.0][posmod(objective_index+sector,3)]

const LENGTH := Route.LENGTH
const FINAL := 5
const NAVY := Color("0a1524")
const PANEL := Color("101f32ed")
const LINE := Color("38526a")
const IVORY := Color("f5efdb")
const DIM := Color("afc5d4")
const GOLD := Color("ffcb73")
const CYAN := Color("68e9e3")
const RED := Color("ff7059")
const PURPLE := Color("d998ff")
const HERO_NAMES := ["브래들리", "히카리"]
const BOSS_NAMES := Atlas.BOSSES
const TOOLS := ["회복", "보호막", "빙결"]
const KIND := {"I":"imp", "B":"bat", "K":"knight", "M":"mage", "X":"boss","O":"mirror"}
const HEALTH := {"imp":124, "bat":86, "knight":268, "mage":158}
const HEIGHT := {"mirror":38, "imp":24, "bat":21, "knight":38, "mage":36, "boss":54}
const RUN := {"imp":77, "bat":113, "knight":43, "mage":49, "boss":49}
const REACH := {"imp":47, "bat":58, "knight":72, "mage":320, "boss":245}
const WIND := {"imp":0.52, "bat":0.54, "knight":0.78, "mage":0.92, "boss":1.02}
const DAMAGE := {"imp":8, "bat":6, "knight":14, "mage":11, "boss":18}

var sector: int
var profile: Dictionary
var ui: Font
var stage := 0
var left := 0.0
var zoom:=0.8
var view_width:=800.0
var native_width:=800.
var glass:=0.
var view:=Vector2.ZERO
var draw_scale:=1.0
var mouse_blocked:=false
# The radio slows world time only. Audio, menus and cursor still use real time.
var radio_open:=false
var ui_open:=false:
	set(value):
		if value!=ui_open:
			queue_redraw()
			input_edges.clear()
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
				mouse_blocked=true
		ui_open=value
var auto_extract:=0
var furthest:=0.0
var objective_index:=0
var tasks:Array=[]
var awarded:Dictionary={}
var boss_started:=false
var escape_point:=-1
var next_defense:=0.0
var defense_count:=0
var clock_save:=0.0
var recoil_time:=0.0
var pending_loot:=[]
var emitted:={}

var moving := false
var wave := 0
var next_wave := 0.0
var progress := 0.0
var seconds := 0.0
var kills := 0
var active := 0
var revives := 1
var rescue := 0.0
var support_used := false
var shield := 0.0
var freeze := 0.0
var shake := 0.0
var delay := 0.0
var done := false
var won := false
var autoplay := false
var started := false
var actors: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var fx: Array[Dictionary] = []
var serial := 0
var pointer := Vector2(460,240)
var notice := ""
var notice_time := 0.0
var radio_time := 0.0
var radio_text := ""
var field := Terrain.new()
var hud := HUD.new()
var route := "normal"
var run_seed := 1
var groups := []
var waiting := false
var extracting := false
var extracted := false
var requested := false
var request_timer := 0.0
var extract_time := 0.0
var hitstop := 0.0
var hit_marker := 0.0
var pickups := 0
var defenses := 0
var stats := {"damage":0,"taken":0,"dodges":0,"parries":0,"revives":0,"vaults":0,"reloads":0,"hits":0,"shots":0,"melee":0,"crits":0}
var rolls:=RandomNumberGenerator.new()
var hit_sound := 0.0
var input_edges := {}
var dice := RandomNumberGenerator.new()
var boss_phase := 1
var boss_down := false
var latest_scroll := -1.0

func start(s: int, p: Dictionary, font: Font) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sector = clampi(s, 1, 14)
	_read_context(p)
	var run:Dictionary=profile.get("run",{})
	_layout()
	active=clampi(int(run.get("lead",0)),0,1)
	ui = font
	dice.seed = sector * 1709
	for i in 2:
		var hp := 165 if i == 0 else 190
		actors.append({
			"id":i, "kind":"brad" if i == 0 else "hikari",
			"x":(164.0 if i == 0 else 89.0), "y":GROUND, "hp":hp, "maxhp":hp,
			"depth":0.0,"vdepth":0.0,"walk_cycle":0.0,"visual_peek":0.0,
			"anchor_depth":0.0,"point_depth":0.0,"dash_z":0.0,"dash_x":1.0,
			"face":1, "vy":0.0, "vx":0.0, "dash":0.0, "dash_dir":1, "dodge_cd":0.0,
			"cd":0.0, "immune":0.0, "guard":false, "attack":"attack",
			"attack_t":0.0, "anim":"idle", "t":0.0, "anchor":-1.0, "focus":-1,
			"aim":Vector2.RIGHT,"crouch":false,"latch":false,"peek":false,"vault":0.0,
			"swapping":0.0,"landing":0.0,"pickup":0.0,"rescue":false,"sockets":profile.get("sockets",[]),
			"counter":false,"combo":0,"chain":0.0,"parry":0.0,"guard_age":0.0,"riposte":0.0,
			"switch_time":0.0,"switch_total":0.0,"switch_to":0,"quick_back":-1,"quick_fired":false,
			"pending_switch":-1,"ammo":[0,0],"mode":0,"precision":false,"inspect":0.0,"checking":false,
			"reload_time":0.0,"reload_total":0.0,"reload_slot":0,"stance":0,"slot":0 if i==0 else 3,"kick":0.0,
			"cover":-1,"point":-1.0,"defend":0.0,"emotion":"","speaking":false,"victory":false,
			"melee":{},"queued":"","buffer":0.0,"empty":0.0,"flash":0.0
		})
	Mags.setup(actors[0],profile)
	_restore(run.get("snapshot",{}))
	Mags.sync(actors[0],profile)
	station=_nearby()
	started = true
	_camera(1.0)
	if profile.get("tips",true) and run.get("snapshot",{}).is_empty():
		var movement:="".join([_label(KEY_W),_label(KEY_A),_label(KEY_S),_label(KEY_D)])
		_say("8방향 이동   %s / 방향키       대시   %s"%[movement,_label(KEY_SHIFT)],2.3)
	queue_redraw()

func _read_context(p:Dictionary) -> void:
	profile=p.duplicate(true)
	var run:Dictionary=profile.get("run",{})
	run_seed=int(run.get("seed",1))
	route=str(run.get("route","normal"))

func _stat(h:Dictionary,key:String,base:float,slot:=-1) -> float:
	var personal:Dictionary=profile.get("bonus",{}).get(h.kind,{})
	return Equipment.stat(profile,h.slot if slot<0 else slot,key,base)*(1.0+0.01*float(personal.get(key,0)))

func get_cover_layout() -> Array:
	var result := []
	for rect in field.boxes:
		result.append({"x":rect.get_center().x,"w":rect.size.x,"h":rect.size.y,"depth":rect.end.y-GROUND})
	return result

# Preserve the expedition, not UI state or equipped items owned by the parent.
# Keep RNG state in strings to avoid JSON float precision loss.
func snapshot() -> Dictionary:
	var team:=[]
	for h in actors:
		var state:={}
		for key in h:
			if key not in ["aim","visual_aim","visual_peek","sight_lift","peek_hold","pose_pitch","cloth","gait_key","melee","sockets","queued","buffer","speaking","emotion","victory"]:
				state[key]=h[key]
		team.append(state.duplicate(true))
	var shots:=[]
	for b in bolts:
		shots.append([b.p.x,b.p.y,b.v.x,b.v.y,b.damage,b.kind,b.life,b.get("depth",0.0),b.get("dz",0.0)])
	return {"version":4,"team":team,"active":active,"seconds":seconds,"kills":kills,"revives":revives,
		"support_used":support_used,"shield":shield,"freeze":freeze,"stats":stats.duplicate(),
		"left":left,"width":native_width,"furthest":furthest,"wave":wave,"next_wave":next_wave,
		"serial":serial,"enemies":enemies.duplicate(true),"shots":shots,"tasks":tasks.duplicate(true),
		"objective":objective_index,"phase":boss_phase,"boss_started":boss_started,"boss_down":boss_down,
		"escape_point":escape_point,"extracting":extracting,"extract_time":extract_time,"requested":requested,
		"defense_count":defense_count,"next_defense":next_defense,"rolls":str(rolls.state),
		"awarded":awarded.duplicate(),"emitted":emitted.duplicate(),"pending":pending_loot.duplicate(true)}

func _restore(data:Dictionary) -> void:
	if int(data.get("version",0))!=4 or data.get("team",[]).size()!=2: return
	for i in 2:
		var h:=actors[i]
		var save:Dictionary=data.team[i]
		for key in save:
			if h.has(key) and typeof(h[key])==TYPE_INT:
				h[key]=int(save[key])
			else: h[key]=save[key]
		if i==0:
			for key in ["ammo","capacity","loaded_id","next_mag","issue_size"]:
				h[key]=[int(save[key][0]),int(save[key][1])]
			for pile in h.mags:
				for mag in pile:
					for k in ["slot","id","capacity","remaining"]: mag[k]=int(mag[k])
		if not save.has("depth") and h.cover>=0 and h.cover<field.boxes.size(): h.depth=field.row(h.cover)
		h.depth=clampf(float(h.depth),FAR,NEAR)
		# Parking changed within 0.9.0. A stored prop index is not a location.
		# Preserve clear feet, and eject legacy overlaps to the nearest edge.
		if sector>=4:
			h.cover=-1
			if h.vault>0 and field.through_car(_foot(h)-Vector2(0,4),Vector2(h.vault_end,GROUND+h.depth-4),h.depth,h.depth):
				h.vault=0.
				h.y=GROUND
			if h.vault<=0: field.contact(h,h.x,0,0.0,true)
		if not save.has("dash_x"): h.dash_x=float(h.dash_dir)
		h.melee={}
		h.guard=false
		h.attack_t=0.0
	active=clampi(int(data.active),0,1)
	if actors[active].hp<=0: active=1-active
	kills=int(data.kills)
	seconds=float(data.seconds)
	revives=int(data.revives)
	support_used=bool(data.support_used)
	shield=float(data.shield)
	freeze=float(data.freeze)
	for key in stats: stats[key]=int(data.stats.get(key,0))
	furthest=float(data.furthest)
	left=float(data.left)
	view_width=float(data.width)
	native_width=view_width
	wave=int(data.wave)
	next_wave=float(data.next_wave)
	serial=int(data.serial)
	for item in data.enemies:
		var e:Dictionary=item.duplicate(true)
		for key in ["id","face","hp","maxhp","pattern","seq","boss_skin"]:
			e[key]=int(e[key])
		e.depth=clampf(float(e.get("depth",0)),FAR,NEAR)
		e.lock_z=float(e.get("lock_z",e.depth))
		if e.kind not in ["bat","mirror"]: field.move_actor(e,Vector2(e.x,e.depth))
		enemies.append(e)
	for shot in data.shots:
		_bolt(Vector2(shot[0],shot[1]),Vector2(shot[2],shot[3]),int(shot[4]),shot[5],float(shot[7]) if shot.size()>7 else 0.0,float(shot[8]) if shot.size()>8 else 0.0)
		bolts.back().life=float(shot[6])
	tasks=data.tasks.duplicate(true)
	objective_index=int(data.objective)
	boss_phase=int(data.phase)
	boss_started=bool(data.boss_started)
	boss_down=bool(data.boss_down)
	escape_point=int(data.escape_point)
	extracting=bool(data.extracting)
	requested=bool(data.requested)
	extract_time=float(data.extract_time)
	defense_count=int(data.defense_count)
	next_defense=float(data.next_defense)
	rolls.state=int(data.rolls)
	awarded=data.awarded.duplicate()
	emitted=data.emitted.duplicate()
	pending_loot=data.pending.duplicate(true)
	progress=extract_time if extracting else float(_task().get("progress",0))

func _magnify(width:float,dt:float)->float:
	glass=move_toward(glass,1. if Sights.focused(self) else 0.,dt*6.25)
	return width/lerpf(1.,Sights.magnification(profile),smoothstep(0.,1.,glass))

func _camera(dt:float)->void:
	var lead:=actors[active]
	var partner:=actors[1-active]
	var span:=absf(lead.x-partner.x)
	var width:=clampf(768.0+maxf(0,span-190)*0.65+(66 if boss_started else 0),768.0,864.0)
	native_width=move_toward(native_width,width,140*dt)
	view_width=_magnify(native_width,dt)
	zoom=640.0/view_width
	var look:=_stat(lead,"lead",clampf(lead.vx*0.30,-72,72)+(lead.face*48.0 if lead.precision else 0.0))
	var gaze:=clampf((pointer.x-320.)/320.,-1.,1.)
	var goal:=clampf(lead.x-view_width*0.46+look+gaze*glass*75.,0,LENGTH-view_width)
	left=lerpf(left,goal,1.0-exp(-dt*7.0))
	left=clampf(left,0,LENGTH-view_width)
	if absf(lead.x-left-view_width*0.5)>view_width*0.52: left=goal
	var impulse:=Vector2.ZERO
	if profile.shake and shake>0:
		var amount:=clampf(float(profile.get("shake_power",100))/100.0,0,1.5)
		impulse=Vector2(sin(seconds*139.0+0.3),cos(seconds*166.0))*shake*amount
	view=Vector2(left,GROUND-265.0/zoom)+impulse
	camera_view.emit(view.x,view.y,view_width)

func world_to_screen(p:Vector2)->Vector2:
	return (p-view)*zoom

func _reticle()->Vector2:
	return (pointer-Vector2(0,actors[active].kick)).clamp(Vector2(3,3),Vector2(637,357))

func _world_cursor()->Vector2:
	return view+_reticle()/zoom

func _visible(x:float, margin:=0.0)->bool:
	return x>=view.x+margin and x<=view.x+view_width-margin

func _label(key:int) -> String:
	return Keys.label(profile,key)

func set_autoplay(enabled: bool) -> void:
	autoplay = enabled
	input_edges.clear()

func get_report() -> Dictionary:
	return {"hp":[actors[0].hp, actors[1].hp], "stage":stage+1, "wave":wave,
		"alive_enemies":_count(), "active":active, "progress":progress,
		"moving":moving, "left":left, "phase":boss_phase, "done":done, "won":won,
		"seconds":seconds, "kills":kills, "revives":revives, "support_used":support_used,
		"stats":stats.duplicate(),"waiting":waiting,"route":route,"extracted":extracted,
		"extracting":extracting,"extract_time":extract_time,"ammo":actors[0].ammo.duplicate(),
		"x":actors[active].x,"furthest":furthest,"objective":objective_index,"length":LENGTH,
		"boss_started":boss_started,"boss_down":boss_down,"width":view_width,"events":awarded.size()}

func consume_ui_click()->void:
	input_edges.clear()
	mouse_blocked=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	for h in actors:
		h.queued=""
		h.buffer=0.0

func update_config(p:Dictionary)->void:
	profile=p
	for h in actors: h.sockets=profile.sockets
	Mags.sync(actors[0],profile)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		mouse_blocked=false
	if not started or done or waiting or autoplay or ui_open or delay > 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		key=Keys.logical(profile,key)
		if key in [KEY_TAB, KEY_Q, KEY_E, KEY_T, KEY_SPACE, KEY_SHIFT, KEY_C, KEY_F, KEY_R, KEY_B, KEY_V, KEY_CTRL, KEY_1, KEY_2, KEY_3, KEY_X]:
			input_edges[key] = true
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not mouse_blocked:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			var h:=actors[active]
			if active==0 and h.stance==1 and event.button_index==MOUSE_BUTTON_LEFT:
				# Count actual press edges, including two clicks between rendered frames.
				# Do not buffer a click across a locked action.
				if h.hp>0 and h.dash<=0 and h.vault<=0 and h.reload_time<=0 and h.switch_time<=0 and h.quick_back<0:
					input_edges[MOUSE_BUTTON_LEFT]=int(input_edges.get(MOUSE_BUTTON_LEFT,0))+1
			else:
				input_edges[event.button_index] = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		input_edges.clear()

func _process(dt: float) -> void:
	if not started or done or waiting:
		return
	if ui_open: input_edges.clear()
	if mouse_blocked and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		mouse_blocked=false
	if not autoplay:
		pointer = get_local_mouse_position().clamp(Vector2.ZERO,Vector2(639,359))
	var world_dt:=minf(dt,0.1)*(0.25 if radio_open and delay<=0 else 1.0)
	var remaining := world_dt
	while remaining > 0.00001 and not done and not waiting:
		var step := minf(remaining,1.0/60.0)
		if hitstop>0:
			hitstop=maxf(0,hitstop-step)
			seconds+=step
		else:
			_tick(step)
			input_edges.clear()
		remaining -= step
	_camera(world_dt)
	if left != latest_scroll:
		latest_scroll = left
		scroll_changed.emit(left)
	while not pending_loot.is_empty():
		var event:Array=pending_loot.pop_front()
		emitted[event[0]]=true
		loot.emit(event[0],event[1])
	queue_redraw()

func _tick(dt: float) -> void:
	combat_fx.tick(dt,profile)
	for i in range(fx.size()-1,-1,-1):
		var effect := fx[i]
		effect.life -= dt
		effect.p += effect.v*dt
		if effect.life <= 0:
			fx.remove_at(i)
	hit_marker=maxf(0,hit_marker-dt)
	shake=move_toward(shake,0.0,dt*36.0)
	hit_sound -= dt
	notice_time -= dt
	radio_time -= dt
	if delay > 0.0:
		delay -= dt
		if delay <= 0:
			done = true
			finished.emit(won, kills, seconds)
		return
	seconds += dt
	shield = maxf(0, shield-dt)
	freeze = maxf(0, freeze-dt)
	if input_edges.has(KEY_TAB) and actors[1-active].hp > 0:
		_swap()
	var h := actors[active]
	var ally := actors[1-active]
	var cursor:=_world_cursor()
	if ally.hp > 0:
		_order(ally,cursor)
	if input_edges.has(KEY_C) or (autoplay and _need_tool()):
		_support()
	_hero(h, true, dt, cursor)
	_hero(ally, false, dt, cursor)
	actors[1].cloth=garment.follow(actors[1],dt)
	h.rescue=false
	ally.rescue=false
	if ally.hp <= 0 and revives > 0 and absf(h.x-ally.x) <= 51 and absf(h.depth-ally.depth)<=27 and h.y >= GROUND-6 and h.vault<=0 and (autoplay or not ui_open and Keys.held(profile,KEY_X)):
		h.rescue=true
		rescue += dt
		if rescue >= 2:
			ally.hp = mini(ally.maxhp,roundi(0.4*ally.maxhp)+int(profile.get("bonus",{}).get("revive",0)))
			stats.revives+=1
			ally.immune = 2.0
			ally.anchor = -1.0
			ally.focus = -1
			revives = 0
			sound.emit("heal")
			_ring(ally.x, GROUND+ally.depth-32, CYAN, 55)
			_say(HERO_NAMES[ally.id]+" 복귀  ·  소생 기회 소진")
	else:
		rescue = 0.0
	for i in range(enemies.size()-1,-1,-1):
		var e := enemies[i]
		if e.hp <= 0:
			enemies.remove_at(i)
		else:
			_enemy(e, dt)
	_projectiles(dt)
	if actors[active].hp <= 0:
		if actors[1-active].hp <= 0:
			_end(false)
			return
		_swap()
		_say("동료 전투 불능  ·  가까이에서 %s 2초"%_label(KEY_X) if revives>0 else "동료 전투 불능  ·  단독 작전")
	_advance(dt)

func _say(msg: String, hold := 2.4) -> void:
	notice = msg
	notice_time = hold

func _swap() -> void:
	wing.reset()
	active = 1-active
	rescue = 0.0
	var h := actors[active]
	h.immune = maxf(h.immune,_stat(h,"swap",0.15)+float(profile.get("bonus",{}).get("swap_guard",0.0)))
	h.swapping=0.25
	for a in actors:
		a.queued=""
		a.latch=false
		if a.quick_back>=0:
			_select(a,a.quick_back)
			a.quick_back=-1
	_ring(h.x,h.y+h.depth-32,CYAN,52)
	sound.emit("swap")

func _order(ally: Dictionary, cursor: Vector2) -> void:
	if input_edges.has(KEY_Q):
		wing.reset()
		ally.anchor = -1.0
		ally.defend=0.0
		ally.focus = -1
		_say(HERO_NAMES[ally.id]+"  ·  합류",1.0)
	elif input_edges.has(KEY_E):
		ally.defend=0.0
		ally.anchor = clampf(cursor.x,24,LENGTH-24)
		ally.anchor_depth=clampf(cursor.y-GROUND,FAR,NEAR)
		ally.focus = -1
		_ring(ally.anchor,GROUND+ally.anchor_depth, GOLD,28)
		_say(HERO_NAMES[ally.id]+"  ·  위치 사수",1.0)
	elif input_edges.has(KEY_T):
		ally.point=clampf(cursor.x,24,LENGTH-24)
		ally.point_depth=clampf(cursor.y-GROUND,FAR,NEAR)
		ally.defend=6.0
		_ring(ally.point,GROUND+ally.point_depth,CYAN,33)
		_say(HERO_NAMES[ally.id]+"  ·  지점 방어 6초",1.25)
	else:
		return
	sound.emit("command")

func _need_tool() -> bool:
	if profile.support == 0:
		return minf(actors[0].hp,actors[1].hp) < 94
	return stage==FINAL and boss_phase==2 or extracting and requested

func _support() -> void:
	if support_used:
		return
	if profile.support==0 and actors[0].hp==actors[0].maxhp and actors[1].hp==actors[1].maxhp:
		_say("이미 두 대원의 체력이 가득 찼습니다",1.4)
		return
	support_used = true
	match int(profile.support):
		0:
			for h in actors:
				if h.hp > 0:
					_heal(h,65)
		1:
			shield = 7.0
		2:
			freeze = 5.0
			bolts.clear()
			for e in enemies:
				_ring(e.x,e.y+e.depth-22,CYAN,42)
	for h in actors:
		if h.hp > 0:
			_ring(h.x,h.y+h.depth-32,CYAN,70)
	sound.emit("heal")
	_say(TOOLS[profile.support]+" 지원 투입",1.4)

func _heal(h: Dictionary, amount: int) -> void:
	var n := mini(h.maxhp-h.hp,roundi(_stat(h,"heal",amount)))
	h.hp += n
	if n > 0:
		_float_text(h.x,h.y+h.depth-75,"+%s"%n,CYAN)

func _layout()->void:
	groups=Route.timeline(sector,run_seed)
	tasks=Route.objectives(sector)
	rolls.seed=hash([run_seed,sector,971])
	var sites:=Route.EXTRACTIONS.duplicate()
	for point in tasks: sites.append(point.x)
	depots=Route.stations(sector)
	sites.append_array(depots)
	field.arrange(sector,run_seed,sites)

func _count()->int:
	var n:=0
	for e in enemies:
		if e.hp>0: n+=1
	return n

func _task()->Dictionary:
	return tasks[objective_index] if objective_index<tasks.size() else {}

func _site()->float:
	if extracting: return Route.EXTRACTIONS[escape_point]
	var task:=_task()
	if task.is_empty(): return 5430.0
	return task.x+(task.progress*72 if task.kind=="escort" else 0.0)

func _seal()->float:
	if extracting: return 20.0
	var task:=_task()
	if task.is_empty() or task.kind=="rift" and not boss_down: return 0.0
	return float(task.total)

func _inside(h:Dictionary)->bool:
	return h.hp>0 and absf(h.x-_site())<=_radius() and absf(h.depth-_site_depth())<=30 and h.y>=GROUND-5 and h.vault<=0

func _radius()->float:
	return 92.0 if not extracting and _task().get("kind","")=="escort" else 54.0

func at_extraction()->bool:
	if extracting: return true
	for x in Route.EXTRACTIONS:
		if absf(actors[active].x-x)<=54 and absf(actors[active].depth)<=30: return true
	return false

func _award(id:String,kind:String)->void:
	if awarded.has(id): return
	awarded[id]=true
	pending_loot.append([id,kind])

func _advance(dt:float)->void:
	var h:=actors[active]
	moving=absf(h.vx)>0.01 or absf(h.vdepth)>0.01
	furthest=maxf(furthest,h.x)
	stage=clampi(int(furthest/1080),0,FINAL)
	clock_save+=dt
	if clock_save>=15.0:
		clock_save=0
		pending_loot.append(["auto","save"])
	if extracting:
		_evacuate(dt)
		return
	if at_extraction() and h.y>=GROUND-2 and not h.rescue and not ui_open and (Keys.held(profile,KEY_X) or autoplay and auto_extract>0 and absf(h.x-Route.EXTRACTIONS[auto_extract-1])<=54):
		request_timer+=dt
		if request_timer>=1.0:
			escape_point=0 if h.x<LENGTH*0.5 else 1
			requested=true
			extracting=true
			station=-1
			progress=0.0
			next_defense=1.0
			_say("수송진 방어  ·  한 명 이상 안에 머무르세요",3.0)
			sound.emit("command")
			return
	else: request_timer=0.0
	station=_nearby()
	if station>=0:
		var id:="station_%d"%station
		if not awarded.has(id):
			Mags.resupply(self,station)
			_award(id,"station")
			_ring(depots[station],GROUND+depot_depth(station)-20,CYAN,49)
	for i in Route.FUNDS.size():
		if furthest>=Route.FUNDS[i] and not awarded.has("fund_%d"%i):
			_award("fund_%d"%i,"cash")
			for ally in actors:
				if ally.hp>0: _heal(ally,42)
	next_wave-=dt
	if wave<groups.size() and groups[wave].at<=furthest and _count()<=4 and next_wave<=0:
		var pack:Dictionary=groups[wave]
		_spawn_group(pack.pack,pack.side)
		wave+=1
		next_wave=2.8
	_objective(dt)
	if not boss_started and furthest>=5310 and wave>=groups.size() and _count()<=2 and _seal()<=0:
		boss_started=true
		_spawn_group("X",1)
		sound.emit("boss")
		_say(BOSS_NAMES[sector-1]+" 출현",2.0)
	if boss_down and _count()==0 and _task().is_empty():
		_end(true)

func _objective(dt:float)->void:
	if _seal()<=0: return
	var task:=_task()
	if task.kind=="mirror":
		if not task.summoned and furthest>task.x-540:
			task.summoned=true
			_spawn_group("O",1,task.x)
		if task.progress<task.total: return
	else:
		if not _inside(actors[0]) and not _inside(actors[1]): return
		if task.kind=="claim":
			for e in enemies:
				if e.hp>0 and absf(e.x-_site())<=77 and absf(e.depth-_site_depth())<=30: return
		task.progress=minf(task.total,task.progress+dt)
		progress=task.progress
	if task.progress>=task.total:
		task.done=true
		_ring(_site(),GROUND+_site_depth()-15,CYAN,82)
		_say(task.label+" 완료")
		sound.emit("heal")
		var entry:=Route.comm(sector,objective_index)
		if not entry.is_empty() and actors[entry[0]].hp>0:
			speak.emit(entry[0],entry[1])
		objective_index+=1
		progress=0
		_award("objective_%d"%objective_index,"save")

func _nearby()->int:
	if extracting: return -1
	for i in depots.size():
		if absf(actors[active].x-depots[i])<=62 and absf(actors[active].depth-depot_depth(i))<=31: return i
	return -1

func _evacuate(dt:float)->void:
	if _inside(actors[0]) or _inside(actors[1]):
		extract_time+=dt
		progress=minf(20,extract_time)
	if extract_time>=20.0:
		extracted=true
		bolts.clear()
		_end(true)
		_say("철수 완료",1.5)
		return
	next_defense-=dt
	if defense_count<4 and next_defense<=0 and _count()<5:
		_spawn_group(["IIB","KI","IMB","KBI"][defense_count],-1 if defense_count%2 else 1)
		next_defense=4.5
		defense_count+=1

func _end(success:bool) -> void:
	if radio_open:
		radio_open=false
		ui_open=false
	won=success
	delay=1.35
	for h in actors: h.victory=success and h.hp>0
	_say("작전 성공" if success else "작전 실패",1.5)
	sound.emit("heal" if success else "down")

func _spawn_group(group:String,side:=1,site:=-1.0)->void:
	for i in group.length():
		serial+=1
		var kind:String=KIND[group[i]]
		var x:float=left+view_width+104+i*67 if side>0 else left-104-i*67
		if kind=="mirror": x=site
		var hp:=245
		if kind=="boss":
			hp=4200+mini(sector-1,10)*183+(1450 if sector==14 else 0)
		elif kind!="mirror":
			hp=roundi(HEALTH[kind]*(1.0+0.026*(sector-1)+0.026*stage))
		var z:float=0.0 if kind in ["boss","mirror"] else float([-45,5,35,-20,19,-8][posmod(serial+sector,6)])
		enemies.append({"depth":z,"lock_z":z,"id":serial,"kind":kind,"x":x,"y":GROUND-(53 if kind=="bat" else 0),
			"hp":hp,"maxhp":hp,"face":-side,"anim":"idle","t":0.0,"boss_skin":clampi(sector-4,0,10),
			"spawn":0.0,"seen":kind=="mirror","grace":0.52,"cd":0.24,"wind":0.0,"stun":0.0,
			"hurt":0.0,"attack":0.0,"pattern":0,"target":x,"seq":0,"kb":0.0,
			"stride":rolls.randf_range(0.91,1.09),"vault":0.0})
		if kind not in ["bat","mirror"]: field.move_actor(enemies.back(),Vector2(x,z))

func _center(e: Dictionary) -> Vector2:
	return _at(e)-Vector2(0,HEIGHT[e.kind])

func _ai_target(p:Vector2, limit:=INF) -> Dictionary:
	var best:=limit*limit
	var result:={}
	for e in enemies:
		if e.hp<=0 or not e.seen: continue
		var d:=p.distance_squared_to(_center(e))
		if d<best:
			best=d
			result=e
	return result

func _animate(a: Dictionary, name_: String, dt: float) -> void:
	if a.anim != name_:
		a.anim = name_
		a.t = 0.0
	else:
		a.t += dt

func _reload(h:Dictionary,announce:=true) -> void:
	if h.id!=0 or h.stance>1 or h.switch_time>0 or h.reload_time>0 or not h.melee.is_empty(): return
	var s:int=h.stance
	h.reserved_id=Mags.candidate(h,s,announce)
	if h.reserved_id<0:
		if announce:
			_say("예비 탄창이 없습니다" if h.mags[s].is_empty() else "현재 탄창의 잔량이 가장 많습니다",1.15)
		return
	h.checking=false
	h.reload_slot=s
	h.reload_total=1.36 if s==0 else 0.92
	h.reload_time=h.reload_total
	h.inspect=2.0
	sound.emit("rifle_reload" if s==0 else "pistol_reload")

func _timers(h:Dictionary,dt:float) -> void:
	if h.kick>0: h.kick=move_toward(h.kick,0.0,dt*_stat(h,"settle",_stat(h,"recovery",40.0)))
	if h.defend>0:
		h.defend=maxf(0,h.defend-dt)
		if h.defend<=0: h.point=-1.0
	for key in ["attack_t","immune","dodge_cd","dash","cd","landing","swapping","pickup","parry","riposte","chain","buffer","empty","flash","inspect"]:
		if h[key]>0:
			h[key]=maxf(0,h[key]-dt)
	if h.inspect<=0: h.checking=false
	if h.chain<=0 and h.attack_t<=0:
		h.combo=0
	if h.buffer<=0: h.queued=""
	if h.reload_time>0:
		h.reload_time=maxf(0,h.reload_time-dt)
		if h.reload_time<=0:
			var i:int=h.reload_slot
			var empty:bool=h.ammo[i]==0
			var capacity:int=h.capacity[i]
			if Mags.commit(h,profile):
				if empty:
					_effect("spent",Vector2(h.x+h.face*9,GROUND+h.depth-3),DIM,1.1,Vector2(capacity,i),Vector2(h.face*12,0))
				h.inspect=2.0
				stats.reloads+=1
	if h.switch_time>0:
		h.switch_time=maxf(0.0,h.switch_time-dt)
		if h.switch_time<0.00001:
			h.switch_time=0.0
			h.stance=h.switch_to
			h.slot=h.stance+(3 if h.id==1 else 0)
			h.inspect=1.4
	if h.pending_switch>=0 and h.switch_time<=0 and h.melee.is_empty():
		var target:int=h.pending_switch
		h.pending_switch=-1
		_select(h,target)
	if h.attack_t<=0:
		h.slot=h.stance+(3 if h.id==1 else 0)
		h.counter=false

func _select(h:Dictionary, index:int) -> void:
	if index<0 or index>(2 if h.id==0 else 1): return
	if h.switch_time>0 or not h.melee.is_empty():
		h.pending_switch=index if h.switch_time<=0 or h.switch_to!=index else -1
		return
	if h.stance==index: return
	if h.reload_time>0: sound.emit("reload_cancel")
	h.reload_time=0.0
	h.reserved_id=-1
	h.checking=false
	h.switch_total=0.8 if h.id==0 and h.stance<2 and index<2 else 0.5
	h.switch_time=h.switch_total
	h.switch_to=index
	h.queued=""
	h.buffer=0.0
	h.attack_t=0.0
	h.guard=false
	h.precision=false
	sound.emit("swap")

func _shortcut(h:Dictionary,held:bool,intent:Dictionary)->bool:
	var goal:=2 if h.id==0 else 1
	if held and h.quick_back==-1 and h.stance!=goal and h.switch_time<=0:
		h.quick_back=h.stance
		h.quick_fired=false
		_select(h,goal)
	if h.quick_back<0: return false
	if h.switch_time>0 or h.stance!=goal: return true
	if held or not h.quick_fired:
		intent.fire="melee" if h.id==0 else "alt"
	elif h.attack_t<=0 and h.melee.is_empty():
		var back:int=h.quick_back
		h.quick_back=-1
		_select(h,back)
	return true

func _direct(h:Dictionary, intent:Dictionary) -> void:
	var input:=Keys.movement(profile,not radio_open)
	intent.depth=signf(input.y)
	if ui_open:
		intent.dir=int(signf(input.x))
		intent.crouch=h.crouch
		h.queued=""
		return
	for key in [KEY_1,KEY_2,KEY_3]:
		if input_edges.has(key) and (key!=KEY_3 or h.id==0):
			h.quick_back=-1
			h.quick_fired=false
			_select(h,key-KEY_1)
	if input_edges.has(KEY_R): _reload(h)
	if input_edges.has(KEY_V) and h.reload_time<=0 and h.switch_time<=0:
		h.inspect=2.0
		h.checking=true
	if input_edges.has(KEY_B) and h.id==0 and h.stance==0 and h.switch_time<=0:
		h.mode=1-h.mode
		_say("연속 공격" if h.mode==0 else "단발 공격",1.0)
		sound.emit("command")
	intent.dir=int(signf(input.x))
	intent.jump=input_edges.has(KEY_SPACE)
	intent.dodge=input_edges.has(KEY_SHIFT)
	if profile.get("toggle_crouch",false):
		if input_edges.has(KEY_CTRL): h.latch=not h.latch
		intent.crouch=h.latch
	else:
		intent.crouch=Keys.held(profile,KEY_CTRL) or input_edges.has(KEY_CTRL)
	if mouse_blocked: return
	var right:=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or input_edges.has(MOUSE_BUTTON_RIGHT)
	var left_click:=input_edges.has(MOUSE_BUTTON_LEFT)
	var primary:=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or left_click
	var special:=Keys.held(profile,KEY_F) or input_edges.has(KEY_F)
	if _shortcut(h,special if h.id==0 else right,intent): return
	if h.switch_time>0: return
	if h.id==0:
		if h.stance==1:
			h.precision=right and h.reload_time<=0
			h.buffer=0.
			h.queued=""
			if left_click and h.reload_time<=0:
				intent.fire="alt"
				intent.presses=clampi(int(input_edges[MOUSE_BUTTON_LEFT]),1,h.ammo[1]+1)
			return
		h.precision=right and h.stance==0 and h.reload_time<=0
		if h.stance==2:
			if special or primary: intent.fire="melee"
		elif left_click or (primary and h.mode==0): intent.fire="attack"
	else:
		if special and not (h.riposte>0 and primary): intent.guard=true
		elif right or (primary and h.stance==1): intent.fire="alt"
		elif primary: intent.fire="attack"
	var fresh:bool=left_click or input_edges.has(MOUSE_BUTTON_RIGHT) and h.id==1 or input_edges.has(KEY_F) and h.id==0
	if fresh and intent.fire!="" and h.cd>0 and h.cd<=0.15:
		h.buffer=0.15
		h.queued=intent.fire
	if h.queued!="" and h.cd<=0:
		intent.fire=h.queued

func _auto_goal(h:Dictionary)->float:
	if extracting: return _site()
	if auto_extract in [1,2]:
		return Route.EXTRACTIONS[auto_extract-1]
	var task:=_task()
	if _seal()>0 and task.kind!="mirror":
		return _site()
	if not task.is_empty() and task.kind=="mirror":
		return _site()-58
	return 5490.0 if not boss_started else 5560.0

func formation_limit()->float:
	return LENGTH

func _brain(h:Dictionary, player:bool, intent:Dictionary,dt:float) -> void:
	var other:=actors[1-h.id]
	var hold:bool=not player and (h.anchor>=0 or h.defend>0)
	var assigned:float=h.point if h.defend>0 else h.anchor
	var target:=_ai_target(_at(h)-Vector2(0,45),780)
	var post:=Vector2.ZERO
	if not player:
		if hold:
			wing.reset()
		else:
			post=wing.goal(self,h,other)
			target=wing.enemy(self,h,target)
		intent.aim=_origin(h)+Vector2(h.face*175,0)
	var plane:=post.y
	var destination:float=_auto_goal(h) if player else post.x
	if not target.is_empty():
		var aim:=_center(target)
		intent.aim=aim
		var dx:float=target.x-h.x
		intent.jump=_incoming(h)
		var close:bool=h.id==1
		if h.id==0:
			var guns:=[h.ammo[0]>0 or not h.mags[0].is_empty(),h.ammo[1]>0 or not h.mags[1].is_empty()]
			close=not guns[0] and not guns[1]
			if h.switch_time<=0 and h.reload_time<=0:
				if close:
					_select(h,2)
				elif h.stance==2 or not guns[h.stance]:
					_select(h,0 if guns[0] else 1)
				elif h.ammo[h.stance]<=0:
					_reload(h,false)
		if close:
			if player or absf(target.x-other.x)<335: plane=target.depth
			if absf(dx)>44 and (player or absf(target.x-other.x)<335):
				destination=target.x-31*signf(dx)
			elif absf(dx)<=44:
				destination=h.x
			if absf(dx)<=(67 if h.id==1 else 54) and absf(h.depth-target.depth)<=25:
				intent.fire=("alt" if h.stance==1 else "attack") if h.id==1 else "melee"
			if h.id==1 and absf(dx)<96 and target.wind>0 and target.wind<0.15 and h.riposte<=0:
				intent.guard=true
				intent.fire=""
		else:
			var from:=_at(h)-Vector2(0,50)
			var obstruction:=field.barrier(from,intent.aim,h.depth,target.depth)
			if obstruction==Vector2.INF:
				# Use the same steady aim as a player on a long boss engagement.
				# Drop the sight to evade the next windup or when reloading.
				h.precision=target.kind=="boss" and target.wind<=0 and h.reload_time<=0 and h.dash<=0 and absf(dx)>=88
				intent.fire="attack" if h.stance==0 else "alt"
				if player:
					destination=h.x
					if absf(dx)<88: destination=h.x-54*signf(dx)
				elif not hold:
					destination=wing.firing_post(h,target,post.x)
			elif not hold:
				destination=target.x-13*signf(dx)
				plane=clampf(target.depth-25.0,FAR,NEAR)
			else: intent.crouch=true
			if player:
				intent.dodge=target.wind>0 and target.wind<0.15 and absf(dx)<75
				if target.kind=="boss" and target.wind>0 and target.wind<0.13 and target.pattern in [0,2,3,7]: intent.dodge=true
			if h.reload_time>0 and field.near(h.x,0,h.depth)>=0 and not player: intent.crouch=true
	else:
		if h.id==0 and h.stance<2 and h.ammo[h.stance]<h.capacity[h.stance]*0.55: _reload(h,false)
		if player and not _task().is_empty() and _task().kind=="mirror" and _task().summoned:
			destination=_site()-52
	if hold:
		destination=assigned
		plane=h.point_depth if h.defend>0 else h.anchor_depth
		if h.defend>0 and h.id==1 and not target.is_empty() and absf(target.x-assigned)<96:
			destination=target.x-24*signf(target.x-h.x)
	elif not player and wing.catch_up:
		destination=post.x
		plane=post.y
		intent.crouch=false
	if player:
		if other.hp<=0 and revives>0:
			destination=other.x
			plane=other.depth
		elif extracting or (auto_extract in [1,2] and absf(h.x-Route.EXTRACTIONS[auto_extract-1])<=87):
			destination=_auto_goal(h)
		elif _seal()>progress and _task().get("kind","")!="mirror" and absf(_site()-h.x)<82 and _task().get("kind","")!="claim":
			destination=_site()
		if other.hp>0 or revives<=0:
			if extracting or auto_extract in [1,2] and absf(h.x-_auto_goal(h))<106: plane=0.0
			elif _seal()>0 and absf(h.x-_site())<=90 and _task().get("kind","") not in ["mirror","claim"]: plane=_site_depth()
			else:
				for i in depots.size():
					if absf(h.x-depots[i])>=133 or awarded.has("station_%d"%i): continue
					if target.is_empty() or absf(target.x-h.x)>120 or h.x>=depots[i]-36:
						plane=depot_depth(i)
						if destination>depots[i] and absf(plane-h.depth)>29: destination=depots[i]
	# Do not sidestep for a human or an ally ordered to hold.
	if not hold and other.hp>0 and not target.is_empty() and target.kind!="boss" and target.wind>0 and target.wind<.47:
		var zones:=Assault.marks(target)
		if not zones.is_empty() and target.get("move_type","") in ["sigil","leap","slam","dive"]:
			var c:Vector2=zones[0][0]
			var half:Vector2=zones[0][1]
			if absf(c.x-h.x)<half.x+10 and absf(h.depth-c.y)<half.y+11:
				var side:=1 if c.y<Assault.MID else -1
				plane=clampf(c.y+side*(half.y+12),FAR,NEAR)
				intent.crouch=false
				if absf(h.depth-c.y)<half.y and not intent.guard: destination=h.x
	# Evade a telegraphed boss lane. Never move a human or override an order to hold.
	if not hold and not target.is_empty() and target.kind=="boss" and (target.wind>0 and target.wind<0.62 or target.attack>0):
		var hazard:float=target.depth if target.pattern==2 else target.lock_z
		var side:=1 if hazard<(FAR+NEAR)*0.5 else -1
		if absf(h.depth-hazard)<32:
			if absf(h.depth-hazard)>12 and FAR+2<=hazard+signf(h.depth-hazard)*33 and hazard+signf(h.depth-hazard)*33<=NEAR-2:
				side=int(signf(h.depth-hazard))
			plane=hazard+side*38.0
			intent.crouch=false
			if 0<target.wind and target.wind<.16 and absf(h.depth-hazard)<27: intent.dodge=true
		else:
			plane=h.depth
	# Crossfire persists beyond a cast. A companion can parry a bolt, or
	# step out of the next impact rather than running back into its path.
	if not hold and h.dash<=0 and h.immune<=0 and not h.rescue and other.hp>0:
		for bolt in bolts:
			if absf(bolt.v.x)<1: continue
			var eta:float=(h.x-bolt.p.x)/bolt.v.x
			if eta<0 or eta>.34 or absf(bolt.depth+bolt.dz*eta-h.depth)>22: continue
			if not boss_started and eta>.235: continue
			var altitude:float=h.y+h.depth-(bolt.p.y+bolt.v.y*eta)
			if altitude<0 or altitude>76: continue
			if h.id==1:
				intent.fire=""
				intent.guard=true
			elif h.dodge_cd<=0 and eta<.22:
				plane=FAR if h.depth>(FAR+NEAR)*.5 else NEAR
				intent.dodge=true
				destination=h.x
			break
	# A knight can read an incoming attack from either flank while closing.
	# Respect the normal guard and combo locks, including the parry window.
	if h.id==1 and h.immune<=0 and not hold:
		for attacker in enemies:
			if attacker.hp<=0 or absf(attacker.x-h.x)>310 or attacker.kind in ["boss","mirror"]: continue
			var eta:float=attacker.wind
			if attacker.get("leap_t",-1.0)>=0: eta=.255-attacker.leap_t
			elif attacker.get("flight","")=="dive": eta=.38-attacker.elapsed
			elif attacker.get("move_type","") in ["dive","leap"]: continue
			if eta<=0 or eta>.32: continue
			var marks:=Assault.marks(attacker)
			if marks.is_empty() or not Assault.inside(h,marks[0][0],marks[0][1]+Vector2(5,4)): continue
			intent.fire=""
			intent.guard=eta<.135
			break
	if player and other.hp<=0 and revives>0 and _dist(h,other)<63:
		# Finish a started rescue instead of continually leaving its radius.
		plane=other.depth
		destination=other.x
		intent.dodge=false
		intent.jump=false
	destination=clampf(destination,24,formation_limit()-24)
	var goal:=Vector2(destination,plane)
	if not target.is_empty() and not hold and field.through_car(_origin(h),_center(target),h.depth,target.depth):
		# Close even when both combatants have similar X on opposing flanks.
		goal=Vector2(target.x,target.depth)
		intent.fire=""
	var waypoint:=field.detour(Vector2(h.x,h.depth),goal)
	var routing:=not waypoint.is_equal_approx(goal)
	if routing:
		intent.crouch=false
		intent.jump=false
	plane=waypoint.y
	destination=waypoint.x
	intent.depth=signf(plane-h.depth) if absf(plane-h.depth)>3 else 0.0
	intent.dir=int(signf(destination-h.x)) if absf(destination-h.x)>4 else 0
	if not player and not hold:
		if routing: wing.traveling=true
		wing.steer(self,h,intent,waypoint,routing or not target.is_empty(),dt)
	# The foreground lane remains open. A companion only vaults when exiting assigned cover.
	if h.cover>=0 and h.crouch and not hold and absf(destination-h.x)>145 and field.separates(h.x,destination,h.depth):
		intent.jump=field.can_vault(h.cover)
		if not intent.jump: intent.crouch=false
		intent.dodge=false

func _vault(h:Dictionary,dt:float) -> void:
	var old_x:float=h.x
	h.crouch=false
	h.peek=false
	h.dash=0
	h.vy=0
	h.guard=false
	h.latch=false
	if field.travel(h,dt):
		h.landing=0.13
		combat_fx.dust(_foot(h),Vector2(h.face,0),1.1)
	h.vx=(h.x-old_x)/dt
	_animate(h,"vault",dt)

func _hero(h: Dictionary, player: bool, dt: float, cursor: Vector2) -> void:
	if h.hp<=0:
		_animate(h,"down",dt)
		return
	_timers(h,dt)
	if h.vault>0:
		_vault(h,dt)
		return
	var intent:={"dir":0,"depth":0.0,"aim":cursor,"fire":"","dodge":false,"jump":false,"guard":false,"crouch":false}
	var human:=player and not autoplay
	h.precision=false
	if human: _direct(h,intent)
	else: _brain(h,player,intent,dt)
	if h.switch_time>0:
		intent.fire=""
		intent.guard=false
	var direction:int=intent.dir
	if intent.jump and field.blocks_jump(h,intent.crouch,direction):
		intent.jump=false
	var axis:Vector2=intent.get("axis",Vector2(direction,intent.depth).limit_length())
	var aim:Vector2=intent.aim
	var fire:String=intent.fire
	if h.melee.is_empty():
		if human or fire!="" or intent.guard:
			if absf(aim.x-h.x)>4: h.face=1 if aim.x>h.x else -1
		elif direction!=0 and not intent.has("axis"): h.face=direction
	if intent.dodge and h.dodge_cd<=0 and h.dash<=0:
		if axis.is_zero_approx(): axis=Vector2(h.face,0)
		h.dash_dir=direction if direction!=0 else h.face
		h.dash_x=axis.x
		h.dash_z=axis.y
		h.dash=0.18
		h.immune=maxf(h.immune,0.31)
		h.dodge_cd=0.95/_stat(h,"dodge",1)
		h.attack_t=0.0
		h.melee={}
		h.latch=false
		stats.dodges+=1
		sound.emit("dodge")
		combat_fx.dash(h,_at(h),axis,profile.colors[h.id])
	elif intent.jump and h.y>=GROUND and h.dash<=0:
		h.latch=false
		if field.begin(h,0 if human else direction,LENGTH):
			h.melee={}
			h.attack_t=0
			stats.vaults+=1
			sound.emit("vault")
			_vault(h,dt)
			return
		h.vy=-382.0
		sound.emit("jump")
		combat_fx.dust(_foot(h),axis,.65)
	if intent.guard and h.dash<=0 and h.melee.is_empty():
		h.guard_age=h.guard_age+dt if h.guard else 0.0
		h.guard=true
	else:
		h.guard=false
	h.crouch=intent.crouch and h.y>=GROUND and h.vy>=0 and h.dash<=0
	h.peek=h.crouch and h.reload_time<=0 and (h.precision or fire!="" or h.attack_t>0)
	if h.id==0 and h.stance<2:
		var high:bool=h.precision or h.attack_t>0
		h.sight_lift=move_toward(h.get("sight_lift",0.),1. if high else 0.,dt*(10. if high else 6.))
	# Settle after the last shot without dipping between taps. Visual only.
	if h.id==0 and h.stance<2:
		h.peek_hold=.065 if h.peek else maxf(0.0,float(h.get("peek_hold",0))-dt)
		h.visual_peek=move_toward(float(h.visual_peek),1.0 if h.crouch and h.peek_hold>0 else 0.0,dt*(9.0 if h.peek else 6.5))
	else:
		h.visual_peek=move_toward(float(h.visual_peek),1.0 if h.peek else 0.0,dt*12.0)
	var old_y:float=h.y
	h.vy+=1010*dt
	h.y+=h.vy*dt
	if h.y>=GROUND:
		if old_y<GROUND:
			h.landing=0.13
			combat_fx.dust(_foot(h),axis,1.1)
		h.y=GROUND
		h.vy=0.0
	var pace:=_stat(h,"move",161.0 if player else 178.0)
	if h.guard: pace*=0.4
	if h.crouch: pace*=0.4
	if h.precision: pace*=_stat(h,"focus",0.7)
	var velocity:=Vector2(h.dash_x,h.dash_z)*457.0 if h.dash>0 else axis*pace
	var speed:=velocity.x
	var old_z:float=h.depth
	h.depth=clampf(h.depth+velocity.y*SIDE_SCALE*dt,FAR,NEAR)
	var old_x:float=h.x
	h.x=clampf(h.x+speed*dt,24,LENGTH-24)
	field.contact(h,old_x,direction,dt,human,old_z)
	h.vdepth=(h.depth-old_z)/dt
	h.vx=(h.x-old_x)/dt
	if not player and intent.has("axis"): h.gait_key=wing.gait(h)
	else: h.erase("gait_key")
	if h.y>=GROUND and h.dash<=0:
		var travel:=dt*clampf(Vector2(h.vx,h.vdepth/SIDE_SCALE).length()/161.0,0,1.3)
		h.walk_cycle=fposmod(h.walk_cycle+travel,12.0)
	var origin:=_origin(h)
	h.aim=origin.direction_to(aim)
	if h.aim.is_zero_approx(): h.aim=Vector2(h.face,0)
	var target_angle:=atan2(h.aim.y,absf(h.aim.x))
	h.visual_aim=lerpf(float(h.get("visual_aim",target_angle)),target_angle,1.0-exp(-dt*20.0))
	# Keep the drawn posture stable at a key boundary. Projectiles and firing
	# sockets still follow the unfiltered aim vector.
	var bucket:float=h.visual_aim/Actors.AIM_STEP
	if absf(bucket-float(h.get("pose_pitch",99)))>.69:
		h.pose_pitch=roundi(bucket)
	var tapped:bool=human and h.id==0 and h.stance==1 and intent.has("presses")
	if fire!="" and (tapped or h.cd<=0) and h.dash<=0 and h.melee.is_empty() and not h.guard:
		h.queued=""
		for click in int(intent.get("presses",1)):
			_attack(h,fire,aim if click==0 else _world_cursor(),player)
	if not h.melee.is_empty(): _contact(h,dt)
	var anim:="idle"
	if h.dash>0: anim="dodge"
	elif h.guard: anim="guard"
	elif h.attack_t>0: anim=h.attack
	elif h.reload_time>0: anim="reload"
	elif h.y<GROUND: anim="jump"
	elif h.crouch: anim="crouch"
	elif absf(h.vx)+absf(h.vdepth)>1: anim="run"
	_animate(h,anim,dt)

func _origin(h:Dictionary)->Vector2:
	return _at(h)-Vector2(0,44 if h.peek else 29 if h.crouch else 50)

func _incoming(h: Dictionary) -> bool:
	for b in bolts:
		if b.kind=="wave" and absf(b.depth-h.depth)<21 and absf(b.p.x-h.x)<67 and b.v.x*(h.x-b.p.x)>0:
			return true
	return false

func _damage(h:Dictionary,slot:int,player:bool,base:float)->int:
	var n:=_stat(h,"damage",base,slot)
	if actors[1-h.id].hp>0: n=_stat(h,"link",n,slot)
	return maxi(1,roundi(n*(1.0 if player else 0.82)))

func _attack(h: Dictionary, action: String, aim: Vector2, player: bool) -> void:
	if h.switch_time>0: return
	var slot:=0 if h.id==0 else 3
	slot+=1 if action=="alt" else (2 if action=="melee" else 0)
	if slot<2:
		if h.reload_time>0: return
		if h.ammo[slot]<=0:
			if (slot==1 or h.empty<=0) and player:
				sound.emit("rifle_empty" if slot==0 else "pistol_empty")
				_say("비었습니다  ·  %s 장전"%_label(KEY_R) if not h.mags[slot].is_empty() else "자원 소진  ·  %s 근접 공격"%_label(KEY_F),1.15)
				h.empty=0.88
				h.inspect=2.0
			return
		h.ammo[slot]-=1
		h.inspect=0.
		h.checking=false
		stats.shots+=1
		h.sight_lift=1.
	if h.quick_back>=0: h.quick_fired=true
	h.slot=slot
	h.attack=action
	h.t=0.0
	h.attack_t=[0.12,0.16,0.30,0.32,0.46][slot]
	h.cd=0.46 if slot==4 else Equipment.DELAY[slot]*(1.0 if player else 1.41)
	if slot<2:
		var power:float=Equipment.POWER[slot]
		if h.precision: power*=1.16
		if slot==0 and h.mode==1: power*=1.08
		_shot(h,aim,slot,_damage(h,slot,player,power))
		if player:
			h.kick=minf(31,h.kick+_stat(h,"rise",8.5 if slot==0 else 12.5,slot)*(0.70 if h.precision else 1.0))
			shake=maxf(shake,_stat(h,"shake",4.0 if slot==0 else 5.1))
		var muted:=Equipment.muzzle(profile,slot) in [10,18]
		sound.emit(("rifle_" if slot==0 else "pistol_")+("quiet" if muted else "shoot"))
		return
	if h.reload_time>0: sound.emit("reload_cancel")
	h.reload_time=0.0
	h.counter=h.id==1 and h.riposte>0
	h.riposte=0.0
	var multiplier:=1.0
	var pause:=0.055
	var radius:=59.0
	if slot==3:
		h.combo=(h.combo%3)+1 if h.chain>0 else 1
		h.chain=0.78
		multiplier=[1.0,1.15,1.6][h.combo-1]
		pause=[0.045,0.055,0.085][h.combo-1]
		radius=[73.0,78.0,85.0][h.combo-1]
	elif slot==4:
		h.combo=0
		h.chain=0
		multiplier=1.0
		pause=0.055
		radius=48.0
	if h.counter:
		multiplier=1.8
		pause=0.095
		radius=90.0
	if multiplier>1.0: multiplier=_stat(h,"combo",multiplier,slot)
	var base:float=rolls.randi_range(30,47) if slot==4 else Equipment.POWER[slot]
	var hit:=_damage(h,slot,player,base*multiplier)
	h.melee={"clock":0.0,"duration":h.attack_t,"facing":h.face,"hit":hit,"ids":{},
		"radius":radius,"pause":pause,"tint":CYAN if slot==3 else GOLD,"slot":slot,"fx":false}
	sound.emit("slash")

func _contact(h:Dictionary,dt:float)->void:
	# Swing volume sweeps from high to low, marked once per victim.
	var m:Dictionary=h.melee
	var prev:float=m.clock/m.duration
	m.clock+=dt
	var phase:float=m.clock/m.duration
	if prev>0.65:
		h.melee={}
		return
	if phase<0.23: return
	var center:=_at(h)-Vector2(0,31 if h.crouch else 43)
	if not m.fx:
		m.fx=true
		_effect("arc",center,m.tint,0.15,Vector2(m.facing,m.radius))
	var a0:=lerpf(-1.14,0.96,clampf((prev-0.23)/0.42,0,1))
	var a1:=lerpf(-1.14,0.96,clampf((phase-0.23)/0.42,0,1))
	for e in enemies:
		if e.hp<=0 or e.spawn>0 or m.ids.has(e.id): continue
		if absf(e.depth-h.depth)>(36 if e.kind=="boss" else 26): continue
		var delta:=_center(e)-center
		delta.y-=0.65*(e.depth-h.depth)
		delta.x*=m.facing
		if delta.x< -9 or not e.seen: continue
		var size:=26.0 if e.kind=="boss" else 17.0
		var theta:=clampf(delta.angle(),a0,a1)
		var blade:Vector2=Vector2.from_angle(theta)*m.radius
		if Geometry2D.get_closest_point_to_segment(delta,Vector2.ZERO,blade).distance_to(delta)>size: continue
		var contact:=_center(e)
		if field.through_car(center,contact,h.depth,e.depth): continue
		m.ids[e.id]=true
		_strike(h,e,m.hit,m.tint)
		stats.melee+=1
		var heavy:bool=m.pause>=0.08
		if profile.get("impact",true):
			hitstop=maxf(hitstop,m.pause)
			shake=maxf(shake,2.2 if heavy else 0.8)
		_effect("impact",contact,m.tint,0.15,Vector2(23 if heavy else 13,0))
		if heavy: sound.emit("heavy")
		if e.kind in ["boss","mirror"]: continue
		if e.kind=="bat" and (m.slot in [2,4] or heavy):
			e.flight="cruise"
			e.elapsed=0.0
			e.cd=0.7
		if (m.slot in [2,4] or heavy) and e.get("leap_t",-1.0)>=0:
			e.leap_t=-1.0
			e.y=GROUND
		if m.slot==4:
			e.stun=0.5
			e.wind=0.0
			e.kb=m.facing*247.0
		elif m.slot==2 or heavy:
			e.stun=_stat(h,"stagger",0.34,m.slot)
			e.wind=0.0
			e.kb=m.facing*(232.0 if heavy else 161.0)
		else:
			e.stun=maxf(e.stun,_stat(h,"stagger",0.06,m.slot))

# Shared hit volumes for straight, unaided shooting and the emitter preview.
func _ray_hit(origin:Vector2,ray:Vector2,e:Dictionary,limit:float)->float:
	if e.hp<=0 or not e.seen: return INF
	var delta:=_center(e)-origin
	var t:=delta.dot(ray)
	if t< -5 or t>limit: return INF
	var ext:=Vector2(32,53) if e.kind=="boss" else Vector2(19,HEIGHT[e.kind])
	var radius:=sqrt(pow(ray.y*ext.x,2)+pow(ray.x*ext.y,2))
	return t if absf(ray.cross(delta))<=radius else INF

# Keep the pointer ray unchanged. A screen-space hit on a different depth
# must also have an unobstructed path to that depth, including across a car.
func _trace_shot(h:Dictionary,origin:Vector2,ray:Vector2)->Dictionary:
	var wall:=field.shot_barrier(h,origin,origin+ray*960.)
	var stop:=960. if wall==Vector2.INF else origin.distance_to(wall)
	var contacts:=[]
	for e in enemies:
		var t:=_ray_hit(origin,ray,e,stop)
		if t==INF: continue
		var intercept:=Vector2.INF
		if not field._vehicles.is_empty() and absf(e.get("depth",h.depth)-h.depth)>.001:
			intercept=field.barrier(origin,origin+ray*t,h.depth,e.depth,true)
		if intercept!=Vector2.INF:
			wall=intercept
			stop=origin.distance_to(wall)
		else: contacts.append([t,e])
	return {"stop":stop,"point":wall,"contacts":contacts}

func _laser_end(origin:Vector2,ray:Vector2,shooter:Dictionary={})->Vector2:
	var path:=_trace_shot(actors[active] if shooter.is_empty() else shooter,origin,ray)
	var reach:float=path.stop
	for c in path.contacts: reach=minf(reach,maxf(0.,c[0]))
	return origin+ray*reach

func _shot(h:Dictionary,aim:Vector2,slot:int,hit:int)->void:
	var origin:=_origin(h)
	var ray:=origin.direction_to(aim)
	if ray.is_zero_approx(): ray=Vector2(h.face,0)
	h.aim=ray
	var path:=_trace_shot(h,origin,ray)
	var stop:float=path.stop
	var point:Vector2=path.point
	var first:={}
	var tint:=GOLD if slot==0 else CYAN
	for c in path.contacts:
		if c[0]>stop: continue
		if slot==1: _strike(h,c[1],hit,tint)
		else:
			first=c[1]
			stop=c[0]
	if not first.is_empty(): _strike(h,first,hit,tint)
	var angle:=atan2(ray.y,absf(ray.x))
	var socket:=Actors.HeroArt.Held.firing_tip(slot,h.crouch,snappedf(angle,Actors.AIM_STEP),Equipment.mods(profile,slot),true,roundi(h.visual_peek*6),1.)
	var start:=_at(h)+Vector2(socket.x*h.face,socket.y)
	if stop<origin.distance_to(start): start=origin+ray*stop
	var endpoint:=origin+ray*stop
	_effect("trace",start,tint,0.073,endpoint)
	if first.is_empty() and point!=Vector2.INF:
		combat_fx.spark(point,-ray)
	combat_fx.muzzle(start,ray,slot,GROUND+h.depth,Equipment.muzzle(profile,slot))

func _strike(h:Dictionary,e:Dictionary,n:int,tint:Color)->void:
	var crit:=rolls.randf()<_stat(h,"crit",0.05)*(1.4 if h.precision else 1.0)
	if h.slot<2 and e.kind!="boss":
		# Short flinch only, without cancelling an existing warning.
		e.stun=maxf(e.stun,_stat(h,"stagger",0.033 if h.slot==0 else 0.064))
	if crit:
		n=roundi(n*1.6)
		stats.crits+=1
		tint=GOLD
	stats.damage+=mini(e.hp,n)
	stats.hits+=1
	if h.id==active: hit_marker=0.12
	_hit(e,n,tint,h.aim if h.slot<2 else Vector2(h.face,-0.22),h.slot>=2)

func _hit(e: Dictionary, damage: int, tint: Color,direction:=Vector2.LEFT,melee:=false) -> void:
	if e.hp<=0: return
	e.hp-=damage
	e.hurt=0.085
	var center:=_center(e)
	combat_fx.hit(center,GROUND+e.get("depth",0.0),direction,damage,e.kind,e.hp<=0,melee)
	if hit_sound<=0:
		hit_sound=0.13
		sound.emit("hit")
	_float_text(e.x,e.y+e.depth-2*HEIGHT[e.kind],str(damage),tint)
	if e.hp<=0:
		if e.kind=="mirror":
			var task:=_task()
			if task.get("kind","")=="mirror": task.progress=task.total
			_ring(e.x,e.y+e.depth-38,PURPLE,89)
			_sparks(e.x,e.y+e.depth-38,CYAN,22)
			sound.emit("boom")
			return
		kills+=1
		var large:bool=e.kind=="boss"
		if large: _ring(center.x,center.y,PURPLE,85)
		if large:
			boss_down=true
			shake=4.4
			sound.emit("boom")
			if _count()>0: _say("수호자 격파  ·  남은 악마를 소탕하세요")
			elif sector in [3,14]: _say("균열 안에서 %d초간 봉인하세요"%int(_seal()),4.5)
		elif kills%5==0:
			for h in actors:
				if h.hp>0: _heal(h,6)
			_float_text(center.x,center.y-35,"회복",CYAN)
			sound.emit("loot")

func _harm(h:Dictionary,n:int)->void:
	if h.hp<=0 or h.immune>0: return
	if shield>0 or h.guard:
		_ring(h.x,h.y+h.depth-36,CYAN,34)
		if shield>0:
			h.immune=0.35
			return
		if h.guard_age<=0.15:
			h.parry=0.42
			h.riposte=0.8
			h.immune=0.38
			h.cd=0.0
			var heal:=int(profile.get("bonus",{}).get("parry_heal",0))
			if heal>0: _heal(h,heal)
			_float_text(h.x,h.y+h.depth-77,"반격!",GOLD)
			sound.emit("parry")
			stats.parries+=1
			return
		n=maxi(1,roundi(n*(1.0-minf(0.96,_stat(h,"guard",0.75)))))
	stats.taken+=mini(h.hp,n)
	h.hp=maxi(h.hp-n,0)
	h.immune=0.72
	h.flash=0.13
	_float_text(h.x,h.y+h.depth-79,"−%s"%n,RED)
	_sparks(h.x,h.y+h.depth-45,RED,6)
	shake=maxf(shake,2.1)
	if h.hp<=0:
		h.vault=0
		h.switch_time=0.0
		h.pending_switch=-1
		h.quick_back=-1
		if h.reload_time>0: sound.emit("reload_cancel")
		h.reload_time=0.0
		h.reserved_id=-1
		h.cover=-1
		h.y=GROUND
		h.vy=0.0
		h.dash=0.0
		h.attack_t=0.0
		h.melee={}
		h.guard=false
		h.crouch=false
		h.anim="down"
		h.t=0.0
		sound.emit("down")
	else:
		sound.emit("hit")

func _flight(e:Dictionary,dt:float)->void:
	# All coordinates are in the stage. A warning locks the impact point once.
	var phase:String=e.get("flight","cruise")
	var elapsed:float=e.get("elapsed",0.0)+dt
	e.elapsed=elapsed
	if phase=="dive":
		var t:=minf(1.0,elapsed/0.38)
		e.x=lerpf(e.sx,e.target,t*t)+sin(t*PI)*e.face*13.0
		e.y=lerpf(e.sy,GROUND-8,t*t)
		e.depth=clampf(lerpf(e.get("sz",e.depth),e.lock_z,t*t)+sin(t*PI)*12.0*(1 if int(e.id)%2 else -1),FAR,NEAR)
		_animate(e,"attack",dt)
		for h in actors:
			if h.hp<=0 or e.struck.has(h.id): continue
			if t>=1.0 and h.y>GROUND-51 and Assault.inside(h,Vector2(e.target,e.lock_z),Assault.DIVE):
				e.struck.append(h.id)
				_harm(h,DAMAGE.bat+mini(3,int(sector/4)))
		if t>=1.0:
			e.flight="recover"
			e.elapsed=0.0
			e.cd=2.35
			_shock(_foot(e),Assault.DIVE,RED)
			combat_fx.dust(_foot(e),Vector2(e.face,0),1.5)
		return
	if phase=="recover":
		var t:=minf(1.0,elapsed/1.05)
		e.x=clampf(e.x+e.face*dt*68,14,LENGTH-14)
		e.y=GROUND-8-90*smoothstep(0.0,1.0,t)
		e.depth=clampf(e.depth+dt*52*(1 if int(e.id)%2 else -1),FAR,NEAR)
		_animate(e,"run",dt)
		if t>=1.0:
			e.flight="cruise"
			e.elapsed=0.0
		return
	if phase=="warn":
		if e.wind<=0:
			e.flight="cruise"
			e.cd=0.7
			return
		e.wind=maxf(0.0,e.wind-dt)
		e.y=move_toward(e.y,GROUND-139,dt*112)
		_animate(e,"idle",dt)
		if e.wind<=0:
			e.flight="dive"
			e.sx=e.x
			e.sy=e.y
			e.sz=e.depth
			e.elapsed=0.0
			e.struck=[]
		return
	var h:=actors[active]
	var ally:=actors[1-active]
	if ally.hp>0 and _dist(ally,e)+9<_dist(h,e): h=ally
	var dx:float=h.x-e.x
	e.face=1 if dx>0 else -1
	e.depth=move_toward(e.depth,clampf(h.depth+33*sin(.9*elapsed+e.id),FAR,NEAR),dt*58)
	var t:float=elapsed*3.2+e.id
	var altitude:float=[84+sin(t)*25,99+cos(t*1.3)*34,58+65*absf(sin(t*0.55))][int(e.id)%3]
	e.y=move_toward(e.y,GROUND-altitude,dt*156)
	var speed:float=RUN.bat*e.stride*(1.0+0.018*(sector-1))
	var vx:float=clampf(dx*1.5,-speed,speed)
	if int(e.id)%3==1: vx+=cos(t)*54
	e.x=clampf(e.x+vx*dt,14,LENGTH-14)
	_animate(e,"run",dt)
	if absf(dx)<146 and e.cd<=0 and e.grace<=0 and (_visible(e.x) or h.id!=active):
		e.flight="warn"
		e.wind=WIND.bat
		Assault.lock_on(e,h,false)

func _enemy(e: Dictionary, dt: float) -> void:
	if e.kind=="mirror":
		e.hurt=maxf(0,e.hurt-dt)
		return
	var lead:=actors[active]
	if not e.seen and not _visible(e.x):
		# Initial approach only. After entry, camera motion cannot reset an action.
		e.face=1 if e.x<lead.x else -1
		var travel:=dt*maxf(183.0,absf(e.x-lead.x)*0.52)
		if e.kind=="bat":
			e.y=GROUND-89+sin(seconds*3+e.id)*17
			e.x+=e.face*travel
		else:
			var p:=Vector2(e.x,e.depth)
			var corner:=field.detour(p,Vector2(lead.x,e.depth))
			field.move_actor(e,p.move_toward(corner,travel))
		_animate(e,"run",dt)
		return
	e.seen=true
	e.grace=maxf(0,e.grace-dt)
	if e.kind=="boss":
		var new_phase:=1
		if sector==14:
			new_phase=3 if e.hp*3<=e.maxhp else 2 if e.hp*3<=2*e.maxhp else 1
		elif e.hp*2<=e.maxhp: new_phase=2
		if new_phase>boss_phase:
			boss_phase=new_phase
			e.seq=0
			e.wind=0.0
			e.cd=0.9
			_say(BOSS_NAMES[sector-1]+"   /   %d단계"%boss_phase,1.9)
			sound.emit("boss")
			_spawn_group(["II","IBI","MKB","BBI","KIB"][(sector-1)%5],-1 if boss_phase==2 else 1)
			_ring(e.x,e.y+e.depth-50,PURPLE,92)
			shake=3.6
	e.hurt -= dt
	if freeze>0:
		return
	if e.vault>0:
		field.travel(e,dt)
		_animate(e,"jump",dt)
		return
	e.stun -= dt
	e.attack -= dt
	e.cd -= dt
	var pushed:=clampf(e.x+e.kb*dt,10,LENGTH-10)
	if e.kind=="bat": e.x=pushed
	elif pushed!=e.x: field.move_actor(e,Vector2(pushed,e.depth))
	e.kb = move_toward(e.kb,0,980*dt)
	if e.stun>0:
		_animate(e,"hurt",dt)
		return
	if e.get("leap_t",-1.0)>=0:
		_land_leap(e,dt)
		return
	if e.kind=="bat":
		_flight(e,dt)
		return
	if e.attack>0:
		_animate(e,"attack",dt)
		return
	if e.wind>0:
		e.wind -= dt
		if e.wind<=0:
			_cast(e)
			_animate(e,"attack",dt)
		else:
			_animate(e,"idle",dt)
		return
	var h := actors[active]
	var partner := actors[1-active]
	if partner.hp>0 and (h.hp<=0 or _dist(partner,e)+9<_dist(h,e)):
		h = partner
	var dx := float(h.x-e.x)
	e.face = 1 if dx>0 else -1
	var gap: float = REACH[e.kind]
	var speed: float = RUN[e.kind]*e.stride*(1.0+(sector-1)*0.018)
	var initial:=Vector2(e.x,e.depth)
	var old_z:float=e.depth
	var lane:=Assault.lane(e,h,seconds,dx,gap)
	var side_speed:=speed*(.64 if absf(dx)>gap else .87)
	if e.kind=="mage": side_speed=speed*.86
	e.depth=move_toward(e.depth,lane,dt*side_speed)
	var moving_dir:=0
	if absf(dx)>gap-12:
		moving_dir=e.face
	elif e.kind=="mage" and absf(dx)<138:
		moving_dir=-e.face
	elif e.kind=="imp" and e.cd>.82 and absf(dx)<62:
		moving_dir=-e.face
	# Gentle avoidance on the plane, not a screen-space barrier.
	for other in enemies:
		if e.id==other.id or other.spawn>0 or other.hp<=0 or absf(other.y-e.y)>32 or absf(other.depth-e.depth)>14: continue
		if absf(e.x-other.x)<26 and e.kind!="boss":
			e.x+=(1 if e.x>other.x else -1)*dt*32.0
			e.depth=clampf(e.depth+(1 if e.id>other.id else -1)*dt*24.0,FAR,NEAR)
	var leap:bool=e.kind=="imp" and e.seq%2==0 and absf(dx)>gap and absf(dx)<108 and absf(e.depth-h.depth)<53
	var from:=Vector2(initial.x,GROUND+initial.y-49)
	var aim:=_at(h)-Vector2(0,33)
	var cut_off:=field.through_car(from,aim,initial.y,h.depth)
	var blocked:bool=cut_off or (e.kind=="mage" and field.barrier(from,aim,initial.y,h.depth)!=Vector2.INF)
	var can_reach:bool=leap or (absf(dx)<gap and (e.kind in ["mage","boss"] or absf(e.depth-h.depth)<21))
	if blocked:
		moving_dir=e.face
	elif can_reach and e.cd<=0.0 and e.grace<=0.0 and (_visible(e.x) or h.id!=active):
		e.wind=WIND[e.kind]
		if e.kind=="boss":
			e.target=h.x
			e.lock_z=h.depth
			e.pattern=Route.pattern(sector,boss_phase,e.seq)
			e.seq+=1
			e.wind=1.1 if boss_phase==1 else 0.91 if boss_phase==2 else 0.78
			e.wind_total=e.wind
		else:
			Assault.lock_on(e,h,leap)
			e.target=clampf(e.target,14,LENGTH-14)
		moving_dir=0
	var next:=Vector2(clampf(e.x+moving_dir*speed*dt,14,LENGTH-14),e.depth)
	if cut_off or (moving_dir==e.face and e.wind<=0):
		var goal:=Vector2(h.x,h.depth)
		var corner:=field.detour(initial,goal)
		if not corner.is_equal_approx(goal):
			next=initial.move_toward(corner,speed*dt)
			if absf(next.x-initial.x)>.01: e.face=signi(roundi((next.x-initial.x)*100.))
	var resolved:=field.slide(initial,next)
	e.x=resolved.x
	e.depth=resolved.y
	if e.wind>0 and e.get("move_type","")=="leap":
		var landing:=field.slide(resolved,Vector2(e.target,e.lock_z))
		e.target=landing.x
		e.lock_z=landing.y
	_animate(e,"run" if absf(initial.x-e.x)>.01 or absf(old_z-e.depth)>.01 else "idle",dt)

func _land_leap(e:Dictionary,dt:float)->void:
	e.leap_t=minf(.255,e.leap_t+dt)
	var t:float=e.leap_t/.255
	var u:=smoothstep(0.0,1.0,t)
	field.move_actor(e,Vector2(lerpf(e.sx,e.target,u),lerpf(e.sz,e.lock_z,u)))
	e.y=GROUND-34.0*4*t*(1-t)
	_animate(e,"attack",dt)
	if t<1.0: return
	e.leap_t=-1.0
	e.y=GROUND
	e.attack=.19
	e.cd=1.48
	var volume:Array=Assault.marks(e)[0]
	for h in actors:
		if h.y<=GROUND-48 or not Assault.inside(h,volume[0],volume[1]): continue
		if field.protected_from(h,e.sx,e.sz): continue
		_harm(h,DAMAGE.imp+mini(3,int(sector/4)))
	_shock(_foot(e),volume[1],RED)
	combat_fx.dust(_foot(e),Vector2(e.face,0),1.3)

func _shock(where:Vector2,radii:Vector2,tint:Color)->void:
	_effect("rupture",where,tint,.34,radii)

func _cast(e: Dictionary) -> void:
	var n: int = DAMAGE[e.kind]+mini(3,int(sector/4))
	e.cd = 1.3+0.11*(e.id%4)
	e.attack = 0.25
	var center := _center(e)
	if e.kind=="mage":
		e.attack = 0.46
		e.cd = 2.26
		center.y=e.y+e.depth-49
		if e.get("move_type","")=="sigil":
			var half:Vector2=Assault.marks(e)[0][1]
			_column(e.target,half.x,n,e.lock_z,half.y)
		else: _aimed_bolt(center,e,33,173.0,n)
		_ring(center.x,center.y,PURPLE,28)
	elif e.kind=="boss":
		e.cd = 1.12 if boss_phase==2 else 1.51
		e.attack = 0.46
		shake = maxf(shake,2.4)
		sound.emit("boom")
		for zone in Assault.marks(e):
			var lock:Vector2=zone[0]
			var half:Vector2=zone[1]
			_column(lock.x,half.x,n,lock.y,half.y)
		match int(e.pattern):
			1:
				for face in [-1,1]:
					_bolt(Vector2(e.x,GROUND+e.lock_z-11),Vector2(face*201,0),n,"wave",e.lock_z)
					if sector in [3,12,14] and boss_phase>=2:
						_bolt(Vector2(e.x,GROUND+e.lock_z-11),Vector2(face*117,0),n,"wave",e.lock_z)
			2:
				var end_x := _dash_end(e)
				for h in actors:
					if field.through_car(_center(e),_origin(h),e.depth,h.depth): continue
					if h.x>=minf(e.x,end_x)-19 and h.x<=maxf(e.x,end_x)+19 and h.y>GROUND-52 and absf(h.depth-e.depth)<24:
						_harm(h,n)
				_effect("sweep",Vector2(e.x,GROUND+e.depth-38),RED,0.21,Vector2(end_x,GROUND+e.depth-38))
				e.x = end_x
			4:
				for offset in [-56,0,56]:
					_aimed_bolt(center,e,42-offset,161.0,n)
			6:
				for face in [-1,1]:
					_bolt(Vector2(e.target+face*243,GROUND+e.lock_z-11),Vector2(-face*218,0),n,"wave",e.lock_z)
			7:
				_bolt(Vector2(e.target,GROUND+e.lock_z-14),Vector2(-e.face*122,0),n,"wave",e.lock_z)
	else:
		if e.get("move_type","")=="leap":
			e.leap_t=0.0
			e.sx=e.x
			e.sz=e.depth
			return
		var slam:bool=e.get("move_type","")=="slam"
		if e.kind=="knight": e.attack=.41 if slam else .35
		var volume:Array=Assault.marks(e)[0]
		for h in actors:
			if h.y<=GROUND-48 or not Assault.inside(h,volume[0],volume[1]): continue
			if field.protected_from(h,e.x,e.depth): continue
			_harm(h,n)
		var at:=Vector2(volume[0])+Vector2(0,GROUND)
		if slam:
			_shock(at,volume[1],RED)
			combat_fx.dust(at,Vector2(e.face,0),1.65)
			shake=maxf(shake,1.7)
			sound.emit("heavy")
		else:
			_effect("rake",at,RED,.24,Vector2(e.face*volume[1].x,volume[1].y))

func _dash_end(e: Dictionary) -> float:
	return field.slide(Vector2(e.x,e.depth),Vector2(clampf(e.target+e.face*64,20,LENGTH-20),e.depth)).x

func _column(x: float, radius: float, n: int,z:=0.0,deep:=26.0) -> void:
	var half:=Vector2(radius,deep)
	for h in actors:
		if Assault.inside(h,Vector2(x,z),half):
			_harm(h,n)
	_effect("fire",Vector2(x,GROUND+z),PURPLE,0.43,half)
	_shock(Vector2(x,GROUND+z),half,PURPLE)
	_sparks(x,GROUND+z-49,PURPLE,12)

func _aimed_bolt(origin:Vector2,e:Dictionary,altitude:float,speed:float,n:int)->void:
	var aim:=Vector2(e.target,GROUND+e.lock_z-altitude)
	var duration:=maxf(.1,origin.distance_to(aim)/speed)
	_bolt(origin,origin.direction_to(aim)*speed,n,"orb",e.depth,(e.lock_z-e.depth)/duration)

func _bolt(p: Vector2, v: Vector2, n: int, kind: String,z:=0.0,dz:=0.0) -> void:
	bolts.append({"p":p,"v":v,"damage":n,"kind":kind,"life":5.2,"depth":z,"dz":dz})

# Fraction of the current travel segment at which the orb enters the
# character volume. Crouching changes the silhouette, never the road geometry.
func _orb_hit(h:Dictionary,p:Vector2,q:Vector2,z:float,next_z:float)->float:
	if h.hp<=0: return INF
	var height:=42. if h.crouch and not h.peek else 76.
	var begin:=Vector3(p.x,p.y,z)
	var delta:=Vector3(q.x,q.y,next_z)-begin
	var low:=Vector3(h.x-21,h.y+h.depth-height,h.depth-20)
	var high:=Vector3(h.x+21,h.y+h.depth+8,h.depth+20)
	var first:=0.
	var last:=1.
	for k in 3:
		if absf(delta[k])<.000001:
			if begin[k]<low[k] or begin[k]>high[k]: return INF
			continue
		var a:float=(low[k]-begin[k])/delta[k]
		var c:float=(high[k]-begin[k])/delta[k]
		first=maxf(first,minf(a,c))
		last=minf(last,maxf(a,c))
		if first>last: return INF
	return first

func _projectiles(dt: float) -> void:
	for i in range(bolts.size()-1,-1,-1):
		var b := bolts[i]
		var before:Vector2=b.p
		var depth:float=b.depth
		b.p += b.v*dt
		b.depth+=b.dz*dt
		b.life -= dt
		if b.kind=="orb":
			var wall:=field.barrier(before,b.p,depth,b.depth)
			var first:=INF if wall==Vector2.INF else before.distance_to(wall)/maxf(.00001,before.distance_to(b.p))
			var victim:={}
			for h in actors:
				var t:=_orb_hit(h,before,b.p,depth,b.depth)
				if t<first:
					first=t
					victim=h
			if not victim.is_empty():
				var at:=before.lerp(b.p,first)
				_harm(victim,b.damage)
				_ring(at.x,at.y,PURPLE,29)
				bolts.remove_at(i)
				continue
			if wall!=Vector2.INF:
				combat_fx.spark(wall,-b.v.normalized())
				bolts.remove_at(i)
				continue
		else:
			for h in actors:
				if h.hp<=0 or absf(b.p.x-h.x)>21: continue
				if absf(b.depth-h.depth)>20 or b.p.y<h.y+h.depth-(42 if h.crouch and not h.peek else 76) or b.p.y>h.y+h.depth+8: continue
				_harm(h,b.damage)
		if b.life<=0 or b.p.x< -80 or b.p.x>LENGTH+80:
			bolts.remove_at(i)

# Visual effects use world coordinates, so trails stay in place while the party advances.
func _effect(kind: String, at: Vector2, tint: Color, life: float, data:=Vector2.ZERO, v:=Vector2.ZERO, label:="") -> void:
	fx.append({"kind":kind,"p":at,"v":v,"color":tint,"life":life,"maxlife":life,"data":data,"label":label})

func _ring(x:float, y:float, c:Color, r:float) -> void:
	_effect("ring",Vector2(x,y),c,0.29,Vector2(r,0))

func _sparks(x:float, y:float, c:Color, count:int) -> void:
	for i in count:
		var v := Vector2(dice.randf_range(-138,138),dice.randf_range(-155,43))
		_effect("spark",Vector2(x,y),c,dice.randf_range(0.12,0.33),Vector2.ZERO,v)

func _float_text(x:float, y:float, text:String, c:Color) -> void:
	_effect("text",Vector2(x+dice.randf_range(-10,10),y-8),c,0.53,Vector2.ZERO,Vector2(0,-46),text)

func _rect(x:float,y:float,w:float,h:float,c:Color) -> void:
	if w>0 and h>0:
		draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),c)

func _text(x:float,y:float,s:String,c:=IVORY,sz:=11,width:=-1,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	# Render Korean lettering at display resolution on top of the pixel scene.
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*(draw_scale*0.5))
	draw_string(ui,Vector2(roundf(x*2),roundf(y*2)),s,align,width*2 if width>0 else -1,sz*2,c)
	_transform()

func _transform()->void:
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*draw_scale)

func _caption(x:float,y:float,s:String,tint:Color,size:int,width:int,alignment:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	var face:=size*2
	while face>17 and ui.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,face).x>width*2:
		face-=1
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*(draw_scale*0.5))
	var pos:=Vector2(roundf(x*2),roundf(y*2))
	draw_string_outline(ui,pos,s,alignment,width*2,face,5,NAVY)
	draw_string(ui,pos,s,alignment,width*2,face,tint)
	_transform()

func _bar(x:float,y:float,w:float,h:float,f:float,c:Color) -> void:
	_rect(x,y,w,h,LINE)
	_rect(x,y,w*clampf(f,0,1),h,c)

func _diamond(at:Vector2,r:float,c:Color) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r,0),at+Vector2(0,r),at+Vector2(-r,0)]),c)

func _draw() -> void:
	if not started:
		return
	draw_scale=zoom
	_transform()
	combat_fx.ground(self)
	_draw_sites()
	if not extracting:
		for i in depots.size():
			if _visible(depots[i],-90) and (station==i or not awarded.has("station_%d"%i)):
				_zone(Vector2(depots[i],GROUND+depot_depth(i))-view,62,31,CYAN if station==i else GOLD,station==i)
	# The footprint controls order, independent of a jump's current height.
	var layer:=[]
	for i in field.boxes.size():
		if field.boxes[i].end.x>=view.x-10 and field.boxes[i].position.x<=view.x+view_width+10:
			layer.append([field.row(i),0,i])
	if not extracting:
		for i in depots.size():
			if _visible(depots[i],-110): layer.append([depot_depth(i),1,i])
	for i in enemies.size():
		var e:=enemies[i]
		if e.wind>0 or e.get("leap_t",-1.0)>=0 or e.get("flight","")=="dive":
			AttackArt.warn(self,e,view)
		if not _visible(e.x,-105): continue
		_shadow(_foot(e)-view,30 if e.kind=="boss" else 18)
		layer.append([e.depth,2,i])
	for i in [1-active,active]:
		var h:=actors[i]
		if (h.anchor>=0 or h.defend>0) and h.hp>0: _anchor(h,view)
		_shadow(_foot(h)-view,23)
		layer.append([h.depth,4 if i==active else 3,i])
	layer.sort_custom(func(a,b): return a[0]<b[0] if a[0]!=b[0] else (a[1]<b[1] if a[1]!=b[1] else a[2]<b[2]))
	for shot in bolts:
		if shot.kind=="orb":
			_shadow(Vector2(shot.p.x,GROUND+shot.depth)-view,10)
		else:
			var p:=Vector2(shot.p.x,GROUND+shot.depth)-view
			AttackArt._rim(self,p,Vector2(21,20),Color(RED,.85),2,0,1,true)
	for item in layer:
		var i:int=item[2]
		match item[1]:
			0: field.draw(self,view,i)
			1: Depot.draw(self,i)
			2: _draw_hostile(enemies[i])
			_: _draw_agent(i)
	for b in bolts:
		var at: Vector2 = b.p-view
		var trail: Vector2 = b.v.normalized()
		if b.kind=="wave":
			for i in 4:
				var x: float = at.x-i*trail.x*7
				var height := 34-i*8
				_rect(x-4,GROUND+b.depth-view.y-height,8,height,RED)
				_rect(x-2,GROUND+b.depth-view.y-height+5,4,maxi(1,height-5),GOLD)
		else:
			for i in range(4,0,-1):
				draw_circle(at-trail*4*i,8-i,Color(PURPLE,0.22))
			AttackArt._rim(self,at,Vector2(13,8),Color(PURPLE,.91),2,seconds*6,.65)
			_diamond(at,10,PURPLE)
			_diamond(at,5,IVORY)
	combat_fx.air(self)
	for e in fx:
		_draw_effect(e, view)
	draw_scale=1.0
	_transform()
	hud.overhead(self,view)
	if done: return
	_draw_hud()
	if not autoplay and not ui_open and delay<=0:
		_crosshair()

func _draw_hostile(e:Dictionary)->void:
	var at:=_at(e)-view
	if e.kind=="mirror":
		_mirror(at,e)
		return
	var action: String = "hurt" if e.hurt>0.02 and e.attack<=0 and e.wind<=0 else e.anim
	Actors.draw(self,e.kind,at*zoom,e.face,action,e.t,sector-1,zoom,-1.0,e)
	_transform()
	if freeze>0:
		draw_circle(_center(e)-view,27,Color(CYAN,0.18))
		_diamond(at+Vector2(0,-2*HEIGHT[e.kind]-15),4,CYAN)
	if e.kind!="boss":
		var y := float(at.y-HEIGHT[e.kind]*2-9)
		_rect(at.x-15,y-1,30,5,NAVY)
		_bar(at.x-14,y,28,3,float(e.hp)/e.maxhp,RED)

func _draw_agent(i:int)->void:
	var h:=actors[i]
	var at:=_at(h)-view
	var striding:bool=absf(h.vx)+absf(h.vdepth)>5 and h.y>=GROUND
	var stride_t:float=h.walk_cycle if striding and h.anim in ["attack","alt","melee","reload","switch"] else -1.0
	h.sockets=profile.get("sockets",[])
	var stamp:=Actors.draw(self,h.kind,at*zoom,h.face,h.anim,h.t,profile.colors[i],zoom,stride_t,h)
	_transform()
	if not ui_open and Sights.ready(h) and h.anim not in ["hurt","down","pickup","swap","dodge","revive"] and (not h.checking or h.precision or h.attack_t>0):
		var mount:int=Equipment.mods(profile,h.stance).back()
		if mount in [13,21] and stamp[2]!=Vector2.INF and (i==active or h.attack_t>0 or h.precision):
			var origin:=_origin(h)
			var source:Vector2=_at(h)+stamp[2]*Vector2(h.face,1)
			# Project the beam from the real emitter through the reticle. The
			# gameplay ray remains untouched and cover close to the hands wins.
			var target:Vector2=_world_cursor() if i==active and not autoplay else origin+h.aim*560.
			var ray:=source.direction_to(target)
			var clear:=field.shot_barrier(h,origin,source)==Vector2.INF
			if clear and (target-source).dot(h.aim)>0.:
				var mark:=_laser_end(source,ray,h)
				if (mark-source).dot(ray)>0.:
					Sights.beam(self,source-view,mark-view,source.distance_squared_to(mark)<959.*959.,i==active)

	_hero_indicators(h,at)

func _shadow(at:Vector2, radius:int) -> void:
	# A stepped ellipse anchors the feet without covering the ground marks.
	_rect(at.x-radius-1,at.y-2,radius*2+2,4,Color("06061b4a"))
	_rect(at.x-radius+3,at.y-4,radius*2-6,8,Color("06061b41"))
	_rect(at.x-radius+8,at.y-5,radius*2-16,10,Color("06061b35"))
	_rect(at.x-radius+6,at.y-2,radius*2-12,4,Color("05091655"))

func _zone(p:Vector2,rx:float,ry:float,c:Color,near:bool)->void:
	var y0:=maxf(p.y-ry,GROUND+FAR-view.y)
	var y1:=minf(p.y+ry,GROUND+NEAR-view.y)
	var ink:=Color(c,.81 if near else .55)
	_rect(p.x-rx,y0,rx*2,y1-y0,Color(c,.08 if near else .036))
	for y in [y0,y1]:
		for side in [-1,1]:
			var x:float=p.x+side*rx
			_rect(x-(12 if side>0 else 0),y-1,13,2,ink)
			_rect(x-1,y-(7 if y==y1 else 0),2,8,ink)

func _draw_sites()->void:
	for i in Route.EXTRACTIONS.size():
		var x:float=Route.EXTRACTIONS[i]
		if not _visible(x,-116): continue
		if extracting and escape_point!=i: continue
		var p:=Vector2(x,GROUND)-view
		var engaged:=absf(actors[active].x-x)<=54 and absf(actors[active].depth)<=30
		var c:=CYAN if engaged else DIM
		for dir in [-1,1]:
			_rect(p.x+dir*54-2,p.y-35,4,37,NAVY)
			_rect(p.x+dir*54-1,p.y-37,2,36,c)
			_diamond(Vector2(p.x+dir*54,p.y-37),5,CYAN)
		_rect(p.x-54,p.y-1,108,3,c)
		for n in 3:
			var cy:=p.y-15-n*8+sin(seconds*5)*3
			draw_polyline(PackedVector2Array([Vector2(p.x-8,cy),Vector2(p.x,cy-5),Vector2(p.x+8,cy)]),c,2)
		if extracting:
			_caption(p.x-104,p.y-140,"철수 방어   %.1f / 20초"%extract_time,CYAN,14,208)
			_bar(p.x-55,p.y-133,110,4,extract_time/20.0,CYAN)
		else:
			var text:=("["+_label(KEY_X)+"] 1초   조기 철수") if engaged else "철수 지점 %d"%(i+1)
			_caption(p.x-110,p.y-141,text,c,14,220)
			if engaged: _bar(p.x-58,p.y-134,116,3,request_timer,CYAN)
	if extracting: return
	for task in tasks:
		if task.done or task.kind=="rift" and not boss_down: continue
		if task!=_task() or not _visible(_site(),-125): continue
		var x:=_site()-view.x
		var y:=GROUND+_site_depth()-view.y
		match task.kind:
			"rescue":
				for n in 2:
					var cx:=x-13+25*n
					_rect(cx-8,y-27,16,25,Color("29394c"))
					_rect(cx-7,y-38,14,13,Color("efb98a"))
					_rect(cx-8,y-42,16,7,Color("472e28"))
					_rect(cx-6,y-25,12,17,CYAN if n==0 else GOLD)
					_rect(cx-4,y-33,2,2,NAVY)
					_rect(cx+3,y-33,2,2,NAVY)
					_rect(cx-10,y-5,8,6,NAVY)
					_rect(cx+2,y-5,8,6,NAVY)
			"escort":
				# Fictional evacuation vehicle. No occupants are depicted.
				_rect(x-61,y-35,123,28,NAVY)
				_rect(x-58,y-52,88,21,NAVY)
				_rect(x-57,y-49,86,39,DIM)
				_rect(x-54,y-46,48,18,LINE)
				_rect(x+4,y-46,21,18,LINE)
				_rect(x+30,y-30,29,19,DIM)
				_rect(x+50,y-29,9,7,GOLD)
				_rect(x-57,y-20,115,4,Color("158585"))
				_rect(x-8,y-58,19,6,CYAN)
				for dx in [-37,35]:
					draw_circle(Vector2(x+dx,y-11),12,NAVY)
					draw_circle(Vector2(x+dx,y-11),6,LINE)
			"search","data":
				_rect(x-18,y-33,36,34,NAVY)
				_rect(x-16,y-31,32,29,LINE)
				_rect(x-13,y-28,26,17,CYAN if task.kind=="data" else GOLD)
				_rect(x-10,y-25,19,3,NAVY)
				_rect(x-10,y-19,12,3,NAVY)
				_rect(x-17,y-8,15,3,DIM)
			"claim":
				_rect(x-2,y-87,4,87,NAVY)
				_rect(x+1,y-85,40,23,GOLD)
				_diamond(Vector2(x+21,y-74),7,NAVY)
		if task.kind!="mirror":
			_draw_seal(view)

func _mirror(p:Vector2,e:Dictionary)->void:
	var at:=p-Vector2(0,38+sin(seconds*3)*3)
	for i in 3:
		var r:=30-i*5
		draw_arc(at,r,seconds+i*2.1,seconds+i*2.1+4.4,28,Color(PURPLE,0.55),2)
	_diamond(at,26,NAVY)
	_diamond(at,21,PURPLE if e.hurt<=0 else IVORY)
	_diamond(at,13,Color("782559"))
	_diamond(at,6,IVORY)
	_bar(p.x-28,p.y-84,56,4,float(e.hp)/e.maxhp,PURPLE)
	_caption(p.x-67,p.y-92,"환영 파괴",PURPLE,14,134)

func _anchor(h: Dictionary, view: Vector2) -> void:
	var x: float = (h.point if h.defend>0 else h.anchor)-view.x
	var y:float=GROUND+(h.point_depth if h.defend>0 else h.anchor_depth)-view.y
	var c := CYAN if h.defend>0 else GOLD if h.id!=active else DIM
	_rect(x-16,y+2,32,2,c)
	_rect(x-1,y-45,2,47,c)
	_rect(x,y-45,17,11,c)
	_rect(x+16,y-41,4,7,c)
	_text(x+3,y-36,"B" if h.id==0 else "H",NAVY,10)
	if h.defend>0: _caption(x-50,y-52,"방어 %.1f"%h.defend,CYAN,12,100)

func _draw_seal(origin:Vector2)->void:
	var p:=Vector2(_site(),GROUND+_site_depth())-origin
	var r:=_radius()
	var phase:=seconds*1.7
	var c:=CYAN if _inside(actors[0]) or _inside(actors[1]) else GOLD
	_zone(p,r,30,c,c==CYAN)
	for rad in [r,r-10]:
		var pts:=PackedVector2Array()
		for i in 33:
			var a:=TAU*i/32+phase
			pts.append(p+Vector2(cos(a)*rad,sin(a)*28.0*rad/r))
		draw_polyline(pts,c,1.5)
	for i in 8:
		var a:=TAU*i/8+phase
		_diamond(p+Vector2(cos(a)*(r-5),sin(a)*25),3,c)
	var y:=p.y-155
	_caption(p.x-122,y,"%s   %.1f / %d초"%[_task().label,progress,int(_seal())],c,14,244)
	_bar(p.x-53,y+6,106,4,progress/_seal(),c)

func _hero_indicators(h:Dictionary,at:Vector2) -> void:
	if h.hp <= 0:
		if revives>0:
			_rect(at.x-25,at.y-49,50,19,PANEL)
			_text(at.x-25,at.y-36,_label(KEY_X)+"  2s",CYAN,10,50,HORIZONTAL_ALIGNMENT_CENTER)
			_bar(at.x-16,at.y-34,32,2,rescue/2.0,CYAN)
		return
	if h.parry>0:
		draw_arc(at-Vector2(0,42),48,-PI,PI,32,Color(GOLD,h.parry*2),2)
	if h.flash>0 and profile.get("flash",true):
		draw_circle(at-Vector2(0,39),29,Color(RED,h.flash*1.8))
	if h.immune>0 and h.dash<=0 and shield<=0 and not h.guard:
		_rect(at.x-17,at.y-1,34,2,IVORY)
	if h.guard or shield>0:
		var origin := at-Vector2(0,42)
		draw_circle(origin,45,Color(CYAN,0.12))
		draw_arc(origin,45,0,TAU,38,CYAN if h.guard else Color(CYAN,0.72),2)
		if h.guard:
			_rect(origin.x+39*h.face,origin.y-21,3,42,IVORY)

func _draw_effect(e:Dictionary,view:Vector2) -> void:
	var p: Vector2 = (e.p-view).round()
	var data: Vector2 = e.data
	var f: float = e.life/e.maxlife
	var c := Color(e.color,minf(1.0,f*2.1))
	match e.kind:
		"spent":
			var t:=1.0-f
			p.y-=absf(sin(t*12))*(1-t)*7
			if data.y==0 and data.x==50:
				_rect(p.x,p.y-3,8,6,Color("090c1b",c.a))
				_rect(p.x+1,p.y-2,6,4,Color("394461",c.a))
				_rect(p.x+1,p.y-1,6,2,Color("151b2c",c.a))
				_rect(p.x+2,p.y-4,4,1,c)
				_rect(p.x+2,p.y-2,3,1,c)
			else:
				var length:int={12:5,15:6,22:7,30:8,40:10}.get(int(data.x),7)
				_rect(p.x,p.y-1,length,3,Color("0b1521",c.a))
				_rect(p.x+1,p.y-1,length-2,1,c)
		"ring":
			draw_arc(p,maxf(0.5,data.x*(1-f*f)),0,TAU,32,c,1+2*f)
		"spark":
			_rect(p.x,p.y,1+2*f,1+2*f,c)
		"trace":
			draw_line(p,data-view,c,1.4)
		"flash":
			var v := Vector2(data.x*13,0)
			_diamond(p+v*0.25,7*f,GOLD)
			draw_line(p,p+v,c,3.0)
			_diamond(p,4,c)
		"sweep":
			var end:=data-view
			for i in [-12,0,12]:
				draw_line(p+Vector2(0,i),end+Vector2(0,i),c,6*f)
			for i in 7:
				var mark:=p.lerp(end,i/6.0)+Vector2(0,38)
				AttackArt._rim(self,mark,Vector2(16,(1-f)*24+2),Color(GOLD,.7*f),2)
				draw_line(mark+Vector2(0,12),mark-Vector2(signf(end.x-p.x)*12,42*f),c,2)
		"arc":
			var a := (-1.04 if data.x>0 else PI-1.04)
			var r := data.y*(0.79+0.21*(1-f))
			draw_arc(p,r,a,a+2.1,16,c,3*f+1)
			draw_arc(p,r-6,a+0.27,a+1.79,12,Color(c,0.46*f),2)
		"impact":
			for i in 7:
				var ray:=Vector2.from_angle(i*TAU/7.0+0.27)
				draw_line(p+ray*data.x*(1.0-f),p+ray*data.x,c,1+f*2)
			if profile.get("flash",true): _diamond(p,data.x*0.49*f,IVORY)
		"fire","rake","rupture":
			AttackArt.impact(self,e.kind,p,data,c,f)
		"text":
			_text(p.x-14,p.y+1,e.label,NAVY,11,30,HORIZONTAL_ALIGNMENT_CENTER)
			_text(p.x-15,p.y,e.label,c,11,30,HORIZONTAL_ALIGNMENT_CENTER)

func _crosshair() -> void:
	var p:=_reticle().round()
	var c:=GOLD if hit_marker>0 else CYAN
	if hit_marker>0:
		for dx in [-1,1]:
			for dy in [-1,1]:
				var v:=Vector2(dx,dy)
				draw_line(p+v*3,p+v*7,GOLD,2)
	
	if actors[active].reload_time>0:
		var lead:=actors[active]
		draw_arc(p,15,-PI/2,TAU*(1.0-lead.reload_time/lead.reload_total)-PI/2,34,GOLD,2)
	var gap := 4+roundi(maxf(actors[active].kick,10*maxf(0,actors[active].attack_t)))
	if Sights.reticle(self,p,actors[active],gap): return
	if actors[active].kick>1:
		_rect(p.x-2,p.y-gap-9,5,2,GOLD)
	for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		draw_line(p+v*(gap-1),p+v*(gap+6),NAVY,3)
		draw_line(p+v*gap,p+v*(gap+5),c,1)
	_rect(p.x-1,p.y-1,3,3,NAVY)
	_rect(p.x,p.y,1,1,IVORY)

func _goal()->String:
	if extracting:
		return "철수 방어 %.1f / 20초"%extract_time if _inside(actors[0]) or _inside(actors[1]) else "수송진으로 복귀"
	if _seal()>0:
		var task:=_task()
		match task.kind:
			"mirror": return task.label+" 파괴"
			"claim": return task.label+"  ·  적 소탕 후 점령"
			"escort": return task.label+"  ·  차량 곁을 지키세요"
		return task.label+"  ·  구역 안에서 %d초"%int(task.total)
	if boss_down: return "남은 악마 소탕"
	if boss_started: return "수호자 처치    %d단계"%boss_phase
	if furthest>=5310: return "수호자의 추종자 소탕"
	return "수호자에게 전진"

func _draw_hud()->void:
	if ui_open: return
	_caption(414,20,Atlas.code(sector)+"    "+Atlas.AREAS[sector-1],IVORY,13,213,HORIZONTAL_ALIGNMENT_RIGHT)
	_caption(414,37,_goal(),GOLD,11,213,HORIZONTAL_ALIGNMENT_RIGHT)
	var danger:=""
	var goal:=_site()
	if not extracting and _seal()==0 and not boss_started: goal=5320
	if boss_started and _seal()==0:
		for e in enemies:
			if e.hp<=0: continue
			goal=e.x
			if e.kind!="boss": continue
			if e.wind>0 and freeze<=0:
				danger=Route.PATTERN_HINTS[e.pattern]
			_caption(208,21,BOSS_NAMES[sector-1],IVORY,12,224)
			_rect(213,27,214,8,NAVY)
			_bar(215,29,210,4,float(e.hp)/e.maxhp,PURPLE if boss_phase>=2 else RED)
			for i in range(1,3 if sector==14 else 2):
				_rect(215+210*i/(3 if sector==14 else 2),28,1,6,IVORY)
			break
	if not _visible(goal,40) and delay<=0:
		var dx:float=goal-actors[active].x
		var label:="목표   %dm   >"%ceili(absf(dx)/12.0) if dx>0 else "<   목표   %dm"%ceili(absf(dx)/12.0)
		_caption(533 if dx>0 else 9,174,label,GOLD,12,98)
	if notice_time>0 or danger!="":
		var text:=danger if danger!="" and delay<=0 else notice
		_caption(116,124 if delay>0 else 64,text,RED if danger!="" and delay<=0 else IVORY,20 if delay>0 else 13,408)
	hud.tray(self)
