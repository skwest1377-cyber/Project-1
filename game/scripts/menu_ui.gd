extends RefCounted
## Drawing and input are paired at 1280 × 720 project coordinates.
const Keys=preload("res://scripts/keys.gd")
const Save=preload("res://scripts/profile.gd")
const RED=Color("ff393d")
const WHITE=Color("fcfaf9")
const MUTED=Color("bcb6b8")
const DIM=Color("787477")
const RULE=Color("9b2528")
const DARK=Color("100708")
const GRID=["title","base_menu","pause"]
const TABS=["비디오","그래픽","오디오","게임","키보드"]
const OPTIONS=[
	["fullscreen","resolution","vsync","fps"],
	["shake","shake_power","scope_zoom","flash","blood"],
	["music","sounds","voices","library","assign"],
	["tips","text_speed","impact","toggle_crouch"],
	[]]
const GROUP={
	"fullscreen":"디스플레이","vsync":"프레임 레이트","shake":"카메라","flash":"시각 효과",
	"music":"음량","library":"사용자 음악","tips":"안내 및 대화","impact":"전투"}
const LABEL={
	"fullscreen":"창 모드","resolution":"해상도","vsync":"수직 동기화","fps":"프레임 레이트 제한",
	"shake":"화면 흔들림","shake_power":"흔들림 강도","scope_zoom":"고배율 조준경 확대","flash":"섬광 효과","blood":"악마 혈흔",
	"music":"배경 음악","sounds":"효과음","voices":"대화 음성","library":"음악 보관함","assign":"재생 구간 설정",
	"tips":"상황별 조작 안내","text_speed":"대사 속도","impact":"타격 순간 정지","toggle_crouch":"웅크리기 방식"}
const HELP={
	"fullscreen":"창 모드와 전체 화면 중에서 선택합니다.\n\nF11을 누르면 즉시 전환합니다.",
	"resolution":"창의 크기를 변경합니다. 전체 화면에서는 모니터의 기본 해상도를 사용합니다.\n\n화면보다 큰 창은 작업 영역에 맞춰 줄어듭니다.",
	"vsync":"모니터의 화면 재생 빈도에 맞춰 화면이 갈라져 보이는 현상을 줄입니다.\n\n입력 반응에 약간의 지연이 생길 수 있습니다.",
	"fps":"게임이 1초에 그리는 최대 프레임 수를 선택합니다.\n\n수직 동기화를 사용하면 모니터의 재생 빈도에 따라 제한될 수 있습니다.",
	"shake":"전투와 피격에 맞춰 카메라가 움직입니다. 화면 흔들림이 불편하다면 꺼 주세요.",
	"shake_power":"전투 중 카메라가 흔들리는 정도를 조절합니다.\n\n화면 흔들림이 켜져 있을 때만 적용됩니다.",
	"scope_zoom":"ACOG로 집중 조준할 때 화면을 얼마나 확대할지 정합니다.\n\n1.00배에서는 원래 시야를 유지하고 조준선만 바뀝니다. 최대 1.35배까지 조절할 수 있습니다.\n\n훈련실과 원정에 공통으로 적용됩니다.",
	"flash":"전투 중 순간적으로 밝아지는 섬광을 표시합니다. 빛의 변화가 불편하다면 꺼 주세요.",
	"blood":"악마에게 적중했을 때 붉은 입자와 지면의 혈흔을 표시합니다. 끄면 전투 중 혈흔이 사라집니다.",
	"music":"메뉴와 전투에서 재생되는 배경 음악의 음량을 조절합니다.\n\n전투 라디오의 음량도 함께 바뀝니다.",
	"sounds":"이동과 전투, 주변 환경, 메뉴의 효과음 크기를 조절합니다.",
	"voices":"브래들리와 히카리의 대사에 맞춰 재생되는 8비트 음성의 크기를 조절합니다.",
	"library":"내 컴퓨터의 음악 파일이나 폴더를 등록하고 곡을 미리 들어 봅니다.\n\n등록을 해제해도 원본 파일은 보존됩니다.",
	"assign":"메인 음악과 14개 섹터의 전투 음악, 보스전 음악을 지정합니다.\n\n한 곡을 반복하거나 폴더 안의 곡을 순서대로 또는 무작위로 재생할 수 있습니다.",
	"tips":"전투 중 상황에 맞는 조작 안내를 표시합니다.",
	"text_speed":"대원들의 대사가 1초에 몇 글자씩 나타날지 조절합니다.",
	"impact":"공격이 적중했을 때 짧게 동작을 멈춰 타격감을 강조합니다.",
	"toggle_crouch":"누르고 있기를 선택하면 키를 누르는 동안에만 웅크립니다.\n\n전환을 선택하면 키를 누를 때마다 자세가 바뀝니다."}
