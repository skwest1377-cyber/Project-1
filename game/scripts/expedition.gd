extends RefCounted
## Only the run is at stake. The inventory is party-wide and never borrows
## from permanent ownership. All random choices are stable across a restart.
const Gear=preload("res://scripts/equipment.gd")
const GROUPS=["브래들리","히카리","연합 전술","생존과 회수"]
const CARDS=[
	["파도 추적자","반동 회복 속도 +45%",{"recovery":45}],
	["철갑의 맹세","피해량 +18%",{"damage":18}],
	["해상 보급로","보급량 +35%",{"reserve":35}],
	["번개 발걸음","이동 속도 +15%",{"move":15}],
	["정지 신호","적 경직 시간 +40%",{"stagger":40}],
	["행운의 동전","치명타 확률 2.5배",{"crit":150}],
	["푸른 검무","연속 공격 보너스 +65%",{"combo":65}],
	["반짝이는 서약","완벽 방어 시 체력 12 회복",{"parry_heal":12}],
	["왕실 문장","방어 피해 감소율 +18%",{"guard":18}],
	["성광의 날","피해량 +20%",{"damage":20}],
	["바람의 망토","회피 재사용 속도 +35%",{"dodge":35}],
	["별의 축복","치명타 확률 3배",{"crit":200}],
	["등을 맞대고","둘 다 생존 시 피해량 +15%",{"link":15}],
	["교차점","교대 시 무적 시간 +0.5초",{"swap_guard":0.5}],
	["쌍성","두 대원의 피해량 +10%",{"damage":10}],
	["합동 기동","두 대원의 이동 속도 +12%",{"move":12}],
	["지진파","적 경직 시간 +25%",{"stagger":25}],
	["그림자 행군","회피 재사용 속도 +24%",{"dodge":24}],
	["백색 깃발","회복량 +35%",{"heal":35}],
	["두 번째 숨","소생 시 체력 55 추가 회복",{"revive":55}],
	["왕실 후원","현재 작전 자금 +45 C",{"cash_now":45}],
	["침몰선의 보물","즉시 희귀 물품 1개 발견",{"find":1}],
	["귀환 보험","실패 시 자금 70% 보전",{"insurance":70}],
	["감정사의 눈","중복 물품 정산액 2배",{"appraise":2}]]
const CAP={"bag":8,"safe":2,"pending":12}
static func rng(r:Dictionary,channel:int) -> RandomNumberGenerator:
	var rand=RandomNumberGenerator.new()
	rand.seed=int(r.seed)*137+int(r.sector)*1157+channel*5519
	return rand

static func create(s:int,lead:int,seed_value:int=0) -> Dictionary:
	var ticket=seed_value if seed_value>0 else randi_range(1,2147483600)
	var r={"id":"%d-%d-%d"%[int(Time.get_unix_time_from_system()),Time.get_ticks_usec(),ticket],
		"seed":ticket,"sector":s,"lead":lead,"room":0,"route":"normal","phase":"battle","snapshot":{},
		"station":-1,"stations":[null,null,null,null,null],"field":[],"cash":0,"perks":[],"offers":[],"deck":[],"bag":[],"safe":[],"pending":[],"events":{},"earned":0,"rerolls":2,"logs":[],"overflow":0}
	var generator=rng(r,0)
	var pool=range(CARDS.size())
	while not pool.is_empty(): r.deck.append(pool.pop_at(generator.randi_range(0,pool.size()-1)))
	return r

static func config(p:Dictionary) -> Dictionary:
	var cfg=p.duplicate(true)
	var r:Dictionary=p.run
	if r.field.size()==2:
		for slot in 2:
			for i in Gear.OPTIONS[slot].size():
				var id:int=r.field[slot][i]
				if Gear.fits(slot,i,id) and can_use(p,id):
					cfg.sockets[slot][i]=id
	cfg.bonus={"brad":{},"hikari":{}}
	for id in p.run.perks:
		var effects:Dictionary=CARDS[id][2]
		var table:Dictionary=cfg.bonus
		if id<12 and id!=7: table=cfg.bonus.brad if id<6 else cfg.bonus.hikari
		for key in effects: table[key]=table.get(key,0)+effects[key]
	return cfg

static func can_use(p:Dictionary,id:int) -> bool:
	return id==-1 or (id in Gear.CATALOG and (id in p.owned or id in p.run.bag or id in p.run.safe))

# Overrides remain attached to this expedition. Magazine blueprints grant
# the base loadout option on return. Physical magazines use their own pocket.
static func equip(p:Dictionary,slot:int,socket:int,id:int) -> bool:
	if socket==1 or not Gear.fits(slot,socket,id) or not can_use(p,id): return false
	if p.run.field.is_empty(): p.run.field=[[-2,-2,-2,-2,-2],[-2,-2,-2,-2]]
	p.run.field[slot][socket]=id
	return true

# Keep a separate offer per station, including the reroll state. Reopening
# after JSON round-trip rebinds offers because object identity is not saved.
static func open_station(r:Dictionary,i:int)->bool:
	if i<0 or i>=5 or not r.stations[i] is Array or r.stations[i].size()!=3: return false
	r.station=i
	r.offers=r.stations[i]
	return true

