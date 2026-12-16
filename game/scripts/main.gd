extends Node2D
const Kit=preload("res://scripts/kit.gd")
const Actors=preload("res://scripts/actors.gd")
const Battle=preload("res://scripts/battle.gd")
const Stage=preload("res://scripts/stage.gd")
const Save=preload("res://scripts/profile.gd")
const Sound=preload("res://scripts/music.gd")
const FACE=preload("res://fonts/GothicA1-SemiBold.ttf")
const HEAD=preload("res://fonts/BlackHanSans-Regular.ttf")
const COVER=preload("res://art/cover.png")
const VERSION="0.4.0"
const PORTRAITS=[
	[preload("res://art/heroes/Bradley_idle_96.png"),preload("res://art/heroes/Bradley_blink_96.png")],
	[preload("res://art/heroes/Hikari_idle_96.png"),preload("res://art/heroes/Hikari_blink_96.png")]]
const PORTRAIT_OPEN=[3.150,2.410]
const PORTRAIT_CLOSED=[0.105,0.115]
const MAP=preload("res://art/map.png")
const CREST=preload("res://art/crest.svg")
const INK=Color("081527")
const DARK=Color("0d2037")
const LITE=Color("19334d")
const BORDER=Color("44647e")
const SOFT=Color("a8c2d6")
const WHITE=Color("fff5df")
const GOLD=Color("ffbe5f")
const CYAN=Color("76e6dc")
const RED=Color("ff8979")
const FULL=Rect2(0,0,1280,720)
const Atlas=preload("res://scripts/atlas.gd")
const AREAS=Atlas.AREAS
const GOALS=Atlas.GOALS
const CODES=Atlas.CODES
var operations=preload("res://scripts/operations.gd").new()
var comm=preload("res://scripts/dialogue.gd").new()
const LIVE=["play","bag","cards"]
var checkpoint_pending:=false
const SPOTS=[55,160,265,375,480,585]
const FACILITIES=["장비대","보급관","게임 시작","작전 지도","개인 숙소","기록실"]
const FAC_KEYS=["loadout","shop","launch","map","style","info"]
const GEAR=["MK18","SIG SAUER P226","Ontario MK3 나이프","롱소드","브로드 단검","빙결석"]
const SLOT=["주무장","보조무장","근접무장","주무장","보조무장","지원 도구"]
const NAMES=["브래들리 메이슨","히카리"]
const PALETTES=[["사막 모래","해양 위장","설원 위장"],["왕실 남색","진홍 장미","비취 기사"]]
const HUES=[[Color("c3a276"),Color("7f9eb1"),Color("e5e4ed")],[Color("5266bf"),Color("d34055"),Color("3fc9ae")]]
const TOOLS=["UN 회복 지원","왕국 보호막","빙결석"]
const TOOL_DESC=["생존한 두 대원의 체력을 최대 65 회복합니다.","7초간 두 대원을 보호합니다.","5초간 악마를 얼리고 투사체를 제거합니다."]
const Keys=preload("res://scripts/keys.gd")
const Run=preload("res://scripts/expedition.gd")
const Gear=preload("res://scripts/equipment.gd")
var arm=preload("res://scripts/armory.gd").new()
var expedition=preload("res://scripts/expedition_ui.gd").new()
var listening:=-1
var save=Save.new()
var p:Dictionary
var snd=Sound.new()
var view=SubViewport.new()
var scenery=Stage.new()
var bg=TextureRect.new()
var fight
var screen:="title"
var previous:="title"
var at_base:=false
var current_env:=-1
var time:=0.0
var age:=0.0
var focus:=0
var buttons:Array=[]
var keyboard:=true
var hover:=""
var note:=""
var note_clock:=0.0
var station:=2
var location:=265.0
var ally_x:=213.0
var lead:=0
var direction:=1
var walking:=false
var target:=-1
var pick:=0
var sector:=1
var map_mode:=false
var settled:=false
var result:={}
var testing:=false
var qa_script
var info_tab:=0
var codex_page:=0
var hover_mouse:=-1

var pad=preload("res://scripts/touch_pad.gd").new()
var auto_touch:=false

func _detect_touch() -> bool:
	if OS.has_feature("web"):
		# A touch-capable laptop with a primary mouse should keep desktop controls.
		return OS.has_feature("web_android") or OS.has_feature("web_ios") or JavaScriptBridge.eval("navigator.maxTouchPoints > 0 && window.matchMedia('(pointer: coarse)').matches")==true
	return OS.has_feature("mobile")

func touch_enabled() -> bool:
	return auto_touch if p.get("control_mode",0)==0 else p.control_mode==2

func _ready() -> void:
	pad.pressed.connect(_pad_pressed)
	auto_touch=_detect_touch()
	testing=OS.get_cmdline_user_args().has("--verify")
	Engine.max_fps=60
	if not OS.has_feature("web"): get_window().min_size=Vector2i(800,450)
	get_window().title="태평양의 균열   |   PACIFIC RIFT    •    ALPHA "+VERSION+"    •    전선 보급"
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if testing: save.path="user://verification_04.json"
	save.read()
	p=save.data
	if testing:
		p=save.initial()
		save.data=p
		save.valid=false
		snd.solo_test=true
	if save.migrated:
		_message("0.%d 기록 이전 완료   /   회수 자금 %d C"%[save.from_version,save.refund])
		note_clock=6
	add_child(snd)
	snd.level(p)
	snd.track("haven")
	if p.fullscreen: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	view.size=Vector2i(640,360)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)
	view.add_child(scenery)
	bg.texture=view.get_texture()
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.size=Vector2(1280,720)
	bg.z_index=-4
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bg.visible=false
	add_child(bg)
	if testing:
		qa_script=load("res://scripts/verify.gd").new()
		add_child(qa_script)
		qa_script.call_deferred("run",self)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: pad.clear()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and screen in LIVE and not testing:
		_pause()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and screen in LIVE: _checkpoint()

func _env(zone:int) -> void:
	snd.environment(zone)
	view.size=Vector2i(768,432) if zone>0 else Vector2i(640,360)
	bg.visible=zone>=0
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if zone>=0 else SubViewport.UPDATE_DISABLED
	if zone>=0 and zone!=current_env:
		scenery.setup(zone)
		current_env=zone
	if zone>=0: scenery.camera_view(0,0,640)

func _show(next:String) -> void:
	pad.clear()
	screen=next
	if next=="play": fight.pad=pad if touch_enabled() else null
	age=0
	focus=0
	keyboard=true
	hover=""
	hover_mouse=-1
	note_clock=0
	buttons.clear()
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if screen=="play" else Input.MOUSE_MODE_VISIBLE
	queue_redraw()

