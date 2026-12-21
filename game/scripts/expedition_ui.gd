extends RefCounted
const Run=preload("res://scripts/expedition.gd")
const Mods=preload("res://scripts/attachments.gd")
const Gear=preload("res://scripts/equipment.gd")
const TINT=[Color("76e6dc"),Color("ffbf67"),Color("bcacf9"),Color("99dc8b")]
const OLIVE=Color("c1d782")
const GLASS=Color("101918f5")
const PANEL=Color("1a2626")
const BORDER=Color("465953")
const PAGE_SIZE=12
var selected:=""
var index:=-1
var retry:=false
var tab:=0
var weapon:=0
var socket:=0
var page_index:=0

func _inventory(g)->Dictionary:
	return g.drill.kit if g.drill.training else g.p

func open(g,page:String)->void:
	if g.drill.training and page!="bag": return
	if not is_instance_valid(g.fight) or g.fight.delay>0: return
	if page=="cards" and not Run.open_station(g.p.run,g.fight.station):
		g._message("보급지에 가까이 가세요." if g.fight.station<0 else "이미 특성을 선택한 보급지입니다.")
		return
	selected=""
	index=-1
	tab=0
	weapon=clampi(g.fight.actors[0].stance,0,1)
	socket=0
	page_index=0
	g.fight.input_edges.clear()
	g.fight.ui_open=true
	g.fight.process_mode=Node.PROCESS_MODE_INHERIT
	g._show(page)

func _sync(g) -> void:
	g.fight.update_config(Run.config(_inventory(g)))
	g._checkpoint()

func _tab(g,to:int)->void:
	tab=clampi(to,0,2)
	selected=""
	index=-1
	page_index=0
	socket=0
	g.buttons.clear()
	g.focus=tab
	g.hover=""

func _equip(g,slot_id:int,socket_id:int,id:int) -> void:
	if not Run.equip(_inventory(g),slot_id,socket_id,id): return
	_sync(g)
	g.snd.cue("swap")
	g._message("현장 장착   /   "+Gear.short_title(id) if id>=0 else "장착 해제 완료")
	selected=""
	index=-1

func _schedule(g,id:int)->void:
	var h:Dictionary=g.fight.actors[0]
	if h.reload_time>0:
		g._message("장전을 마친 뒤 지정하세요.")
		return
	for mag in h.mags[weapon]:
		if mag.id!=id: continue
		h.next_mag[weapon]=-1 if h.next_mag[weapon]==id else id
		g.snd.cue("swap")
		g._checkpoint()
		return

func action(g,id:String) -> void:
	var r:Dictionary=_inventory(g).run
	if r.is_empty(): return
	var arg=id.get_slice("/",2)
	var op=id.get_slice("/",1)
	if g.drill.training and op not in ["bag","stock","tab","weapon","socket","fit","mag","page"]: return
	if op in ["roll","card"] and (g.screen!="cards" or g.fight.station<0 or g.fight.station!=r.station): return
	match op:
		"bag": open(g,"bag")
		"cards": open(g,"cards")
		"card":
			if Run.choose(r,int(arg)):
				g._checkpoint()
				g.snd.cue("loot")
				g._resume()
				g._message("특성 획득   ·   "+Run.CARDS[r.perks.back()][0])
		"roll":
			if Run.reroll(r):
				_sync(g)
				g.snd.cue("swap")
		"tab": _tab(g,int(arg))
		"stock":
			var part:=int(arg)
			if not g.drill.training or part not in g.drill.kit.owned or part not in Gear.CATALOG: return
			weapon=Gear.weapon(part)
			_tab(g,2 if Gear.mag_size(part)>0 else 1)
			socket=Gear.socket_of(part)
		"weapon":
			weapon=clampi(int(arg),0,1)
			_tab(g,tab)
		"socket":
			if int(arg)>=0 and int(arg)<Gear.OPTIONS[weapon].size():
				socket=int(arg)
				if socket==1: _tab(g,2)
		"fit": _equip(g,weapon,socket,int(arg))
		"equip":
			if selected in ["bag","safe"] and index>=0 and index<r[selected].size():
				var part:int=r[selected][index]
				if Gear.mag_size(part)>0:
					weapon=Gear.weapon(part)
					_tab(g,2)
				else: _equip(g,Gear.weapon(part),Gear.socket_of(part),part)
		"mag": _schedule(g,int(arg))
		"page": page_index+=int(arg)
		"slot":
			var i=int(id.get_slice("/",3))
			if arg not in Run.CAP: return
			if selected=="":
				if i>=0 and i<r[arg].size():
					selected=arg
					index=i
			else:
				if Run.transfer(r,selected,index,arg,i): _sync(g)
				selected=""
				index=-1
		"stop":
			retry=arg=="retry"
			g._show("abort")
		"abort":
			g._settle(false,g.fight.kills,g.fight.seconds)
			if retry: g._begin()

