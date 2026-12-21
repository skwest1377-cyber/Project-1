extends SceneTree
## Isolated, in-engine menu and session integration checks. Optional -- --capture.
const Save=preload("res://scripts/profile.gd")
var g
var errors:=0
var checks:=0

func _initialize(): call_deferred("run")

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		push_error(label)

func key(code:int):
	var e:=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=code
	root.push_input(e,true)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)

func click(x:float,y:float):
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=pressed
		e.position=Vector2(x,y)
		e.global_position=e.position
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(e,true)

func wait_ui(label:=""):
	for i in 3: await process_frame
	if label!="" and OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://"+label+".png")==OK,"capture "+label)

func run():
	g=load("res://main.tscn").instantiate()
	g.save.path="user://controls_%s.json"%str(Time.get_ticks_usec())
	g.snd.library.path=""
	root.add_child(g)
	await wait_ui()
	g._new()
	g.comm.reset()
	await wait_ui()
	key(KEY_J)
	check(g.hub.radio_open and g.screen=="lobby","lobby radio key")
	await wait_ui("Lobby_Radio")
	key(KEY_SPACE)
	check(g.snd.now().paused and not g.hub.input_edges.has(KEY_SPACE),"radio pause without jump")
	click(1033,230)
	check(not g.snd.now().paused,"radio button resumes")
	click(1100,276)
	check(g.p.music==8 and not g.radio.dragging,"lobby volume hit test")
	key(KEY_UP)
	check(g.p.music==9,"lobby keyboard volume")
	key(KEY_ESCAPE)
	check(g.screen=="lobby" and not g.hub.radio_open,"escape closes lobby panel")
	click(898,56)
	check(g.hub.radio_open,"radio button opens")
	key(KEY_J)
	check(not g.hub.radio_open,"radio key closes")
	key(KEY_ESCAPE)
	g._act("settings")
	key(KEY_E)
	await wait_ui()
	check(g.p.scope_zoom==135 and g.menu.tab==1,"default zoom")
	click(456,222)
	key(KEY_LEFT)
	check(g.p.scope_zoom==100,"zoom lower bound")
	key(KEY_RIGHT)
	check(g.p.scope_zoom==101,"zoom increment")
	key(KEY_T)
	key(KEY_RIGHT)
	check(g.p.scope_zoom==135,"reset and upper bound")
	click(549,226)
	await wait_ui("Scope_Settings")
	check(g.p.scope_zoom==120,"slider value")
	var loaded:=Save.new()
	loaded.path=g.save.path
	loaded.read()
	check(loaded.data.scope_zoom==120 and loaded.data.music==9,"settings persisted")
	g._back()
	g._back()
	g.p.owned=g.Gear.CATALOG.duplicate()
	var before:Dictionary=g.p.duplicate(true)
	g._facility(6)
	for kind in [1,2,0]:
		g.drill.launch(g,kind)
		var b=g.fight
		b.set_process(false)
		var h:Dictionary=b.actors[0]
		var original:int=h.ammo[0]
		key(KEY_I)
		check(g.screen=="bag" and b.ui_open,"range inventory opens")
		await wait_ui("Training_Bag" if kind==1 else "")
		click(807,226)
		check(g.expedition.tab==1 and g.expedition.socket==0,"inventory optic link")
		await wait_ui()
		click(916,544)
		check(b.profile.sockets[0][0]==2,"scope fitted to training rifle")
		await wait_ui("Training_Mods" if kind==1 else "")
		click(1197,98)
		check(g.expedition.tab==2,"magazine page")
		await wait_ui()
		var chosen:int=h.mags[0][1].id
		click(1100,279)
		check(h.next_mag[0]==chosen,"next magazine selected")
		await wait_ui("Training_Mags" if kind==1 else "")
		key(KEY_I)
		check(g.screen=="play" and not b.ui_open and b.stats.shots==0 and h.ammo[0]==original,"bag closes without fire")
		h.precision=true
		b._camera(.5)
		check(is_equal_approx(b.zoom,.96),"range uses saved zoom")
		b._reload(h)
		b._timers(h,2.)
		check(h.loaded_id[0]==chosen,"manual swap through bag")
		key(KEY_ESCAPE)
		key(KEY_I)
		check(g.screen=="bag" and b.process_mode==Node.PROCESS_MODE_INHERIT,"paused inventory")
		key(KEY_ESCAPE)
		check(g.screen=="play" and b.profile.sockets[0][0]==2,"keep range changes")
		g.drill.setup(g)
		check(g.p==before,"training does not change campaign")
		await wait_ui()
	g.drill.exit_range(g)
	key(KEY_J)
	g._facility(0)
	check(not g.hub.radio_open and not g.hub.ui_open,"clear lobby radio on facility entry")
	g._lobby(2)
	g.p.sockets[0][0]=2
	g._begin(196)
	var battle=g.fight
	battle.set_process(false)
	battle.actors[0].precision=true
	battle._camera(.5)
	check(is_equal_approx(battle.native_width/battle.view_width,1.2),"operation uses saved zoom")
	g._end_combat()
	g.free()
	await create_timer(.35).timeout
	print("CONTROLS QA checks=",checks," failures=",errors)
	quit(0 if errors==0 else 1)
