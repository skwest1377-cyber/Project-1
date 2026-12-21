extends RefCounted
## Both base facilities use the same selector and comparison panel. The
## campaign is only changed by explicit actions, never by previewing a part.
const EQ=preload("res://scripts/equipment.gd")
const Kit=preload("res://scripts/kit.gd")
const ICE=preload("res://scripts/profile.gd").ICE_ID
const DARK:=Color("111717")
const PANEL:=Color("1a2323")
const MID:=Color("333e32")
const EDGE:=Color("47514a")
const FAINT:=Color("293432")
const INK:=Color("0a1010")
const WHITE:=Color("f2f4e7")
const MUTED:=Color("a7b4a9")
const MINT:=Color("87e5ce")
const OLIVE:=Color("c1d782")
const AMBER:=Color("f4bd65")
const ROSE:=Color("ff9480")
const RARE:=Color("c8aeef")
const ROLES:=["균형형","근거리 기동형","중거리 시야형","기본 지급","추가 용량","추가 용량","대용량","기본 지급","기동형","반동 완화","저소음","섬광 감소","반동 완화","조준 보조","균형형","기동·회피형","기본 지급","추가 용량","저소음","","반동 완화","조준 보조"]
var item:=0
var socket:=0
var preview:=0
var replace:=-1
var support:=false
var shop_pick:=0

func _focus(g) -> void:
	g.buttons.clear()
	g.focus=0
	g.hover=""
	g.queue_redraw()

func _select_socket(g,n:int) -> void:
	if item>=2 or n<0 or n>=EQ.OPTIONS[item].size(): return
	socket=n
	preview=EQ.mods(g.p,item)[n]
	if g.screen=="shop":
		for candidate in EQ.OPTIONS[item][n]:
			if candidate>=0 and candidate not in g.p.owned and not EQ.rare(candidate):
				preview=candidate
				break
	shop_pick=preview

func _select_item(g,id:int) -> void:
	if id<0 or id>=5: return
	support=false
	item=id
	g.pick=int(item>=3)
	_select_socket(g,0)
	_focus(g)

func open(g) -> void:
	replace=-1
	_select_item(g,0 if g.screen=="shop" or g.pick==0 else 3)

func back(g) -> bool:
	if replace>=0:
		replace=-1
		_focus(g)
		return true
	if support:
		support=false
		_focus(g)
		return true
	return false

func _buy(g,id:int) -> void:
	if id<0 or id>ICE: return
	if EQ.rare(id):
		g._message("원정에서 회수하면 영구 보유합니다.")
	elif (g.p.ice if id==ICE else id in g.p.owned):
		g._message("이미 보유한 품목입니다.")
	elif g.p.money<EQ.PRICE:
		g._message("작전 자금이 %d C 부족합니다."%(EQ.PRICE-g.p.money))
	elif g.save.purchase(id):
		g.snd.cue("heal")
		g._message(("빙결석" if id==ICE else EQ.title(id))+" 구매 완료   /   장착할 수 있습니다.")
	else: g._message("저장하지 못했습니다. 구매를 취소합니다.")

func _install(g,id:int) -> void:
	if not EQ.fits(item,socket,id): return
	if id>=0 and id not in g.p.owned:
		g._message("원정에서 회수하세요." if EQ.rare(id) else "먼저 구매해 주세요.")
		return
	if EQ.mods(g.p,item)[socket]==id:
		preview=id
		return
	if g.save.equip(item,socket,id):
		preview=id
		g._message(EQ.title(id)+" 장착 완료" if id>=0 else "장착 해제 완료")
		g.snd.cue("heal")
	else: g._message("저장하지 못했습니다. 적용을 취소합니다.")

func _preset(g,n:int,loading:bool,confirmed:=false) -> void:
	if n not in [0,1,2] or g.pick!=0: return
	if loading:
		if not g.save.load_preset(0,n):
			g._message("먼저 구성을 저장하세요.")
			return
		if item<2: preview=EQ.mods(g.p,item)[socket]
		g._message("프리셋 0%d 적용 완료"%(n+1))
	elif not confirmed and not g.p.presets[0][n].is_empty():
		replace=n
		_focus(g)
	else:
		if g.save.save_preset(0,n): g._message("프리셋 0%d 저장 완료"%(n+1))
		else: g._message("프리셋을 저장하지 못했습니다.")
		if confirmed: back(g)