func _message(s:String) -> void:
	note=s
	note_clock=2.4

func _title() -> void:
	_end_combat()
	_env(-1)
	at_base=false
	snd.track("haven")
	_show("title")

func _new() -> void:
	save.reset_campaign()
	p=save.data
	lead=0
	sector=1
	_lobby(2)
	comm.script(Atlas.INTRO[0])
	p.seen[0]=true
	save.store()

func _lobby(index:int=-1) -> void:
	_end_combat()
	_env(0)
	snd.track("haven")
	at_base=true
	if index>=0:
		location=SPOTS[index]
		station=index
		ally_x=location+(-54 if location>=105 else 54)
		direction=1
	target=-1
	walking=false
	sector=p.mark
	_show("lobby")

func _dispatch() -> void:
	if sector>p.cleared+1: return
	p.mark=sector
	save.store()
	_env(sector)
	at_base=false
	_show("brief")

func _begin(seed_value:int=0) -> void:
	_end_combat()
	var fresh=p.run.is_empty()
	if fresh:
		if sector>p.cleared+1: return
		p.run=Run.create(sector,lead,seed_value)
		p.seen[sector]=true
		save.store()
	sector=p.run.sector
	lead=p.run.lead
	_env(sector)
	settled=false
	at_base=false
	snd.track("frontier" if sector>=4 else "march")
	fight=Battle.new()
	fight.scale=Vector2(2,2)
	fight.z_index=-2
	fight.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(fight)
	fight.camera_view.connect(scenery.camera_view)
	fight.finished.connect(_settle)
	fight.loot.connect(_loot)
	fight.speak.connect(comm.enqueue)
	fight.sound.connect(_sound)
	comm.log_lines=p.run.get("logs",[]).duplicate(true)
	if fresh or comm.log_lines.is_empty(): comm.script(Atlas.INTRO[sector])
	else: comm.enqueue(lead,"복귀 완료. 작전을 재개한다." if not lead else "다시 시작해요, 상사님.")
	fight.start(sector,Run.config(p),FACE)
	fight.consume_ui_click()
	_show("play")

func _loot(id:String,kind:String)->void:
	if settled or p.run.is_empty(): return
	var msg=Run.grant(p.run,id,kind)
	if not msg.is_empty():
		_message(msg)
		snd.cue("loot")
		fight.profile.run=p.run.duplicate(true)
	if not checkpoint_pending:
		checkpoint_pending=true
		_checkpoint.call_deferred()

func _checkpoint() -> void:
	checkpoint_pending=false
	if settled or p.run.is_empty() or not is_instance_valid(fight) or fight.delay>0: return
	p.run.snapshot=fight.snapshot()
	save.store()

func _sound(what:String) -> void:
	if what=="boss": snd.track("crown" if sector>=4 else "abyss")
	snd.cue(what)

func _end_combat() -> void:
	comm.reset()
	snd.cue("reload_cancel")
	if is_instance_valid(fight):
		fight.visible=false
		fight.process_mode=Node.PROCESS_MODE_DISABLED
		fight.queue_free()
		fight=null

func _settle(won:bool,kills:int,elapsed:float) -> void:
	if settled or p.run.is_empty(): return
	var receipt=Run.settle(p,won,fight.extracted,kills,elapsed)
	if receipt.is_empty(): return
	settled=true
	fight.process_mode=Node.PROCESS_MODE_DISABLED
	fight.queue_redraw()
	result=receipt
	result.stats=fight.stats.duplicate()
	save.store()
	snd.cue("win" if won else "down")
	snd.track("haven")
	comm.reset()
	snd.cue("reload_cancel")
	if won and result.first and sector in [3,14]:
		comm.script(Atlas.OUTRO[1 if sector==14 else 0])
		_show("ending")
	else: _show("result")

func _pause() -> void:
	if not is_instance_valid(fight) or settled or fight.delay>0: return
	_checkpoint()
	fight.process_mode=Node.PROCESS_MODE_DISABLED
	_show("pause")

func _resume() -> void:
	fight.ui_open=false
	fight.consume_ui_click()
	fight.update_config(Run.config(p))
	fight.process_mode=Node.PROCESS_MODE_INHERIT
	_show("play")

func _facility(i:int) -> void:
	station=i
	if i in [2,3]:
		sector=p.mark
		map_mode=i==3
		operations.op=1 if sector>3 else 0
		_show("world")
	elif i==5:
		info_tab=0
		previous="lobby"
		_show("info")
	else:
		pick=lead
		_show(FAC_KEYS[i])
		if i in [0,1]: arm.open(self)

func _back() -> void:
	match screen:
		"bag","cards": _resume()
		"abort","history": _show("pause")
		"world": _lobby()
		"map": _show("world")
		"extra": _show("settings")
		"loadout","shop":
			if not arm.back(self): _lobby()
		"bindings":
			listening=-1
			_show("settings")
		"title": _show("quit")
		"reset","quit": _show("title")
		"settings","info": _show(previous)
		"play": _pause()
		"pause": _resume()
		"ending": _show("result")
		"result": _lobby(2 if result.won else 0)
		"lobby":
			previous="lobby"
			_show("settings")
		"brief":
			_env(0)
			at_base=true
			map_mode=false
			_show("map")
		_: _lobby()

func _act(id:String) -> void:
	if id.is_empty(): return
	snd.cue("click")
	if id.begins_with("arm/"):
		arm.action(self,id)
		return
	if id.begins_with("run/"):
		expedition.action(self,id)
		return
	var arg:=int(id.get_slice("/",1))
	match id.get_slice("/",0):
		"back": _back()
		"new":
			if save.valid: _show("reset")
			else: _new()
		"confirm": _new()
		"continue":
			if p.run.is_empty(): _lobby(2)
			else: _begin()
		"suspend":
			_checkpoint()
			if save.problem: _message("저장하지 못했습니다.")
			else: _title()
		"op": operations.select(self,arg)
		"history":
			comm.page=0
			_show("history")
		"log": comm.page+=arg
		"extra": _show("extra")
		"voices","text_speed","shake_power":
			var k=id.get_slice("/",0)
			p[k]=clampi(p[k]+arg,10 if k=="text_speed" else 0,{"voices":10,"text_speed":40,"shake_power":150}[k])
			snd.level(p)
			save.store()
			if k=="voices": snd.say(p.voices%2,p.voices)
		"bindings":
			listening=-1
			_show("bindings")
		"listen": listening=arg
		"restore":
			p.binds={}
			listening=-1
			save.store()
		"title": _title()
		"settings":
			previous=screen
			_show("settings")
		"guide":
			previous=screen
			info_tab=1
			_show("info")
		"exit": _show("quit")
		"quit": get_tree().quit()
		"next": comm.next()
		"skip": _show("result")
		"walk": target=arg
		"station": _facility(station)
		"hero": pick=arg
		"info":
			info_tab=arg
			codex_page=0
		"codex": codex_page=posmod(codex_page+arg,4)
		"palette":
			p.colors[pick]=arg
			save.store()
			_message("외형 적용 완료   /   "+PALETTES[pick][arg])
		"area":
			if arg>p.cleared+1: _message("잠김   /   %02d  %s 클리어 필요"%[arg-1,AREAS[arg-2]])
			else: sector=arg
		"select":
			if map_mode:
				p.mark=sector
				save.store()
				_lobby()
				_message("출격지 지정 완료   /   게임 시작 게이트로 이동하세요.")
			else: _dispatch()
		"start": _begin()
		"return": _lobby(2 if arg==2 else 0)
		"resume": _resume()
		"volume","music":
			var key="sounds" if id.begins_with("volume") else "music"
			p[key]=clampi(p[key]+arg,0,10)
			snd.level(p)
			save.store()
		"controls":
			if arg==0: auto_touch=auto_touch or _detect_touch()
			p.control_mode=arg
			save.store()
		"shake","toggle_crouch","flash","impact","tips":
			p[id]=not p[id]
			save.store()
		"fullscreen":
			p.fullscreen=not p.fullscreen
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if p.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
			save.store()

