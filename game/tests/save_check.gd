extends SceneTree
const Campaign=preload("res://scripts/profile.gd")
const Equipment=preload("res://scripts/equipment.gd")
const Run=preload("res://scripts/expedition.gd")
const Keys=preload("res://scripts/keys.gd")
var failures:=0
func require(ok:bool,desc:String):
	if not ok:
		push_error(desc)
		failures+=1

func _write(path:String,text:String) -> void:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _migrate_v2(base:String) -> void:
	var prior:={"version":2,"started":true,"money":527,"cleared":3,"mark":3,
		"best":[263,315,428],"seen":[true,true,true,true],"kills":156,"extracts":2,
		"support":2,"ice":true,"colors":[1,2],"owned":[0,4,9,12,16,19],
		"sockets":[[0,4,9],[0,4,-1],[],[12,16],[-1,19]],
		"presets":[[[[0,4,9],[0,4,-1],[]],[],[]],[[],[[12,16],[-1,19]],[]]],
		"binds":{},"music":4,"sounds":9,"fullscreen":false,"toggle_crouch":true,"flash":false,
		"impact":false,"shake":false,"last_id":"paid",
		"run":{"id":"live","room":3,"phase":"reward","sector":3,"cash":143,"perks":[6,23],
			"bag":[0,5,5,3,11],"safe":[19,7],"pending":[11,1,9],"drops":[11,1,9],
			"snapshot":{"seconds":13.5},"choice":23,"offers":[19,20,23]}}
	Keys.bind_key(prior,KEY_CTRL,KEY_Z)
	var src:=base+".v2"
	_write(src,JSON.stringify(prior))
	var digest:=FileAccess.get_sha256(src)
	var c:=Campaign.new()
	c.path=base+".v2import"
	c._import_v2(src)
	require(c.valid and c.migrated and c.from_version==2 and not c.problem,"active v2 imported")
	# Recovered extras consist of three normal and two rare duplicates.
	# v2 drops is only a history list, the same items already live in pending.
	var gain:=1100+143+2*(3*20+2*50)
	require(c.refund==gain and c.data.money==527+gain,"all field cash and double appraisal of duplicates")
	require(c.data.owned==Equipment.STARTER,"bag, safe and overflow recovered exactly once")
	require(c.data.version==4 and c.data.run.is_empty() and c.data.last_id=="live","old rules retired after payout")
	require(c.data.cleared==3 and c.data.mark==4 and c.data.kills==156 and c.data.extracts==2,"transition to Bravo")
	require(c.data.old_best==prior.best and c.data.best.size()==14 and c.data.best.count(0)==14,"split records by campaign")
	require(c.data.seen.size()==15 and c.data.seen.slice(0,4)==prior.seen and not c.data.seen[4],"expanded campaign flags")
	require(c.data.sockets==Equipment.defaults() and c.data.presets==c.initial().presets,"sockets and presets")
	require(c.data.support==2 and c.data.ice and c.data.colors==[1,2],"loadout continuity")
	require(c.data.binds==prior.binds and c.data.toggle_crouch and not c.data.flash and not c.data.impact and not c.data.shake,"key bindings and effects")
	require(c.data.music==4 and c.data.sounds==9 and c.data.shake_power==100 and c.data.text_speed==20,"audio and new defaults")
	var saved:=c.data.duplicate(true)
	for attempt in 3:
		var next:=Campaign.new()
		next.path=c.path
		next.read()
		next._import_v2(src)
		require(not next.migrated and next.valid and next.data==saved and not next.problem,"no repeat payout after restart")
		require(next.refund==0 and digest==FileAccess.get_sha256(src),"v2 source preserved")
	# Replay of an already settled but still present old transaction is ignored.
	prior.last_id="live"
	var settled:=Campaign.new()
	settled.path=base+".settled"
	_write(base+".paid",JSON.stringify(prior))
	settled._import_v2(base+".paid")
	require(settled.data.money==527+600 and settled.data.owned==Equipment.STARTER and settled.refund==600 and settled.data.run.is_empty(),"settled v2 ignored")
	# Simulate an interrupted v2 write. Only the backup is valid.
	prior.last_id="earlier"
	prior.cleared=1
	prior.mark=2
	prior.run.phase="extract"
	prior.run.sector=2
	prior.run.perks=[]
	_write(base+".torn","{")
	_write(base+".torn.bak",JSON.stringify(prior))
	var fallback:=Campaign.new()
	fallback.path=base+".fallback"
	fallback._import_v2(base+".torn")
	require(fallback.migrated and fallback.data.money==527+1100+143+160 and fallback.data.cleared==1 and fallback.data.mark==2,"v2 backup and base appraisal")
	require(fallback.data.owned==saved.owned and FileAccess.get_file_as_string(base+".torn")=="{","backup preserves source")
	# A corrupt v4 must not get replaced with a second v2 payout.
	var broken:=Campaign.new()
	broken.path=base+".broken"
	_write(broken.path,"{")
	broken.read()
	broken._import_v2(src)
	require(broken.problem and not broken.valid and not broken.migrated and FileAccess.get_file_as_string(broken.path)=="{","corrupt v4 not overwritten")

