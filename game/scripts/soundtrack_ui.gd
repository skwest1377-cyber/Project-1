extends RefCounted
## Separate library navigation from campaign navigation. Paths never enter a save game.
const RED=Color("ff4246")
const FG=Color("faf7f6")
const DIM=Color("bcb5b7")
const EDGE=Color("48393c")
const SOFT=Color("83777a")
const HOT=Color("302729")
const HEADER=Rect2(25,20,176,58)
const MODES={"repeat":"한 곡 반복","order":"폴더 순차","shuffle":"폴더 무작위","default":"기본 음악"}
const N=9
var parent:="title"
var source_page:="library"
var browse:=[]
var row:={}
var list:=[]
var selected:=0
var first:=0
var reverse:=false
var query:=""
var mode:="repeat"
var target:=0
var copy_from:=-1
var confirmation:=false
var search:LineEdit
var chooser:FileDialog

func open(m,which:String):
	parent=m.screen
	source_page=which
	browse.clear()
	row={}
	query=""
	selected=0
	first=0
	confirmation=false
	copy_from=-1
	target=maxi(0,m.snd.current_slot)
	m.snd.library.refresh()
	page(m,which)

func page(m,which):
	m._show(which)
	confirmation=false
	copy_from=-1
	if which=="library":
		ensure_search(m)
		search.visible=true
		search.text=query
		refresh(m)
	elif is_instance_valid(search):
		search.visible=false
		search.release_focus()

func leave(m):
	if is_instance_valid(search):
		search.release_focus()
		search.visible=false
	m.snd.stop_preview()
	copy_from=-1

func back(m):
	if confirmation:
		confirmation=false
		return
	if copy_from>=0:
		copy_from=-1
		return
	if m.screen=="library" and not browse.is_empty():
		up(m)
		return
	if m.screen!=source_page:
		page(m,source_page)
		return
	m._show(parent)

func ensure_search(m):
	if is_instance_valid(search): return
	search=LineEdit.new()
	search.position=Vector2(313,102)
	search.size=Vector2(310,42)
	search.placeholder_text="음악 검색"
	search.clear_button_enabled=true
	search.add_theme_font_override("font",m.FACE)
	search.add_theme_font_size_override("font_size",17)
	search.add_theme_color_override("font_color",FG)
	search.add_theme_color_override("caret_color",RED)
	search.add_theme_color_override("font_placeholder_color",DIM)
	for id in ["normal","focus","read_only"]:
		var box=StyleBoxFlat.new()
		box.bg_color=Color("130f10")
		box.set_border_width_all(1)
		box.border_color=RED if id=="focus" else EDGE
		box.content_margin_left=13
		box.content_margin_right=9
		search.add_theme_stylebox_override(id,box)
	search.text_changed.connect(func(value):
		query=value
		first=0
		selected=0
		refresh(m))
	m.add_child(search)

func dialog(m,folder:bool,replace:bool):
	if is_instance_valid(chooser) and chooser.visible: return
	var picker=FileDialog.new()
	chooser=picker
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.file_mode=FileDialog.FILE_MODE_OPEN_DIR if folder else (FileDialog.FILE_MODE_OPEN_FILE if replace else FileDialog.FILE_MODE_OPEN_FILES)
	picker.use_native_dialog=true
	picker.title="원본 경로 다시 연결" if replace else ("음악 폴더 등록" if folder else "음악 파일 등록")
	if not folder: picker.filters=PackedStringArray(["*.mp3,*.wav,*.ogg,*.flac,*.m4a,*.aac,*.opus,*.aiff,*.wma,*.alac,*.aif ; 음악 파일","* ; 모든 파일"])
	var old=String(row.get("path","")) if replace else ""
	picker.files_selected.connect(func(paths): import_paths(m,Array(paths),old); picker.queue_free())
	picker.file_selected.connect(func(path): import_paths(m,[path],old); picker.queue_free())
	picker.dir_selected.connect(func(path): import_paths(m,[path],old); picker.queue_free())
	picker.canceled.connect(picker.queue_free)
	m.add_child(picker)
	picker.popup_centered_ratio(.8)

func import_paths(m,paths:Array,old:String=""):
	if paths.is_empty(): return
	var lib=m.snd.library
	if old!="":
		if not lib.relink(old,paths[0]):
			m._message("경로를 확인하세요. 기존 항목은 유지됩니다.")
			return
		m._message("원본 위치를 다시 연결했습니다.")
	else:
		var count=lib.add(paths)
		m._message("%d개 등록 완료"%count if count else "이미 등록했거나 열 수 없는 경로입니다.")
	browse.clear()
	query=""
	if is_instance_valid(search): search.text=""
	first=0
	refresh(m)
	for i in list.size():
		if list[i].path==lib.clean(paths[0]):
			select(i)
			break