func _pad_pressed(key:int) -> void:
	if screen=="play" and key not in [KEY_I,KEY_G,KEY_ESCAPE]:
		fight.pad_press(key)
		return
	var event:=InputEventKey.new()
	event.physical_keycode=Keys.code(p,key)
	event.pressed=true
	_input(event)

func _input(e:InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		# Some browsers report a fine pointer even on touch screens.
		if e is InputEventScreenTouch and e.pressed and not e.canceled:
			auto_touch=true
			if screen=="play" and touch_enabled(): fight.pad=pad
		if touch_enabled() and screen in ["play","lobby"] and pad.handle(e,screen=="play"):
			return
		# Route menu taps once, without creating a global held mouse button.
		if e is InputEventScreenTouch and e.pressed and not e.canceled and screen!="play":
			var click:=InputEventMouseButton.new()
			click.position=e.position
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=true
			_input(click)
		return
	if e is InputEventMouseMotion:
		keyboard=false
		if screen=="title" and not buttons.any(func(b): return b[0].has_point(get_local_mouse_position())):
			keyboard=true
		return
	if e is InputEventMouseButton and e.pressed and screen!="play":
		get_viewport().set_input_as_handled()
		if e.button_index==MOUSE_BUTTON_LEFT:
			var mouse=make_input_local(e).position
			for i in range(buttons.size()-1,-1,-1):
				if buttons[i][0].has_point(mouse):
					_act(buttons[i][1])
					if screen=="play" and is_instance_valid(fight): fight.mouse_blocked=true
					return
			if screen=="ending": _act("next")
			elif screen=="lobby" and mouse.y>=246 and mouse.y<611:
				target=_nearest(mouse.x/2.0)
		return
	if not (e is InputEventKey and e.pressed and not e.echo): return
	var k=e.physical_keycode if e.physical_keycode else e.keycode
	if screen=="bindings" and listening>=0:
		if k==KEY_ESCAPE: listening=-1
		elif Keys.bind_key(p,Keys.CODES[listening],k):
			listening=-1
			save.store()
			_message("조작키를 변경했습니다.")
		else: _message("사용할 수 없는 키입니다. 다른 키를 눌러 주세요.")
		return
	if k==KEY_ESCAPE:
		if screen!="play" or fight.delay<=0: _back()
		return
	if k==KEY_F11:
		_act("fullscreen")
		return
	if screen in LIVE:
		var key=Keys.logical(p,k)
		if key in [KEY_I,KEY_G]:
			var page="bag" if key==KEY_I else "cards"
			if screen==page: _resume()
			else: expedition.open(self,page)
			return
		if screen=="play": return
		if key in [KEY_A,KEY_D]: return
	if screen=="info" and info_tab==2 and k in [KEY_LEFT,KEY_RIGHT]:
		_act("codex/1" if k==KEY_RIGHT else "codex/-1")
		return
	if screen=="world":
		if k in [KEY_A,KEY_LEFT,KEY_RIGHT,KEY_D,KEY_TAB,KEY_UP,KEY_DOWN]: operations.op=1-operations.op
		elif k in [KEY_ENTER,KEY_SPACE]: operations.select(self,operations.op)
		return
	if screen=="lobby":
		k=Keys.logical(p,k)
		match k:
			KEY_TAB:
				lead=1-lead
				snd.cue("swap")
			KEY_ENTER,KEY_W,KEY_SPACE: _facility(station)
			KEY_M: _facility(3)
			KEY_I: _facility(0)
			KEY_H: _act("guide")
		return
	if screen=="map":
		if k in [KEY_LEFT,KEY_A,KEY_UP,KEY_W,KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S]:
			sector=clampi(sector+(1 if k in [KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S] else -1),4 if operations.op else 1,mini(14 if operations.op else 3,p.cleared+1))
			snd.cue("click")
		elif k in [KEY_1,KEY_2,KEY_3]: _act("area/"+str(k-KEY_1+(4 if operations.op else 1)))
		elif k in [KEY_ENTER,KEY_SPACE]: _act("select")
		return
	if screen=="ending" and k in [KEY_ENTER,KEY_SPACE]:
		_act("next")
		return
	if buttons.size()==0: return
	if k in [KEY_UP,KEY_W,KEY_LEFT,KEY_A,KEY_DOWN,KEY_D,KEY_RIGHT,KEY_S,KEY_TAB]:
		var step=-1 if k in [KEY_UP,KEY_W,KEY_LEFT,KEY_A] else 1
		focus=posmod(focus+step,buttons.size())
		keyboard=true
		snd.cue("click")
	elif k in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:
		_act(buttons[clampi(focus,0,buttons.size()-1)][1])

func _nearest(x:float) -> int:
	var best:=0
	for i in 6:
		if absf(x-SPOTS[i])<absf(x-SPOTS[best]): best=i
	return best

func _process(dt:float) -> void:
	time+=dt
	age+=dt
	if screen=="cards" and fight.station!=p.run.get("station",-1): _resume()
	note_clock=maxf(note_clock-dt,0.0)
	if screen=="lobby":
		var axis=int(pad.held.has(KEY_D) or Keys.held(p,KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(pad.held.has(KEY_A) or Keys.held(p,KEY_A) or Input.is_key_pressed(KEY_LEFT))
		if axis!=0: target=-1
		if target>=0:
			axis=signi(roundi(SPOTS[target]-location))
			if absf(location-SPOTS[target])<=dt*175+1:
				location=SPOTS[target]
				var i=target
				target=-1
				_facility(i)
				return
		walking=axis!=0
		if walking: direction=axis
		location=clampf(location+axis*dt*175,34,606)
		station=_nearest(location)
		var goal=location-direction*56.0
		if goal<31 or goal>609: goal=location+direction*56.0
		ally_x=move_toward(ally_x,goal,dt*225)
	if screen in LIVE or screen in ["ending","lobby"]:
		comm.update(self,dt)
		if screen=="ending":
			if is_instance_valid(fight): fight.queue_redraw()
			if not comm.active(): _show("result")
	queue_redraw()

# The game canvas is pixel aligned. The typography stays at window resolution.
func _rect(x:float,y:float,w:float,h:float,c:Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _txt(x:float,y:float,s:String,sz:int=20,col:Color=WHITE,bold:bool=false,width:float=0,align:int=0) -> void:
	var font=HEAD if bold else FACE
	var size=sz
	if width>0:
		while size>10 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
			size-=1
	var baseline=y+font.get_ascent(size)
	var xx=x
	if align and width>0:
		var extra=width-font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		xx+=extra/2 if align==1 else extra
	draw_string(font,Vector2(roundf(xx),roundf(baseline)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func _slab(r:Rect2,c:Color,edge:Color=Color.TRANSPARENT,cut:float=10) -> void:
	var x=r.position.x
	var y=r.position.y
	var w=r.size.x
	var h=r.size.y
	var pts=PackedVector2Array([Vector2(x+cut,y),Vector2(x+w,y),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h),Vector2(x,y+cut)])
	draw_colored_polygon(pts,c)
	if edge.a>0:
		pts.push_back(pts[0])
		draw_polyline(pts,edge,1.6)

func _hit(r:Rect2,id:String,can_focus:=true) -> bool:
	var over=r.has_point(get_local_mouse_position())
	var idx=buttons.size()
	buttons.append([r,id])
	if over and not keyboard:
		hover=id
		focus=idx
	return (over and not keyboard) or (keyboard and idx==focus and can_focus)

func _btn(x:float,y:float,w:float,h:float,s:String,id:String,style:int=0,sz:int=21) -> void:
	var r=Rect2(x,y,w,h)
	var hot=_hit(r,id)
	var bright=(style==1 or (hot and style!=2))
	var fill=Color("ffe1a2") if hot and style==1 else (GOLD if bright else (Color("21465b") if style==3 else Color("10253cec")))
	var ink=INK if bright else (SOFT if style==2 else (CYAN if style==3 else WHITE))
	_slab(r,fill,GOLD if hot else (CYAN if style==3 else BORDER),8)
	_txt(x+8,y+(h-sz)*.5+1,s,sz,ink,true,w-16,1)
	if hot:
		_rect(x+4,y+h*.5-6,3,12,INK if bright else GOLD)
		_rect(x+w-7,y+h*.5-6,3,12,INK if bright else GOLD)

func _image(tex:Texture2D,area:Rect2,source:Rect2) -> void:
	var sz=tex.get_size()
	draw_texture_rect_region(tex,area,Rect2(source.position*sz,source.size*sz))

func _portrait(id:int,r:Rect2) -> void:
	var open:float=PORTRAIT_OPEN[id]
	var blink=fposmod(time,open+PORTRAIT_CLOSED[id])>=open and comm.who!=id
	draw_rect(r,DARK)
	draw_texture_rect(PORTRAITS[id][int(blink)],r,false)
	draw_rect(r,GOLD if id==1 else CYAN,false,2)

func _fade(x:float,y:float,w:float,h:float,a:float,b:float,horiz:=true) -> void:
	var pts=PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	var c=Color(.01,.035,.094,a)
	var d=Color(.01,.035,.094,b)
	draw_polygon(pts,PackedColorArray([c,d,d,c] if horiz else [c,c,d,d]))

func _title_bg() -> void:
	draw_texture_rect(COVER,FULL,false)
	_fade(0,0,625,720,.67,.0)
	_fade(0,400,1280,320,0,.62,false)
	# Broken, moving reflections on the left side of the bay.
	for j in 38:
		var water_alpha=.16*(1+sin(time*2.4+j*17.3))
		var wave_x=roundf(357+51*sin(j*17.9)+10*sin(time*1.5+j*9))
		var yy=602+2*(j*13%45)
		if yy<=655 or wave_x<361:
			_rect(wave_x,yy,3+j%10,2,Color(1,.71,.49,water_alpha))
	for i in 54:
		var xx=fposmod(i*401.49+time*(8+i%17),1290)
		var yy=fposmod(i*i*17.3-time*(12+i%23),725)
		var c=Color(1,.66,.29,.31+.26*sin(time*2+i))
		_rect(roundf(xx),roundf(yy),2+(i%4),2,c)

func _title_screen() -> void:
	_title_bg()
	_rect(67,81,38,3,GOLD)
	_txt(118,71,"P A C I F I C    /    R I F T",19,GOLD)
	_txt(62,121,"태평양의",88,Color("071224"),true)
	_txt(62,115,"태평양의",88,WHITE,true)
	_txt(62,212,"균열",120,Color("071224"),true)
	_txt(62,205,"균열",120,GOLD,true)
	_txt(70,342,"작전명   전선 보급    /    "+VERSION,22,CYAN,true)
	_rect(274,267,145,2,Color("ffbf6099"))
	for i in 3:
		draw_line(Vector2(275+i*11,275),Vector2(287+i*11,259),GOLD,3)
	var row=0
	var entries=[["새 게임","new"],["설정","settings"],["종료","exit"]]
	if save.valid: entries.push_front(["이어하기" if p.run.is_empty() else "원정 재개","continue"])
	var by=410 if save.valid else 438
	for entry in entries:
		var y=by+row*54
		var hot=_hit(Rect2(68,y,262,47),entry[1])
		if hot:
			_slab(Rect2(68,y,256,47),GOLD)
			_txt(281,y+9,">",25,INK,true)
		else:
			_rect(69,y+10,3,27,Color("dbc8a1"))
			_fade(70,y,225,47,.8,0)
		_txt(91,y+10,entry[0],26,INK if hot else WHITE,true)
		row+=1
	_txt(68,663,"ENTER   선택       ↑ ↓   이동",16,WHITE)
	_txt(916,663,"PACIFIC RIFT     /     ALPHA   "+VERSION,16,WHITE,false,300,2)

func _status() -> void:
	_slab(Rect2(1007,28,228,57),Color("081527ed"),BORDER)
	_txt(1032,46,"작전 자금",17,SOFT)
	_txt(1121,43,"%s  C"%p.money,23,GOLD,true,90,2)

func _lobby_screen() -> void:
	_fade(0,0,1280,160,.9,0,false)
	draw_texture_rect(CREST,Rect2(38,29,64,64),false)
	_txt(118,30,"연합 작전기지",31,WHITE,true)
	_txt(120,69,"UN    /    왕국 연합군     •     전방 거점",16,CYAN)
	_status()
	var goal_x=location-direction*56.0
	for h in [1-lead,lead]:
		var x=location if h==lead else ally_x
		var anim="run" if (walking if h==lead else absf(goal_x-ally_x)>2 and walking) else "idle"
		var face=direction if h==lead else (1 if location>ally_x else -1)
		var aim=Vector2(face,0)
		if h==lead:
			aim=(get_local_mouse_position()-Vector2(roundf(x)*2,489)).normalized()
			face=-1 if aim.x<0 else 1
		Actors.draw(self,["brad","hikari"][h],Vector2(roundf(x)*2,568),face,anim,time,p.colors[h],2.0,-1.0,{"speaking":comm.who==h,"aim":aim,"sockets":p.sockets,"slot":0 if h==0 else 3})
	for i in 6:
		var x=SPOTS[i]*2
		var hot=_hit(Rect2(x-88,275,176,90),"walk/"+str(i),false)
		var onspot=i==station
		var color=GOLD if i==2 else (CYAN if onspot or hot else WHITE)
		var y=296 if not onspot else 273+int(sin(time*3)*4)
		var r=Rect2(x-80,y,160,47)
		_slab(r,color if onspot else Color("07162aeb"),color if hot or onspot or i==2 else BORDER,7)
		_txt(x-77,y+12,(Keys.label(p,KEY_W)+"   " if onspot and not touch_enabled() else "")+FACILITIES[i],22,INK if onspot else color,true,154,1)
		if onspot:
			draw_colored_polygon(PackedVector2Array([Vector2(x-9,y+53),Vector2(x+9,y+53),Vector2(x,y+63)]),color)
		else: _rect(x-1,y+47,2,18,color)
	_fade(0,566,1280,50,0,.9,false)
	_rect(0,614,1280,106,INK)
	_rect(0,614,1280,2,BORDER)
	_portrait(lead,Rect2(30,627,78,78))
	_txt(125,636,NAMES[lead],23,WHITE,true)
	if touch_enabled():
		_txt(125,671,"선발 대원",16,CYAN)
	else:
		_txt(125,671,Keys.label(p,KEY_TAB)+"   선발 교대",16,CYAN)
		_txt(348,635,"%s / %s  이동      %s  이용      M  지도      %s  장비"%[Keys.label(p,KEY_A),Keys.label(p,KEY_D),Keys.label(p,KEY_W),Keys.label(p,KEY_I)],18,WHITE,false,540)
		_txt(348,671,"표지판을 클릭해 이동     /     지원    "+TOOLS[p.support],16,SOFT)
	_btn(918,641,145,50,"조작법" if touch_enabled() else "H   조작법","guide",0,18)
	_btn(1075,641,171,50,"설정" if touch_enabled() else "ESC   설정","settings",0,18)

func _map_screen() -> void:
	if operations.op:
		operations.us(self)
		return
	draw_texture_rect(MAP,FULL,false)
	_fade(0,0,650,175,.86,0,true)
	_fade(0,380,1280,210,0,.87,false)
	_rect(0,567,1280,153,Color("081527fa"))
	_rect(0,567,1280,2,GOLD)
	_txt(43,32,"작전 지도" if map_mode else "출격 구역 선택",39,WHITE,true)
	_txt(46,83,"A L P H A      /      해방   %d  ·  3"%mini(3,p.cleared),17,CYAN)
	var pts=[Vector2(239,464),Vector2(646,297),Vector2(1026,164)]
	for i in 2:
		draw_dashed_line(pts[i],pts[i+1],INK,7,11)
		draw_dashed_line(pts[i],pts[i+1],GOLD if p.cleared>i else SOFT,3,11)
	for i in 3:
		var pt=pts[i]
		var locked=p.cleared<i
		var sel=i+1==sector
		var r=Rect2(pt.x-116,pt.y-90,232,133)
		var hot=_hit(r,"area/"+str(i+1),false)
		var col=GOLD if sel else (CYAN if i<p.cleared else SOFT)
		if sel:
			draw_arc(pt,34+sin(time*4)*4,0,TAU,48,col,2)
		draw_circle(pt,26,INK)
		draw_arc(pt,25,0,TAU,48,col,3)
		_txt(pt.x-24,pt.y-11,"%02d"%(i+1),24,col,true,48,1)
		_slab(Rect2(pt.x-109,pt.y-87,218,48),col if sel else Color("081527f0"),GOLD if hot else col)
		var status=("  /  잠금" if locked else ("  /  완료" if i<p.cleared else ""))
		_txt(pt.x-102,pt.y-74,AREAS[i]+status,22,INK if sel else col,true,204,1)
	var i=sector-1
	_txt(45,590,"0%d    /    %s"%[sector,CODES[i]],17,GOLD)
	_txt(46,619,AREAS[i],36,WHITE,true)
	_txt(46,668,GOALS[i],19,WHITE,false,696)
	var danger=["낮음","보통","높음"][i]
	var prize=75 if sector<=p.cleared else 150
	_txt(710,609,"위험도     "+danger,18,[CYAN,GOLD,RED][i])
	_txt(710,641,"완료 보너스   %d C"%prize,18,WHITE)
	_txt(710,674,"최단        "+(_clock(p.best[i]) if p.best[i] else "--:--"),15,SOFT)
	_btn(940,606,292,72,"목적지 지정" if map_mode else "출격 준비     >", "select",1,27)
	_btn(1100,24,136,46,"ESC   세계 지도","back",0,17)
	_txt(950,687,"← →  구역 변경    /    ENTER  선택",15,SOFT)

func _brief() -> void:
	_rect(0,0,1280,720,Color("050e20b8"))
	_slab(Rect2(139,92,1002,536),Color("09192df9"),BORDER,19)
	_rect(140,131,5,73,GOLD)
	_txt(195,132,Atlas.operation(sector)+"    /    "+Atlas.code(sector)+"    ·    "+CODES[sector-1],19,GOLD)
	_txt(193,167,AREAS[sector-1],48,WHITE,true)
	_txt(195,244,GOALS[sector-1],24,WHITE,false,886)
	_txt(195,292,"위협 개체     "+Atlas.BOSSES[sector-1]+"       /       연합 지원     "+TOOLS[p.support],20,CYAN,false,886)
	_rect(195,349,884,1,BORDER)
	var controls=["수송진에서 %s 1초   ·   20초 방어 후 철수   /   이동 중 이전 지역으로 복귀 가능"%_key(KEY_W),"%s   실시간 가방      %s   특성 선택      %s   엄폐      %s   넘기      %s   교대"%[_key(KEY_I),_key(KEY_G),_key(KEY_CTRL),_key(KEY_SPACE),_key(KEY_TAB)],"보급지 5곳에서 탄창과 부품을 받으세요. 가방을 열어도 전투는 계속됩니다."]
	if touch_enabled():
		controls[0]="수송진에서 이용 1초   ·   20초 방어 후 철수   /   쓰러진 동료 옆에서 이용 2초"
		controls[1]="화면을 눌러 공격하고 드래그로 조준하세요. 더보기에서 장비와 동료 명령을 선택하세요."
	for i in 3: _txt(195,374+i*39,controls[i],20,WHITE,false,884)
	_txt(406,540,"선발   /   "+NAMES[lead],17,SOFT)
	_btn(762,518,317,65,"작전 개시    >", "start",1,26)
	_btn(195,523,181,55,"구역 변경","back")

func _ending()->void:
	_txt(280,42,"OPERATION   "+Atlas.operation(sector)+"      /      작전 완료",28,GOLD,true,720,1)
	_btn(1030,635,200,50,"결과 보기   ESC","skip",3,18)

func _clock(t:float) -> String:
	return "%02d:%02d"%[int(t)/60,int(t)%60]

func _frame(title:String,tag:String) -> void:
	if not bg.visible: _title_bg()
	_rect(0,0,1280,720,Color("030914ad"))
	_slab(Rect2(65,43,1150,635),Color("081629fa"),BORDER,20)
	_rect(66,88,5,74,GOLD)
	_txt(108,78,tag,16,GOLD)
	_txt(106,108,title,39,WHITE,true)
	_rect(108,166,1064,2,LITE)
	_txt(873,114,"보유 자금",19,SOFT)
	_txt(1001,109,"%s  C"%p.money,28,GOLD,true,166,2)

func _closebar() -> void:
	_rect(108,587,1064,1,BORDER)
	_txt(110,615,"↑ ↓  이동       ENTER  선택       ESC  돌아가기",17,SOFT)
	_btn(1001,601,169,51,"돌아가기","back",0,19)

func _headers() -> void:
	for i in 2:
		_btn(109+i*200,189,187,47,NAMES[i],"hero/"+str(i),3 if pick==i else 0,19)

func _style() -> void:
	_frame("개인 숙소","05    /    UNIFORM")
	_headers()
	_rect(109,254,447,309,DARK)
	for i in 7: _rect(110,260+43*i,445,1,Color("203750"))
	draw_circle(Vector2(333,410),134,Color("244059"))
	draw_arc(Vector2(333,410),144,0,TAU,64,BORDER,2)
	Actors.draw(self,["brad","hikari"][pick],Vector2(326,540),1,"idle",time,p.colors[pick],3.0)
	_txt(638,215,"복장 색상",26,WHITE,true)
	_txt(638,254,"선택 즉시 기지와 전투에 적용됩니다.",17,SOFT)
	for i in 3:
		var y=307+79*i
		var r=Rect2(632,y,505,65)
		var hot=_hit(r,"palette/"+str(i))
		var marked=p.colors[pick]==i
		_slab(r,LITE if hot or marked else DARK,GOLD if hot else (CYAN if marked else BORDER))
		_rect(653,y+16,35,34,HUES[pick][i])
		_txt(710,y+20,PALETTES[pick][i],22,WHITE,true)
		if marked: _txt(1010,y+23,"착용 중",17,CYAN)
	_closebar()

func _info() -> void:
	_frame("기록실","06    /    FIELD ARCHIVE")
	for i in 5:
		_btn(109+215*i,187,201,46,["세계와 인물","조작법","악마 도감","작전 기록","원정 안내"][i],"info/"+str(i),3 if info_tab==i else 0,19)
	match info_tab:
		0:
			_txt(111,267,"태평양의 균열",27,GOLD,true)
			_txt(111,312,"원인 모를 세계 붕괴와 융합. 어제까지 바다였던 태평양 한가운데 중세 왕국의 대륙이 나타났다.",20,WHITE)
			_txt(111,351,"악마들까지 함께 넘어오자 유엔과 왕국은 동맹을 맺고 첫 합동 작전에 두 사람을 투입한다.",20,WHITE)
			for i in 2:
				var x=110+531*i
				_portrait(i,Rect2(x,422,121,121))
				_txt(x+142,434,NAMES[i],25,WHITE,true)
				_txt(x+142,479,["미국 네이비씰 소속 상사","왕국 기사단 소속 기사"][i],17,CYAN)
				_txt(x+142,511,["낯선 전장에서도 침착함을 잃지 않는다.","자신의 고향과 동료를 끝까지 지킨다."][i],17,SOFT)
		1:
			var a=[[_pair(KEY_A,KEY_D),"좌우 이동"],[_pair(KEY_SPACE,KEY_SHIFT),"점프 · 넘기  /  회피"],[_key(KEY_CTRL),"웅크리기 · 엄폐"],["좌클릭  /  우클릭","공격  /  집중 조준 · 단검"],[_key(KEY_F),"브래들리 근접  /  히카리 방어"],[_pair(KEY_1,KEY_2)+"  /  "+_key(KEY_3),"주 / 보조 / 나이프"],[_pair(KEY_R,KEY_V),"탄창 교체  /  상태 확인"],[_key(KEY_B),"공격 방식 전환"],[_key(KEY_TAB),"활성 대원 교대"],[_key(KEY_W),"시설 · 소생 2초 · 철수 요청 1초"],[_pair(KEY_Q,KEY_E),"동료 호출  /  위치 사수"],[_key(KEY_T),"지점 우선 방어 6초"],[_key(KEY_C),"연합 지원  /  원정당 1회"],[_pair(KEY_I,KEY_G),"가방 · 탄창 / 보급지 특성"],["M  /  H","기지 지도  /  조작법"],["ESC  /  F11","일시정지  /  전체 화면"]]
			for i in a.size():
				var x=109+535*int(i/8)
				var y=254+40*(i%8)
				_rect(x,y,517,36,DARK)
				_txt(x+13,y+8,a[i][0],16,GOLD,false,179)
				_txt(x+205,y+8,a[i][1],17,WHITE,false,305)
		2:
			var labels=["뿔 임프","밤날개","갑옷 악마","심연술사"]
			var desc=["빠른 돌진","공중 습격","묵직한 일격","마력탄 발사"]
			var count=4 if codex_page in [0,3] else 5
			for i in count:
				var x=109+214*i+(107 if count==4 else 0)
				var idx=(codex_page-1)*5+i
				var known=idx<=p.cleared
				var kind="boss" if codex_page else ["imp","bat","knight","mage"][i]
				var label=Atlas.BOSSES[idx] if codex_page else labels[i]
				var caption=Atlas.code(idx+1)+"   "+AREAS[idx] if codex_page else desc[i]
				_rect(x,258,201,256,DARK)
				if known:
					Actors.draw(self,kind,Vector2(x+100,416),-1,"idle",time,maxi(idx,0),1.16 if codex_page else 1.6)
				else: _txt(x,316,"?",48,BORDER,true,201,1)
				_txt(x+5,435,label if known else "미확인",20,WHITE,true,191,1)
				_txt(x+5,477,caption,16,RED if known else SOFT,false,191,1)
			_btn(109,527,165,44,"<    이전","codex/-1",0,17)
			_txt(284,537,("수호자" if codex_page else "일반 악마")+"      %d / 4"%(codex_page+1),18,CYAN,true,712,1)
			_btn(1001,527,169,44,"다음    >","codex/1",0,17)
		3:
			_txt(111,250,"누적 처치   %d      /      해방   %d · 14      /      조기 철수   %d회"%[p.kills,p.cleared,p.extracts],19,CYAN,true)
			for i in 14:
				var x=111+536*int(i/7)
				var y=284+i%7*36
				_rect(x,y,522,32,DARK)
				_txt(x+14,y+7,Atlas.code(i+1)+"     "+AREAS[i],17,WHITE if i<p.cleared+1 else SOFT,true)
				_txt(x+320,y+7,"최단     "+(_clock(p.best[i]) if p.best[i] else "--:--"),16,GOLD,false,185,2)
			_txt(111,548,"이전 기록   /   A01  %s     A02  %s     A03  %s"%[_clock(p.old_best[0]),_clock(p.old_best[1]),_clock(p.old_best[2])],15,SOFT)
			_txt(825,548,"라이선스 고지     /     LICENSES",15,SOFT)
		4:
			var steps=[
				["전선 돌파","전장의 양끝까지 오갈 수 있습니다. 목표 지점에서 임무를 수행하세요."],
				["보호 칸","%s로 가방을 열고 물품을 선택한 뒤 위쪽 보호 칸으로 옮기세요."%_key(KEY_I)],
				["조기 철수","수송진에서 %s를 1초 누른 뒤 20초 동안 지키세요. 섹터마다 두 곳이 있습니다."%_key(KEY_W)],
				["보급지","%s로 특성을 고르세요. %s에서 부품을 장착하고 다음 탄창을 지정할 수 있습니다."%[_key(KEY_G),_key(KEY_I)]],
				["최종 결전","임무를 마치고 우두머리를 쓰러뜨리면 다음 섹터가 열립니다."],
				["전멸 · 포기","보호 칸 물품과 현장 자금 30%를 회수합니다. 기지 장비와 자금은 안전합니다."]]
			for i in steps.size():
				var y=257+i*51
				_rect(110,y,1061,45,DARK)
				_txt(127,y+13,steps[i][0],18,GOLD if i%2==0 else CYAN,true)
				_txt(302,y+12,steps[i][1],18,WHITE,false,851)
	_closebar()

func _key(k:int) -> String:
	return Keys.label(p,k)

func _pair(a:int,b:int) -> String:
	return _key(a)+"  /  "+_key(b)

func _settings() -> void:
	_frame("설정","SYSTEM    /    OPTIONS")
	for i in 2:
		var y=176+i*50
		var v=p.music if i==0 else p.sounds
		var id="music/" if i==0 else "volume/"
		_txt(133,y+11,"배경 음악" if i==0 else "효과음",21,WHITE,true)
		_btn(492,y,60,43,"−",id+"-1")
		for n in 10: _rect(575+n*42,y+11,34,21,GOLD if n<v else LITE)
		_btn(1009,y,60,43,"+",id+"1")
		_txt(1090,y+12,str(v*10)+"%",18,SOFT)
	_rect(108,275,1064,1,BORDER)
	for i in 6:
		var y=284+50*int(i/2)
		var x=132+540*(i%2)
		_txt(x,y+11,["전체 화면   F11","화면 흔들림","섬광 효과","타격 순간 정지","웅크리기 방식","조작키 설정"][i],20,WHITE,true)
		var id=["fullscreen","shake","flash","impact","toggle_crouch","bindings"][i]
		var value=p.get(id,false)
		var txt="켜짐" if value else "꺼짐"
		if i==4: txt="전환" if value else "누르고 있기"
		if i==5: txt="변경하기  >"
		_btn(x+276,y,181,43,txt,id,3 if value or i==5 else 0,18)
	_txt(132,449,"조작 방식",20,WHITE,true)
	var modes=["자동  ·  "+("터치" if auto_touch else "PC"),"키보드 · 마우스","터치"]
	for i in 3:
		_btn(408+245*i,436,231,51,modes[i],"controls/"+str(i),1 if p.control_mode==i else 0,19)
	if previous=="lobby":
		_btn(133,510,200,51,"메인 화면","title")
		_btn(350,510,200,51,"게임 종료","exit")
	else: _txt(133,522,"설정과 진행 상황은 자동 저장됩니다.",18,SOFT)
	_btn(854,511,272,47,"사운드 · 화면 세부 설정","extra",3,17)
	_closebar()

func _extra()->void:
	_frame("사운드 · 화면 설정","SYSTEM   /   PRESENTATION")
	for i in 3:
		var y=196+i*76
		var key=["voices","text_speed","shake_power"][i]
		var step=[1,5,10][i]
		var value=p[key]
		_txt(137,y+10,["8비트 대화음","대사 출력 속도","카메라 충격 강도"][i],22,WHITE,true)
		_btn(533,y,67,46,"−",key+"/"+str(-step))
		_txt(619,y+10,["%d%%"%(value*10),"%d 글자 / 초"%value,"%d%%"%value][i],22,GOLD,true,296,1)
		_btn(934,y,67,46,"+",key+"/"+str(step))
	_txt(137,439,"상황별 조작 안내",22,WHITE,true)
	_btn(784,427,217,46,"켜짐" if p.tips else "꺼짐","tips",3 if p.tips else 0,20)
	_txt(136,510,"화면 흔들림을 끄면 충격 강도 설정과 관계없이 화면이 흔들리지 않습니다.",17,SOFT)
	_closebar()

func _bindings() -> void:
	_frame("조작키 설정","SYSTEM    /    KEYBOARD")
	for i in Keys.CODES.size():
		var x=108+539*int(i/10)
		var y=178+40*(i%10)
		_rect(x,y,521,38,DARK)
		_txt(x+14,y+9,Keys.NAMES[i],18,WHITE)
		_btn(x+318,y,202,38,"키 입력 대기" if listening==i else _key(Keys.CODES[i]),"listen/"+str(i),1 if listening==i else 3,17)
	_rect(108,583,1064,1,BORDER)
	_txt(108,614,"영문·숫자·Shift·Ctrl·Tab·Space  /  중복 시 맞교환  /  M·H 고정",16,SOFT,false,645)
	_btn(784,601,174,51,"기본값 복원","restore",0,18)
	_btn(982,601,187,51,"돌아가기","back",0,18)

func _pause_screen() -> void:
	_rect(0,0,1280,720,Color("050b17aa"))
	_slab(Rect2(388,36,504,648),Color("081527fa"),BORDER,18)
	_txt(420,68,"일시정지",41,WHITE,true,440,1)
	_txt(420,126,Atlas.code(sector)+"    /    "+AREAS[sector-1],19,CYAN,false,440,1)
	for i in 8:
		_btn(453,168+55*i,374,45,["전투 계속","원정 가방   ·   전투 재개","무전 기록","조작법","설정","저장 후 메인 화면","원정 재도전","원정 포기"][i],["resume","run/bag","history","guide","settings","suspend","run/stop/retry","run/stop/base"][i],1 if i==0 else 0,19)
	_txt(419,625,"재개 시 저장된 전장으로 돌아갑니다.",17,SOFT,false,442,1)

func _confirm() -> void:
	_title_bg()
	_rect(0,0,1280,720,Color("020b19b8"))
	_slab(Rect2(309,208,662,304),INK,BORDER,20)
	_txt(353,252,"새 게임" if screen=="reset" else "게임 종료",37,GOLD,true)
	_txt(353,324,"이전 작전 기록과 장비를 초기화할까요?" if screen=="reset" else "현재 기록을 남기고 게임을 종료할까요?",23,WHITE)
	_btn(354,405,258,57,"취소","back")
	_btn(631,405,294,57,"새 게임 시작" if screen=="reset" else "종료","confirm" if screen=="reset" else "quit",1)

func _result() -> void:
	_rect(0,0,1280,720,Color("040c1ab9"))
	_slab(Rect2(151,54,978,612),Color("09192efa"),BORDER,21)
	var won=result.won
	var c=CYAN if result.early else (GOLD if won else RED)
	_txt(204,95,Atlas.operation(sector)+"    /    "+Atlas.code(sector)+"     ·     "+CODES[sector-1],18,c)
	var label="조기 철수 성공" if result.early else ("균열 봉인 완료" if sector in [3,14] else "작전 성공")
	_txt(202,132,label if won else "원정 중단",44,WHITE,true)
	_txt(723,144,"보유 자금     %d C"%p.money,24,GOLD,true,350,2)
	_rect(205,202,867,2,c)
	for i in 4:
		var x=208+i*221
		_txt(x,228,["처치","작전 시간","회수 물품","획득 자금"][i],18,SOFT)
		_txt(x,264,[str(result.kills),_clock(result.seconds),"%d개"%result.items,"+ %d C"%result.reward][i],32,WHITE,true)
	var s=result.stats
	_txt(207,327,"누적 피해     %d      /      완벽 방어     %d      /      회피     %d      /      넘기     %d      /      소생     %d"%[s.damage,s.parries,s.dodges,s.vaults,s.revives],18,SOFT,false,871)
	_rect(207,369,866,1,BORDER)
	_txt(207,394,"현장 회수   %d C       +       중복 교환   %d C       +       완료 보너스   %d C"%[result.cash,result.duplicate,result.bonus],20,GOLD,true,866)
	var names=PackedStringArray()
	for id in result.new.slice(0,4): names.append(Gear.title(id))
	var msg="새 장비 없음" if names.is_empty() else "새 장비     "+"   ·   ".join(names)
	if result.new.size()>4: msg+="   외 %d개"%(result.new.size()-4)
	_txt(207,439,msg,18,WHITE,false,865)
	msg="모든 구역을 해방했습니다. 기지에서 지난 작전에 다시 도전할 수 있습니다."
	if not won: msg="보호 칸 물품은 회수했습니다. 일반·보류 물품 %d개와 현장 자금 %d C를 잃었습니다."%[result.lost,result.lost_cash]
	elif result.early: msg="철수 완료. 다음 구역은 이곳의 보스를 처치해야 열립니다."
	elif not result.first: msg="재탈환 완료. 반복 작전 보상을 받았습니다."
	elif sector==1: msg="02   무너진 성벽 개방    /    왕국 보호막 지원 획득"
	elif sector==3: msg="ALPHA 완료    /    BRAVO   미국 본토 탈환 작전 개방"
	elif sector<14: msg=Atlas.code(sector+1)+"    "+AREAS[sector]+" 개방"
	if result.lost>0 and won: msg+="    ·    미회수 %d개"%result.lost
	_txt(207,495,msg,21,c,false,866)
	_btn(207,562,420,61,"기지 복귀" if won else "즉시 재도전","return/2" if won else "start",1,23)
	_btn(651,562,421,61,"원정 재도전" if won else "기지에서 재정비","start" if won else "return/0",0,23)

func _draw() -> void:
	buttons.clear()
	hover=""
	match screen:
		"title": _title_screen()
		"lobby": _lobby_screen()
		"map": _map_screen()
		"ending": _ending()
		"world": operations.world(self)
		"history": comm.history(self)
		"extra": _extra()
		"brief": _brief()
		"loadout","shop": arm.draw(self)
		"bindings": _bindings()
		"cards","bag","abort": expedition.draw(self)
		"style": _style()
		"info": _info()
		"settings": _settings()
		"quit","reset": _confirm()
		"pause": _pause_screen()
		"result": _result()
	if screen in LIVE or screen in ["lobby","ending"]: comm.draw(self)
	if screen in ["play","lobby"] and touch_enabled(): pad.draw(self,screen=="play")
	if screen!="play":
		Input.set_default_cursor_shape(Input.CURSOR_ARROW if hover=="" else Input.CURSOR_POINTING_HAND)
	if screen=="cards" and not save.problem: return
	if note_clock>0 and screen in LIVE and not save.problem:
		comm._outline(self,4,57,note,CYAN,370)
	elif note_clock>0 or save.problem:
		_slab(Rect2(342,17,596,53),INK,RED if save.problem else CYAN,8)
		_txt(355,32,"저장 실패   /   저장 폴더를 확인해 주세요." if save.problem else note,20,RED if save.problem else CYAN,true,570,1)