func draw(g) -> void:
	if g.screen=="abort":
		confirm(g)
		return
	var training:bool=g.drill.training
	var r:Dictionary=_inventory(g).run
	if g.screen=="cards":
		cards(g,r)
		return
	g._fade(615,0,140,720,0,.62)
	g._rect(755,0,525,720,GLASS)
	g._rect(755,0,2,720,BORDER)
	g._txt(783,28,"훈련 가방" if training else "현장 장비",26,g.WHITE,true)
	g._txt(935,34,"실시간 훈련 중" if training else "실시간 전투 중",15,g.RED,true)
	if training: g._txt(1082,34,"훈련 종료 시 복원",15,OLIVE,true,170,2)
	else: g._txt(1098,30,"%d C"%r.cash,21,g.GOLD,true,155,2)
	for i in 3:
		g._btn(783+i*159,74,151,40,["보유 부품" if training else "전리품","현장 모딩","탄창"][i],"run/tab/"+str(i),3 if i==tab else 0,17)
	if tab==0 and training: _stock(g)
	elif tab==0: bag(g,r)
	else:
		for i in 2:
			g._btn(783+i*239,131,230,39,g.GEAR[i],"run/weapon/"+str(i),1 if weapon==i else 0,17)
		if tab==1: mods(g)
		else: magazines(g)
	if training: g._txt(784,666,g._key(KEY_I)+"   훈련 가방 닫기",15,g.SOFT)
	elif g.fight.station>=0 and r.stations[g.fight.station] is Array and not r.stations[g.fight.station].is_empty():
		g._btn(783,652,227,44,"특성 선택   "+g._key(KEY_G),"run/cards",3,17)
	elif g.fight.station>=0: g._txt(784,666,"이 보급지에서 특성 선택 완료",15,OLIVE)
	else: g._txt(784,666,"보급지에서 특성 선택 가능",15,g.SOFT)
	g._btn(1021,652,231,44,"닫기   ESC","back",0,17)

func cards(g,r:Dictionary)->void:
	var t:=clampf(g.age/.22,0.0,1.0)
	var y:=roundi(-240.0*pow(1.0-t,3.0))
	g._slab(Rect2(71,y-17,1138,249),GLASS,BORDER,13)
	g._rect(91,y+14,4,27,OLIVE)
	g._txt(106,y+15,"보급지 0%d   /   원정 특성 선택"%(r.station+1),21,g.WHITE,true)
	g._txt(443,y+19,"실시간 전투 중   ·   이탈한 뒤 돌아와도 후보가 유지됩니다.",15,g.SOFT,false,686,2)
	for i in r.offers.size():
		var id=r.offers[i]
		var card=Run.CARDS[id]
		var kind=int(id/6)
		var x:int=91+i*370
		var box=Rect2(x,y+56,358,111)
		var hot=g._hit(box,"run/card/"+str(i))
		var tint=TINT[kind]
		g._slab(box,Color("314139") if hot else PANEL,tint if hot else BORDER,9)
		g._rect(x+1,y+71,4,64,tint)
		g._txt(x+18,y+69,Run.GROUPS[kind],14,tint)
		g._txt(x+17,y+93,card[0],22,g.WHITE,true,324)
		g._txt(x+18,y+130,card[1],16,tint,false,324)
	g._txt(93,y+192,"특성  %d / 5    ·    적용 기간은 이번 원정까지입니다."%r.perks.size(),15,OLIVE)
	if r.rerolls>0: g._btn(748,y+180,220,39,"다시 뽑기   × %d"%r.rerolls,"run/roll",3,16)
	g._btn(980,y+180,208,39,"닫기   ESC","back",0,16)

func slot(g,r:Dictionary,k:String,i:int,x:int,y:int,w:int,h:int)->void:
	var box=Rect2(x,y,w,h)
	var hot=g._hit(box,"run/slot/"+k+"/"+str(i))
	var active=selected==k and index==i
	var c=g.CYAN if k=="safe" else BORDER
	g._slab(box,g.LITE if hot or active else PANEL,g.GOLD if active else (g.WHITE if hot else c),5)
	if i<r[k].size():
		var item=r[k][i]
		var t=g.GOLD if Gear.rare(item) else g.WHITE
		if w>=200: Mods.badge(g,item,Rect2(x+7,y+4,37,h-8))
		g._txt(x+(46 if w>=200 else 6),y+(h-16)*.5,Gear.short_title(item),15 if w>=200 else 13,t,true,w-(48 if w>=200 else 12),1)
	else: g._txt(x,y+(h-16)*.5,"＋",15,g.SOFT,false,w,1)