static func _deal(r:Dictionary,i:int) -> void:
	var items:=[]
	for _i in 3: items.append(r.deck.pop_back())
	r.stations[i]=items
	open_station(r,i)

static func reroll(r:Dictionary) -> bool:
	if r.rerolls<=0 or r.deck.size()<3 or not open_station(r,r.station): return false
	r.rerolls-=1
	_deal(r,r.station)
	return true

static func add_item(r:Dictionary,item:int) -> void:
	if r.bag.size()<CAP.bag: r.bag.append(item)
	elif r.pending.size()<CAP.pending: r.pending.append(item)
	else: r.cash+=price(r,item)

static func station_item(r:Dictionary,i:int) -> int:
	# One optics opportunity per sector and four shuffled non-default parts.
	# The channel never depends on order of arrival or on combat RNG.
	var gen:=rng(r,317)
	var pool:=Gear.CATALOG.duplicate()
	for id in Gear.STARTER: pool.erase(id)
	var first:int=[1,2,15][gen.randi_range(0,2)]
	if i==0: return first
	pool.erase(first)
	var id:=first
	for n in i: id=pool.pop_at(gen.randi_range(0,pool.size()-1))
	return id

static func _rare(gen:RandomNumberGenerator) -> int:
	return Gear.RARE[gen.randi_range(0,Gear.RARE.size()-1)]

static func grant(r:Dictionary,event_id:String,kind:String)->String:
	if r.events.has(event_id) or kind not in ["cash","station"]: return ""
	if kind=="station":
		if event_id not in ["station_0","station_1","station_2","station_3","station_4"]: return ""
		var i:=int(event_id.get_slice("_",1))
		if r.stations[i]!=null or r.deck.size()<3: return ""
		r.events[event_id]=true
		r.earned+=1
		_deal(r,i)
		var item:=station_item(r,i)
		var pending=r.bag.size()>=CAP.bag
		add_item(r,item)
		return "보급지 %02d   /   탄창 보충   ·   "%(i+1)+("보류   " if pending else "")+Gear.short_title(item)
	r.events[event_id]=true
	var gen:=rng(r,r.events.size()+41)
	var cash:=gen.randi_range(19,29)+mini(9,r.sector)
	r.cash+=cash
	return "현장 자금   +%d C"%cash

static func choose(r:Dictionary,index:int) -> bool:
	if index<0 or index>=3 or r.perks.size()>=5 or not open_station(r,r.station): return false
	var id:int=r.offers[index]
	r.perks.append(id)
	r.stations[r.station]=[]
	r.offers=[]
	if id==20: r.cash+=45
	if id==21: add_item(r,_rare(rng(r,91)))
	return true

static func transfer(r:Dictionary,src:String,index:int,dst:String,slot:int) -> bool:
	if src not in CAP or dst not in CAP or index<0 or index>=r[src].size() or slot<0 or slot>=CAP[dst]: return false
	if slot<r[dst].size():
		var temp=r[dst][slot]
		r[dst][slot]=r[src][index]
		r[src][index]=temp
	elif src!=dst and dst!="pending":
		r[dst].append(r[src].pop_at(index))
	else: return false
	return true

static func insured(r:Dictionary) -> int:
	return int(r.cash*(70 if 22 in r.perks else 30)/100)

static func price(r:Dictionary,id:int) -> int:
	return (50 if Gear.rare(id) else 20)*(2 if 23 in r.perks else 1)

static func settle(p:Dictionary,won:bool,early:bool,kills:int,elapsed:float) -> Dictionary:
	var r:Dictionary=p.run
	if r.is_empty() or r.id==p.last_id: return {}
	if r.sector<1 or r.sector>mini(14,p.cleared+1): return {}
	var first=won and not early and r.sector>p.cleared
	var paid=r.cash if won else insured(r)
	var loot:Array=r.safe.duplicate()
	var bonus=0
	if won:
		loot.append_array(r.bag)
		if early: p.extracts+=1
		else:
			var gen=rng(r,6)
			loot.append(_rare(gen))
			bonus=150 if first else 75
			var i=r.sector-1
			var t=maxi(1,roundi(elapsed))
			if p.best[i]==0 or t<p.best[i]: p.best[i]=t
			p.cleared=maxi(p.cleared,r.sector)
			if first: p.mark=mini(14,r.sector+1)
	var recovered=[]
	var extra=0
	for item in loot:
		if item not in Gear.CATALOG or item in p.owned: extra+=price(r,item)
		else:
			p.owned.append(item)
			recovered.append(item)
	var total=paid+bonus+extra
	var result={"won":won,"early":won and early,"kills":kills,"seconds":elapsed,"reward":total,
		"first":first,"bonus":bonus,"duplicate":extra,"new":recovered,"items":loot.size(),"cash":paid,
		"room":r.room+1,"lost":r.pending.size()+(0 if won else r.bag.size()),"lost_cash":r.cash-paid,"perks":r.perks.size()}
	p.money+=total
	p.kills+=kills
	p.last_id=r.id
	p.run={}
	return result