func action(g,id:String) -> void:
	var op:=id.get_slice("/",1)
	var arg:=int(id.get_slice("/",2))
	if op=="close":
		g._back()
		return
	if replace>=0:
		if op=="replace": _preset(g,replace,false,true)
		return
	match op:
		"hero": _select_item(g,3 if arg==1 else 0)
		"item": _select_item(g,arg)
		"socket": _select_socket(g,arg)
		"preview":
			if EQ.fits(item,socket,arg):
				preview=arg
				shop_pick=arg
		"install": _install(g,preview)
		"reset":
			if item<2: _install(g,EQ.defaults()[item][socket])
		"preset_save": _preset(g,arg,false)
		"preset_load": _preset(g,arg,true)
		"support_panel":
			support=not support
			_focus(g)
		"support":
			if arg==2 and not g.p.ice: _buy(g,ICE)
			elif arg==1 and g.p.cleared<1: g._message("전이된 항구를 완료하면 왕국 보호막이 열립니다.")
			elif g.save.choose_support(arg): g._message(g.TOOLS[arg]+" 장착 완료")
		"shop","loadout":
			g._show(op)
			if op=="shop" and item>=2: _select_item(g,0)
			elif item<2: _select_socket(g,socket)
		"shop_pick":
			if arg==ICE: support=true
			elif arg in EQ.CATALOG:
				_select_item(g,EQ.weapon(arg))
				socket=EQ.socket_of(arg)
				preview=arg
				shop_pick=arg
		"buy": _buy(g,arg)

# Buttons share the input registry with the pause screen, retaining
# controller-style focus cues while matching the armory's neutral palette.
func _button(g,x:int,y:int,w:int,h:int,label:String,id:String,tone:=WHITE,primary:=false,sz:=17) -> void:
	var r:=Rect2(x,y,w,h)
	var hot:bool=g._hit(r,id)
	var fill:Color=AMBER if hot else (tone if primary else PANEL)
	g._slab(r,fill,AMBER if hot else (tone if primary else EDGE),6)
	g._txt(x+7,y+(h-sz)*.5+1,label,sz,INK if hot or primary else tone,true,w-14,1)

func _header(g) -> void:
	g._rect(0,0,1280,720,Color("050909cf"))
	g._slab(Rect2(30,26,1220,668),DARK,EDGE,18)
	g._rect(31,54,5,32,OLIVE)
	g._txt(58,43,"보급관 상점" if g.screen=="shop" else "장비 로드아웃",30,WHITE,true)
	g._txt(59,79,"02   /   QUARTERMASTER" if g.screen=="shop" else "01   /   ARMORY",13,OLIVE,true)
	g._txt(356,51,"부품 수집",15,MUTED)
	g._txt(435,48,"%02d   /   %02d"%[g.p.owned.size(),EQ.CATALOG.size()],18,OLIVE,true)
	g._rect(356,80,192,3,EDGE)
	g._rect(356,80,192.0*g.p.owned.size()/float(EQ.CATALOG.size()),3,OLIVE)
	g._txt(618,57,"작전 자금",15,MUTED)
	g._txt(715,51,"%d C"%g.p.money,24,AMBER,true,124,2)
	_button(g,865,47,190,43,"장비대" if g.screen=="shop" else "보급관 상점","arm/loadout" if g.screen=="shop" else "arm/shop",OLIVE)
	_button(g,1065,47,155,43,"ESC   돌아가기","back",WHITE)
	g._rect(58,107,1162,1,EDGE)

func _left(g) -> void:
	for i in 2:
		var x:=58+i*138
		var r:=Rect2(x,124,132,123)
		var hot:bool=g._hit(r,"arm/hero/"+str(i))
		var on:bool=g.pick==i and not support
		g._slab(r,MID if on or hot else PANEL,AMBER if hot else (OLIVE if on else EDGE),6)
		g._portrait(i,Rect2(x+26,132,80,80))
		g._txt(x+7,220,g.NAMES[i],16,OLIVE if on else WHITE,true,118,1)
	for n in EQ.HERO_ITEMS[g.pick].size():
		var slot:int=EQ.HERO_ITEMS[g.pick][n]
		var y:int=259+n*79
		var area:=Rect2(58,y,270,72)
		var hot:bool=g._hit(area,"arm/item/"+str(slot))
		var on:bool=item==slot and not support
		g._slab(area,MID if hot or on else PANEL,AMBER if hot else (OLIVE if on else EDGE),6)
		g._rect(65,y+6,120,60,INK)
		Kit.panel(g,slot,Vector2(125,y+36),false,EQ.mods(g.p,slot))
		g._txt(194,y+15,g.SLOT[slot],14,OLIVE if on else MUTED)
		g._txt(194,y+36,g.GEAR[slot],18,WHITE,true,126)
	if g.pick==1:
		g._txt(60,440,"왕국 기사단   /   선봉",17,OLIVE,true)
		g._txt(60,468,"검술과 방어를 중심으로 전투합니다.",15,MUTED,false,266)
	_button(g,58,507,270,57,"연합 지원    /    "+g.TOOLS[g.p.support],"arm/support_panel",OLIVE,support,16)

