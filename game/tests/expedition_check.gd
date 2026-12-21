extends SceneTree
const Run=preload("res://scripts/expedition.gd")
const Save=preload("res://scripts/profile.gd")
const Gear=preload("res://scripts/equipment.gd")
const Keys=preload("res://scripts/keys.gd")

class Controlled extends "res://scripts/battle.gd":
	var command:={}
	func _direct(_h:Dictionary,intent:Dictionary) -> void:
		for key in command: intent[key]=command[key]

var errors:=0
var parts:={}
func expect(ok:bool,why:String) -> void:
	if not ok:
		push_error(why)
		errors+=1

func _initialize() -> void:
	call_deferred("run")

func cover_test() -> void:
	var profile=Save.new().initial()
	profile.run=Run.create(1,0,19)
	var b=Controlled.new()
	root.add_child(b)
	b.start(1,profile,ThemeDB.fallback_font)
	var actor=b.actors[0]
	var box=b.field.boxes.front()
	var x=box.get_center().x
	for direction in [-1,1]:
		actor.x=x-40*direction
		actor.y=b.GROUND
		actor.vy=0
		b.command={"dir":direction,"crouch":true}
		for i in 66: b._hero(actor,true,1.0/60,Vector2(x,200))
		expect((x-actor.x)*direction>=33,"must block crouch")
		b.command.crouch=false
		for i in 28: b._hero(actor,true,1.0/60,Vector2(x,200))
		expect((actor.x-x)*direction>33,"walking past cover")
		b.command={"dir":-direction,"crouch":true}
		b._hero(actor,true,1.0/60,Vector2(x,200))
		expect(actor.cover>=0,"crouching by prop enters cover")
		b.command.jump=true
		b._hero(actor,true,1.0/60,Vector2(x,200))
		expect(actor.vault>0,"vault from cover")
		b.command={}
		for i in 30: b._hero(actor,true,1.0/60,Vector2(x,200))
		expect(actor.vault==0 and (x-actor.x)*direction>=33 and actor.y==b.GROUND,"vault lands")
		b.command={"jump":true}
		b._hero(actor,true,1.0/60,Vector2(x,200))
		expect(actor.vault==0 and actor.y<b.GROUND,"normal jump")
	b.free()

func cards_and_loot(seed_value:int,coverage:Dictionary)->void:
	var p=Save.new().initial()
	var s=1+seed_value%14
	p.cleared=s-1
	p.run=Run.create(s,seed_value%2,seed_value)
	var r:Dictionary=p.run
	var twin:=Run.create(s,seed_value%2,seed_value)
	expect(r.deck==twin.deck and r.deck.size()==24,"reproducible card order")
	var seen:=[]
	for i in 5:
		for k in ["station","cash"]:
			var id:String=k+"_"+str(i)
			expect(not Run.grant(r,id,k).is_empty(),"event ignored: "+id)
			Run.grant(twin,id,k)
			var snapshot:=r.duplicate(true)
			expect(Run.grant(r,id,k).is_empty() and r==snapshot,"event delivered twice: "+id)
		var earned:int=Run.station_item(r,i)
		expect(r.station==i and r.offers==twin.offers and earned in r.bag,"unique deterministic station content")
		expect(i!=0 or earned in [1,2,15],"optic at first station")
		expect(earned not in Gear.STARTER,"unnecessary default")
		parts[earned]=true
		expect(r.offers.size()==3,"offer size")
		seen.append_array(r.offers)
		if i in [1,3]:
			expect(Run.reroll(r) and Run.reroll(twin),"reroll unavailable")
			seen.append_array(r.offers)
		var choice:int=seed_value%3
		var perk:int=r.offers[choice]
		var before_cash:int=r.cash
		var before_items:int=r.bag.size()
		expect(Run.choose(r,choice) and Run.choose(twin,choice) and not Run.choose(r,choice),"card applied twice")
		expect(perk in r.perks and r.perks.size()==i+1,"missing choice")
		if perk==20: expect(r.cash==before_cash+45,"bonus cash")
		if perk==21: expect(r.bag.size()==before_items+1 and Gear.rare(r.bag.back()),"rare drop")
		var config:Dictionary=Run.config(p)
		expect(config.has("bonus") and not p.has("bonus"),"temporary effects leaked")
		coverage[perk]=true
	expect(r.rerolls==0 and r.perks.size()==5 and r.offers.is_empty(),"selection limit")
	expect(Run.grant(r,"station_5","station").is_empty() and r.earned==5,"sixth card")
	expect(seen.size()==21,"deal count")
	for id in seen: expect(seen.count(id)==1,"card offered twice")
	var old_money:int=p.money
	var receipt:=Run.settle(p,true,false,37,250)
	expect(receipt.first and receipt.bonus==150 and p.money==old_money+receipt.reward,"first clear")
	expect(p.cleared==s and p.mark==mini(14,s+1) and p.best[s-1]==250,"unlock %d"%s)
	var clone:Dictionary=p.duplicate(true)
	p.run=r
	expect(Run.settle(p,true,false,37,250).is_empty() and p.money==clone.money and p.kills==clone.kills,"replayed receipt")
	p.run=Run.create(s,0,seed_value+100)
	expect(Run.settle(p,true,false,19,300).bonus==75 and p.best[s-1]==250,"repeat clear")
	p.run=Run.create(s,0,seed_value+300)
	Run.settle(p,true,false,22,225)
	expect(p.best[s-1]==225,"faster record ignored")