const STEPS={"music":[0,10,1],"sounds":[0,10,1],"voices":[0,10,1],"text_speed":[10,40,1],"shake_power":[0,150,5],"scope_zoom":[100,135,1]}
const ROW_TOP=119
const ROW_STEP=43
const KEY_ROWS=12
const SLIDER_X=456
const SLIDER_W=163
var symbols=preload("res://scripts/menu_symbols.gd").new()
var tab:=0
var row:=0
var scroll:=0
var capture:=-1
var resetting:=false
var confirm_selected:=false
var drag:=""
var _last:=""
var _hot_rects:Array=[]
var _over:=""
var _defaults:=Save.new().initial()

func open(m,screen:String) -> void:
	if drag!="":
		m.save.store()
	drag=""
	capture=-1
	resetting=false
	_over=""
	_hot_rects.clear()
	if screen=="settings" and _last not in ["library","assign"]:
		select_tab(0)
	_last=screen

func select_tab(index:int) -> void:
	tab=posmod(index,TABS.size())
	row=0
	scroll=0
	drag=""
	capture=-1
	_over=""
	_hot_rects.clear()

func apply(m) -> void:
	Engine.max_fps=m.p.fps
	if DisplayServer.get_name()=="headless": return
	var wanted=DisplayServer.WINDOW_MODE_FULLSCREEN if m.p.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode()!=wanted:
		DisplayServer.window_set_mode(wanted)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if m.p.vsync else DisplayServer.VSYNC_DISABLED)
	if not m.p.fullscreen:
		var size:Vector2i=Save.WINDOWS[m.p.resolution]
		var area:=DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var fit:=minf(1.0,minf((area.size.x-16.0)/size.x,(area.size.y-46.0)/size.y))
		var w:=maxi(800,floori(size.x*fit/16.0)*16)
		var actual:=Vector2i(w,w/16*9)
		if DisplayServer.window_get_size()!=actual:
			DisplayServer.window_set_size(actual)
			DisplayServer.window_set_position(area.position+(area.size-actual)/2+Vector2i(0,12))

func background(m) -> void:
	var title:bool=m.screen=="title"
	if title: m._title_bg()
	var top:=Color("0000007d") if title else Color("020101f9")
	var bottom:=Color("220808ae") if title else Color("190909f9")
	m.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1280,0),Vector2(1280,720),Vector2(0,720)]),
		PackedColorArray([top,top,bottom,bottom]))

func _chevron(m,x:float,y:float,direction:int,height:float,c:Color) -> void:
	var delta:=direction*height*0.34
	m.draw_polyline(PackedVector2Array([Vector2(x-delta,y-height),Vector2(x+delta,y),Vector2(x-delta,y+height)]),c,roundf(height*0.38),true)

func _length(m,s:String,sz:int) -> int:
	return ceili(m.FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x)

func header(m,title:String,right_text:String="") -> void:
	_chevron(m,41,50,-1,10,RED)
	m._txt(61,38,title,27,RED)
	var start:=101+_length(m,title,27)
	var finish:=1247
	if not right_text.is_empty():
		var w:=_length(m,right_text,15)
		m._txt(finish-w,43,right_text,15,WHITE)
		finish-=w+23
	if start<finish: m._rect(start,50,finish-start,1,RULE)

