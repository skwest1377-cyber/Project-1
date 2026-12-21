extends RefCounted

const CODES=[KEY_A,KEY_D,KEY_SPACE,KEY_SHIFT,KEY_CTRL,KEY_TAB,KEY_F,KEY_R,KEY_B,KEY_V,KEY_1,KEY_2,KEY_Q,KEY_E,KEY_T,KEY_C,KEY_X,KEY_I,KEY_G,KEY_3,KEY_W,KEY_S,KEY_J]
const NAMES=["왼쪽 이동","오른쪽 이동","점프 / 넘기","회피","웅크리기","대원 교대","근접 / 방어","장전","MK18 사격 방식","상태 확인","주 장비","보조 장비","동료 호출","위치 사수 / 기지 시설","지점 방어","연합 지원","소생 / 철수 요청","가방 / 장비","보급지 특성 선택","브래들리 나이프","위로 이동","아래로 이동","전투 라디오"]
const RESERVED=[KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_F11,KEY_ALT,KEY_META,KEY_CAPSLOCK,KEY_M,KEY_H,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_UNKNOWN,0]
static func code(p:Dictionary,key:int)->int:
	return int(p.get("binds",{}).get(str(key),key))

static func held(p:Dictionary,key:int)->bool:
	return Input.is_physical_key_pressed(code(p,key))

# Fixed arrow alternates are available alongside the remappable physical keys.
static func movement(p:Dictionary,arrows:=true) -> Vector2:
	var left:=held(p,KEY_A) or arrows and Input.is_key_pressed(KEY_LEFT)
	var right:=held(p,KEY_D) or arrows and Input.is_key_pressed(KEY_RIGHT)
	var far:=held(p,KEY_W) or arrows and Input.is_key_pressed(KEY_UP)
	var near:=held(p,KEY_S) or arrows and Input.is_key_pressed(KEY_DOWN)
	return Vector2(int(right)-int(left),int(near)-int(far)).limit_length()

static func logical(p:Dictionary,physical_key:int)->int:
	for k in CODES:
		if code(p,k)==physical_key: return k
	return 0 if physical_key in CODES else physical_key

static func label(p:Dictionary,key:int)->String:
	var v=code(p,key)
	match v:
		KEY_SPACE: return "SPACE"
		KEY_CTRL: return "CTRL"
		KEY_SHIFT: return "SHIFT"
		KEY_TAB: return "TAB"
		KEY_ESCAPE: return "ESC"
	return OS.get_keycode_string(v).to_upper()

static func bind_key(p:Dictionary,key:int,newcode:int)->bool:
	if key not in CODES or newcode in RESERVED: return false
	if not (newcode in [KEY_SPACE,KEY_CTRL,KEY_SHIFT,KEY_TAB] or (newcode>=KEY_A and newcode<=KEY_Z) or (newcode>=KEY_0 and newcode<=KEY_9)):
		return false
	var conflict=logical(p,newcode)
	if conflict in CODES: p.binds[str(conflict)]=code(p,key)
	p.binds[str(key)]=newcode
	return true