func bag(g,r:Dictionary)->void:
	g._txt(783,132,"보호 칸  %d / 2      ·      실패 시 %d C 보전"%[r.safe.size(),Run.insured(r)],16,g.CYAN,true)
	for i in 2: slot(g,r,"safe",i,783+i*238,158,230,37)
	g._txt(783,208,"일반 칸  %d / 8"%r.bag.size(),16,g.WHITE,true)
	for i in 8: slot(g,r,"bag",i,783+i%2*238,235+int(i/2)*38,230,33)
	var n=r.pending.size()
	if n>0:
		g._txt(783,393,"현장 보류  %d   ·   귀환 전에 옮기세요"%n,15,g.RED,true)
		for i in n: slot(g,r,"pending",i,783+i%3*158,415+int(i/3)*29,151,26)
	else:
		g._txt(783,393,"적용 중인 특성",15,g.GOLD,true)
		for i in r.perks.size():
			var id=r.perks[i]
			g._txt(783,418+i*22,Run.CARDS[id][0],15,TINT[int(id/6)],true,168)
			g._txt(958,418+i*22,Run.CARDS[id][1],14,g.SOFT,false,288)
	g._rect(783,539,469,1,BORDER)
	if selected!="" and index<r[selected].size():
		var item=r[selected][index]
		g._txt(783,551,Gear.short_title(item),18,g.GOLD,true,303)
		g._txt(1107,552,"중복 +%d C"%Run.price(r,item) if item in g.p.owned else "귀환 시 등록",15,g.SOFT,false,137,2)
		g._txt(783,580,Gear.description(item),15,g.WHITE,false,465)
		g._txt(783,614,"이동할 칸을 선택하세요.",15,g.CYAN)
		if selected!="pending": g._btn(1052,606,199,35,"탄창 확인" if Gear.mag_size(item)>0 else "현장 장착","run/equip",3,15)
	else:
		g._txt(783,553,"물품을 눌러 장착하거나 다른 칸으로 옮기세요.",16,g.WHITE)
		g._txt(783,584,"일반 칸은 귀환 시, 보호 칸은 실패해도 회수합니다.",16,g.CYAN)
		g._txt(783,613,"장착한 부품도 일반 칸에 있으면 실패 시 잃습니다.",14,g.SOFT)

func _stock(g)->void:
	g._txt(783,136,"보유 부품을 선택하면 장착 위치나 탄창 목록으로 이동합니다.",15,g.SOFT,false,470)
	var i:=0
	for id in Gear.CATALOG:
		if id not in g.drill.kit.owned: continue
		var x:int=783+(i%2)*239
		var y:int=174+int(i/2)*39
		var rect:=Rect2(x,y,231,35)
		var hot:bool=g._hit(rect,"run/stock/"+str(id))
		var on:bool=id in Gear.mods(g.fight.profile,Gear.weapon(id))
		g._slab(rect,g.LITE if hot else PANEL,g.GOLD if hot else (OLIVE if on else BORDER),5)
		Mods.badge(g,id,Rect2(x+4,y+3,41,29))
		g._txt(x+49,y+9,Gear.short_title(id),14,OLIVE if on else g.WHITE,true,176)
		i+=1
	g._txt(783,612,"연두색으로 표시한 부품은 현재 장착 중입니다.",15,OLIVE)

func mods(g)->void:
	var equipped:=Gear.mods(g.fight.profile,weapon)
	g._txt(783,187,"장착 위치",17,OLIVE,true)
	Mods.draw_image(g,Mods.compose(weapon,equipped,Mods.CARD),Vector2(1195,192),Vector2(111,35))
	for n in Gear.OPTIONS[weapon].size():
		var y:int=214+n*38
		var r:=Rect2(783,y,469,34)
		var hot:bool=g._hit(r,"run/socket/"+str(n))
		g._slab(r,g.LITE if hot or socket==n else PANEL,g.GOLD if hot else (OLIVE if socket==n else BORDER),4)
		g._txt(796,y+8,Gear.GROUPS[Gear.GROUP_LAYOUT[weapon][n]],15,OLIVE)
		Mods.badge(g,equipped[n],Rect2(918,y+3,54,28))
		g._txt(980,y+8,Gear.title(equipped[n]),16,g.WHITE,true,250,2)
	g._txt(783,415,"부품 선택   /   즉시 적용",16,OLIVE,true)
	for i in Gear.OPTIONS[weapon][socket].size():
		var id:int=Gear.OPTIONS[weapon][socket][i]
		var available:=Run.can_use(_inventory(g),id)
		var y:int=442+i*42
		var r:=Rect2(783,y,469,38)
		var hot:bool=available and g._hit(r,"run/fit/"+str(id))
		var on:bool=equipped[socket]==id
		g._slab(r,g.LITE if on or hot else PANEL,g.GOLD if hot else (g.CYAN if on else BORDER),5)
		Mods.badge(g,id,Rect2(789,y+3,40,32))
		g._txt(835,y+10,Gear.title(id),15,g.WHITE if available else g.SOFT,true,148)
		var desc:=Gear.description(id) if available else "미보유"
		g._txt(986,y+11,desc,13,g.CYAN if on else g.SOFT,false,252,2)
	g._txt(783,620,"장착한 부품은 이번 훈련에서만 적용됩니다." if g.drill.training else "현장 변경은 이번 원정까지 유지됩니다.",15,g.SOFT)