func panel(m,r:Rect2,hot:bool=false) -> void:
	m.draw_rect(r,Color("302829e8") if hot else Color("060303b5"))
	m.draw_rect(r,Color("c3baba") if hot else Color("514949"),false,1)
	m.draw_rect(r.grow(-1.5),Color("ffffff10") if hot else Color("ffffff08"),false,2)
	m.draw_rect(r.grow(-3.5),Color("ffffff05"),false,2)

func keycap(m,x:float,y:float,key:String,label:String,hot:bool=false) -> Rect2:
	var cap:=maxi(27,_length(m,key,13)+10)
	var r:=Rect2(x,y,cap+_length(m,label,17)+25,35)
	panel(m,r,hot)
	m._rect(x+6,y+5,cap,25,WHITE if hot else Color("dedede"))
	m._txt(x+6,y+10,key,13,DARK,false,cap,1)
	m._txt(x+cap+13,y+10,label,17,WHITE)
	return r

func _cards(m) -> Array:
	match m.screen:
		"title":
			return [["이어하기" if m.p.run.is_empty() else "원정 재개","continue"],["새 게임","new"],["설정","settings"],["음악 보관함","library"],
				["조작법","guide"],["기록실","records"],["게임 종료","exit"]]
		"base_menu":
			return [["기지 복귀","back"],["설정","settings"],["음악 보관함","library"],["조작법","guide"],
				["기록실","records"],["메인 화면","title"],["게임 종료","exit"]]
		_:
			return [["전투 계속","resume"],["원정 가방","run/bag"],["무전 기록","history"],["조작법","guide"],
				["설정","settings"],["저장 후 메인 화면","suspend"],["원정 재도전","run/stop/retry"],["원정 포기","run/stop/base"]]

func _grid(m) -> void:
	var title:String={"title":"태평양의 균열","base_menu":"기지 메뉴","pause":"일시정지"}[m.screen]
	var meta:String="PACIFIC RIFT     /     ALPHA "+m.VERSION
	if m.screen=="pause": meta=m.Atlas.code(m.sector)+"    /    "+m.AREAS[m.sector-1]
	header(m,title,meta)
	var tiles:=_cards(m)
	for i in tiles.size():
		var x:=87+280*(i%4)+(140 if tiles.size()==7 and i>=4 else 0)
		var y:=97+280*(i/4)
		var area:=Rect2(x,y,266,266)
		var disabled:bool=tiles[i][1]=="continue" and not m.save.valid
		var hot:bool=not disabled and m._hit(area,tiles[i][1])
		panel(m,area,hot)
		if hot:
			m._rect(x+1,y+263,264,3,RED)
			m._rect(x+1,y+258,264,5,Color("ff393d14"))
		var fg:=DIM if disabled else WHITE
		symbols.at(m,tiles[i][1],Vector2(x+133,y+105),48,fg,Color("302829") if hot else Color("0d0808"))
		m._txt(x+8,y+161,tiles[i][0],22,fg,false,250,1)
	var back_text:="종료" if m.screen=="title" else "뒤로"
	var back:=keycap(m,37,666,"ESC",back_text)
	m._hit(back,"back",false)
	m._hit(Rect2(24,22,36,54),"back",false)
	if m.screen=="pause" and m.buttons.size()>m.focus and m.buttons[m.focus][1]=="run/bag":
		m._txt(155,674,"가방을 열면 전투가 재개됩니다.",16,MUTED)

