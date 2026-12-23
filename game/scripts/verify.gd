extends Node
## Integration check. Opt in with -- --verify. Uses a dedicated save slot.
var g
var errors:=0
var draw_frames:=true
var samples:=0
var folder:="user://checks/"
func check(b:bool,s:String) -> void:
	if not b:
		errors+=1
		push_error("CHECK FAILED "+s)
func snap(name:String) -> void:
	for i in 3: await get_tree().process_frame
	if not draw_frames: return
	await RenderingServer.frame_post_draw
	var im=get_viewport().get_texture().get_image()
	check(im.save_png(folder+name+".png")==OK,"capture "+name)
	samples+=1

func key(k:Key) -> void:
	var e=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=k
	e.keycode=k
	g._input(e)

func click(x:float,y:float) -> void:
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=Vector2(x,y)
	get_viewport().push_input(e,true)
	e.pressed=false
	get_viewport().push_input(e,true)


var history:=[]
var play_perks:=false
func simulate(extraction:=0):
	var b=g.fight
	b.set_autoplay(true)
	b.set_process(false)
	b.auto_extract=extraction
	return b

func advance(b,n:=7800)->void:
	for i in n:
		if b.done: break
		b._process(.1)
		if play_perks and b.station>=0 and not g.p.run.is_empty() and g.p.run.get("station",-1)==b.station and g.p.run.offers.size()==3:
			key(KEY_G)
			if g.screen=="cards":
				# Select offered team and survival perks via the same UI as a live run.
				var choice:=0
				for id in [14,12,1,9,18,15,0,2,3,17]:
					if id in g.p.run.offers:
						choice=g.p.run.offers.find(id)
						break
				g._act("run/card/"+str(choice))

# Optional pre-patch snapshot. Read only the dedicated test copy and divert
# any writes back to the verification slot. Never touch the campaign slot.
func legacy_ground_run()->void:
	var fixture=g.Save.new()
	fixture.path=folder+"previous090.json"
	fixture.read()
	if not fixture.valid or fixture.data.run.get("snapshot",{}).is_empty():
		check(false,"missing legacy expedition fixture")
		return
	var old:Dictionary=fixture.data.run.duplicate(true)
	var at:float=old.snapshot.seconds
	fixture.path=g.save.path
	g.save=fixture
	g.p=fixture.data
	g._act("continue")
	var b=simulate()
	check(b.sector==old.sector and g.p.run.id==old.id,"legacy run identity")
	check(b.enemies.size()==old.snapshot.enemies.size() and absf(b.seconds-at)<.001,"legacy enemies and time")
	for i in 2:
		# A walk-through save can contain feet INSIDE a car. Check the
		# minimal displacement independently of the runtime resolver.
		var prior:=Vector2(old.snapshot.team[i].x,old.snapshot.team[i].depth)
		var now:=Vector2(b.actors[i].x,b.actors[i].depth)
		var required:=0.
		for key in b.field._vehicles:
			var area:Rect2=b.field.footprint(key)
			check(not area.grow(-.001).has_point(now),"legacy feet inside vehicle")
			if not area.has_point(prior): continue
			required=minf(prior.x-area.position.x,area.end.x-prior.x)
			if area.position.y>=b.FAR: required=minf(required,prior.y-area.position.y)
			if area.end.y<=b.NEAR: required=minf(required,area.end.y-prior.y)
		check(absf(prior.distance_to(now)-required)<.001,"legacy minimum relocation")
		check(b.actors[i].hp==old.snapshot.team[i].hp,"legacy team HP")
		print("LEGACY FEET ",i," ",prior," -> ",now," clearance=",required)
	advance(b,4)
	check(b.seconds>at,"legacy battle can advance")
	print("RESUME FIXTURE sector=",b.sector," time=",at," -> ",b.seconds)
	await snap("legacy_ground")

