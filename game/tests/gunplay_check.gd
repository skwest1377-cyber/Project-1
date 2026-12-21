extends SceneTree
## Press-edge and end-of-inventory regressions. Use an isolated APPDATA for saves.
const Campaign=preload("res://scripts/profile.gd")
const Eq=preload("res://scripts/equipment.gd")
const Run=preload("res://scripts/expedition.gd")
const RangeSim=preload("res://scripts/training.gd")
const Battle=preload("res://scripts/battle.gd")
const Fx=preload("res://scripts/combat_fx.gd")
const Mags=preload("res://scripts/magazines.gd")
const Mods=preload("res://scripts/attachments.gd")
var count:=0
var errors:=0
var sounds:=[]
func _initialize(): call_deferred("test")

func expect(ok:bool,msg:String):
	count+=1
	if ok: return
	errors+=1
	if errors<9: push_error(msg)

func sim(training:bool,slot:int,capacity:int):
	var b=RangeSim.new() if training else Battle.new()
	var profile:=Campaign.new().initial()
	profile.run=Run.create(1,0,533)
	profile.sockets[slot][1]=Eq.mag_id(slot,capacity)
	root.add_child(b)
	b.set_process(false)
	if training:
		b.open(Run.config(profile),ThemeDB.fallback_font,1,0,1)
		b.spawn_clock=900.
	else: b.start(1,Run.config(profile),ThemeDB.fallback_font)
	b.sound.connect(func(key): sounds.append(key))
	b.mouse_blocked=false
	var h:Dictionary=b.actors[0]
	h.stance=slot
	h.slot=slot
	b.pointer=Vector2(312,115)
	return b

func press(b,button:int,down:=true):
	var event:=InputEventMouseButton.new()
	event.button_index=button
	event.pressed=down
	b._input(event)

func step(b,dt:float):
	var h:Dictionary=b.actors[0]
	b._hero(h,true,dt,b._world_cursor())
	b.input_edges.clear()

func input_test(fps:int):
	var dt:=1./fps
	var b=sim(false,1,15)
	var h:Dictionary=b.actors[0]
	b.input_edges[KEY_B]=true
	press(b,MOUSE_BUTTON_RIGHT)
	step(b,dt)
	expect(h.ammo[1]==15 and h.precision and h.mode==0,"right only aims, B cannot change pistol")
	press(b,MOUSE_BUTTON_RIGHT,false)
	var held:=InputEventMouseButton.new()
	held.button_index=MOUSE_BUTTON_LEFT
	held.pressed=true
	Input.parse_input_event(held)
	Input.flush_buffered_events()
	expect(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),"engine pressed state")
	step(b,dt)
	expect(h.ammo[1]==14 and b.stats.shots==1 and not h.precision,"first frame")
	for frame in fps: step(b,dt)
	expect(h.ammo[1]==14 and b.stats.shots==1,"no repeating shots without a new edge")
	held=held.duplicate()
	held.pressed=false
	Input.parse_input_event(held)
	Input.flush_buffered_events()
	for i in 5:
		press(b,MOUSE_BUTTON_LEFT)
		press(b,MOUSE_BUTTON_LEFT,false)
		step(b,dt)
		expect(h.ammo[1]==13-i and h.attack_t>0,"instant tap "+str(fps))
	for i in 3:
		press(b,MOUSE_BUTTON_LEFT)
		press(b,MOUSE_BUTTON_LEFT,false)
	step(b,dt)
	expect(h.ammo[1]==6,"consecutive presses in a single frame")
	b.ui_open=true
	press(b,MOUSE_BUTTON_LEFT)
	b.ui_open=false
	b.consume_ui_click()
	step(b,dt)
	expect(h.ammo[1]==6,"UI click blocked")
	b._reload(h)
	press(b,MOUSE_BUTTON_LEFT)
	step(b,dt)
	b._timers(h,2.)
	step(b,dt)
	expect(h.ammo[1]==15 and b.stats.shots==9,"no delayed shot after reload")
	b._select(h,0)
	press(b,MOUSE_BUTTON_LEFT)
	step(b,dt)
	b._timers(h,1.)
	step(b,dt)
	expect(h.ammo[1]==15 and h.stance==0 and b.stats.shots==9,"no shot after switching")
	b.input_edges[KEY_B]=true
	press(b,MOUSE_BUTTON_RIGHT)
	step(b,dt)
	expect(h.precision and h.mode==1 and h.ammo[0]==22,"rifle controls unchanged")
	press(b,MOUSE_BUTTON_LEFT)
	step(b,dt)
	expect(h.ammo[0]==21,"rifle primary")
	b.free()

