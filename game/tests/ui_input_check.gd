extends SceneTree
var errors:=0
var game
func _initialize()->void:
	call_deferred("run")

func check(valid:bool,label:String)->void:
	if not valid:
		push_error(label)
		errors+=1

func click_down(value:bool)->void:
	var e:=InputEventMouseButton.new()
	e.position=Vector2(150,160)
	e.global_position=e.position
	e.pressed=value
	e.button_index=MOUSE_BUTTON_LEFT
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if value else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func transition(action:String)->void:
	# Test viewport events and the global Input polling used by automatic fire.
	game.buttons=[[Rect2(-5000,-5000,10000,10000),action]]
	click_down(true)
	check(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),"held state")
	check(game.screen=="play",action+" transition")
	if game.screen!="play":
		click_down(false)
		return
	var b=game.fight
	var h=b.actors[0]
	var count=h.ammo[0]
	b.set_process(false)
	for i in 45: b._process(1.0/60)
	check(h.ammo[0]==count and b.stats.shots==0,action+" leaked a held click")
	click_down(false)
	b._process(1.0/60)
	check(not b.mouse_blocked,action+" unlock after release")

func run()->void:
	game=load("res://main.tscn").instantiate()
	game.save.path="user://test_mouse040.json"
	game.snd.solo_test=true
	root.add_child(game)
	await process_frame
	game._new()
	game._dispatch()
	transition("start")
	if is_instance_valid(game.fight):
		game._pause()
		transition("resume")
		game.expedition.open(game,"bag")
		transition("back")
		click_down(true)
		game.fight._process(1.0/60)
		click_down(false)
		check(game.fight.stats.shots==1,"first new click after resume")
		game._end_combat()
	game.queue_free()
	await process_frame
	print("UI INPUT QA failures=",errors)
	quit(1 if errors else 0)