func _display(g) -> void:
	g._txt(356,126,g.GEAR[item],25,WHITE,true,310)
	var visual:=EQ.mods(g.p,item).duplicate()
	var changed:bool=item<2 and preview!=visual[socket]
	if item<2: visual[socket]=preview
	g._txt(600,134,"장착 미리보기" if changed else g.SLOT[item],15,AMBER if changed else MUTED,false,192,2)
	g._rect(356,166,436,161,INK)
	for i in range(364,792,16): g._rect(i,166,1,161,Color("1c2826"))
	for i in range(174,327,16): g._rect(356,i,436,1,Color("1c2826"))
	for x in [364,784]:
		for y in [174,319]:
			g._rect(x if x==364 else x-10,y,11,2,OLIVE)
			g._rect(x,y if y==174 else y-10,2,11,OLIVE)
	Kit.panel(g,item,Vector2(574,246),true,visual)
	var power:="30 – 47" if item==4 else str(roundi(EQ.POWER[item]))
	var info:="피해  %s     /     공격 간격  %s초"%[power,str(EQ.DELAY[item])]
	if item==1: info="피해  "+power+"    /    좌클릭 단발"
	if item<2: info+="    /    %d발    /    전환  0.8초"%EQ.mag_size(visual[1])
	g._txt(357,338,info,16,MUTED,false,434)
	for i in EQ.OPTIONS[item].size():
		var id:int=EQ.mods(g.p,item)[i]
		var y:int=368+i*40
		var r:=Rect2(356,y,436,36)
		var hot:bool=g._hit(r,"arm/socket/"+str(i))
		var on:bool=socket==i
		g._slab(r,MID if hot or on else PANEL,AMBER if hot else (OLIVE if on else EDGE),5)
		if on: g._rect(357,y+6,3,24,OLIVE)
		g._txt(370,y+9,"0%d   /   "%(i+1)+EQ.GROUPS[EQ.GROUP_LAYOUT[item][i]],15,OLIVE if on else MUTED)
		if on and changed: id=preview
		Kit.Mods.badge(g,id,Rect2(495,y+5,52,26))
		g._txt(550,y+8,EQ.title(id),17,AMBER if on and changed else (WHITE if id>=0 else MUTED),true,207,2)
		g._txt(769,y+8,">",17,OLIVE if on else MUTED,true)
	if item==1:
		var mark:String={15:"Holosun",17:"9mm 15발",20:"Micro 9mm QUAD V Threaded"}.get(preview,"")
		g._txt(358,539,"P226    /    "+mark if not mark.is_empty() else "부품 선택은 이 장비에만 적용됩니다.",15,MUTED)
	if item>=2: _fixed(g)

func _fixed(g) -> void:
	var kind:=item-2
	var titles:=["근접 밀쳐내기","연속 검술과 반격","기습과 경직"]
	var actions:=[g._key(KEY_F)+"   /   근접 공격","좌클릭   /   공격    ·    "+g._key(KEY_F)+"   /   방어","우클릭   /   단축 공격"]
	var lines:=[
		["일반 악마를 밀치고 잠시 멈추게 합니다.","단축 공격을 마치면 직전 장비로 돌아갑니다."],
		["세 번의 검격을 연계할 수 있습니다.","적의 공격을 정확히 막은 직후 반격할 수 있습니다."],
		["일반 악마를 밀치고 0.5초 동안 기절시킵니다.","단축 공격을 마치면 직전 장비로 돌아갑니다."]]
	g._slab(Rect2(356,374,436,190),PANEL,EDGE,8)
	g._txt(375,394,"고정 장비    /    기본 지급",16,OLIVE,true)
	g._txt(375,435,titles[kind],26,WHITE,true)
	g._txt(375,490,actions[kind],17,MINT,false,396)
	g._txt(375,521,"장비 전환   0.5초",16,MUTED)
	g._portrait(g.pick,Rect2(827,142,142,142))
	g._txt(992,175,g.NAMES[g.pick],21,WHITE,true,215)
	g._txt(992,209,"미 해군 특수전단" if g.pick==0 else "왕국 기사단",16,OLIVE)
	g._rect(828,317,386,1,EDGE)
	g._txt(828,348,"전투 효과",21,WHITE,true)
	for n in 2: g._txt(828,395+n*34,lines[kind][n],17,MUTED,false,384)
	g._txt(828,506,"별도 장착 부품 없이 사용합니다.",16,OLIVE)