func refresh(m):
	list=[]
	var base:String=browse.back() if not browse.is_empty() else ""
	for item in m.snd.library.entries(base):
		if query.is_empty() or item.name.to_lower().contains(query.to_lower()): list.append(item)
	if reverse: list.reverse()
	confirmation=false
	if list.is_empty():
		row={}
		first=0
		selected=0
	else:
		var keep=selected
		for i in list.size():
			if list[i].path==row.get("path",""): keep=i
		select(keep)

func select(index:int):
	if list.is_empty(): return
	selected=clampi(index,0,list.size()-1)
	first=clampi(first,maxi(0,selected-N+1),mini(selected,maxi(0,list.size()-N)))
	if list[selected].path!=row.get("path",""):
		mode="order" if list[selected].folder else "repeat"
		confirmation=false
	row=list[selected]

func enter(m):
	if row.is_empty() or row.missing: return
	if not row.folder:
		m.snd.preview(row.path,"repeat")
		return
	browse.append(row.path)
	query=""
	search.text=""
	row={}
	selected=0
	first=0
	refresh(m)

func up(m):
	if browse.is_empty(): return
	var last=browse.pop_back()
	query=""
	search.text=""
	row={"path":last}
	mode="order"
	first=0
	refresh(m)

func event(m,e)->bool:
	if is_instance_valid(chooser) and chooser.visible: return false
	if e is InputEventMouseButton and e.pressed:
		var pt=m.make_input_local(e).position
		if m.screen=="library":
			if search.get_rect().has_point(pt): return false
			search.release_focus()
			if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				first=clampi(first+(-3 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 3),0,maxi(0,list.size()-N))
				return true
			if e.button_index==MOUSE_BUTTON_LEFT and e.double_click and Rect2(35,203,718,396).has_point(pt):
				var idx=first+floori((pt.y-203)/44.0)
				if idx<list.size():
					select(idx)
					enter(m)
				return true
		if e.button_index==MOUSE_BUTTON_RIGHT:
			back(m)
			return true
	if e is InputEventKey and e.pressed:
		var k=e.physical_keycode if e.physical_keycode else e.keycode
		if is_instance_valid(search) and search.has_focus():
			if k in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
				search.release_focus()
				return true
			return false
		if k==KEY_ESCAPE or k==KEY_F11: return false
		if k==KEY_TAB:
			page(m,"library" if m.screen=="assign" else "assign")
			return true
		if m.screen=="library":
			match k:
				KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN: select(selected+(1 if k in [KEY_DOWN,KEY_PAGEDOWN] else -1)*(N if k in [KEY_PAGEUP,KEY_PAGEDOWN] else 1))
				KEY_BACKSPACE: up(m)
				KEY_ENTER,KEY_KP_ENTER: enter(m)
				KEY_SPACE: act(m,"listen")
				KEY_F: search.grab_focus()
				KEY_O: dialog(m,e.shift_pressed,false)
				KEY_LEFT,KEY_RIGHT: act(m,"prev" if k==KEY_LEFT else "next")
				KEY_A: act(m,"apply")
				_: return false
		else:
			match k:
				KEY_UP: target=maxi(0,target-2)
				KEY_DOWN: target=mini(28,target+2 if target else 1)
				KEY_LEFT,KEY_RIGHT: target=clampi(target+(1 if k==KEY_RIGHT else -1),0,28)
				KEY_ENTER,KEY_KP_ENTER: page(m,"library")
				KEY_SPACE: act(m,"test")
				_: return false
		return true
	return false

func act(m,id:String):
	var op=id.get_slice("/",0)
	var arg=id.get_slice("/",1).to_int()
	var lib=m.snd.library
	if op!="remove": confirmation=false
	match op:
		"add","dir": dialog(m,op=="dir",false)
		"link":
			if not row.is_empty(): dialog(m,row.folder,true)
		"sort":
			reverse=not reverse
			refresh(m)
		"refresh":
			lib.refresh()
			refresh(m)
			m._message("보관함을 새로 고쳤습니다.")
		"clear": m._message("임시 파일 %d개 정리 완료"%m.snd.clear_cache())
		"up": up(m)
		"item": select(arg)
		"page": first=clampi(first+arg*N,0,maxi(0,list.size()-N))
		"remove":
			if row.is_empty(): return
			if confirmation:
				lib.remove(row.path)
				row={}
				refresh(m)
				m._message("등록을 해제했습니다. 원본 파일은 유지됩니다.")
			else: confirmation=true
		"mode": mode="shuffle" if mode=="order" else "order"
		"listen":
			if m.snd.now().preview and not row.is_empty() and (m.snd.now().path==row.path or row.folder and m.snd.now().path.begins_with(row.path+"/")): m.snd.stop_preview()
			elif not row.is_empty() and not row.missing: m.snd.preview(row.path,mode)
		"stop": m.snd.stop_preview()
		"test":
			if m.snd.now().preview: m.snd.stop_preview()
			else: m.snd.preview_slot(target)
		"prev","next": target=posmod(target+(1 if op=="next" else -1),29)
		"library","assign": page(m,op)
		"slot":
			if copy_from>=0:
				if lib.copy_slot(copy_from,arg): m._message(label(m,arg)+"에 복사했습니다.")
				copy_from=-1
			target=arg
		"copy": copy_from=target if copy_from<0 else -1
		"default":
			if lib.assign(target,"","default"): m._message("기본 음악으로 복원했습니다.")
		"apply":
			if not row.is_empty() and not row.missing and lib.assign(target,row.path,mode):
				m.snd.stop_preview()
				m._message(label(m,target)+"에 지정했습니다.")
			else: m._message("등록된 음악이나 폴더를 선택하세요.")