func _migrate_v3(base:String) -> void:
	var prior:={"version":3,"started":true,"money":729,"cleared":14,"mark":11,
		"best":[137,152,221,151,188,169,211,204,195,233,300,227,221,403],"old_best":[250,299,327],
		"seen":[true,true,true,true,true,true,true,true,true,true,true,true,true,true,true],
		"kills":2241,"extracts":11,"support":2,"ice":true,"colors":[1,2],"owned":range(20),
		"sockets":[[0,4,9],[0,4,-1],[],[12,16],[-1,19]],
		"presets":[[[[0,4,9],[0,4,-1],[]],[],[]],[[],[[12,16],[-1,19]],[]]],
		"binds":{},"music":1,"sounds":9,"voices":8,"text_speed":32,"shake_power":80,
		"fullscreen":false,"toggle_crouch":true,"flash":false,"impact":true,"shake":true,
		"last_id":"paid","run":{"id":"current","phase":"battle","sector":11,"cash":135,"perks":[6,23],
			"bag":[0,11],"safe":[19],"pending":[1],"snapshot":{"version":3,"seconds":31.2}}}
	prior.binds[str(KEY_Q)]=KEY_3
	var src:=base+".v3"
	_write(src,JSON.stringify(prior))
	var digest:=FileAccess.get_sha256(src)
	var campaign:=Campaign.new()
	campaign.path=base+".v4"
	campaign._import_v3(src)
	var r:Dictionary=campaign.data
	var total:=2000+135+(2*20+2*50)*2
	require(campaign.migrated and campaign.from_version==3 and campaign.valid and not campaign.problem,"v3 imported")
	require(campaign.refund==total and r.money==729+total,"v3 refund with one-time run payout")
	require(r.version==4 and r.run.is_empty() and r.last_id=="current","v3 run retired")
	require(r.sockets==Equipment.defaults() and r.owned==Equipment.STARTER and r.presets==campaign.initial().presets,"v3 items retired")
	for key in ["started","cleared","mark","best","old_best","seen","kills","extracts","support","ice","colors","music","sounds","voices","text_speed","shake_power","fullscreen","toggle_crouch","flash","impact","shake"]:
		require(r[key]==prior[key],"unintended reset of "+key)
	require(Keys.code(r,KEY_Q)==KEY_3 and Keys.code(r,KEY_3)==KEY_P,"v3 existing binding preserved")
	for attempt in 3:
		campaign.read()
		campaign._import_v3(src)
		require(campaign.data==r and not campaign.migrated and campaign.refund==0,"v3 double payout")
		require(FileAccess.get_sha256(src)==digest,"v3 file changed")
	prior.cleared=7
	prior.best[7]=0
	prior.mark=8
	prior.run.sector=8
	prior.run.perks=[]
	prior.owned=[2,2,11,13,18]
	_write(src+".bak",JSON.stringify(prior))
	_write(src,"{")
	var fallback:=Campaign.new()
	fallback.path=base+".v4fallback"
	fallback._import_v3(src)
	require(fallback.data.cleared==7 and fallback.data.mark==8 and fallback.data.best[7]==0,"unfinished sector auto-cleared")
	require(fallback.refund==400+135+300+50 and fallback.data.money==729+fallback.refund,"partial v3 ownership and backup")
	require(FileAccess.get_file_as_string(src)=="{","v3 primary overwritten")