func queued_cards()->void:
	var r:=Run.create(5,0,823)
	expect(not Run.open_station(r,0) and not Run.open_station(r,-1),"unvisited station")
	for i in 5: Run.grant(r,"station_"+str(i),"station")
	var kept=r.stations[2].duplicate()
	expect(r.offers.size()==3 and r.deck.size()==9,"deals not independent")
	for i in 2: expect(Run.reroll(r),"reroll count")
	expect(not Run.reroll(r),"third reroll allowed")
	expect(not Run.choose(r,-1) and not Run.choose(r,3),"invalid card index")
	expect(Run.open_station(r,2) and r.offers==kept,"previous station lost")
	for i in [2,3,1,4,0]:
		expect(Run.open_station(r,i) and Run.choose(r,i%3),"station choice missing")
		expect(not Run.open_station(r,i),"used station accessible")
	expect(r.offers.is_empty() and r.perks.size()==5,"queue not drained")
	var p=Save.new().initial()
	p.run=Run.create(1,0,10)
	p.run.perks=[0,1,7,9,14]
	var cfg:=Run.config(p)
	expect(cfg.bonus.brad.recovery==45 and not cfg.bonus.hikari.has("recovery"),"recovery belongs to Bradley")
	expect(cfg.bonus.brad.damage==18 and cfg.bonus.hikari.damage==20 and cfg.bonus.damage==10,"hero and party bonuses")
	expect(cfg.bonus.parry_heal==12,"parry heal flag")

func storage_and_outcomes()->void:
	var r:=Run.create(1,0,517)
	for i in 20: Run.add_item(r,i)
	expect(r.bag.size()==8 and r.pending.size()==12 and r.safe.is_empty(),"storage bounds")
	Run.add_item(r,0)
	expect(r.cash==20 and r.pending.size()==12,"overflow compensation")
	expect(Run.transfer(r,"bag",0,"safe",0) and Run.transfer(r,"bag",0,"safe",1),"secure both slots")
	expect(not Run.transfer(r,"bag",0,"safe",2),"safety capacity")
	expect(Run.transfer(r,"pending",0,"bag",6) and r.bag[6]==8,"take pending item")
	expect(Run.transfer(r,"pending",0,"safe",1) and r.safe==[0,9] and r.pending[0]==1,"swap protected item")
	var before:=r.duplicate(true)
	expect(not Run.transfer(r,"bag",-1,"safe",0) and not Run.transfer(r,"wrong",1,"bag",0) and r==before,"invalid transfer")
	var union:Array=r.bag+r.pending+r.safe
	union.sort()
	expect(union==range(20),"transfer changed item count")
	for mode in [0,1,2]:
		var p:=Save.new().initial()
		p.run=Run.create(1,0,21+mode)
		p.run.safe=[1,1]
		p.run.bag=[12,20]
		p.run.pending=[1,7]
		p.run.cash=103
		p.run.perks=[22,23] if mode==1 else []
		var result:=Run.settle(p,mode==2,mode==2,9,100)
		expect(p.run.is_empty() and p.cleared==0 and p.best[0]==0 and p.mark==1,"loss or extraction advanced campaign")
		expect(result.cash==[30,72,103][mode] and result.duplicate==[20,40,20][mode],"cash and duplicate payout")
		expect(result.lost==[4,4,2][mode] and result.lost_cash==[73,31,0][mode],"lost bag and pending")
		expect(p.owned==Gear.STARTER+([1,12,20] if mode==2 else [1]),"secured inventory ownership")
		expect(p.extracts==(1 if mode==2 else 0) and result.bonus==0,"extraction accounting")
	var p=Save.new().initial()
	p.run=Run.create(2,0,8)
	expect(Run.settle(p,true,false,23,115).is_empty() and p.cleared==0,"bypass locked sector")

