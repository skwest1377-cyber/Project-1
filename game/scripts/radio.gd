extends RefCounted
## Drawn in the main canvas. Only the battlefield clock runs at quarter speed.
const LOBBY_OFFSET:=Vector2(814,15)
const SWITCH=Rect2(19,15,54,48)
const BOX=Rect2(19,76,401,241)
const VOLUME=Rect2(98,247,235,34)
const RED=Color("ff4349")
const IVORY=Color("fffbfb")
const DIM=Color("c1babb")
const MODES={"default":"기본 음악","repeat":"한 곡 반복","order":"폴더 순차 재생","shuffle":"폴더 무작위 재생"}
var dragging:=false
var dirty:=false

func _host(m):
	return m.hub if m.screen=="lobby" else m.fight

func _button(m)->Rect2:
	return Rect2(18,13,154,57) if m.screen=="lobby" else SWITCH

func _offset(m)->Vector2:
	return LOBBY_OFFSET if m.screen=="lobby" else Vector2.ZERO

func store(m):
	if dirty:
		m.save.store()
		dirty=false

func close(m):
	store(m)
	dragging=false
	var b=_host(m)
	if not is_instance_valid(b) or not b.radio_open: return
	b.radio_open=false
	b.ui_open=false
	b.consume_ui_click()
	if m.screen=="play": Input.mouse_mode=Input.MOUSE_MODE_HIDDEN

func toggle(m):
	var b=_host(m)
	if b.radio_open:
		close(m)
		return
	if m.screen=="lobby": b.cancel_walk()
	b.consume_ui_click()
	b.radio_open=true
	b.ui_open=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func set_volume(m,n:int):
	n=clampi(n,0,10)
	if m.p.music==n: return
	m.p.music=n
	m.snd.level(m.p)
	dirty=true

func slide(m,x:float):
	set_volume(m,roundi((x-VOLUME.position.x)*10/VOLUME.size.x))

func event(m,e)->bool:
	var b=_host(m)
	if not is_instance_valid(b) or b.done or b.delay>0: return false
	if e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode if e.physical_keycode else e.keycode
		if m.Keys.logical(m.p,k)==KEY_J or (b.radio_open and k==KEY_ESCAPE):
			toggle(m)
			return true
		if not b.radio_open: return false
		if k==KEY_SPACE: m.snd.toggle_pause()
		elif k in [KEY_LEFT,KEY_RIGHT]: m.snd.skip(1 if k==KEY_RIGHT else -1)
		elif k in [KEY_UP,KEY_DOWN]:
			set_volume(m,m.p.music+(1 if k==KEY_UP else -1))
			store(m)
		elif k==KEY_F11: return false
		return true
	if e is InputEventMouseMotion and dragging and b.radio_open:
		slide(m,m.make_input_local(e).position.x-_offset(m).x)
		return true
	if not e is InputEventMouseButton: return false
	var pt=m.make_input_local(e).position-_offset(m)
	if not e.pressed:
		if dragging and e.button_index==MOUSE_BUTTON_LEFT:
			dragging=false
			store(m)
		return b.radio_open
	if e.button_index==MOUSE_BUTTON_LEFT and _button(m).has_point(pt):
		toggle(m)
		return true
	if not b.radio_open: return false
	if e.button_index==MOUSE_BUTTON_LEFT:
		if not BOX.has_point(pt) or Rect2(370,76,50,46).has_point(pt): close(m)
		elif VOLUME.has_point(pt):
			dragging=true
			slide(m,pt.x)
		else:
			for i in 3:
				if Rect2(124+i*67,187,55,51).has_point(pt):
					if i==1: m.snd.toggle_pause()
					else: m.snd.skip(i-1)
	elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		set_volume(m,m.p.music+(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1))
		store(m)
	return true

func tri(m,at:Vector2,dir:int,ink:Color):
	m.draw_colored_polygon(PackedVector2Array([at+Vector2(-6*dir,-9),at+Vector2(-6*dir,9),at+Vector2(8*dir,0)]),ink)