func run(game) -> void:
	g=game
	draw_frames=DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	print("TEST: ",ProjectSettings.globalize_path(folder)," ",get_viewport().size)
	await snap("title")
	if draw_frames:
		click(485,226)
		check(g.screen=="lobby","title click")
		if g.screen!="lobby": g._act("new")
	else: g._act("new")
	g._process(1.15)
	await snap("base")
	var clean:=JSON.stringify(g.p)
	if draw_frames: click(1196,193)
	else: g._act("walk/6")
	for n in 240:
		if g.screen!="lobby": break
		g._process(.02)
	check(g.screen=="drill","walk to training door")
	if g.screen=="drill":
		await snap("training")
		if draw_frames: click(163,624)
		else: g._act("sim/tutorial")
		check(g.drill.training and g.screen=="play","tutorial button")
		if g.drill.training:
			await snap("tutorial")
			check(g.fight.rounds==0,"training entry consumes input")
			key(KEY_ESCAPE)
			await snap("training_pause")
			check(g.screen=="drill_pause","pause training")
			if draw_frames: click(895,461)
			else: g._act("sim/exit")
			check(g.screen=="lobby" and not g.drill.training,"return from training")
			check(JSON.stringify(g.p)==clean,"no training mutations")
	g._lobby(2)
	g._act("walk/1")
	for n in 80:
		if g.screen!="lobby": break
		g._process(.02)
	check(g.screen=="shop","walk to supply")
	await snap("shop")
	g._act("arm/buy/1")
	check(1 in g.p.owned,"purchase")
	g._back()
	g._facility(0)
	g._act("arm/item/0")
	g._act("arm/preview/1")
	g._act("arm/install")
	check(g.p.sockets[0][0]==1,"install")
	g._act("arm/preview/2")
	g.note_clock=0
	await snap("detail")
	g._act("arm/item/1")
	await snap("pistol")
	g._act("arm/item/2")
	await snap("knife")
	g._act("arm/hero/1")
	g._act("arm/item/4")
	await snap("dagger")
	g._back()
	g._facility(4)
	check(g.screen=="style","customization")
	for hero in 2:
		g._act("hero/"+str(hero))
		for color in 3:
			g._act("palette/"+str(color))
			check(g.p.colors[hero]==color,"customization color")
			await snap("style%d-%d"%[hero,color])
		g._act("palette/0")
	g._back()
	g._act("settings")
	await snap("settings")
	key(KEY_E)
	key(KEY_E)
	check(g.menu.tab==2,"audio tab")
	await snap("audio")
	g._act("library")
	await snap("music")
	g._back()
	check(g.menu.tab==2 and g.screen=="settings","audio return")
	key(KEY_E)
	key(KEY_E)
	await snap("bindings")
	g._back()
	key(KEY_ESCAPE)
	check(g.screen=="base_menu","base ESC")
	await snap("base_menu")
	g._back()
	g._facility(2)
	g._act("op/1")
	check(g.screen=="world","locked Bravo")
	g._act("op/0")
	g._act("area/2")
	check(g.sector==1,"locked A02")
	await snap("alpha")
	g._act("select")
	g._begin(153)
	var b=simulate()
	for i in 2500:
		if g.p.run.offers.size()==3 and not g.p.run.bag.is_empty(): break
		b._process(.1)
	check(not b.done and b.station==0,"live perk")
	await snap("supply")
	key(KEY_J)
	check(b.radio_open and b.ui_open,"radio enabled")
	var clock_before:float=b.seconds
	b._process(.08)
	check(absf(b.seconds-clock_before-.02)<.001,"quarter-speed")
	await snap("radio")
	key(KEY_ESCAPE)
	check(not b.radio_open and not b.ui_open,"radio closed")
	key(KEY_G)
	check(g.screen=="cards" and b.ui_open and b.can_process(),"live picker")
	g._act("run/roll")
	check(g.p.run.rerolls==1,"reroll")
	g._process(.24)
	g.note_clock=0
	await snap("cards")
	var c=g.p.run.offers.duplicate()
	var spot=b.actors[b.active].x
	b.actors[b.active].x=b.depots[0]+80
	b._advance(.001)
	g._process(.02)
	check(g.screen=="play","close cards when leaving station")
	key(KEY_G)
	check(g.screen=="play","no remote choices")
	b.actors[b.active].x=spot
	b._advance(.001)
	key(KEY_G)
	check(g.screen=="cards" and c==g.p.run.offers and g.p.run.bag.size()==1,"return to depot")
	g._act("run/card/0")
	check(g.screen=="play" and g.p.run.perks.size()==1,"perk")
	key(KEY_I)
	var elapsed:float=b.seconds
	advance(b,4)
	check(g.screen=="bag" and b.can_process() and b.seconds>elapsed,"live bag")
	g._act("run/slot/bag/0")
	g._act("run/slot/safe/1")
	check(g.p.run.safe.size()==1,"safe move")
	g.note_clock=0
	await snap("bag")
	g._act("run/slot/safe/0")
	g._act("run/equip")
	check(g.p.run.field.size()==2,"live equipment")
	g._act("run/tab/1")
	g.note_clock=0
	await snap("modding")
	g._act("run/tab/2")
	await snap("magazines")
	key(KEY_ESCAPE)
	g._process(.8)
	key(KEY_ESCAPE)
	check(g.screen=="pause" and not b.can_process(),"pause")
	await snap("pause")
	g._act("history")
	await snap("history")
	g._back()
	elapsed=b.seconds
	var old_hp=b.actors[0].hp
	var old_id=g.p.run.id
	var old_cash=g.p.run.cash
	g._act("suspend")
	var saved=g.Save.new()
	saved.path=g.save.path
	saved.read()
	g.save=saved
	g.p=saved.data
	check(not g.p.run.is_empty(),"active save")
	g._act("continue")
	b=simulate()
	check(g.p.run.id==old_id and g.p.run.cash==old_cash and g.p.run.safe.size()==1,"restored loot")
	check(absf(b.seconds-elapsed)<.02 and b.actors[0].hp==old_hp,"time and HP")
	for h in b.actors: h.hp=0
	advance(b,100)
	check(g.screen=="result" and not g.result.won and g.result.cash==int(old_cash*0.3) and g.result.items==1,"defeat")
	await snap("defeat")
	for n in [1,2]:
		g._lobby(2)
		g._begin(153)
		b=simulate(n)
		advance(b)
		check(b.done and g.result.early and g.p.cleared==0 and g.p.extracts==n,"evacuation %d"%n)
		if n==2: await snap("extracted")
	play_perks=true
	for s in range(1,15):
		g._lobby(2)
		g._facility(2)
		if s==4: await snap("world")
		g._act("op/"+str(int(s>3)))
		g._act("area/"+str(s))
		if s==4: await snap("bravo")
		if s==14: await snap("final_map")
		g._act("select")
		check(g.screen=="brief" and g.sector==s,"brief %d"%s)
		if s in [1,4,13]: await snap("brief%d"%s)
		g._begin(153)
		b=simulate()
		advance(b,44)
		g._process(1.6)
		await snap("battle%d"%s)
		if s in [4,12,14]:
			for n in 400:
				if b.done: break
				advance(b,1)
				if b.enemies.any(func(e): return e.get("flight","")=="warn" and e.wind<.27 and b._visible(e.x,75)):
					await snap("dive%d"%s)
					break
		if s==14 or s==13:
			for i in 7800:
				if b.done or (b.boss_started and b.boss_phase>=(3 if s==14 else 1)): break
				advance(b,1)
			advance(b,6)
			await snap("boss%d"%s)
		advance(b)
		check(b.won and b.done and g.p.cleared==s and g.p.run.is_empty(),"clear %d"%s)
		if not b.done or not b.won:
			print("INCOMPLETE ",b.get_report()," partner=",b.actors[1-b.active].x," spares=",b.actors[0].mags[0].size()," lead=",b.active)
			for e in b.enemies: print(e.kind," ",e.x," ",e.hp," ",e.seen)
			break
		if s in [3,14]:
			check(g.screen=="ending","outro")
			g._process(1.65)
			await snap("outro%d"%s)
			g._act("skip")
		check(g.screen=="result" and g.result.first,"receipt")
		history.append([s,g.result.kills,int(g.result.seconds)])
		print("SECTOR ",history.back())
		if s==14: await snap("result")
	g._lobby(2)
	g._facility(5)
	await snap("info")
	g._act("info/1")
	await snap("guide")
	g._act("info/2")
	await snap("demons")
	for page in 3:
		key(KEY_RIGHT)
		await snap("codex%d"%page)
	g._act("info/3")
	await snap("records")
	check(g.p.cleared==14 and g.p.best.min()>0,"all 14")
	check(g.snd.counts.get("rifle_shoot",0)>0 and g.snd.counts.get("rifle_reload",0)>0,"sound events")
	if OS.get_cmdline_user_args().has("--resume-fixture"):
		await legacy_ground_run()
	var report={"failures":errors,"captures":samples,"sectors_kills_seconds":history,"events":g.snd.counts}
	var out=FileAccess.open(folder+"report.log",FileAccess.WRITE)
	out.store_line(JSON.stringify(report))
	out.close()
	print("INTEGRATION DONE failures=",errors)
	get_tree().quit(1 if errors else 0)