func _modal(m,caption:String,body:String,yes_label:String,yes_id:String) -> void:
	m._rect(0,0,1280,720,Color("000000b8"))
	panel(m,Rect2(339,229,602,262))
	m._rect(339,229,602,2,RED)
	m._txt(379,267,caption,25,RED)
	m._txt(379,323,body,18,WHITE,false,525)
	for i in 2:
		var r:=Rect2(379+i*269,401,253,52)
		var id:String="back" if i==0 else yes_id
		var hot:bool
		if resetting:
			_hot_rects.append([r,id])
			hot=confirm_selected==(i==1)
		else:
			hot=m._hit(r,id)
		panel(m,r,hot)
		if hot: m.draw_rect(Rect2(r.position.x,451,253,2),RED)
		m._txt(r.position.x,416,"취소" if i==0 else yes_label,18,WHITE,false,253,1)

func draw(m) -> void:
	background(m)
	match m.screen:
		"title","pause","base_menu": _grid(m)
		"reset": _modal(m,"새 게임","작전 기록과 장비를 초기화하고 새로 시작할까요?","새 게임 시작","confirm")
		"quit": _modal(m,"게임 종료","현재 진행 상황을 저장하고 종료할까요?","게임 종료","quit")
		"settings": _settings(m)

func _rows() -> int:
	return Keys.CODES.size() if tab==4 else OPTIONS[tab].size()

func _id(index:int) -> String:
	return "bind" if tab==4 else OPTIONS[tab][index]

func _name(index:int) -> String:
	return Keys.NAMES[index] if tab==4 else LABEL[_id(index)]

func _disabled(m,id:String) -> bool:
	return (id=="shake_power" and not m.p.shake) or (id=="resolution" and m.p.fullscreen)

func _tabs(m) -> void:
	_chevron(m,41,50,-1,10,RED)
	m._txt(61,38,"설정",27,RED)
	_hot_rects.append([Rect2(23,20,111,56),"back"])
	var x:=154
	for i in TABS.size()+2:
		if i==0 or i==TABS.size()+1:
			m._rect(x,37,27,27,Color("dedede"))
			m._txt(x,42,"Q" if i==0 else "E",14,DARK,false,27,1)
			_hot_rects.append([Rect2(x-7,29,41,42),"prev" if i==0 else "next"])
			x+=67
			continue
		var label:String=TABS[i-1]
		var w:=_length(m,label,23)
		var current:bool=tab==i-1
		var code:="tab"+str(i-1)
		m._txt(x,39,label,23,RED if current else WHITE)
		if current:
			m._rect(x-2,62,w+4,5,Color("ff393d32"))
			m._rect(x-2,66,w+4,2,RED)
		elif _over==code:
			m._rect(x-2,66,w+4,1,MUTED)
		_hot_rects.append([Rect2(x-8,27,w+16,43),code])
		x+=w+29

func _section(m,y:int,label:String) -> void:
	m._txt(31,y+3,label,21,RED)
	var start:=52+_length(m,label,21)
	m._rect(start,y+12,697-start,1,RULE)

func _option_text(m,id:String) -> String:
	var p=m.p
	match id:
		"resolution":
			var size:Vector2i=Save.WINDOWS[p.resolution]
			return "%d × %d"%[size.x,size.y]
		"fps": return str(p.fps)+" FPS" if p.fps else "제한 없음"
		"fullscreen": return "전체 화면" if p.fullscreen else "창 모드"
		"toggle_crouch": return "전환" if p.toggle_crouch else "누르고 있기"
		"assign","library": return "열기"
		_: return "켜짐" if p[id] else "꺼짐"

func _slider(m,id:String,y:int,fg:Color) -> void:
	var data:Array=STEPS[id]
	var n:int=m.p[id]
	var percent:float=float(n-data[0])/(data[1]-data[0])
	var value:="%d%%"%(n if id=="shake_power" else 10*n)
	if id=="scope_zoom": value="%.2f배"%(n*.01)
	if id=="text_speed": value="%d 글자/초"%n
	m._txt(334,y+13,value,16,fg,false,108,2)
	for i in 33:
		var x:=SLIDER_X+i*5
		m._rect(x,y+15,3,10,fg if float(i)/33<percent else Color("686262"))
	m._rect(SLIDER_X+roundi(percent*(SLIDER_W-3)),y+10,3,20,fg)