func _options(g) -> void:
	g._txt(820,127,EQ.GROUPS[EQ.GROUP_LAYOUT[item][socket]]+" 선택",20,WHITE,true)
	g._txt(988,132,"장착 후보   /   "+str(EQ.OPTIONS[item][socket].size()),14,MUTED,false,231,2)
	for n in EQ.OPTIONS[item][socket].size():
		var id:int=EQ.OPTIONS[item][socket][n]
		var y:int=163+n*50
		var r:=Rect2(820,y,400,45)
		var hot:bool=g._hit(r,"arm/preview/"+str(id))
		var on:=preview==id
		var owned:bool=id<0 or id in g.p.owned
		var installed:bool=id==EQ.mods(g.p,item)[socket]
		var status:="장착 중" if installed else ("해제" if id<0 else ("보유" if owned else ("원정 전용" if EQ.rare(id) else "100 C")))
		g._slab(r,MID if hot or on else PANEL,AMBER if hot else (OLIVE if on else EDGE),5)
		if on: g._rect(821,y+5,3,35,OLIVE)
		g._rect(831,y+4,51,37,INK)
		if id>=0: Kit.Mods.badge(g,id,Rect2(834,y+6,45,33))
		else: g._txt(831,y+10,"—",18,MUTED,true,51,1)
		g._txt(891,y+6,EQ.title(id),16,WHITE,true,177)
		g._txt(891,y+26,EQ.description(id),13,MUTED,false,320)
		if id>=0: g._txt(1050,y+7,ROLES[id],12,OLIVE,false,82,2)
		g._txt(1134,y+7,status,14,MINT if installed else (MUTED if owned else (RARE if EQ.rare(id) else AMBER)),true,73,2)

func _comparison(g) -> void:
	var before:=EQ.mods(g.p,item)
	var after:=before.duplicate()
	after[socket]=preview
	var rows:=[]
	for key in EQ.LABEL:
		var a:=EQ.total(before,key)
		var b:=EQ.total(after,key)
		if a==0 and b==0: continue
		if a!=b: rows.push_front([key,a,b])
		else: rows.append([key,a,b])
	if socket==1: rows.push_front(["cap",EQ.mag_size(before[1]),EQ.mag_size(after[1])])
	g._rect(820,371,400,30,FAINT)
	g._txt(835,378,"합산 능력치",15,OLIVE,true)
	g._txt(1014,378,"현재",14,MUTED,false,65,2)
	g._txt(1120,378,"변경 후",14,OLIVE,false,82,2)
	if rows.is_empty():
		g._txt(825,435,"기본 상태",19,WHITE,true,390,1)
		g._txt(825,473,"비교할 부품을 선택하세요.",15,MUTED,false,390,1)
	var step:=mini(26,170/maxi(1,rows.size()))
	for n in rows.size():
		var y:int=405+n*step
		var row:Array=rows[n]
		var up:bool=row[2]>row[1]
		var same:bool=row[1]==row[2]
		var beneficial:bool=not up if row[0] in ["shake","rise"] else up
		var tone:=WHITE if same else (MINT if beneficial else ROSE)
		var is_cap:bool=row[0]=="cap"
		var a_text:=str(row[1])+"발" if is_cap else EQ.signed(row[1])
		var b_text:=str(row[2])+"발" if is_cap else EQ.signed(row[2])
		g._txt(835,y,"탄창 용량" if is_cap else EQ.LABEL[row[0]],15,WHITE,false,169)
		g._txt(1014,y,a_text,15,MUTED,false,65,2)
		if not same: g._txt(1104,y,"↑" if up else "↓",15,tone,true)
		g._txt(1121,y,b_text,15,tone,true,81,2)