func icon(m,at:Vector2,ink:Color):
	m.draw_line(at+Vector2(-12,-8),at+Vector2(10,-15),ink,2,true)
	m.draw_rect(Rect2(at+Vector2(-15,-7),Vector2(30,19)),ink,false,2.5)
	m.draw_circle(at+Vector2(-6,2),4.6,ink,true,-1,true)
	m.draw_line(at+Vector2(2,-1),at+Vector2(11,-1),ink,2)
	m.draw_line(at+Vector2(2,5),at+Vector2(8,5),ink,2)

func draw(m):
	var b=_host(m)
	if not is_instance_valid(b) or b.delay>0: return
	var offset:=_offset(m)
	m.draw_set_transform(offset)
	_panel(m,b.radio_open,m.get_local_mouse_position()-offset)
	m.draw_set_transform(Vector2.ZERO)

func _panel(m,opened:bool,mouse:Vector2):
	var lobby:bool=m.screen=="lobby"
	var hot=_button(m).has_point(mouse)
	var at=SWITCH.get_center()
	if lobby:
		m._slab(_button(m),Color("081527ed"),RED if opened or hot else m.BORDER)
		m._txt(74,31,m._key(KEY_J)+"   라디오",17,IVORY,true,85)
		if hot: m.hover="radio"
	elif opened or hot: m.draw_rect(SWITCH,Color("190b0ed5"))
	icon(m,at+Vector2(1,2),Color("100d14c0"))
	icon(m,at,RED if opened else IVORY)
	if not opened:
		if hot and not lobby: m._txt(77,26,m._key(KEY_J)+"   라디오",18,IVORY)
		return
	var n=m.snd.now()
	m.draw_rect(BOX,Color("0c0809f5"))
	m.draw_rect(BOX,Color("514348"),false,1.0)
	m._rect(19,76,401,2,RED)
	m._txt(40,90,"RADIO    /    "+("음악 준비 중" if n.loading else "NOW PLAYING"),15,RED)
	m._txt(290,90,"기지" if lobby else "×0.25",16,IVORY,false,68,2)
	m._txt(386,83,"×",25,IVORY)
	var name=String(n.title)
	m._txt(39,118,name if name.length()<=34 else name.left(32)+"…",21,IVORY,false,359)
	var fraction=clampf(n.position/maxf(n.length,.01),0,1)
	m._rect(40,154,358,3,Color("5b4f52"))
	m._rect(40,154,358*fraction,3,RED)
	m.draw_circle(Vector2(40+358*fraction,155),4,IVORY)
	m._txt(40,163,m._clock(n.position),14,DIM)
	m._txt(319,163,"−"+m._clock(maxf(n.length-n.position,0)),14,DIM,false,80,2)
	for i in 3:
		var r=Rect2(124+i*67,187,55,51)
		var c=r.get_center()
		var color=IVORY if i==1 or n.can_skip else Color("685f62")
		if r.has_point(mouse) and (i==1 or n.can_skip): color=RED
		if i==1:
			m.draw_arc(c,22,0,TAU,42,color,1.5,true)
			if n.paused: tri(m,c+Vector2(1,0),1,color)
			else:
				for off in [-6,2]: m._rect(c.x+off,c.y-8,4,16,color)
		else:
			tri(m,c,i-1,color)
			m._rect(c.x+10*(i-1)-1,c.y-9,2,18,color)
	m._txt(40,252,"음량",16,DIM)
	var pos=VOLUME.position.x+VOLUME.size.x*m.p.music/10.0
	m._rect(98,262,235,3,Color("5b4f52"))
	m._rect(98,262,pos-98,3,IVORY)
	m._rect(pos-2,256,5,15,RED)
	m._txt(341,252,"%d%%"%[m.p.music*10],16,IVORY,false,57,2)
	m._txt(40,285,MODES.get(n.mode,"기본 음악"),15,DIM)
	m._txt(192,285,"SPACE  재생 / 정지     ESC  닫기",14,DIM,false,206,2)