func _migration_keys(base:String) -> void:
	for index in 4:
		var slot:=base+".keys"+str(index)
		var row:={"version":2,"started":true,"money":700,"binds":{}}
		if index>=1: row.binds[str(KEY_CTRL)]=KEY_G
		if index>=2: row.binds[str(KEY_SHIFT)]=KEY_P
		if index>=3: row.binds[str(KEY_I)]=KEY_K
		# A newly added radio reserves J unless it was already bound in the old save.
		var expected:int=[KEY_G,KEY_P,KEY_K,KEY_L][index]
		_write(slot+".previous",JSON.stringify(row))
		var c:=Campaign.new()
		c.path=slot
		c._import_v2(slot+".previous")
		for pass_index in 2:
			require(c.valid and Keys.code(c.data,KEY_G)==expected,"card shortcut fallback")
			require(Keys.label(c.data,KEY_G)==OS.get_keycode_string(expected),"updated card shortcut label")
			require(Keys.logical(c.data,expected)==KEY_G,"card shortcut accessible")
			for key in Keys.CODES:
				if key!=KEY_G:
					require(Keys.code(c.data,key)==Keys.code(row,key),"old key moved")
					require(Keys.logical(c.data,Keys.code(row,key))==key,"old key no longer available")
			c.read()
		if index>0:
			require(Keys.bind_key(c.data,KEY_G,KEY_G) and Keys.code(c.data,KEY_CTRL)==expected,"manual rebind still swaps")
		for suffix in ["",".previous"]:
			DirAccess.remove_absolute(slot+suffix)

func _live_run(base:String) -> void:
	var c:=Campaign.new()
	c.path=base+".live"
	c.data=c.initial()
	c.data.started=true
	c.data.cleared=13
	c.data.mark=14
	c.data.run=Run.create(14,1,439)
	var r:Dictionary=c.data.run
	for i in 3: Run.grant(r,"station_%d"%i,"station")
	Run.reroll(r)
	Run.choose(r,1)
	for i in 9: Run.add_item(r,i)
	Run.transfer(r,"bag",0,"safe",0)
	Run.transfer(r,"pending",0,"safe",1)
	Run.grant(r,"fund_1","cash")
	r.snapshot={"version":4,"wave":7,"seconds":11.25,"x":1591.625,"extracting":false,"rolls":"9223372036854775806",
		"team":[{"ammo":[8,3],"reload_time":0.125},{"combo":2}],"shots":[[80.5,253,33.25,-12.0,9,"orb",1.1]]}
	c.store()
	var resumed:=Campaign.new()
	resumed.path=c.path
	resumed.read()
	var rr:Dictionary=resumed.data.run
	# Integral JSON values are deserialized as integers, including vector coordinates.
	var expected:=r.duplicate(true)
	expected.snapshot.shots[0][3]=-12
	require(resumed.valid and rr==expected,"resume active run with pending card, rerolls and protected loot")
	require(rr.snapshot.rolls=="9223372036854775806" and rr.snapshot.seconds==11.25 and rr.snapshot.team[0].ammo[0] is int,"nested typed checkpoint")
	var before:=rr.duplicate(true)
	for key in ["station_0","station_2","fund_1"]: Run.grant(rr,key,"cash" if key=="fund_1" else "station")
	require(rr==before,"no replay of collected events")
	require(Run.open_station(rr,0) and Run.choose(rr,2) and Run.open_station(rr,1) and Run.choose(rr,0) and rr.perks.size()==3 and rr.offers.is_empty(),"pending choices after restart")
	var receipt:=Run.settle(resumed.data,true,true,88,256.4)
	require(receipt.early and resumed.data.cleared==13 and resumed.data.extracts==1,"resumed extraction does not unlock next sector")
	resumed.store()
	var money:int=resumed.data.money
	var result_id:String=resumed.data.last_id
	resumed.read()
	require(resumed.data.run.is_empty() and resumed.data.last_id==result_id and resumed.data.money==money,"receipt persisted")
	resumed.data.run=rr
	require(Run.settle(resumed.data,true,true,88,256.4).is_empty() and resumed.data.money==money,"same receipt rejected after restart")