func label(m,i:int)->String:
	if i==0: return "메인 화면 · 기지"
	var sector=(i+1)/2
	return m.Atlas.code(sector)+"   "+m.AREAS[sector-1]+("    /    전투" if i%2 else "    /    보스")

func caption(s:String,limit:int)->String:
	if s.length()<=limit: return s
	return s.left(limit-3)+"…"

func button(m,x,y,w,h,title,action,on=false,enabled=true,sz=17):
	var r=Rect2(x,y,w,h)
	var hot=enabled and m._hit(r,"musicui/"+action,false)
	m.draw_rect(r,Color("512326") if on else (HOT if hot else Color("100d0ecb")))
	m.draw_rect(r,RED if on else (DIM if hot else EDGE),false,1)
	m._txt(x+7,y+(h-sz)*.5-2,title,sz,FG if enabled else SOFT,false,w-14,1)

func draw(m):
	m.menu.background(m)
	m.menu.header(m,"음악 보관함" if m.screen=="library" else "재생 구간 설정")
	m._hit(HEADER,"back",false)
	m._rect(902,48,350,4,Color("050303"))
	button(m,914,26,151,44,"음악 보관함","library",m.screen=="library")
	button(m,1072,26,171,44,"재생 구간 설정","assign",m.screen=="assign")
	if m.screen=="library": library_page(m)
	else: assignment_page(m)
	m._rect(35,642,1208,1,EDGE)
	var back_rect=m.menu.keycap(m,36,659,"ESC","뒤로")
	m._hit(back_rect,"back",false)
	m._txt(187,667,"TAB    화면 전환",16,DIM)
	var n=m.snd.now()
	if n.preview or n.loading:
		m._txt(388,666,("준비 중    " if n.loading else "미리 듣기    ")+caption(n.title,40),17,FG,false,627)
		button(m,1070,654,173,44,"미리 듣기 종료","stop",true)
	elif m.screen=="library":
		m._txt(440,667,"더블클릭    폴더 열기 · 곡 듣기       SPACE    미리 듣기       A    지정",16,DIM,false,800,2)
	else: m._txt(440,667,"방향키    구간 선택       SPACE    미리 듣기       ENTER    음악 선택",16,DIM,false,800,2)