func drain(training:bool,slot:int,capacity:int):
	var b=sim(training,slot,capacity)
	var h:Dictionary=b.actors[0]
	var count0:int=h.mags[slot].size()+1
	var serial:int=h.mag_serial
	for m in count0:
		var loaded:int=h.loaded_id[slot]
		for i in capacity:
			h.kick=0
			press(b,MOUSE_BUTTON_LEFT)
			step(b,.14)
			expect(h.ammo[slot]==capacity-i-1,"conserve actual rounds")
		b._reload(h)
		b._timers(h,2.)
		if training: b._advance(.02)
		expect(h.mag_serial==serial,"no new serial on R")
		if m<count0-1: expect(h.loaded_id[slot]!=loaded,"empty discarded")
		else: expect(h.loaded_id[slot]==loaded,"last magazine stays empty")
	for i in 5:
		press(b,MOUSE_BUTTON_LEFT)
		step(b,.2)
		b._reload(h)
		b._timers(h,2.)
		if training: b._advance(.015)
		expect(h.mags[slot].is_empty() and h.ammo[slot]==0 and h.reload_time<=0 and b.stats.shots==count0*capacity,"last spare cannot regenerate")
	if training:
		var e:=InputEventKey.new()
		e.pressed=true
		e.physical_keycode=KEY_G
		b._input(e)
		b._advance(.01)
		b._advance(.01)
		expect(h.mags[slot].size()==1 and h.ammo[slot]==0 and h.mag_serial==serial+1,"one explicit supply, separate from magazine in gun")
		b._reload(h)
		b._timers(h,2.)
		expect(h.ammo[slot]==capacity and h.mags[slot].is_empty(),"manual range supply")
	else:
		var snapshot:Dictionary=b.snapshot()
		var next:=Battle.new()
		root.add_child(next)
		next.set_process(false)
		var p:Dictionary=b.profile.duplicate(true)
		p.run.snapshot=snapshot
		next.start(1,p,ThemeDB.fallback_font)
		var actor:Dictionary=next.actors[0]
		next._reload(actor)
		expect(actor.ammo[slot]==0 and actor.reload_time==0 and actor.mags[slot].is_empty(),"save and resume zero")
		next.free()
	b.free()

func visuals():
	for slot in 2:
		var b=sim(true,slot,22 if slot==0 else 12)
		var h:Dictionary=b.actors[0]
		var source:=Vector2(100.,120.)
		b.field.boxes=[Rect2(300,88,40,50)] as Array[Rect2]
		expect(b._laser_end(source,Vector2.RIGHT).is_equal_approx(Vector2(300,120)),"beam stops at cover")
		var e:={"kind":"imp","seen":true,"hp":100,"x":230.,"y":120.+Battle.HEIGHT.imp}
		b.enemies.append(e)
		expect(b._laser_end(source,Vector2.RIGHT).x==230 and e.hp==100,"enemy contact without damage")
		expect(b._laser_end(source,Vector2.UP).is_equal_approx(source+Vector2.UP*960.),"no soft lock")
		b.enemies.clear()
		for id in Eq.OPTIONS[slot][0]:
			b.profile.sockets[slot][0]=id
			h.precision=true
			b._camera(.5)
			expect(b.Sights.optic(b)==id and is_equal_approx(b.zoom,1.08 if id==2 else .8),"optic "+str(id))
			for setting in range(100,136):
				b.profile.scope_zoom=setting
				b._camera(.5)
				expect(is_equal_approx(b.zoom,.8*(setting*.01 if id==2 else 1.0)),"scale "+str(setting)+" optic "+str(id))
			h.precision=false
			b._camera(.5)
			expect(is_equal_approx(b.zoom,.8),"reset zoom")
		for id in Eq.OPTIONS[slot][3-slot]:
			b.profile.sockets[slot][3-slot]=id
			b.combat_fx.clear()
			b._attack(h,"alt" if slot else "attack",Vector2(490,180),true)
			var muted:bool=id in [10,18]
			expect(sounds.back()==("pistol_" if slot else "rifle_")+("quiet" if muted else "shoot"),"sound "+str(id))
			var flares:Array=b.combat_fx._glints
			expect(flares.size()==(0 if muted else 3 if id in [12,20] else 1),"muzzle "+str(id))
			if id==11: expect(flares[0].radius<=6,"reduced flare")
		b.free()
	var fx:=Fx.new()
	fx.tick(.01,{"flash":false})
	fx.muzzle(Vector2.ZERO,Vector2.RIGHT,0,100,12)
	expect(fx._glints.is_empty(),"flash disabled")

func migration():
	var s:=Campaign.new()
	s.path="user://gunplay_090_test.json"
	s.data=s.initial()
	s.data.owned=range(22)
	s.data.sockets[1]=[15,17,19,21]
	s.data.presets[0][0]=s.data.sockets.slice(0,3).duplicate(true)
	s.data.run=Run.create(1,0,99)
	s.data.run.perks=[19]
	s.data.run.bag=[19,20]
	s.data.run.pending=[19]
	s.data.run.safe=[19]
	s.data.run.field=[[-2,-2,-2,-2,-2],[-2,-2,19,-2]]
	s.store()
	s.read()
	var ids:Array=s.data.owned.duplicate()
	ids.sort()
	expect(ids==Eq.CATALOG and s.data.money==200 and s.refund==100,"retired P226 item refunded")
	expect(not s.purchase(19) and not s.equip(1,2,19) and not Run.equip(s.data,1,2,19),"no stale flash hider")
	expect(s.data.sockets[1]==[15,17,-1,21] and s.data.presets[0][0][1]==[15,17,-1,21],"stable IDs and presets")
	expect(s.data.run.perks==[19] and s.data.run.bag==[20] and s.data.run.cash==60 and s.data.run.field[1][2]==-2,"field settlement")
	s.store()
	s.read()
	expect(s.data.money==200 and s.refund==0 and s.data.run.cash==60,"refund once")

func test():
	for fps in [30,60,120]: input_test(fps)
	for training in [false,true]:
		for slot in 2:
			for id in Eq.OPTIONS[slot][1]: drain(training,slot,Eq.mag_size(id))
	visuals()
	migration()
	print("GUNPLAY QA checks=",count," errors=",errors)
	quit(1 if errors else 0)