func _support(g) -> void:
	g._txt(356,131,"연합 지원",26,WHITE,true)
	g._txt(569,139,"파티 공용   /   작전마다 하나 선택",16,OLIVE,false,636,2)
	for n in 3:
		var y:int=193+n*126
		var active:bool=g.p.support==n
		var locked:bool=not g.save.support_open(n)
		g._slab(Rect2(356,y,864,111),MID if active else PANEL,OLIVE if active else EDGE,9)
		g._txt(382,y+21,"0%d     "%(n+1)+g.TOOLS[n],21,WHITE,true)
		g._txt(382,y+63,g.TOOL_DESC[n],17,MUTED,false,545)
		var label:="장착 중" if active else "선택"
		if locked: label="알파 01 완료 시 지급" if n==1 else "구매   /   100 C"
		_button(g,948,y+29,247,50,label,"arm/support/"+str(n),AMBER if locked else OLIVE,active)

func _footer(g) -> void:
	g._rect(58,585,1162,1,EDGE)
	if support:
		g._txt(58,621,"지원 효과는 전투 중 "+g._key(KEY_C)+"키로 사용합니다.",18,MUTED)
		_button(g,941,609,278,51,"장비로 돌아가기","arm/support_panel",OLIVE,true)
		return
	if g.pick==0:
		for n in 3:
			var x:=58+n*185
			var empty:bool=g.p.presets[0][n].is_empty()
			g._txt(x,601,"프리셋 0%d"%(n+1),15,MUTED if empty else OLIVE,true)
			g._txt(x+77,602,"비어 있음" if empty else "저장됨",13,MUTED,false,86,2)
			_button(g,x,629,79,37,"저장","arm/preset_save/"+str(n),WHITE,false,15)
			_button(g,x+84,629,79,37,"적용","arm/preset_load/"+str(n),MUTED if empty else OLIVE,false,15)
	if item>=2:
		g._txt(651,627,"장비 목록에서 다른 무장을 선택할 수 있습니다.",17,MUTED,false,566,2)
		return
	var current:int=EQ.mods(g.p,item)[socket]
	var same:=current==preview
	var owned:bool=preview<0 or preview in g.p.owned
	var base:int=EQ.defaults()[item][socket]
	var reset_label:="해제" if base<0 else "기본 복원"
	var hint:="구매한 부품은 기지에 영구 보관됩니다."
	if not owned and EQ.rare(preview): hint="현장 보급지에서 획득 후 귀환하면 영구 보유합니다."
	elif socket==1: hint="선택한 용량의 탄창을 다음 출격 때 지급합니다."
	elif same: hint="다른 부품을 선택하면 변경 후 능력치를 확인할 수 있습니다."
	if EQ.HINTS.has(preview) and (owned or not EQ.rare(preview)): hint=EQ.HINTS[preview]
	g._txt(636,600,hint,15,MUTED,false,583,2)
	_button(g,638,629,150,37,reset_label,"arm/reset",MUTED if current==base else WHITE,false,16)
	var can_buy:=not owned and not EQ.rare(preview)
	var label:="보유 중" if owned else ("구매   100 C" if can_buy else "원정 회수")
	if preview<0: label="미장착"
	_button(g,801,629,183,37,label,"arm/buy/"+str(preview),AMBER if can_buy else MUTED,can_buy,16)
	var equip_label:="적용 중" if same else ("해제" if preview<0 else "장착")
	_button(g,997,629,222,37,equip_label,"arm/install",OLIVE if owned and not same else MUTED,owned and not same,17)

func draw(g) -> void:
	_header(g)
	_left(g)
	if support: _support(g)
	else:
		_display(g)
		if item<2:
			_options(g)
			_comparison(g)
	_footer(g)
	if replace>=0:
		g.buttons.clear()
		g.hover=""
		g._rect(0,0,1280,720,Color("050909cd"))
		g._slab(Rect2(325,212,630,294),DARK,EDGE,18)
		g._txt(368,250,"프리셋 0%d  /  덮어쓰기"%(replace+1),30,WHITE,true)
		g._txt(368,317,"저장된 프리셋을 현재 장비 구성으로 바꿀까요?",20,MUTED,false,530)
		_button(g,367,402,259,57,"취소","arm/close")
		_button(g,646,402,264,57,"저장","arm/replace",OLIVE,true)
