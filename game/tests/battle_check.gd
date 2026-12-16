extends SceneTree
## Run on a separate profile without writing any saves.
const Battle = preload("res://scripts/battle.gd")
const Profile = preload("res://scripts/profile.gd")
var errors := 0
var finishes := 0

func _initialize() -> void:
	call_deferred("_run")

func _require(value:bool,message:String)->void:
	if not value:
		errors += 1
		push_error(message)

func _battle(sector:int, support:=0, lead:=0, route:="normal", room:=0, seed_value:=153, data:={}) -> Node2D:
	var profile = Profile.new().initial()
	profile.support=support
	profile.bonus={}
	profile.run={"sector":sector,"seed":seed_value,"room":room,"route":route,"snapshot":data,"lead":lead}
	var b=Battle.new()
	root.add_child(b)
	b.start(sector,profile,ThemeDB.fallback_font)
	b.finished.connect(_finish)
	return b

func _finish(_win:bool,_kills:int,_seconds:float)->void:
	finishes += 1

func _key(b:Node2D, code:Key) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.physical_keycode = code
	b._input(ev)
	b._process(0.016)

func _geometry()->void:
	var b=_battle(2)
	for seed_index in 100:
		b.sector=1+seed_index%14
		b.run_seed=seed_index*2831
		b._layout()
		var shape:Array=b.get_cover_layout()
		var packs:Array=b.groups.duplicate(true)
		var last:=0.0
		for x in shape:
			_require(x.x-last>120,"cover collision")
			for depot in b.depots:
				_require(absf(x.x-depot)>=100,"station blocked")
			for item in b.tasks:
				_require(absf(x.x-item.x)>=100,"objective on cover")
			for point in b.Route.EXTRACTIONS:
				_require(absf(x.x-point)>=100,"extraction on cover")
			last=x.x
		b._layout()
		_require(packs==b.groups and shape==b.get_cover_layout(),"changed route on reload")
	b.free()

func _commands()->void:
	var b=_battle(1)
	var h:Dictionary=b.actors[0]
	var a:Dictionary=b.actors[1]
	b.profile.toggle_crouch=true
	b.profile.binds[str(KEY_CTRL)]=KEY_Z
	var x:float=b.field.boxes.front().get_center().x
	h.x=x+1
	_key(b,KEY_Z)
	_require(h.crouch and h.cover==0,"crouch snapped to wrong cover")
	var before:float=h.x
	_key(b,KEY_SPACE)
	_require(h.vault>0,"vault from cover failed")
	var landing:float=h.vault_end
	_key(b,KEY_TAB)
	for i in 30:
		if h.vault<=0: break
		b._process(1.0/60.0)
	_require(b.active==1 and h.vault<=0 and absf(before-h.x)>55 and absf(h.x-landing)<0.01,"vault lost across swap")
	_key(b,KEY_TAB)
	b.input_edges[KEY_E]=true
	b._order(a,Vector2(423,210))
	b.input_edges.clear()
	b.input_edges[KEY_T]=true
	b._order(a,Vector2(268,210))
	b.input_edges.clear()
	_require(a.defend==6.0 and a.point==268 and a.anchor==423,"point defense lost old order")
	b._timers(a,6.1)
	_require(a.defend==0 and a.anchor==423,"temporary order expiry")
	b.ui_open=true
	_key(b,KEY_TAB)
	_require(b.active==0,"overlay passed through action")
	b.ui_open=false
	b._spawn_group("I",1)
	var enemy:Dictionary=b.enemies.back()
	_require(not b._visible(enemy.x) and not enemy.seen,"monster spawned in camera")
	b._enemy(enemy,0.1)
	_require(enemy.wind<=0 and enemy.attack<=0,"attack before camera entry")
	enemy.x=365.0
	enemy.seen=true
	h.x=116
	b.field.boxes.clear()
	b.enemies=[enemy] as Array[Dictionary]
	var aimed:=Vector2(enemy.x,enemy.y-58)
	var hp:int=enemy.hp
	b._shot(h,aimed,0,13)
	_require(enemy.hp==hp and h.aim.distance_to(b._origin(h).direction_to(aimed))<0.0001,"crosshair attracted to nearby enemy")
	b._attack(h,"attack",b._center(enemy),true)
	_require(enemy.hp<hp and h.kick>0 and b._reticle().y<=b.pointer.y+3,"shot and recoil")
	var aim:=Vector2(390,163)
	b.pointer=aim
	h.kick=18
	_require(absf(b.world_to_screen(b._world_cursor()).y-145.0)<0.01,"camera coordinate drift")
	b._reload(h)
	var n:int=h.ammo[0]
	b._select(h,1)
	_require(h.reload_time==0 and h.ammo[0]==n,"canceled action changed resource")
	h.x=4600.0
	b._camera(1.0)
	var right:float=b.left
	h.x=1140.0
	b._camera(1.0)
	_require(b.left<right-2500 and b.view_width>=768 and b.view_width<=864,"camera cannot retreat")
	a.face=1
	a.x=932
	enemy.x=970
	enemy.hp=150
	for rate in [30,60,120]:
		enemy.hp=150
		b._attack(a,"alt",b._center(enemy),true)
		_require(a.cd==0.46 and enemy.hp==150,"dagger timing")
		var hits:int=b.stats.hits
		for i in range(rate):
			if not a.melee.is_empty(): b._contact(a,1.0/rate)
		_require(b.stats.hits==hits+1 and enemy.stun==0.5 and enemy.kb>0,"dagger contact")
	b.free()