func _initialize():
	# Keep all test files separate from player campaigns.
	var base:="user://save-check-%s-%s"%[OS.get_process_id(),Time.get_ticks_usec()]
	_migrate_v2(base)
	_migrate_v3(base)
	_migration_keys(base)
	_live_run(base)
	var a:=Campaign.new()
	a.path=base+".legacy"
	var legacy:={"version":1,"started":true,"money":50,"upgrades":[0,1,2,1,2],
		"support":2,"ice":true,"shake":false,"colors":[1,2],
		"cleared":2,"mark":3,"kills":108,"best":[161,200,0],"seen":[true,true,true,false]}
	_write(base+".v1",JSON.stringify(legacy))
	var original:=FileAccess.get_sha256(base+".v1")
	a.read()
	require(not a.valid and not a.migrated and a.data.money==100,"no default profile in custom test slot")
	a._import_legacy(base+".v1")
	require(a.valid and not a.problem and a.migrated and a.refund==800,"legacy import / tiers")
	require(a.data.money==850 and not a.data.has("upgrades") and a.data.version==4,"legacy refund")
	require(a.data.owned==Equipment.STARTER and a.data.sockets==Equipment.defaults(),"new layout")
	require(a.data.ice and a.data.support==2 and not a.data.shake and a.data.colors==[1,2],"loadout and preferences")
	require(a.data.kills==108 and a.data.old_best==[161,200,0] and a.data.best.count(0)==14 and a.data.cleared==2 and a.data.seen[1],"progress")
	a.read()
	a._import_legacy(base+".v1")
	require(not a.migrated and a.data.money==850 and original==FileAccess.get_sha256(base+".v1"),"v1 file intact and no repeat refund")

	var b:=Campaign.new()
	b.path=base+".new"
	b.data=b.initial()
	b.reset_campaign()
	require(b.valid and not b.problem and b.data.money==100,"start")
	require(not b.choose_support(1) and not b.choose_support(2),"locked support")
	require(not b.purchase(2) and not b.purchase(-1) and not b.purchase(21),"only regular blueprints")
	require(b.purchase(1) and b.data.money==0 and not b.purchase(4),"debit and reject overspend")
	b.data.money=3000
	require(not b.purchase(0) and not b.purchase(1) and b.data.money==3000,"no duplicate purchase")
	require(b.purchase(Campaign.ICE_ID) and not b.purchase(Campaign.ICE_ID) and b.choose_support(2),"permanent ice unlock")
	require(not b.equip(0,0,2) and not b.equip(2,0,0) and not b.equip(4,0,0),"locked and incompatible")
	require(b.equip(0,0,1) and not b.equip(1,0,1),"weapon ownership")
	require(Equipment.NAMES.size()==22 and Equipment.EFFECTS.size()==22,"catalog length")
	var acquired:={}
	require(Equipment.CAPACITY==[22,12] and Equipment.mag_id(1,10)==-1,"v4 default capacities")
	require(Equipment.EFFECTS[1]=={"focus":15,"lead":-5} and Equipment.EFFECTS[2]=={"lead":20,"focus":-15} and Equipment.EFFECTS[15]=={"focus":10,"dodge":-5},"optic tradeoffs")
	for id in Equipment.CATALOG:
		var slot:=Equipment.weapon(id)
		var socket:=Equipment.socket_of(id)
		require(not Equipment.title(id).is_empty() and not Equipment.description(id).is_empty(),"item label "+str(id))
		if id not in Equipment.STARTER:
			require(Equipment.description(id).contains("%"),"item modifiers "+str(id))
		if id not in b.data.owned:
			if Equipment.rare(id):
				require(not b.purchase(id),"rare item shop")
				b.data.run=Run.create(1,0,10+id)
				b.data.run.bag=[id]
				Run.settle(b.data,true,true,0,0)
			else:
				require(b.purchase(id),"catalog purchase "+str(id))
		require(id in b.data.owned and b.equip(slot,socket,id),"catalog equip "+str(id))
		require(b.data.sockets[slot][socket]==id and not b.equip(1-slot,socket,id),"invalid cross-weapon item")
		for key in Equipment.EFFECTS[id]:
			var displayed:float=100.0+Equipment.total(b.data.sockets[slot],key)
			require(is_equal_approx(Equipment.stat(b.data,slot,key,100.0),displayed),"stat display mismatch "+str(id))
		var restored:=Campaign.new()
		restored.path=b.path
		restored.read()
		require(restored.data.sockets==b.data.sockets and restored.data.owned==b.data.owned,"save item "+str(id))
		if socket==1:
			require(Equipment.capacity(b.data,slot)==Equipment.mag_size(id),"mag size")
			require(Equipment.mag_id(slot,Equipment.mag_size(id))==id,"mag lookup")
		var d:int=Equipment.defaults()[slot][socket]
		require(b.equip(slot,socket,d) and b.data.sockets[slot][socket]==d,"detach "+str(id))
		acquired[id]=true
	require(b.data.owned.size()==21 and acquired.size()==21,"all 21 items")
	require(not b.equip(0,0,-1) and b.equip(0,4,-1) and b.equip(1,2,-1),"empty socket rules")
	for n in 3:
		require(b.equip(0,0,n) and b.equip(1,0,14+n%2) and b.save_preset(0,n),"save preset "+str(n))
	require(not b.load_preset(0,3),"fourth preset")
	for n in 3:
		require(b.load_preset(0,n) and b.data.sockets[0][0]==n and b.data.sockets[1][0]==14+n%2,"load preset "+str(n))
	require(b.equip(0,1,5) and b.equip(0,2,8) and b.equip(0,3,12),"modifier aggregation")
	b.data.bonus={"move":8}
	require(is_equal_approx(Equipment.stat(b.data,0,"move",100.0),106.92),"add equipment deltas before temporary effect")
	require(is_equal_approx(Equipment.stat(b.data,2,"move",100.0),108.0),"no sockets still receive perk")
	b.data.run={"id":"r-007","stage":2,"ticks":1.25,"bag":[2,18],"bonus":{"move":8},"route":[{"choices":[1,4,7]}]}
	b.data.binds={"jump":32,"crouch":83}
	b.data.toggle_crouch=true
	b.data.flash=false
	b.data.impact=false
	b.data.last_id="r-006"
	b.data.extracts=4
	b.store()
	b.data.erase("bonus")
	var c:=Campaign.new()
	c.path=b.path
	c.read()
	require(c.data==b.data and c.data.run.route[0].choices[1] is int and c.data.run.ticks is float,"restore run, fractional timers, no top-level bonus")
	c.store()
	_write(c.path,'{"version":4,"mon')
	c.read()
	require(c.data==b.data and c.valid and not c.problem,"backup recovery")
	c.reset_campaign()
	require(c.data.money==100 and c.data.cleared==0 and not c.data.ice and c.data.run.is_empty() and c.data.presets[0][0].is_empty(),"reset progress")
	require(c.data.binds.jump==32 and c.data.toggle_crouch and not c.data.flash and not c.data.impact,"new game keeps preferences")

	var bad:=Campaign.new()
	bad.path=base+".bad"
	_write(bad.path,JSON.stringify({"version":4,"money":50,"cleared":7,"support":2,"owned":[0,0,99,-5,1],
		"sockets":[[0,1,2],[0,1,2],[1],[0,1],[4,5]],"presets":[[null],null]}))
	bad.read()
	require(bad.data.sockets==Equipment.defaults() and bad.data.owned==Equipment.STARTER+[1] and bad.data.support==0,"sanitize illegal equipment")
	var blocked:=Campaign.new()
	blocked.path=base+"/missing/readonly.json"
	blocked.data=blocked.initial()
	require(not blocked.purchase(1) and blocked.problem and blocked.data.money==100 and blocked.data.owned==Equipment.STARTER,"rollback on save failure")
	for suffix in [".new",".new.bak",".v1",".v2",".bad",".legacy",".v3",".v3.bak",".v2import",".v4",".v4fallback",".settled",".paid",".torn",".torn.bak",".fallback",".broken",".live",".live.bak"]:
		var testfile:String=base+suffix
		if FileAccess.file_exists(testfile): DirAccess.remove_absolute(testfile)
	call_deferred("_armory",base+".arm")

