extends SceneTree
## Run with --headless, or -- --menu-screens to render the three supported
## test window sizes. This fixture never reads the live campaign or library.
const Save=preload("res://scripts/profile.gd")
const Keys=preload("res://scripts/keys.gd")
const BOUNDS=Rect2(0,0,1280,720)
var g
var errors:=0
var checks:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,description:String) -> void:
	checks+=1
	if not ok:
		push_error(description)
		errors+=1

func key(code:int) -> void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=code
	g._input(e)

func mouse(x:int,y:int,button:int=MOUSE_BUTTON_LEFT,pressed:bool=true) -> void:
	var e:=InputEventMouseButton.new()
	e.position=Vector2(x,y)
	e.button_index=button
	e.pressed=pressed
	g._input(e)

func tick() -> void:
	g.queue_redraw()
	for i in 2: await process_frame
	var buttons:Array=g.menu._hot_rects if g.screen=="settings" else g.buttons
	for i in buttons.size():
		var rect:Rect2=buttons[i][0]
		check(BOUNDS.encloses(rect),"clipped control "+buttons[i][1])
		for j in i:
			check(not rect.intersects(buttons[j][0]),"overlap "+buttons[i][1]+" and "+buttons[j][1])

func legacy(path:String) -> void:
	var s:=Save.new()
	var prior:=s.initial()
	prior.started=true
	prior.binds[str(KEY_Q)]=KEY_J
	for id in ["resolution","vsync","fps"]: prior.erase(id)
	s.path=path
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(prior))
	file.close()
	s.read()
	check(s.data.resolution==2 and s.data.fps==60 and s.data.vsync,"0.4.0 display settings")
	check(Keys.code(s.data,KEY_Q)==KEY_J,"pre-existing J binding retained")
	check(Keys.logical(s.data,KEY_J)==KEY_Q and Keys.logical(s.data,Keys.code(s.data,KEY_J))==KEY_J,"radio accessible")
	s.data.resolution=0
	s.data.fps=120
	s.data.vsync=false
	s.store()
	s.read()
	s.reset_campaign()
	check(s.data.resolution==0 and s.data.fps==120 and not s.data.vsync,"video settings survive save and new game")

func capture() -> void:
	if not OS.get_cmdline_user_args().has("--menu-screens") or DisplayServer.get_name()=="headless": return
	for point in [Vector2i(800,450),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=point
		for page in ["title","base_menu","pause","settings","audio","keyboard"]:
			g._show("settings" if page in ["audio","keyboard"] else page)
			if page=="audio": g.menu.select_tab(2)
			if page=="keyboard":
				g.menu.select_tab(4)
				key(KEY_END)
			await tick()
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			check(img.get_size()==point,"window size "+str(point))
			check(img.save_png("user://menu_%d_%s.png"%[point.x,page])==OK,"capture "+page)

func run() -> void:
	var path:="user://menus_"+str(Time.get_ticks_usec())+".json"
	legacy(path+".old")
	g=load("res://scripts/main.gd").new()
	g.save.path=path
	g.snd.solo_test=true
	root.add_child(g)
	await tick()
	check(g.screen=="title" and g.buttons.size()==8,"title and disabled continue")
	mouse(178,177)
	check(g.screen=="title","continue inaccessible without save")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await tick()
	check(g.screen=="settings" and g.menu.tab==0,"keyboard card navigation")
	key(KEY_END)
	key(KEY_RIGHT)
	check(g.p.fps==90 and Engine.max_fps==90,"FPS changed")
	key(KEY_T)
	check(g.p.fps==60 and Engine.max_fps==60,"FPS reset")
	key(KEY_E)
	key(KEY_LEFT)
	check(not g.p.shake,"shake toggle")
	key(KEY_DOWN)
	key(KEY_LEFT)
	check(g.p.shake_power==100,"disabled slider")
	key(KEY_E)
	await tick()
	mouse(490,142)
	mouse(641,142,MOUSE_BUTTON_LEFT,false)
	check(g.menu.drag=="" and g.p.music==10,"volume drag release outside slider")
	key(KEY_LEFT)
	check(g.p.music==9,"music changes by one")
	mouse(406,321)
	await tick()
	check(g.screen=="library","library shortcut")
	g._back()
	await tick()
	check(g.screen=="settings" and g.menu.tab==2,"back to audio")
	key(KEY_END)
	key(KEY_ENTER)
	check(g.screen=="assign","open assignment grid")
	g._back()
	await tick()
	mouse(538,49)
	key(KEY_DOWN)
	key(KEY_RIGHT)
	check(g.menu.tab==3 and g.p.text_speed==21,"game tab and text speed")
	key(KEY_E)
	key(KEY_END)
	await tick()
	check(g.menu.scroll==11 and g.menu.row==22,"scroll to radio")
	key(KEY_ENTER)
	key(KEY_R)
	check(Keys.code(g.p,KEY_J)==KEY_R and Keys.code(g.p,KEY_R)==KEY_J and not g.menu.resetting,"key capture consumes reset shortcut")
	key(KEY_T)
	check(Keys.code(g.p,KEY_J)==KEY_J and Keys.code(g.p,KEY_R)==KEY_R,"reset binding")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	check(g.menu.capture==-1 and g.screen=="settings","cancel binding")
	key(KEY_R)
	key(KEY_ESCAPE)
	check(g.p.text_speed==21,"settings reset cancelled")
	key(KEY_R)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(g.p.text_speed==20 and g.p.music==6 and g.p.shake and g.p.binds.is_empty(),"settings reset")
	key(KEY_ESCAPE)
	await tick()
	check(g.screen=="title","menu parent")
	key(KEY_ENTER)
	check(g.screen=="lobby","new game")
	key(KEY_ESCAPE)
	await tick()
	check(g.screen=="base_menu","base menu")
	mouse(663,492)
	check(g.screen=="title","main menu from base")
	await tick()
	check(g.buttons.size()==9 and g.buttons[0][1]=="continue","continue unlocked")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	await tick()
	mouse(950,482)
	check(g.screen=="quit","quit from base")
	key(KEY_ESCAPE)
	check(g.screen=="base_menu","quit cancellation returns to base")
	await capture()
	g.free()
	for suffix in ["",".bak",".old",".old.bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("MENU QA checks=",checks," failures=",errors)
	quit(1 if errors else 0)
