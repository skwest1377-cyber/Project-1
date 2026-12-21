extends SceneTree
## Exercise the actual lobby, training controllers, weapon rays, melee arcs and save isolation.
var g
var b
var failures:=0
var checks:=0
var pressed:Array=[]
var step:=1./60

func _initialize(): call_deferred("run")

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func keys(now:Array):
	for group in [pressed,now]:
		for code in group:
			if code in pressed and code in now: continue
			var e:=InputEventKey.new()
			e.keycode=code
			e.physical_keycode=code
			e.pressed=code in now
			Input.parse_input_event(e)
	Input.flush_buffered_events()
	pressed=now

func frames(n:int,hold:Array=[],tap:int=0):
	keys(hold)
	for i in n:
		if b.done: break
		if tap!=0 and i==0: b.input_edges[tap]=true
		if not b.enemies.is_empty():
			b.pointer=b.world_to_screen(b._center(b.enemies[0]))
		else:
			b.pointer=b.world_to_screen(b._origin(b.actors[b.active])+Vector2(130,0))
		if b.hitstop>0:
			b.hitstop=maxf(0,b.hitstop-step)
			b.seconds+=step
		else:
			b._tick(step)
			b.input_edges.clear()
		b._camera(step)

func start(kind:String):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=Vector2(3,3)
	event.pressed=true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	g._act("sim/"+kind)
	b=g.fight
	b.set_process(false)
	check(g.screen=="play" and b.started and b.mouse_blocked,"open "+kind)
	event=event.duplicate()
	event.pressed=false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	check(not b.mouse_blocked,"released "+kind)

func milestone(n:int):
	print("step ",b.lesson," x=",b.actors[b.active].x," z=",b.actors[b.active].depth," mag=",b.actors[0].ammo," cover=",b.actors[0].cover)
	check(b.lesson==n,"expected lesson "+str(n))

func run():
	g=load("res://main.tscn").instantiate()
	g.save.path="user://training_qa_090.json"
	g.snd.library.path=""
	g.snd.solo_test=true
	root.add_child(g)
	g._new()
	g.comm.reset()
	g.p.binds={}
	g.p.toggle_crouch=false
	var stored:=FileAccess.get_sha256(g.save.path)
	var profile:=JSON.stringify(g.p)
	g._act("walk/6")
	for i in 265:
		if g.screen=="lobby": g._process(step)
	check(g.screen=="drill" and g.station==6,"door")
	start("tutorial")
	frames(12,[KEY_D],KEY_SHIFT)
	frames(12)
	milestone(1)
	frames(20,[],MOUSE_BUTTON_LEFT)
	milestone(2)
	frames(195,[],KEY_R)
	milestone(3)
	frames(9,[KEY_CTRL])
	check(b.actors[0].cover>=0,"engaged cover")
	frames(32,[KEY_CTRL],KEY_SPACE)
	milestone(4)
	frames(8,[],KEY_TAB)
	milestone(5)
	frames(31,[KEY_D])
	frames(38,[],MOUSE_BUTTON_LEFT)
	milestone(6)
	b.set_autoplay(true)
	for i in 800:
		if b.done: break
		b._process(.05)
	check(g.screen=="drill_result" and b.won and b.kills==2,"complete tutorial")
	print("tutorial result ",g.drill.summary)
	g._act("sim/setup")
	g._act("sim/right")
	g._act("sim/size")
	g._act("sim/lead")
	start("free")
	frames(72)
	check(b.active==1 and b.enemies.size()==3 and b.enemies[0].kind=="imp","custom settings")
	b._harm(b.actors[1],5000)
	check(b.actors[1].hp>0,"training recovery")
	b.actors[0].mags[0].clear()
	frames(2)
	check(b.actors[0].mags[0].is_empty(),"no automatic restock after removing the last magazine")
	g._back()
	check(g.screen=="drill_pause" and not b.is_processing(),"pause")
	g._act("sim/back")
	check(g.screen=="play","resume")
	g._back()
	start("restart")
	check(b.seconds==0 and b.kills==0,"restart")
	g._back()
	g._act("sim/finish")
	check(g.screen=="drill_result" and g.drill.best.is_empty(),"no challenge record for manual finish")
	g._act("sim/setup")
	g._act("sim/size")
	g._act("sim/lead")
	start("trial")
	b.set_autoplay(true)
	for i in 1300:
		if b.done: break
		b._process(.05)
	print("trial result ",g.drill.summary)
	check(b.done and b.won and b.kills>0 and g.screen=="drill_result" and g.drill.summary.time==60 and g.drill.best.get(Vector2i(0,1),-1)==b.kills,"complete sixty seconds")
	g._back()
	g._back()
	check(g.screen=="lobby" and g.station==6 and not g.drill.training and not is_instance_valid(g.drill.room),"back to base")
	check(JSON.stringify(g.p)==profile and FileAccess.get_sha256(g.save.path)==stored,"profile and file unchanged")
	g.free()
	await process_frame
	print("TRAINING checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

