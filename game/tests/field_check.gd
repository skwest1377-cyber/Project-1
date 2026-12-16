extends SceneTree
# Deterministic tests of inventory, time-based actions, and offscreen continuity.
const Profile=preload("res://scripts/profile.gd")
const Run=preload("res://scripts/expedition.gd")
const Battle=preload("res://scripts/battle.gd")
const Mags=preload("res://scripts/magazines.gd")
var failures:=0
var count:=0

func _initialize()->void:
	call_deferred("_run")

func expect(ok:bool,what:String)->void:
	count+=1
	if not ok:
		push_error(what)
		failures+=1

func create_battle(snapshot:Dictionary={},lead:=0):
	var p=Profile.new().initial()
	p.run=Run.create(4,lead,2026)
	p.run.snapshot=snapshot
	var b=Battle.new()
	root.add_child(b)
	b.set_process(false)
	b.start(4,Run.config(p),ThemeDB.fallback_font)
	return b

func resources(h:Dictionary)->Dictionary:
	var ids:={}
	for w in 2:
		ids[h.loaded_id[w]]=h.ammo[w]
		for m in h.mags[w]:
			expect(m.slot==w and not ids.has(m.id),"mag ownership / duplicate")
			ids[m.id]=m.remaining
	return ids

func check_magazines()->void:
	var b=create_battle()
	var h:Dictionary=b.actors[0]
	expect(h.ammo==[22,12] and h.mags[0].size()==5 and h.mags[1].size()==4,"starting kit")
	h.ammo[0]=7
	Mags.issue(h,0,50)
	Mags.issue(h,0,40)
	Mags.issue(h,1,15)
	h.mags[0][-2].remaining=31
	var expected:=resources(h)
	b._reload(h)
	b._timers(h,0.65)
	expect(h.ammo[0]==7 and resources(h)==expected,"no early commit")
	var snap=JSON.parse_string(JSON.stringify(b.snapshot()))
	b._select(h,1)
	b._timers(h,1.5)
	expect(resources(h)==expected and h.ammo[0]==7 and b.stats.reloads==0,"cancel preserves all serials")
	b.free()
	b=create_battle(snap)
	h=b.actors[0]
	b._timers(h,1.5)
	expect(h.ammo[0]==40 and h.capacity[0]==40 and h.mags[0].back().remaining==7,"highest remaining and partial retained")
	expect(resources(h)==expected and b.stats.reloads==1,"saved transaction committed exactly once")
	h.next_mag[0]=1
	b._reload(h)
	b._timers(h,2)
	expect(h.ammo[0]==7 and h.capacity[0]==22 and h.next_mag[0]==-1,"manually select partial by ID")
	h.ammo[0]=0
	expected.erase(1)
	b._reload(h)
	b._timers(h,1.5)
	expect(resources(h)==expected and b.fx.any(func(e): return e.kind=="spent"),"drop empty")
	b._select(h,1)
	b._timers(h,.8)
	b._reload(h)
	b._timers(h,1)
	expect(h.capacity[1]==15 and h.ammo[1]==15,"P226 accepts mixed mags")
	h.mags[1].clear()
	b._reload(h)
	expect(h.reload_time==0,"no fake reload")
	b.free()

func check_switches(rate:int)->void:
	for hero in 2:
		var b=create_battle({},hero)
		var h:Dictionary=b.actors[hero]
		var dt:=1.0/rate
		for to in ([1,0,2,1,2,0] if hero==0 else [1,0]):
			var old:int=h.stance
			var duration:=.8 if hero==0 and old<2 and to<2 else .5
			b._select(h,to)
			var shot_count:int=b.stats.shots
			for i in roundi(rate*duration):
				b._attack(h,"attack",Vector2(490,199),true)
				expect(h.stance==old and h.switch_time>0 and h.melee.is_empty() and b.stats.shots==shot_count,"no premature attack %d"%rate)
				b._timers(h,dt)
			expect(h.stance==to and h.switch_time==0,"exact switch duration at %d"%rate)
		# Short tap, release before draw ends. First attack must still happen.
		var button:int=KEY_F if hero==0 else MOUSE_BUTTON_RIGHT
		b.input_edges[button]=true
		var attacks:=0
		var previous:=0.0
		for frame in 2*rate:
			b._hero(h,true,dt,Vector2(520,224))
			b.input_edges.clear()
			if h.attack_t>previous: attacks+=1
			previous=h.attack_t
		expect(attacks==1 and h.stance==0 and h.switch_time==0 and h.quick_back==-1,"one tap and auto return")
		attacks=0
		for frame in 4*rate:
			if frame<2*rate: b.input_edges[button]=true
			b._hero(h,true,dt,Vector2(520,224))
			b.input_edges.clear()
			if h.attack_t>previous: attacks+=1
			previous=h.attack_t
		expect(attacks>=3 and h.stance==0 and h.quick_back==-1,"hold and auto return")
		b._select(h,1)
		b._timers(h,.25)
		var resumed=create_battle(JSON.parse_string(JSON.stringify(b.snapshot())),hero)
		var restored:Dictionary=resumed.actors[hero]
		expect(restored.stance==0 and is_equal_approx(restored.switch_time,h.switch_time),"restore partial swap")
		resumed._timers(restored,.56)
		expect(restored.stance==1,"resumed switch")
		resumed.free()
		b.free()

func check_world()->void:
	var b=create_battle()
	var h:Dictionary=b.actors[0]
	var a:Dictionary=b.actors[1]
	b._spawn_group("IMB")
	var e:Dictionary=b.enemies[0]
	e.x=204.0
	e.seen=true
	e.wind=0.4
	e.target=h.x
	var start:float=e.x
	a.anchor=a.x
	h.x=3310.0
	b._camera(1.0)
	b._enemy(e,0.1)
	expect(not b._visible(e.x) and is_equal_approx(e.wind,0.3) and e.x==start,"offscreen windup and position")
	b._hero(a,false,0.016,Vector2.ZERO)
	expect(a.x==a.anchor,"offscreen ally holds world position")
	for i in 26: b._enemy(e,1.0/60)
	expect(e.wind<=0 and e.attack>0,"windup finishes beyond camera")
	b._bolt(Vector2(204,150),Vector2(-8,0),1,"wave")
	b._projectiles(.04)
	expect(b.bolts.size()==1,"projectile lifetime")
	var fly:Dictionary=b.enemies[2]
	fly.x=3200
	fly.seen=true
	fly.grace=0
	fly.cd=0
	b._enemy(fly,.02)
	expect(fly.flight=="warn" and fly.target==h.x,"locked dive warning")
	var old_hp:int=h.hp
	for i in 35: b._enemy(fly,1.0/60)
	expect(fly.flight=="dive" and h.hp==old_hp,"dive is telegraphed")
	var resumed=create_battle(JSON.parse_string(JSON.stringify(b.snapshot())))
	fly=resumed.enemies[2]
	h=resumed.actors[0]
	for i in 29:
		h.immune=0
		resumed._enemy(fly,1.0/60)
	expect(fly.flight=="recover" and fly.struck.size()==1 and old_hp-h.hp==7,"one hit after mid-dive resume")
	resumed.free()
	b.free()

func _run()->void:
	check_magazines()
	for fps in [30,60,120]: check_switches(fps)
	check_world()
	print("FIELD QA checks=",count," failures=",failures)
	quit(1 if failures else 0)
