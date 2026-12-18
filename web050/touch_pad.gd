extends RefCounted
## Main canvas uses 1280 x 720, battle pointer uses 640 x 360.
signal pressed(key:int)

const MORE = -1
const LOBBY = [
	[KEY_A, "◀", 345, 664], [KEY_D, "▶", 445, 664],
	[KEY_TAB, "교대", 550, 664], [KEY_I, "장비", 650, 664],
	[KEY_M, "지도", 750, 664], [KEY_W, "이용", 850, 664],
]
const COMMON = [
	[KEY_A, "◀", 92, 584], [KEY_D, "▶", 220, 584],
	[KEY_CTRL, "엄폐", 90, 456], [KEY_TAB, "교대", 202, 456],
	[KEY_W, "이용", 330, 582],
	[KEY_J, "라디오", 264, 166], [KEY_I, "가방", 68, 166], [KEY_G, "특성", 166, 166],
	[MORE, "더보기", 1114, 166], [KEY_ESCAPE, "정지", 1212, 166],
]
const ACTIONS = [
	[KEY_SHIFT, "회피", 898, 582], [KEY_SPACE, "점프", 1008, 582],
	[KEY_R, "장전", 974, 456], [KEY_F, "근접", 1080, 414],
	[MOUSE_BUTTON_RIGHT, "보조", 1190, 390],
	[MOUSE_BUTTON_LEFT, "공격", 1160, 550],
]
const EXTRA = [
	[KEY_1,"주 장비",812,286], [KEY_2,"보조",912,286], [KEY_3,"단검",1012,286],
	[KEY_B,"방식",1112,286], [KEY_V,"상태",1212,286],
	[KEY_Q,"호출",812,386], [KEY_E,"사수",912,386],
	[KEY_T,"방어",1012,386], [KEY_C,"지원",1112,386],
]
var held := {}
var pointer := Vector2(460,240)
var aiming := false
var _fingers := {}
var _aim_id := -1
var _expanded := false

func clear() -> void:
	held.clear()
	_fingers.clear()
	_aim_id = -1
	aiming = false
	_expanded = false

func _radius(key:int) -> float:
	if key == MOUSE_BUTTON_LEFT: return 70.0
	if key in [KEY_A, KEY_D]: return 57.0
	return 45.0

func _buttons(battle:bool) -> Array:
	if not battle: return LOBBY
	return COMMON + (EXTRA if _expanded else ACTIONS)

func _hit(pos:Vector2, battle:bool) -> int:
	for button in _buttons(battle):
		var radius := _radius(button[0]) + 4.0 if battle else 49.0
		if pos.distance_squared_to(Vector2(button[2],button[3])) <= radius * radius:
			return button[0]
	return 0

func _release(id:int) -> void:
	var key:int = _fingers[id]
	_fingers.erase(id)
	if not _fingers.values().has(key): held.erase(key)
	if id == _aim_id:
		_aim_id = -1
	aiming = held.has(MOUSE_BUTTON_LEFT) or held.has(MOUSE_BUTTON_RIGHT)

func handle(event:InputEvent, in_battle:bool) -> bool:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return false
	var id:int = event.index
	var pos:Vector2 = event.position
	if event is InputEventScreenDrag:
		if not _fingers.has(id): return false
		if id == _aim_id:
			pointer = (pos * 0.5).clamp(Vector2.ZERO,Vector2(639,359))
		elif _aim_id < 0 and _fingers[id] in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			# Drag either attack button to fine tune aim without covering the target.
			pointer = (pointer + event.relative).clamp(Vector2.ZERO,Vector2(639,359))
			aiming = true
		elif _fingers[id] in [KEY_A,KEY_D,0]:
			# Stay captured in the neutral gap so sliding back resumes movement.
			var next := _hit(pos,in_battle)
			if next not in [KEY_A,KEY_D]: next = 0
			if next != _fingers[id]:
				_release(id)
				_fingers[id] = next
				if next: held[next] = true
		return true
	if _fingers.has(id): _release(id)
	if not event.pressed or event.canceled: return in_battle
	var key := _hit(pos,in_battle)
	if key == MORE:
		_expanded = not _expanded
		return true
	if not key:
		if not in_battle: return false
		if _expanded:
			_expanded = false
			return true
		if _aim_id >= 0: return true
		_aim_id = id
		aiming = true
		pointer = (pos * 0.5).clamp(Vector2.ZERO,Vector2(639,359))
		key = MOUSE_BUTTON_LEFT
	elif _expanded and key not in [KEY_A,KEY_D,KEY_CTRL]:
		_expanded = false
	_fingers[id] = key
	held[key] = true
	if key in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: aiming = true
	pressed.emit(key)
	return true

func draw(canvas:Node2D, in_battle:bool) -> void:
	if not in_battle:
		canvas.draw_rect(Rect2(293,620,614,92), Color("091323"))
	for button in _buttons(in_battle):
		var key:int = button[0]
		var point := Vector2(button[2],button[3])
		var radius := _radius(key) if in_battle else 43.0
		var active := held.has(key) or (key == MORE and _expanded)
		var edge := Color("ffcf71") if key in [KEY_W,MOUSE_BUTTON_LEFT] else Color("68f5ed")
		canvas.draw_circle(point,radius,edge if active else Color("07162ab0"),true,-1,true)
		canvas.draw_arc(point,radius,0,TAU,48,edge,3 if active else 2,true)
		if key in [KEY_A,KEY_D]:
			var tip:=Vector2(radius*0.35 if key==KEY_D else -radius*0.35,0)
			var side:=Vector2(0,radius*0.4)
			canvas.draw_colored_polygon(PackedVector2Array([point+tip,point-tip+side,point-tip-side]),Color("091323") if active else Color.WHITE)
			continue
		var label:String = "닫기" if key == MORE and _expanded else button[1]
		var size := 31 if radius > 50 else 22
		canvas._txt(point.x-radius+4,point.y-size*0.65,label,size,Color("091323") if active else Color.WHITE,true,radius*2-8,1)
