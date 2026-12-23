extends SceneTree
## Movie Maker demo, scripted player inputs on the actual combat canvas.
## Run with a clean APPDATA. No campaign progress or music bindings are read.
const RATE=30
var g
var b
var folder:String
var pressed:Array=[]
var control:Dictionary
var elapsed:=0

func _initialize():
	call_deferred("demo")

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

func advance(at:Vector2,fire:=false,focus:=false):
	b.pointer=b.world_to_screen(at)
	if fire: b.input_edges[MOUSE_BUTTON_LEFT]=true
	for k in 2:
		if focus: b.input_edges[MOUSE_BUTTON_RIGHT]=true
		if b.hitstop>0:
			b.hitstop=maxf(0,b.hitstop-.5/RATE)
			b.seconds+=.5/RATE
		else:
			b._tick(.5/RATE)
			b.input_edges.clear()
	b._camera(1.0/RATE)
	while not b.pending_loot.is_empty():
		var event:Array=b.pending_loot.pop_front()
		b.emitted[event[0]]=true
		b.loot.emit(event[0],event[1])
	b.queue_redraw()
	elapsed+=1
	await process_frame

func snap(stem:String):
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(stem+".png"))!=OK:
		push_error("capture "+stem)
	print("preview ",stem," frame ",elapsed," h ",control.anim," cover ",control.cover," peek ",control.peek)

func hold(n:int):
	for i in n:
		elapsed+=1
		await process_frame

func tap(code:int):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	g._input(e)

func stage(name:String):
	keys([])
	g._act("sim/"+name)
	b=g.fight
	b.set_process(false)
	b.mouse_blocked=false
	control=b.actors[b.active]
	g.note_clock=0.

# Captions are a recording overlay only. All frames underneath use gameplay rendering.
class Tag extends Node2D:
	var desc:=""
	var title:=""
	var font:Font
	func _draw():
		if title.is_empty(): return
		var length:=maxi(282,ceili(maxf(font.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x))+40)
		draw_rect(Rect2(37,93,length,67),Color("061322e8"))
		draw_rect(Rect2(37,93,4,67),Color("7cebcd"))
		draw_string(font,Vector2(55,118),title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("7cebcd"))
		draw_string(font,Vector2(55,144),desc,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("fcf3e3"))

var tag:=Tag.new()
func caption(title:String,info:String):
	tag.title=title
	tag.desc=info
	tag.queue_redraw()

func shoot_test(opt:int,cap:int,laser:int,frames:int,taps:Array,title:String,info:String,name:String):
	var slot:=int(opt>=14)
	var kits:Array=b.profile.sockets
	kits[slot][0]=opt
	kits[slot][3-slot]=cap
	kits[slot][4-slot]=laser
	caption(title,info)
	for f in frames:
		var target:=Vector2(423.+sin(f*.052)*48.,200.-sin(.066*f)*14.)
		await advance(target,f in taps,true)
		if f==18: await snap(name)
		if f==taps.front(): await snap(name+"_shot")

