extends "res://tests/ground_demo.gd"
## One continuous, unaccelerated pass. Delay hostile spawns for a clear view.
func demo():
	folder=ProjectSettings.globalize_path("user://ground_demo")
	DirAccess.make_dir_recursive_absolute(folder)
	g=load("res://main.tscn").instantiate()
	g.save.path="user://ground_demo_test.json"
	g.snd.library.path=""
	root.add_child(g)
	tag.font=g.FACE
	tag.z_index=25
	g.add_child(tag)
	Engine.max_fps=0
	g._new()
	g.p.toggle_crouch=true
	g.p.tips=true
	g.p.binds={}
	g.p.shake_power=42
	g.p.scope_zoom=135
	g.p.music=3
	g.p.sounds=8
	g.p.cleared=14
	g.snd.level(g.p)
	g.keyboard=true
	g.p.owned=g.Gear.CATALOG.duplicate()
	g.p.sockets=[[2,6,9,10,13],[15,17,18,21],[],[],[]]
	var i:=setup_sector(4,"Explorer Police Interceptor",0,-1,false)
	b.next_wave=70.
	g.scenery._elapsed=0.
	g.scenery.move_to(b.left)
	var traffic=g.scenery.road
	var last:=-1
	var snaps:={}
	for t in 960:
		var stage_time:float=g.scenery._elapsed
		var text:="도로 대기"
		if not traffic.column.is_empty():
			text="오른쪽 주행    /    혼성 대열 %02d    ·    %d대"%[traffic.pass_count,traffic.column.size()]
			if traffic.front_x>=540. and not snaps.has(traffic.pass_count):
				snaps[traffic.pass_count]=true
				await snap("convoy_%02d"%traffic.pass_count)
		elif traffic.pass_count>0: text="다음 대열 출발까지   %.1f초"%maxf(0.,traffic.next_at-stage_time)
		if last!=traffic.pass_count:
			last=traffic.pass_count
			print("TRAFFIC ",stage_time," ",traffic.last_pass)
		caption("BRAVO   /   01       LOS ANGELES",text)
		if t==14: keys([KEY_S])
		if t==19: keys([KEY_A])
		if t in [47,478,853]: keys([])
		if t in [77,343,528,731]: b.input_edges[KEY_CTRL]=true
		if t==457: keys([KEY_D])
		if t==832: keys([KEY_A])
		var target:=Vector2(control.x+(275 if t>=373 and t<765 else -275),249+sin(t/37.)*13.)
		await advance(target)
	assert(traffic.pass_count>=2)
	keys([])
	print("GROUND DEMO DONE ",elapsed)
	g.set_process(false)
	g.snd.set_process(false)
	g.snd.amb=""
	for player in g.snd.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	# Fixed-step capture can outrun the dummy audio driver's mixing thread.
	await hold(18)
	await process_frame
	g.free()
	await process_frame
	quit()
