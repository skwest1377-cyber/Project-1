extends "res://tests/showcase.gd"
## Recorded in the actual game, using a dedicated run and a repeatable route.
const Fleet=preload("res://scripts/ground_fleet.gd")
const Field=preload("res://scripts/combat_field.gd")
const Route=preload("res://scripts/combat_route.gd")

func pick(zone:int,id:String)->Vector2i:
	var f:=Field.new()
	var sites:=Route.EXTRACTIONS.duplicate()
	for task in Route.objectives(zone): sites.append(task.x)
	sites.append_array(Route.stations(zone))
	for ticket in range(1,800):
		f.arrange(zone,ticket,sites)
		for i in f._vehicles:
			if f.vehicle_name(i)==id and f.body(i).get_center().x<(590 if zone==4 else 1550):
				return Vector2i(ticket,i)
	push_error("No matching vehicle seed "+id)
	return Vector2i(-1,-1)

func setup_sector(zone:int,id:String,lead:int,dir:int,behind:bool)->int:
	keys([])
	g.p.run={}
	g.sector=zone
	g.lead=lead
	var bay:=pick(zone,id)
	g._begin(bay.x)
	b=g.fight
	b.set_process(false)
	b.mouse_blocked=false
	b.notice_time=0.0
	# Leave the first few seconds free of reinforcements in the driving shots.
	if zone in [7,4,13]: b.next_wave=5.0
	g.scenery._elapsed+=1.65
	g.comm.reset()
	control=b.actors[lead]
	g.note_clock=0
	var i:=bay.y
	assert(b.field.vehicle_name(i)==id)
	var hull:Rect2=b.field.body(i)
	control.x=hull.position.x-13 if dir>0 else hull.end.x+13
	control.depth=b.field.row(i)+(-10 if behind else 6)
	var partner:Dictionary=b.actors[1-lead]
	partner.x=control.x-dir*115
	partner.depth=minf(control.depth+26,40.)
	partner.anchor=partner.x
	partner.anchor_depth=partner.depth
	b._camera(1.)
	print("GROUND DEMO ",zone," ",id," seed ",b.run_seed," x ",control.x)
	return i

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
	var quick:=OS.get_cmdline_user_args().has("--stills")
	var sectors:=[7,4,6,10,13,14]
	var ids:=["m1a2","Explorer Police Interceptor","m_atv","m923a2","SWAT","acv"]
	for ix in sectors.size():
		var zone:int=sectors[ix]
		var id:String=ids[ix]
		var lead:=int(ix in [2,4])
		var dir:=1 if ix%2==0 else -1
		var i:=setup_sector(zone,id,lead,dir,ix==4)
		var label:="BRAVO   /   %02d       %s"%[zone-3,Fleet.Index.NAMES.get(id,id)]
		var start:float=control.x
		var move:=KEY_D if dir>0 else KEY_A
		caption(label,"차체 충돌     /     전진과 사격 모두 차단")
		keys([move])
		for t in (96 if quick else 132):
			if t in [15,28,62,118]: b.input_edges[KEY_CTRL]=true
			if t in [22,67]: b.input_edges[KEY_SPACE]=true
			if t==28:
				keys([KEY_W if ix==4 else KEY_S])
				caption(label,"W / S     위아래로 이동해 차량 우회")
			if t==33: keys([move])
			if t==55: keys([])
			if t==62:
				caption(label,"Ctrl   측면 엄폐     /     "+("차체를 따라 사격" if lead==0 else "차량 넘기 제한"))
			if t==118: keys([move])
			var target:=Vector2(control.x+300*dir,238+control.depth)
			await advance(target,lead==0 and t in [5,12,80,86,94,101,107,115],lead==0 and t>=78 and t<116)
			if t==10:
				assert(control.cover==i and not control.crouch and absf(control.x-start)<.01)
				await snap("end_%02d"%zone)
			if t in [26,72]:
				assert(control.cover==i and control.crouch and control.vault<=0 and control.y==b.GROUND)
				if t==72: await snap("cover_%02d"%zone)
			if t==57:
				assert(control.cover==-1 and b.field.beside(control.x,control.depth)==i)
				assert(absf(control.depth-b.field.row(i))>=b.field.WALK_CLEARANCE)
				await snap("side_%02d"%zone)
			if t==89 and lead==0: await snap("scope_%02d"%zone)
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
	await hold(90 if quick else 18)
	await process_frame
	g.free()
	await process_frame
	quit()