func library_page(m):
	button(m,35,102,131,42,"+  파일 추가","add")
	button(m,174,102,131,42,"+  폴더 추가","dir")
	button(m,631,102,122,42,"이름순   "+("↓" if reverse else "↑"),"sort")
	button(m,35,158,70,32,"상위","up",false,not browse.is_empty(),15)
	var path="등록한 파일과 폴더" if browse.is_empty() else "  /  ".join(browse.map(func(p):return p.get_file()))
	if path.length()>42: path="…"+path.right(41)
	m._txt(118,162,path,17,DIM,false,465)
	m._txt(580,162,"%d개 항목"%list.size(),16,DIM,false,168,2)
	for i in N:
		var idx=first+i
		if idx>=list.size(): break
		var item=list[idx]
		var y=203+44*i
		var box=Rect2(35,y,718,42)
		var hot=m._hit(box,"musicui/item/"+str(idx),false)
		m.draw_rect(box,HOT if idx==selected or hot else Color("170e10ca"))
		if idx==selected: m._rect(35,y,3,42,RED)
		elif hot: m.draw_rect(box,DIM,false,1)
		var ink=RED if item.missing else FG
		if item.folder:
			m._rect(52,y+15,21,14,ink)
			m._rect(52,y+12,10,4,ink)
		else:
			m.draw_circle(Vector2(59,y+25),4,ink)
			m._rect(62,y+13,2,12,ink)
			m._rect(62,y+12,8,3,ink)
		m._txt(89,y+9,caption(item.name,56),18,ink,false,546)
		m._txt(645,y+11,"경로 끊김" if item.missing else ("폴더   >" if item.folder else item.name.get_extension().to_upper()),14,DIM,false,86,2)
	if list.is_empty():
		m.draw_rect(Rect2(35,203,718,391),Color("191012a6"))
		m._txt(42,363,"등록된 음악이 없습니다." if query=="" else "검색 결과가 없습니다.",23,FG,false,700,1)
		m._txt(42,406,"위에서 파일이나 폴더를 추가하세요." if query=="" else "다른 검색어를 입력해 보세요.",17,DIM,false,700,1)
	button(m,35,604,112,30,"새로고침","refresh",false,true,15)
	button(m,154,604,135,30,"임시 파일 정리","clear",false,true,15)
	m._txt(396,608,"%d – %d   /   %d"%[mini(first+1,list.size()),mini(first+N,list.size()),list.size()],15,DIM,false,254,2)
	button(m,666,604,40,30,"<","page/-1",false,first>0)
	button(m,712,604,41,30,">","page/1",false,first+N<list.size())
	m._rect(782,100,1,523,Color("8d8182"))
	var present=not row.is_empty()
	var ready=present and not row.missing
	var fold=present and row.folder
	m._txt(815,103,"선택한 음악",21,RED)
	m._txt(815,150,caption(row.name,35) if present else "음악을 선택하세요",23,FG,false,426)
	var detail=String(row.get("path","MP3, WAV, FLAC 등 다양한 형식 지원"))
	m._txt(815,189,("…"+detail.right(53)) if detail.length()>54 else detail,14,DIM,false,426)
	button(m,815,223,207,43,"미리 듣기","listen",false,ready)
	button(m,1031,223,211,43,MODES[mode]+("   ›" if fold else ""),"mode",false,ready and fold)
	button(m,815,276,207,37,"경로 다시 연결","link",false,present,16)
	button(m,1031,276,211,37,"해제 확인" if confirmation else "등록 해제","remove",confirmation,present,16)
	m._rect(815,343,427,1,EDGE)
	m._txt(815,366,"재생 구간",21,RED)
	m._txt(1075,370,"%02d   /   29"%(target+1),16,DIM,false,163,2)
	button(m,815,410,42,43,"<","prev")
	button(m,864,410,329,43,label(m,target),"assign")
	button(m,1200,410,42,43,">","next")
	var old=m.snd.library.slot(target)
	m._txt(815,470,"현재    "+(caption(old.path.get_file(),34) if old.path else "기본 음악"),16,DIM,false,425)
	button(m,815,513,427,54,"선택한 음악 지정","apply",ready,ready,20)
	button(m,815,578,427,45,"전체 구간 보기","assign")

func assignment_page(m):
	var lib=m.snd.library
	m._txt(37,98,"작전 구역",18,RED)
	m._txt(375,98,"일반 전투",18,RED)
	m._txt(817,98,"보스전",18,RED)
	m._rect(35,127,1208,1,EDGE)
	for i in 15:
		var y=135+i*29
		var area="타이틀 · 기지 · 출격 준비 · 결과" if i==0 else m.Atlas.code(i)+"      "+m.AREAS[i-1]
		m._txt(40,y+3,area,16,FG if target==0 and i==0 or (target+1)/2==i else DIM,false,315)
		for col in (1 if i==0 else 2):
			var slot=i*2-1+col if i else 0
			var x=361+col*444
			var w=438 if i else 882
			var r=Rect2(x,y,w,27)
			var hot=m._hit(r,"musicui/slot/"+str(slot),false)
			var item=lib.slot(slot)
			var active=target==slot
			m.draw_rect(r,Color("512125") if active else (HOT if hot else Color("191315")))
			if active or hot: m.draw_rect(r,RED if active else DIM,false,1)
			var title="기본 음악" if item.mode=="default" else caption(item.path.get_file(),45)
			m._txt(x+12,y+3,title,15,FG if active or item.path else SOFT,false,w-115)
			if item.mode!="default": m._txt(x+w-107,y+4,MODES[item.mode],14,DIM,false,96,2)
	m._txt(37,590,label(m,target) if copy_from<0 else "복사할 대상 구간을 클릭하세요",18,FG,false,422)
	button(m,485,582,177,43,"미리 듣기 종료" if m.snd.now().preview else "미리 듣기","test")
	button(m,670,582,177,43,"복사 취소" if copy_from>=0 else "다른 구간에 복사","copy",copy_from>=0)
	button(m,855,582,176,43,"기본 음악 복원","default")
	button(m,1039,582,204,43,"음악 선택   ›","library",true)

