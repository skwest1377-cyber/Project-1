extends SceneTree
## Render from the game scene with Godot --write-movie at 30 fps.
## Uses a separate save and the standard game input and simulation paths.
var g
var rate:=30
func _initialize()->void:
	call_deferred("demo")

func hold(t:float)->void:
	for i in roundi(t*rate):
		await process_frame

func go(id:String)->void:
	g._act(id)

func preview_stage(s:int,leader:int):
	g._end_combat()
	g.p.run={}
	g.sector=s
	g.lead=leader
	g._begin(153)
	var b=g.fight
	b.set_autoplay(true)
	return b

func demo()->void:
	g=load("res://main.tscn").instantiate()
	g.save.path="user://movie_04.json"
	g.snd.solo_test=false
	root.add_child(g)
	Engine.max_fps=0
	g.save.valid=false
	await hold(1.6)
	g._new()
	g.p.cleared=14
	await hold(1.4)
	g._facility(0)
	go("arm/preview/1")
	await hold(1.4)
	go("arm/buy/1")
	go("arm/install")
	g.note_clock=0
	go("arm/socket/1")
	go("arm/preview/5")
	await hold(1.35)
	go("arm/item/1")
	go("arm/preview/15")
	await hold(1.35)
	go("arm/item/2")
	await hold(1.1)
	g._lobby(2)
	g._facility(2)
	await hold(1.3)
	go("op/1")
	go("area/4")
	await hold(1.7)
	var b=preview_stage(4,0)
	for i in 300:
		await process_frame
		if b.station==0 and g.p.run.earned>0: break
	if b.station==0:
		b.set_autoplay(false)
		g.expedition.open(g,"cards")
		await hold(1.65)
		go("run/card/0")
		g.expedition.open(g,"bag")
		go("run/tab/2")
		go("run/mag/"+str(b.actors[0].mags[0].back().id))
		g.note_clock=0
		await hold(1.60)
		g._resume()
		b._reload(b.actors[0])
		b.set_autoplay(true)
	await hold(2.1)
	b._select(b.actors[0],1)
	await hold(2.6)
	b=preview_stage(12,1)
	await hold(6.4)
	b=preview_stage(14,0)
	await hold(6.6)
	print("SHOWCASE DONE  ",g.snd.counts)
	g.fight.set_process(false)
	g.set_process(false)
	for player in g.snd.get_children():
		if player is AudioStreamPlayer: player.stop()
	await hold(.15)
	g.free()
	await process_frame
	quit()
