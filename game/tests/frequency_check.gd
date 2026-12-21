extends SceneTree
## End-to-end controller checks with disposable campaign and music fixtures.
var g
var errors:=0
var count:=0
var captures:=0
var work:String
var wave:String
var song:String

func _initialize(): call_deferred("run")

func check(ok:bool,why:String):
	count+=1
	if not ok:
		errors+=1
		push_error(why)

func key(k:int):
	var e=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=k
	g._input(e)

func mouse(at:Vector2,on:bool,twice:=false):
	var e=InputEventMouseButton.new()
	e.position=at
	e.global_position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if on else 0
	e.pressed=on
	e.double_click=twice
	root.push_input(e,true)

func click(x:float,y:float,twice:=false):
	mouse(Vector2(x,y),true,twice)
	mouse(Vector2(x,y),false)

func snap(name:=""):
	for n in 3: await process_frame
	if not name.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var dest=ProjectSettings.globalize_path("user://checks")
		DirAccess.make_dir_recursive_absolute(dest)
		check(root.get_texture().get_image().save_png(dest.path_join(name+".png"))==OK,name)
		captures+=1

func settle():
	var deadline=Time.get_ticks_msec()+11000
	while g.snd.now().loading and Time.get_ticks_msec()<deadline: await process_frame
	check(not g.snd.now().loading,"music loading completed")