func _option(m,i:int,y:int) -> void:
	var id:=_id(i)
	var off:=_disabled(m,id)
	var selected:=row==i
	var fg:=DIM if off else WHITE
	var area:=Rect2(31,y,666,40)
	_hot_rects.append([area,"row"+str(i)])
	panel(m,area,selected)
	m._txt(48,y+11,_name(i),19,fg)
	if id=="bind":
		var text:String="새 키 입력 중" if i==capture else Keys.label(m.p,Keys.CODES[i])
		m._txt(386,y+11,text,18,RED if i==capture else fg,false,264,1)
	elif id in STEPS:
		_slider(m,id,y,fg)
		_chevron(m,323,y+20,-1,6,fg)
		_chevron(m,663,y+20,1,6,fg)
	else:
		var link:=id in ["library","assign"]
		if not link: _chevron(m,429,y+20,-1,6,fg)
		_chevron(m,663,y+20,1,6,fg)
		m._txt(445,y+10,_option_text(m,id),18,fg,false,212,1)
		if not link:
			var n:=2
			var current:=int(m.p[id])
			if id=="resolution":
				n=Save.WINDOWS.size()
			if id=="fps":
				n=Save.LIMITS.size()
				current=Save.LIMITS.find(m.p.fps)
			for j in n:
				m._rect(552-n*10+20*j,y+33,17,2,RED if j==current and not off else DIM)

func _help(m) -> void:
	m._txt(743,80,_name(row),22,RED)
	var body:String
	if tab==4:
		body="항목을 선택한 뒤 사용할 키를 누르세요. Esc로 취소합니다.\n\n영문자와 숫자, Shift, Ctrl, Tab, Space를 사용할 수 있습니다. M과 H는 기지 단축키로 고정됩니다.\n\n이미 사용 중인 키를 지정하면 두 기능의 키가 서로 바뀝니다."
		body+="\n\n기본 키    "+Keys.label({},Keys.CODES[row])
	else:
		body=HELP[_id(row)]
	var y:=114
	for line in body.split("\n"):
		if line.is_empty():
			y+=17
			continue
		var sentence:=""
		for word in line.split(" "):
			var add:String=sentence+" "+word if sentence!="" else word
			if _length(m,add,18)>480:
				m._txt(743,y,sentence,18,MUTED)
				sentence=word
				y+=24
			else: sentence=add
		m._txt(743,y,sentence,18,MUTED)
		y+=24

func _settings(m) -> void:
	_hot_rects.clear()
	_tabs(m)
	m._rect(706,74,2,580,Color("433a3b"))
	if tab==4:
		_section(m,87,"조작키 설정")
		for i in KEY_ROWS:
			_option(m,i+scroll,ROW_TOP+i*ROW_STEP)
		var bar_h:=roundi(580.0*KEY_ROWS/_rows())
		m._rect(706,74+roundi(float(580-bar_h)*scroll/(_rows()-KEY_ROWS)),2,bar_h,MUTED)
		_hot_rects.append([Rect2(700,74,17,580),"scroll"])
	else:
		var y:=ROW_TOP
		for i in _rows():
			var id:=_id(i)
			if GROUP.has(id):
				if i>0: y+=54
				_section(m,y-32,GROUP[id])
			_option(m,i,y)
			y+=ROW_STEP
	_help(m)
	var x:=31.0
	for def in [["ESC","뒤로","back"],["T","선택 항목 초기화","reset_one"],["R","모두 초기화","reset_all"]]:
		var muted:bool=def[2]=="reset_one" and _id(row) in ["library","assign"]
		if muted: continue
		var r:=keycap(m,x,666,def[0],def[1],_over==def[2])
		_hot_rects.append([r,def[2]])
		x=r.end.x+11
	if resetting:
		_hot_rects.clear()
		_modal(m,"모든 설정 초기화","게임 설정을 기본값으로 돌릴까요? 음악 보관함과 곡 지정은 유지됩니다.","초기화","yes")
	if _over!="": m.hover="setting"