func field_changes()->void:
	var p=Save.new().initial()
	p.run=Run.create(1,0,70)
	var r:Dictionary=p.run
	var original:Variant=p.sockets.duplicate(true)
	r.bag=[1,2,4,11]
	r.safe=[21]
	r.pending=[15]
	expect(not Run.equip(p,0,1,4),"blueprint created physical ammo")
	expect(not Run.equip(p,1,0,15),"pending item available")
	expect(not Run.equip(p,0,0,15),"mismatched weapon")
	expect(Run.equip(p,0,0,1) and Run.equip(p,0,3,11) and Run.equip(p,1,3,21),"equip bag/safe")
	var cfg:=Run.config(p)
	expect(cfg.sockets[0]==[1,3,7,11,-1] and cfg.sockets[1]==[14,16,-1,21],"field configuration not applied")
	expect(Run.equip(p,0,3,-1) and Run.config(p).sockets[0][3]==-1,"field detach")
	expect(Run.transfer(r,"pending",0,"bag",0) and Run.config(p).sockets[0][0]==0,"stowed gear still in use")
	expect(p.sockets==original and p.owned==Gear.STARTER,"field loadout leaked")
	Run.settle(p,false,false,7,24.0)
	expect(21 in p.owned and 1 not in p.owned and 2 not in p.owned and 15 not in p.owned,"failure insurance")
	p.run=Run.create(1,0,71)
	p.run.bag=[2,15,17]
	Run.equip(p,0,0,2)
	Run.settle(p,true,true,7,24.0)
	expect(2 in p.owned and 15 in p.owned and 17 in p.owned and p.sockets==original,"permanent safe extraction")

func live_ui()->void:
	# Exercise the actual scene dispatch with a throwaway save slot.
	var g=load("res://scripts/main.gd").new()
	g.save.path="user://expedition04-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.snd.solo_test=true
	root.add_child(g)
	g._act("new")
	g._begin(317)
	var b=g.fight
	b.set_process(false)
	var h:Dictionary=b.actors[0]
	var r:Dictionary=g.p.run
	g.expedition.open(g,"cards")
	expect(g.screen=="play" and not b.ui_open,"remote G opened")
	h.x=b.depots[0]
	b._process(0.03)
	expect(r.bag.size()==1 and h.mags[0].size()==10 and h.mags[1].size()==6,"station delivery")
	g.expedition.open(g,"cards")
	expect(g.screen=="cards" and b.ui_open,"station G")
	g._act("run/roll")
	var kept:Array=r.offers.duplicate()
	var elapsed:float=b.seconds
	h.x+=90
	b._process(0.05)
	g._process(0.05)
	expect(g.screen=="play" and b.seconds>elapsed,"leaving depot in real time")
	g._act("run/card/0")
	expect(r.perks.is_empty(),"remote action after leaving")
	h.x=b.depots[0]
	b._process(0.04)
	g.expedition.open(g,"cards")
	expect(r.offers==kept and r.rerolls==1 and r.bag.size()==1 and h.mags[0].size()==10,"station duplicate")
	g._act("run/card/0")
	expect(g.screen=="play" and r.perks==[kept[0]],"live card choice")
	g.expedition.open(g,"bag")
	var part:int=r.bag[0]
	g._act("run/slot/bag/0")
	g._act("run/equip")
	expect(b.profile.sockets[Gear.weapon(part)][0]==part,"field loadout dispatch")
	g._act("run/tab/1")
	g._act("run/weapon/0")
	g._act("run/socket/1")
	expect(g.expedition.tab==2,"magazine socket opens pocket")
	var chosen:int=h.mags[0][1].id
	g._act("run/mag/"+str(chosen))
	expect(h.next_mag[0]==chosen,"manual mag selection")
	g._act("run/mag/"+str(chosen))
	expect(h.next_mag[0]==-1,"manual deselection")
	g._act("run/mag/"+str(chosen))
	g._resume()
	b._reload(h)
	b._timers(h,2.0)
	expect(h.loaded_id[0]==chosen and h.next_mag[0]==-1,"manual swap")
	g.expedition.open(g,"bag")
	g._act("run/tab/2")
	g._act("run/weapon/1")
	g._act("run/mag/"+str(h.mags[0][0].id))
	expect(h.next_mag[1]==-1,"invalid serial from other slot")
	g._resume()
	g._checkpoint()
	var save:=Save.new()
	save.path=g.save.path
	save.read()
	expect(save.data.run.snapshot.team[0].loaded_id[0]==chosen and save.data.run.stations[0].is_empty(),"live field save")
	g.free()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(save.path+suffix): DirAccess.remove_absolute(save.path+suffix)

func run()->void:
	cover_test()
	var all:={}
	for v in range(1,101): cards_and_loot(v,all)
	expect(all.size()==24,"coverage of all 24 cards")
	expect(parts.size()==16 and 19 not in parts,"coverage of every non-default part")
	queued_cards()
	storage_and_outcomes()
	field_changes()
	live_ui()
	print("EXPEDITION QA 100 seeds / 14 sectors / 24 cards / safety and settlement failures=",errors)
	quit(int(errors>0))