func magazines(g)->void:
	var h:Dictionary=g.fight.actors[0]
	var mags:Array=h.mags[weapon]
	var pages:=maxi(1,ceili(mags.size()/float(PAGE_SIZE)))
	page_index=clampi(page_index,0,pages-1)
	g._txt(783,188,"현재  %d / %d발"%[h.ammo[weapon],h.capacity[weapon]],20,OLIVE,true)
	g._txt(1010,192,"예비 탄창  %d개"%mags.size(),16,g.WHITE,true,235,2)
	g._txt(783,222,"다음 탄창을 지정하세요. 한 번 더 누르면 자동으로 돌아갑니다.",15,g.SOFT,false,469)
	for i in mini(PAGE_SIZE,mags.size()-page_index*PAGE_SIZE):
		var mag:Dictionary=mags[page_index*PAGE_SIZE+i]
		var x:int=783+i%2*238
		var y:=258+int(i/2)*45
		var r:=Rect2(x,y,230,40)
		var on:bool=h.next_mag[weapon]==mag.id
		var hot:bool=g._hit(r,"run/mag/"+str(mag.id))
		g._slab(r,g.LITE if hot or on else PANEL,g.GOLD if hot else (g.CYAN if on else BORDER),5)
		Mods.badge(g,Gear.mag_id(weapon,mag.capacity),Rect2(x+4,y+2,22,28))
		g._txt(x+28,y+9,"#%02d"%mag.id,13,OLIVE)
		g._txt(x+61,y+9,"%d / %d발"%[mag.remaining,mag.capacity],15,g.WHITE,true,96)
		if on: g._txt(x+163,y+11,"다음",14,g.CYAN,true)
		g._rect(x+8,y+33,209,2,BORDER)
		g._rect(x+8,y+33,209.0*mag.remaining/mag.capacity,2,OLIVE)
	if mags.is_empty(): g._txt(783,319,"예비 탄창이 없습니다.",19,g.SOFT,true,469,1)
	if page_index>0: g._btn(783,536,133,39,"<   이전","run/page/-1",0,15)
	g._txt(941,548,"%d   /   %d"%[page_index+1,pages],15,g.WHITE,false,150,1)
	if page_index+1<pages: g._btn(1117,536,134,39,"다음   >","run/page/1",0,15)
	var label:="지정 탄창   #%02d"%h.next_mag[weapon] if h.next_mag[weapon]>=0 else "자동   /   잔량이 가장 많은 탄창"
	g._txt(783,593,g._key(KEY_R)+"   장전     ·     "+label,16,g.CYAN,true,469)
	g._txt(783,619,g._key(KEY_G)+"   가방을 닫고 예비 탄창이 없을 때 보급받으세요." if g.drill.training else "보급지에서 회수한 탄창 규격은 기지에서 선택할 수 있습니다.",15,g.SOFT,false,469)

func confirm(g) -> void:
	var r:Dictionary=g.p.run
	g._rect(0,0,1280,720,Color("050918cf"))
	g._slab(Rect2(242,181,796,358),g.INK,g.BORDER,14)
	g._txt(293,229,"새 원정 시작" if retry else "원정 포기",35,g.GOLD,true)
	g._txt(294,302,"일반·보류 물품 %d개와 현장 자금 %d C를 잃습니다."%[r.bag.size()+r.pending.size(),r.cash-Run.insured(r)],22,g.RED)
	g._txt(294,349,"보호 칸 %d개와 %d C를 회수합니다."%[r.safe.size(),Run.insured(r)],19,g.WHITE)
	g._btn(294,432,320,61,"취소","back")
	g._btn(636,432,350,61,"포기 확정","run/abort",1)