func _resume_check()->void:
	var b=_battle(4)
	b.set_autoplay(true)
	for i in 580: b._process(0.1)
	var snapshot:Dictionary=JSON.parse_string(JSON.stringify(b.snapshot()))
	var prior:Dictionary=b.get_report()
	var loaded=_battle(4,0,0,"normal",0,153,snapshot)
	loaded.set_autoplay(true)
	var r:Dictionary=loaded.get_report()
	_require(r.hp==prior.hp and r.kills==prior.kills and r.ammo==prior.ammo and absf(r.x-prior.x)<0.01,"resume actor data")
	_require(r.wave==prior.wave and r.objective==prior.objective and r.alive_enemies==prior.alive_enemies and r.events==prior.events,"duplicate spawns or loot on restore")
	var awarded:Dictionary=b.awarded.duplicate()
	loaded.loot.connect(func(id,kind):
		if kind!="save": _require(not awarded.has(id),"duplicate loot: "+id))
	b.free()
	for i in 5900:
		if loaded.done: break
		loaded._process(0.1)
	_require(loaded.done and loaded.won,"failed to resume to victory")
	loaded.free()

func _extractions()->void:
	for index in [1,2]:
		var b=_battle(1)
		b.auto_extract=index
		b.set_autoplay(true)
		for i in 4200:
			if b.extracting: break
			b._process(0.1)
		_require(b.extracting and b.escape_point==index-1,"extraction did not begin")
		var location:float=b._site()
		var t:float=b.extract_time
		for h in b.actors: h.x=location-220
		b._evacuate(0.5)
		_require(b.extract_time==t,"extraction progressed without survivors")
		b.actors[b.active].x=location
		for i in 420:
			if b.done: break
			b._process(0.1)
		_require(b.won and b.extracted and b.extract_time>=20.0,"extraction defense")
		b.free()

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.has("--matrix"):
		_geometry()
		_commands()
		_resume_check()
		_extractions()
		print("MECHANICS QA  failures=",errors)
	var sectors:=[1,2,3,4,5,6,7,8,9,10,11,12,13,14]
	if args.has("--smoke"): sectors=[1,5,13,14]
	if args.has("--unit"): sectors=[]
	for s in sectors:
		var lead:=1 if args.has("--hikari") else 0
		var b=_battle(s,0,lead)
		b.set_autoplay(true)
		var events:={}
		var prev:=finishes
		b.loot.connect(func(id,kind):
			if kind!="save":
				_require(not events.has(id),"duplicate "+id)
				events[id]=kind)
		for i in 7800:
			if b.done: break
			b._process(0.1)
		var r:Dictionary=b.get_report()
		print("sector %d   won=%s, sec=%d x=%d hp=%s spawns=%d kills=%d left=%d obj=%d phase=%d depots=%d"%[s,r.won,int(r.seconds),r.x,r.hp,r.wave,r.kills,r.alive_enemies,r.objective,r.phase,events.values().count("station")])
		if not r.won:
			for e in b.enemies:
				print("  ",e.kind," x=",int(e.x)," hp=",e.hp," seen=",e.seen)
			print("  ally=",b.actors[1-b.active].x," goal=",b._site()," progress=",b.progress," ammo=",r.ammo," spares=",b.actors[0].mags[0].size())
		_require(r.done and r.won and b.objective_index==b.tasks.size(),"sector %s complete"%s)
		_require(finishes==prev+1,"one result")
		_require(b.boss_phase==(3 if s==14 else 2),"boss phase")
		_require(events.values().count("station")==5 and events.values().count("cash")==5,"rewards")
		b.free()
	print("BATTLE QA  failures=",errors)
	quit(1 if errors>0 else 0)