func _change(m,delta:int) -> void:
	var id:=_id(row)
	if _disabled(m,id) or id in ["bind","assign","library"]: return
	var p=m.p
	match id:
		"resolution": p.resolution=posmod(p.resolution+delta,Save.WINDOWS.size())
		"fps": p.fps=Save.LIMITS[posmod(Save.LIMITS.find(p.fps)+delta,Save.LIMITS.size())]
		_:
			if id in STEPS:
				var data:Array=STEPS[id]
				p[id]=clampi(p[id]+data[2]*delta,data[0],data[1])
			else:
				p[id]=not p[id]
	_commit(m,id)

func _commit(m,id:String) -> void:
	if id in ["fullscreen","resolution","fps","vsync","all"]: apply(m)
	if id in ["music","sounds","voices","all"]: m.snd.level(m.p)
	if id=="voices": m.snd.say(m.p.voices%2,m.p.voices)
	else: m.snd.cue("click")
	m.save.store()

func _reset(m,all_options:bool) -> void:
	var id:=_id(row)
	if all_options:
		for key in Save.SETTINGS:
			m.p[key]={} if key=="binds" else _defaults[key]
		_commit(m,"all")
		resetting=false
	elif id=="bind":
		Keys.bind_key(m.p,Keys.CODES[row],Keys.CODES[row])
		_commit(m,id)
	elif not id in ["library","assign"]:
		m.p[id]=_defaults[id]
		_commit(m,id)

func _drag(m,pos:Vector2) -> void:
	if drag=="scroll":
		var height:=580.0*KEY_ROWS/_rows()
		scroll=clampi(roundi((pos.y-74-height*0.5)/(580-height)*(_rows()-KEY_ROWS)),0,_rows()-KEY_ROWS)
		row=clampi(row,scroll,scroll+KEY_ROWS-1)
	elif drag in STEPS:
		var scale:=clampf((pos.x-SLIDER_X)/SLIDER_W,0,1)
		var data:Array=STEPS[drag]
		m.p[drag]=data[0]+roundi(scale*(data[1]-data[0])/data[2])*data[2]
		if drag in ["music","sounds","voices"]: m.snd.level(m.p)

func _end_drag(m) -> void:
	if drag in STEPS: _commit(m,drag)
	drag=""

func _activate(m,point:Vector2=Vector2(-1,-1)) -> void:
	var id:=_id(row)
	if _disabled(m,id): return
	if id=="bind":
		capture=row
		m.snd.cue("click")
	elif id in ["library","assign"]:
		m._act(id)
	elif id in STEPS:
		if point.x>=SLIDER_X-7 and point.x<=SLIDER_X+SLIDER_W+7:
			drag=id
			_drag(m,point)
		else:
			_change(m,-1 if point.x>=0 and point.x<SLIDER_X else 1)
	else:
		_change(m,-1 if point.x>=0 and point.x<545 else 1)

func _confirm_reset() -> void:
	confirm_selected=false
	resetting=true
	_over=""
	_hot_rects.clear()

func _capture(m,k:int) -> void:
	if k==KEY_ESCAPE: capture=-1
	elif Keys.bind_key(m.p,Keys.CODES[capture],k):
		capture=-1
		_commit(m,"bind")
	else:
		m._message("사용할 수 없는 키입니다. 다른 키를 선택해 주세요.")

func _focus_row(n:int) -> void:
	row=clampi(n,0,_rows()-1)
	if tab==4: scroll=clampi(scroll,row-KEY_ROWS+1,row)
	_over=""

