extends SceneTree
# Battle events to real AudioServer bus. No microphones or external files.
const Battle=preload("res://scripts/battle.gd")
const Sound=preload("res://scripts/music.gd")
const Profile=preload("res://scripts/profile.gd")
var cap=AudioEffectCapture.new()
var failures=0
var sound=Sound.new()
var battle=Battle.new()
func _initialize():
	call_deferred("test")
func check(ok:bool,label:String):
	if not ok:
		failures+=1
		push_error(label)
func peak(label:String):
	var top=0.0
	var frames=cap.get_frames_available()
	if frames>0:
		for pt in cap.get_buffer(frames):
			top=maxf(top,maxf(absf(pt.x),absf(pt.y)))
	print("MIX ",label," samples=",frames," peak=",snappedf(top,.00001))
	check(top>.0005 and top<=1.0,label)
func test():
	root.add_child(sound)
	cap.buffer_length=2.8
	AudioServer.add_bus_effect(0,cap)
	var p=Profile.new().initial()
	sound.level(p)
	root.add_child(battle)
	battle.start(1,p,ThemeDB.fallback_font)
	battle.set_process(false)
	battle.visible=false
	battle.sound.connect(sound.cue)
	var h=battle.actors[0]
	for slot in 2:
		h.stance=slot
		h.empty=0
		h.mode=1
		var prefix="rifle_" if slot==0 else "pistol_"
		h.ammo[slot]=6
		for event in ["shoot","shoot2","shoot3","quiet","quiet2","quiet3","empty","reload"]:
			var key=prefix+event
			if event=="quiet": battle.profile.sockets[slot][3-slot]=10 if slot==0 else 18
			var stream=sound.sounds[key]
			var prior=sound.round_index
			var k=sound.index
			cap.clear_buffer()
			h.cd=0.0
			h.attack_t=0.0
			if event=="reload":
				var key_event=InputEventKey.new()
				key_event.physical_keycode=KEY_R
				key_event.pressed=true
				battle._input(key_event)
				battle._process(.02)
				check(sound.reload_voice.stream==stream,"reload path")
			else:
				var press=InputEventMouseButton.new()
				press.pressed=true
				press.button_index=MOUSE_BUTTON_LEFT
				battle._input(press)
				battle._process(.02)
				var player=sound.fx[k] if event=="empty" else sound.shots[prior]
				check(player.stream==stream,"path "+key)
			await create_timer(stream.get_length()+.14).timeout
			peak(key)
		h.reload_time=0
	for i in 2:
		cap.clear_buffer()
		sound.say(i,2)
		await create_timer(.23).timeout
		peak("talk "+str(i))
	sound.cue("rifle_reload")
	await create_timer(.08).timeout
	sound.cue("reload_cancel")
	check(not sound.reload_voice.playing,"cancel")
	cap.clear_buffer()
	for i in 10:
		sound.cue("rifle_shoot")
		await create_timer(.12).timeout
	peak("sequence")
	# The last sample still has a tail when the tenth press finishes.
	await create_timer(1.0).timeout
	AudioServer.remove_bus_effect(0,1)
	battle.free()
	sound.free()
	await create_timer(.18).timeout
	print("AUDIO QA failures=",failures)
	quit(1 if failures else 0)