func _refresh(g) -> void:
	g.queue_redraw()
	for _i in 2: await process_frame
	for i in g.buttons.size():
		var area:Rect2=g.buttons[i][0]
		require(Rect2(0,0,1280,720).encloses(area),"button outside canvas: "+g.buttons[i][1])
		for j in i:
			require(not area.intersects(g.buttons[j][0]),"overlapping buttons: "+g.buttons[i][1]+" and "+g.buttons[j][1])

func _armory(path:String) -> void:
	# Drive the real dispatch and drawing paths, with an isolated save.
	var g=load("res://scripts/main.gd").new()
	g.save.path=path
	g.snd.solo_test=true
	root.add_child(g)
	g._act("new")
	g.p.binds[str(KEY_CTRL)]=KEY_G
	g.save._ensure_card_key()
	require(g._key(KEY_G)=="P" and g._key(KEY_CTRL)=="G","live binding screen displays migrated key")
	g.p.binds.clear()
	g._facility(0)
	await _refresh(g)
	require(g.buttons.size()>=14,"loadout screen failed to draw")
	g._act("arm/item/0")
	await _refresh(g)
	require(g.buttons.any(func(b): return b[1]=="arm/socket/4"),"full loadout")
	g._act("arm/preview/1")
	g._act("arm/install")
	require(g.p.sockets[0][0]==0,"locked install")
	g._act("arm/shop")
	await _refresh(g)
	require(g.screen=="shop" and g.arm.shop_pick==1,"shop route from item")
	g._act("arm/buy/1")
	g._act("arm/loadout")
	await _refresh(g)
	require(g.screen=="loadout" and g.arm.item==0 and g.arm.preview==0,"returned to inspected item")
	g._act("arm/preview/1")
	g._act("arm/install")
	require(g.p.sockets[0][0]==1 and g.p.money==0,"applied and billed once")
	g._act("arm/preset_save/0")
	g._act("arm/preset_save/0")
	await _refresh(g)
	require(g.buttons.size()==2,"overwrite confirmation modal")
	g._act("arm/replace")
	g.p.owned=Equipment.CATALOG.duplicate()
	for i in 5:
		g._act("arm/item/"+str(i))
		await _refresh(g)
		require(g.arm.item==i,"inspect "+str(i))
		if i>=2: require(g.buttons.all(func(b): return not b[1].begins_with("arm/socket/")),"fixed item controls")
		for j in Equipment.OPTIONS[i].size():
			g._act("arm/socket/"+str(j))
			for m in Equipment.OPTIONS[i][j]:
				g._act("arm/preview/"+str(m))
				g._act("arm/install")
				require(g.p.sockets[i][j]==m,"application of "+str(m))
				await _refresh(g)
	g._act("arm/hero/0")
	g._act("arm/preset_load/0")
	require(g.p.sockets[0]==[1,3,7,-1,-1],"preset applied")
	g._act("arm/reset")
	require(g.p.sockets[0][0]==0 and 1 in g.p.owned,"unequip retained ownership")
	g._act("arm/close")
	g._facility(1)
	for id in [0,4,11,12,18,20,21,22]:
		g._act("arm/shop_pick/"+str(id))
		await _refresh(g)
	g.free()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("SAVE QA failures=",failures)
	quit(failures)