func _key(m,k:int) -> void:
	if capture>=0:
		_capture(m,k)
		return
	if resetting:
		match k:
			KEY_ESCAPE: resetting=false
			KEY_LEFT,KEY_RIGHT,KEY_TAB,KEY_A,KEY_D: confirm_selected=not confirm_selected
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if confirm_selected: _reset(m,true)
				else: resetting=false
		return
	match k:
		KEY_ESCAPE: m._act("back")
		KEY_F11: m._act("fullscreen")
		KEY_Q,KEY_E,KEY_TAB:
			select_tab(tab+(-1 if k==KEY_Q else 1))
			m.snd.cue("click")
		KEY_UP,KEY_W,KEY_DOWN,KEY_S: _focus_row(posmod(row+(-1 if k in [KEY_UP,KEY_W] else 1),_rows()))
		KEY_PAGEUP,KEY_PAGEDOWN: _focus_row(row+(-KEY_ROWS if k==KEY_PAGEUP else KEY_ROWS))
		KEY_HOME: _focus_row(0)
		KEY_END: _focus_row(_rows()-1)
		KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D: _change(m,-1 if k in [KEY_LEFT,KEY_A] else 1)
		KEY_KP_ENTER,KEY_ENTER,KEY_SPACE: _activate(m)
		KEY_T: _reset(m,false)
		KEY_R: _confirm_reset()

func _mouse(m,e) -> void:
	var point:Vector2=m.make_input_local(e).position
	var pressed:bool=e is InputEventMouseButton and e.pressed
	if drag!="":
		if e is InputEventMouseMotion:
			if e.button_mask&MOUSE_BUTTON_MASK_LEFT: _drag(m,point)
			else: _end_drag(m)
		elif e.button_index==MOUSE_BUTTON_LEFT and not pressed:
			_drag(m,point)
			_end_drag(m)
		return
	if capture>=0:
		if pressed: capture=-1
		return
	_over=""
	if pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and not resetting:
		if tab==4:
			var step:=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			scroll=clampi(scroll+step,0,_rows()-KEY_ROWS)
			row=clampi(row,scroll,scroll+KEY_ROWS-1)
			_hot_rects.clear()
		return
	for item in _hot_rects:
		if item[0].has_point(point):
			_over=item[1]
			break
	if _over=="": return
	var click:bool=pressed and e.button_index==MOUSE_BUTTON_LEFT
	if e is InputEventMouseButton and not pressed: return
	if resetting:
		confirm_selected=_over=="yes"
		if click:
			if confirm_selected: _reset(m,true)
			else: resetting=false
		return
	if _over.begins_with("row"):
		row=int(_over.substr(3))
		if click: _activate(m,point)
	elif click:
		match _over:
			"back": m._act("back")
			"prev","next": select_tab(tab+(-1 if _over=="prev" else 1))
			"reset_one": _reset(m,false)
			"reset_all": _confirm_reset()
			"scroll":
				drag="scroll"
				_drag(m,point)
			_:
				if _over.begins_with("tab"): select_tab(_over.substr(3).to_int())

func _navigate(m,k:int) -> void:
	var disabled:int=int(m.screen=="title" and not m.save.valid)
	var n:=_cards(m).size()
	var i:=clampi(m.focus+disabled,disabled,n-1)
	var first:=0 if i<4 else 4
	var last:=4 if i<4 else n
	if i<4: first=disabled
	if k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
		i=mini(i+4,n-1) if i<4 else maxi(i-4,disabled)
	elif k==KEY_TAB: i=disabled+posmod(i+1-disabled,n-disabled)
	else:
		i=first+posmod(i-first+(-1 if k in [KEY_LEFT,KEY_A] else 1),last-first)
	m.focus=i-disabled
	m.keyboard=true
	m.snd.cue("click")

func event(m,e:InputEvent) -> bool:
	if m.screen=="settings":
		if e is InputEventMouseMotion or e is InputEventMouseButton:
			_mouse(m,e)
		elif e is InputEventKey and e.pressed:
			var k:int=e.physical_keycode if e.physical_keycode else e.keycode
			if not e.echo or (capture<0 and k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]):
				_end_drag(m)
				_key(m,k)
		return true
	if m.screen in GRID and e is InputEventKey and e.pressed:
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_S,KEY_A,KEY_D,KEY_TAB]:
			_navigate(m,k)
			return true
	return false
