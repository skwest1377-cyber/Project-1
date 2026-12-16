extends SceneTree

var game
func _initialize():
	call_deferred("run")

func tap(index:int, point:Vector2, down:=true):
	var event:=InputEventScreenTouch.new()
	event.index=index
	event.position=point
	event.pressed=down
	root.push_input(event,true)

func run():
	game=load("res://main.tscn").instantiate()
	game.save.path="user://touch_test.json"
	game.snd.solo_test=true
	root.add_child(game)
	await process_frame
	game.auto_touch=false
	game._act("controls/0")
	tap(0,Vector2(1,1))
	tap(0,Vector2(1,1),false)
	assert(game.touch_enabled())
	game._act("controls/2")
	game._new()
	assert(game.touch_enabled())
	tap(0,Vector2(445,664))
	assert(game.pad.held.has(KEY_D))
	game._dispatch()
	game._act("start")
	var fight=game.fight
	fight.set_process(false)
	for i in 45: fight._process(1.0/60)
	assert(game.pad.held.is_empty())
	tap(0,Vector2(220,584))
	tap(1,Vector2(800,320))
	tap(1,Vector2(800,320),false)
	fight._process(1.0/60)
	assert(fight.pointer==Vector2(400,160))
	assert(fight.stats.shots==1 and fight._held(KEY_D))
	tap(2,Vector2(1212,166))
	assert(game.screen=="pause" and game.pad.held.is_empty())
	game._act("controls/1")
	game._resume()
	tap(0,Vector2(220,584))
	assert(fight.pad==null and not game.touch_enabled())
	game._end_combat()
	game.queue_free()
	await process_frame
	print("Touch QA passed")
	quit()