func run():
	work=ProjectSettings.globalize_path("user://frequency_tests_%d"%Time.get_ticks_usec())
	var folder=work.path_join("Pacific Rift • OST")
	var album=folder.path_join("브라보")
	DirAccess.make_dir_recursive_absolute(album)
	song=album.path_join("01 Neon Coast.flac")
	wave=album.path_join("02 먼 바다.wav")
	var helper=preload("res://scripts/music_decoder.gd").converter()
	var from=ProjectSettings.globalize_path("res://audio/frontier.wav")
	check(OS.execute(helper,["-v","error","-i",from,song])==0,"FLAC fixture")
	check(DirAccess.copy_absolute(ProjectSettings.globalize_path("res://audio/march.wav"),wave)==OK,"WAV fixture")
	check(DirAccess.copy_absolute(ProjectSettings.globalize_path("res://audio/haven.wav"),folder.path_join("Pacific Rift · Haven.wav"))==OK,"menu fixture")
	var master=work.path_join("Pacific Rift · Crown.mp3")
	check(OS.execute(helper,["-v","error","-i",ProjectSettings.globalize_path("res://audio/crown.wav"),master])==0,"MP3 fixture")
	g=load("res://main.tscn").instantiate()
	g.save.path=work.path_join("campaign.json")
	g.snd.library.path=work.path_join("list.json")
	root.add_child(g)
	await snap()
	g._act("library")
	await snap()
	var ui=g.booth
	ui.import_paths(g,[folder,master])
	check(ui.list.size()==2,"bulk import")
	await snap()
	click(152,222,true)
	await snap()
	check(ui.browse.size()==1,"double click folder")
	click(152,222,true)
	await snap()
	check(ui.browse.size()==2,"open nested album")
	check(ui.row.path==song,"FLAC selected")
	click(397,121)
	await snap()
	check(ui.search.has_focus(),"search receives mouse focus")
	ui.search.text="먼"
	ui.search.text_changed.emit("먼")
	check(ui.list.size()==1 and ui.row.name.begins_with("02"),"Hangul search")
	ui.search.text=""
	ui.search.text_changed.emit("")
	key(KEY_ESCAPE)
	ui.select(0)
	ui.target=7
	ui.act(g,"listen")
	await settle()
	check(g.snd.now().preview and g.snd.now().title=="01 Neon Coast","FLAC preview")
	g.note_clock=0
	await snap("library_full")
	ui.act(g,"apply")
	check(g.snd.library.slot(7).path==song,"assign UI")
	g.snd.library.assign(0,folder.path_join("Pacific Rift · Haven.wav"),"repeat")
	g.snd.library.assign(7,album,"order")
	g.snd.library.assign(8,master,"repeat")
	g.snd.library.assign(1,album,"shuffle")
	g.snd.library.assign(28,master,"repeat")
	ui.act(g,"assign")
	await snap()
	ui.act(g,"copy")
	click(487,291)
	check(g.snd.library.slot(9).mode=="order","copy via grid")
	g.note_clock=0
	ui.target=7
	await snap("assignments")
	g._back()
	ui.browse.clear()
	g._back()
	check(g.screen=="title","library return")
	g._new()
	g.p.cleared=14
	check(g.snd.library.slot(7).path==album,"library survives new campaign")
	g._facility(4)
	for hero in 2:
		g.pick=hero
		for i in g.model.POSES.size():
			g.model.index=i
			g.model.angle=-30 if i%2 else 25
			g.model.facing=1 if i%2 else -1
			g.age=.6
			await snap("model_%d"%hero if i==1 else "")
	g._lobby(2)
	g.sector=4
	g._begin(153)
	var b=g.fight
	b.set_process(false)
	b.set_autoplay(true)
	for i in 26: b._process(.1)
	b.set_autoplay(false)
	await settle()
	check(g.snd.current_slot==7 and g.snd.now().path==song,"sector music")
	g.note_clock=0
	g.comm.reset()
	await snap("field")
	var initial=b.stats.shots
	click(49,41)
	check(b.radio_open and b.ui_open,"mouse radio")
	for rate in [30,60,120]:
		var base=b.seconds
		for frame in rate: b._process(1.0/rate)
		check(abs(b.seconds-base-0.25)<.0005,"radio quarter time at %d"%rate)
	check(b.stats.shots==initial,"radio click did not cause attack")
	await create_timer(.9).timeout
	await snap("radio_full")
	click(219,216)
	check(g.snd.now().paused,"pause")
	click(219,216)
	check(not g.snd.now().paused,"resume")
	click(289,210)
	await settle()
	check(g.snd.now().path==wave,"next")
	click(142,212)
	await settle()
	check(g.snd.now().path==song,"previous")
	mouse(Vector2(111,263),true)
	var drag=InputEventMouseMotion.new()
	drag.position=Vector2(260,480)
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	mouse(Vector2(260,480),false)
	check(g.p.music==7 and not g.radio.dragging,"drag outside and save")
	key(KEY_ESCAPE)
	check(not b.radio_open and g.screen=="play","Esc closes radio")
	var prior=b.seconds
	for i in 30: b._process(1.0/30)
	check(abs(b.seconds-prior-1.0)<.001 and b.stats.shots==initial,"resume speed / no click leakage")
	key(KEY_J)
	check(b.radio_open,"keyboard radio")
	g._pause()
	check(not b.radio_open and not b.ui_open,"pause ends slow time")
	g._resume()
	b.boss_started=true
	b.boss_down=false
	g._process(.01)
	await settle()
	check(g.snd.current_slot==8 and g.snd.now().path==master,"boss music")
	g._sound("boss")
	check(not g.snd.now().loading,"boss phase does not restart track")
	g._pause()
	g._act("suspend")
	g._act("continue")
	g.fight.set_process(false)
	check(g.snd.current_slot==8 and g.fight.boss_started,"resume directly to boss")
	g.fight.boss_down=true
	g._process(.01)
	check(g.snd.current_slot==7,"end boss")
	g._title()
	check(g.snd.current_slot==0,"title music")
	var fixture=ProjectSettings.globalize_path("user://old_test_040.json")
	if FileAccess.file_exists(fixture):
		g.save.path=fixture
		g.save.read()
		g.p=g.save.data
		var old:Dictionary=g.p.run.duplicate(true)
		g._act("continue")
		g.fight.set_process(false)
		check(g.fight.sector==old.sector and old.id==g.p.run.id and absf(g.fight.seconds-old.snapshot.seconds)<.03,"0.4.0 snapshot")
		print("0.4.0 RESUMED sector=",g.fight.sector," seconds=",g.fight.seconds)
		g._title()
	g.free()
	# The audio mixer releases finished voice instances asynchronously.
	await create_timer(.35).timeout
	print("FREQUENCY checks=",count," captures=",captures," failures=",errors)
	quit(1 if errors else 0)