func demo():
	folder=ProjectSettings.globalize_path("user://showcase090")
	DirAccess.make_dir_recursive_absolute(folder)
	g=load("res://main.tscn").instantiate()
	g.save.path="user://movie_090.json"
	g.snd.library.path=""
	root.add_child(g)
	tag.font=g.FACE
	tag.z_index=25
	g.add_child(tag)
	Engine.max_fps=0
	g._new()
	g.comm.reset()
	g.p.toggle_crouch=false
	g.p.binds={}
	g.p.shake=true
	g.p.shake_power=55
	g.p.scope_zoom=135
	g.p.music=2
	g.p.sounds=9
	g.snd.level(g.p)
	g.p.blood=true
	g.keyboard=true
	control={"anim":"lobby","cover":-1,"peek":false}
	g.p.owned=g.Gear.CATALOG.duplicate()
	g.p.sockets=[[2,6,9,10,13],[15,17,18,21],[],[],[]]
	g._lobby(0)
	await hold(24)
	tap(KEY_J)
	await hold(55)
	tap(KEY_J)
	tap(KEY_ESCAPE)
	g._act("settings")
	g.menu.select_tab(1)
	g.menu.row=2
	await hold(15)
	g.menu.drag="scope_zoom"
	for i in 36:
		g.menu._drag(g,Vector2(g.menu.SLIDER_X+g.menu.SLIDER_W*(1.-i/35.),225))
		await hold(1)
	g.menu._end_drag(g)
	await hold(17)
	tap(KEY_T)
	await hold(17)
	g._back()
	g._back()
	g._facility(0)
	g._act("arm/socket/1")
	await hold(48)
	await snap("mk18")
	g._act("arm/item/1")
	g._act("arm/socket/2")
	await hold(48)
	await snap("p226")
	g._back()
	g._lobby(4)
	g._facility(4)
	for t in 124:
		g.model.angle=roundi(sin(float(t)*TAU/124.)*90.)
		await hold(1)
		if t==31: await snap("down")
		if t==93: await snap("up")
	g._back()
	g._lobby(6)
	await hold(20)
	g._facility(6)
	g.drill.lead=0
	g.drill.roster=1
	await hold(23)
	stage("free")
	b.spawn_clock=120.
	b.actors[1].anchor=66.
	b.actors[1].anchor_depth=32.
	tap(KEY_I)
	await hold(43)
	g._act("run/stock/2")
	await hold(34)
	g._act("run/tab/2")
	await hold(34)
	tap(KEY_I)
	# Demonstration loadout with one reserve pistol magazine at the outset.
	# Every magazine change below goes through the regular R and G actions.
	control.mags[1].resize(1)
	await shoot_test(0,-1,-1,73,[23,39,55],"01    MK18    /    기계식","기본 총성과 총구 화염","iron")
	await shoot_test(1,11,13,80,[22,32,42,52],"02    MK18    /    레드 도트","레이저 표적 지시기와 소염기","dot")
	await shoot_test(1,12,13,65,[21,26,31,36,41],"03    MK18    /    컴펜세이터","측면 섬광과 반동 완화","comp")
	await shoot_test(2,10,13,99,[26,36,46,61,66,71,76],"04    MK18    /    ACOG","1.35배 확대와 소음기 사격음","acog")
	caption("05    MK18    /    재장전","50발 드럼 탄창  ·  옆면과 파우치 동작")
	b.input_edges[KEY_R]=true
	for t in 50: await advance(Vector2(461,224))
	b.input_edges[KEY_2]=true
	caption("06    P226    /    무장 교체","우클릭 집중 조준  ·  좌클릭 단발")
	for t in 29: await advance(Vector2(471,214))
	await shoot_test(14,-1,-1,77,[22,29,34,40,50,55,60],"07    P226    /    기계식","좌클릭할 때마다 한 발씩 발사","pistol")
	await shoot_test(15,18,21,85,[22,25,28,31,46,53,60,67],"08    P226    /    홀로그래픽","소음기와 레이저  ·  연속 클릭","holo")
	caption("09    P226    /    마지막 예비 탄창","장전한 뒤 남은 15발을 모두 사용합니다")
	b.input_edges[KEY_R]=true
	for t in 36: await advance(Vector2(459,190))
	for t in 112:
		if t==64: caption("09    P226    /    잔탄 소진","빈 총과 재장전 시도  ·  훈련 탄창은 별도 보급")
		if t==77: b.input_edges[KEY_R]=true
		await advance(Vector2(459,191+sin(t*.1)*17),t in [1,4,7,10,13,24,27,30,33,36,47,50,53,56,59,69])
		if t==93: await snap("empty")
	if control.ammo[1]!=0 or not control.mags[1].is_empty():
		push_error("Range demonstration did not end empty")
		quit(2)
		return
	caption("09    P226    /    수동 보급","G로 예비 탄창 수령 후 R로 장전")

	b.input_edges[KEY_G]=true
	for t in 10: await advance(Vector2(459,232))
	b.input_edges[KEY_R]=true
	for t in 48: await advance(Vector2(459,232))
	if control.ammo[1]!=15 or not control.mags[1].is_empty():
		push_error("Range supply check")
		quit(3)
		return
	g._back()
	g._act("sim/exit")
	g.p.tips=false
	g.sector=1
	g._begin(567)
	b=g.fight
	b.set_process(false)
	b.mouse_blocked=false
	control=b.actors[0]
	g.comm.reset()
	g.note_clock=0.
	caption("10    ALPHA 01    /    전이된 항구","이동 사격과 조준 전환")
	keys([KEY_D])
	for i in 183:
		if i==62: keys([])
		var aim:Vector2=b._origin(control)+Vector2(300,-25.)
		for enemy in b.enemies:
			if enemy.seen and enemy.hp>0 and enemy.x>control.x:
				aim=b._center(enemy)
				break
		await advance(aim,i>=67 and i%5==0,i>=47)
		if i==76: await snap("combat")
	keys([])
	print("SHOWCASE DONE  ",elapsed)
	g.set_process(false)
	for player in g.snd.get_children():
		if player is AudioStreamPlayer: player.stop()
	await process_frame
	g.free()
	await process_frame
	quit()
