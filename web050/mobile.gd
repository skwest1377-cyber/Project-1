extends "res://scripts/main.gd"

const MODE_BAR = Rect2(745,18,508,60)
const PREFS = "user://web_controls.cfg"
var pad = preload("res://touch_pad.gd").new()
var mode := 0
var detected := false
var sent := {}
var menu_finger := -1

func _ready() -> void:
	super()
	get_window().min_size=Vector2i.ZERO
	var cfg:=ConfigFile.new()
	if cfg.load(PREFS)==OK:
		mode=clampi(int(cfg.get_value("input","mode",0)),0,2)
	detected=OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if OS.has_feature("web"):
		detected=detected or JavaScriptBridge.eval("navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches",true)==true

func touch_enabled() -> bool:
	return detected if mode==0 else mode==2

func _choose(pos:Vector2) -> void:
	mode=clampi(int((pos.x-MODE_BAR.position.x)*3/MODE_BAR.size.x),0,2)
	var cfg:=ConfigFile.new()
	cfg.set_value("input","mode",mode)
	if cfg.save(PREFS)!=OK: _message("조작 방식을 저장하지 못했습니다.")
	queue_redraw()

func _mouse(pos:Vector2,button:int,down:bool) -> void:
	var e:=InputEventMouseButton.new()
	e.position=get_viewport().get_final_transform()*pos
	e.global_position=e.position
	e.button_index=button
	e.button_mask=(1 << (button-1)) if down else 0
	e.pressed=down
	Input.parse_input_event(e)

func _motion(pos:Vector2,dragging:bool) -> void:
	var e:=InputEventMouseMotion.new()
	e.position=get_viewport().get_final_transform()*pos
	e.global_position=e.position
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if dragging else 0
	Input.parse_input_event(e)

func _send(key:int,down:bool) -> void:
	if key in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		_mouse(pad.pointer*2,key,down)
	else:
		var e:=InputEventKey.new()
		e.physical_keycode=Keys.code(p,key)
		e.keycode=e.physical_keycode
		e.pressed=down
		Input.parse_input_event(e)

func _sync_pad() -> void:
	for key in sent.keys():
		if not pad.held.has(key):
			sent.erase(key)
			_send(key,false)
	for key in pad.held.keys():
		if not sent.has(key):
			sent[key]=true
			_send(key,true)

func _release_pad() -> void:
	pad.clear()
	_sync_pad()
	if menu_finger!=-1:
		menu_finger=-1
		_mouse(Vector2.ZERO,MOUSE_BUTTON_LEFT,false)

func _show(next:String) -> void:
	_release_pad()
	super(next)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and pad!=null:
		_release_pad()

func _input(e:InputEvent) -> void:
	if e is InputEventMouseButton and screen=="settings" and e.pressed and MODE_BAR.has_point(e.position):
		_choose(e.position)
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		super(e)
		return
	get_viewport().set_input_as_handled()
	if e is InputEventScreenTouch and e.pressed and not e.canceled:
		detected=true
		if screen=="settings" and MODE_BAR.has_point(e.position):
			_choose(e.position)
			return
	var radio_menu=screen=="play" and fight.radio_open
	if radio_menu and not pad.held.is_empty():
		pad.clear()
		_sync_pad()
	var radio_button=screen=="play" and radio.SWITCH.has_point(e.position) and e is InputEventScreenTouch and e.pressed
	if not radio_menu and not radio_button and menu_finger!=e.index and touch_enabled() and screen in ["play","lobby"] and pad.handle(e,screen=="play"):
		if pad.aiming: _motion(pad.pointer*2,false)
		_sync_pad()
		return
	if screen=="play" and not radio_menu and not radio_button and menu_finger!=e.index: return
	if e is InputEventScreenDrag:
		if e.index==menu_finger: _motion(e.position,true)
	elif e.pressed and not e.canceled and menu_finger==-1:
		menu_finger=e.index
		_motion(e.position,false)
		_mouse(e.position,MOUSE_BUTTON_LEFT,true)
	elif e.index==menu_finger:
		menu_finger=-1
		_mouse(e.position,MOUSE_BUTTON_LEFT,false)

func _draw() -> void:
	super()
	if screen=="settings":
		draw_rect(MODE_BAR,Color("101116"))
		var labels=["자동 · "+("터치" if detected else "PC"),"키보드 · 마우스","터치"]
		for i in 3:
			var x=MODE_BAR.position.x+i*169
			var r=Rect2(x,MODE_BAR.position.y,165,58)
			draw_rect(r,Color("ac2534") if i==mode else Color("25262c"))
			_txt(x,35,labels[i],20,Color.WHITE,true,165,1)
	elif touch_enabled() and screen in ["lobby","play"]:
		if screen=="lobby" or not fight.radio_open: pad.draw(self,screen=="play")
