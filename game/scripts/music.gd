extends Node
# The click, reload, gun voices and dialogue have independent channels.
var music := AudioStreamPlayer.new()
var ambient := AudioStreamPlayer.new()
var reload_voice := AudioStreamPlayer.new()
var speech := AudioStreamPlayer.new()
var fx := []
var shots := []
var index := 0
var round_index:=0
var cur := ""
var volume := 7
var speech_level:=7
var solo_test := false
var sounds := {}
var counts:={}
var shot_id:={}
var amb:=""
const TRACKS=["march","haven","abyss","frontier","crown"]
const FX=["vault","parry","heavy","loot","hit","slash","dodge","command","jump","down","boss","heal","boom","swap","win","click"]
func _ready() -> void:
	for node in [music,ambient,reload_voice,speech]: add_child(node)
	var keys=FX+TRACKS
	for prefix in ["rifle_","pistol_"]:
		for act in ["shoot","shoot2","shoot3","empty","reload"]: keys.append(prefix+act)
	for prefix in ["hi","br"]:
		for n in 5: keys.append(prefix+str(n))
	for a in ["coast","wind","city","rain"]: keys.append("amb_"+a)
	for key in keys: sounds[key]=load("res://audio/"+key+".wav")
	for i in 16:
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		if i<4: shots.append(voice)
		else: fx.append(voice)
	music.finished.connect(func(): music.play())
	ambient.finished.connect(func():
		if amb!="": ambient.play())
	var limiter=AudioEffectLimiter.new()
	limiter.ceiling_db=-0.7
	limiter.threshold_db=-0.8
	AudioServer.add_bus_effect(0,limiter)
	set_meta("limiter",limiter)

func _exit_tree():
	for i in range(AudioServer.get_bus_effect_count(0)-1,-1,-1):
		if AudioServer.get_bus_effect(0,i)==get_meta("limiter",null): AudioServer.remove_bus_effect(0,i)

func level(p:Dictionary) -> void:
	volume=p.sounds
	speech_level=p.get("voices",6)
	music.volume_db=linear_to_db(maxf(.00001,float(p.music)*0.056))
	ambient.volume_db=linear_to_db(maxf(.00001,float(volume)*0.019))
	if volume==0:
		for v in fx+shots+[reload_voice]: v.stop()
	if speech_level==0: speech.stop()

func track(key:String) -> void:
	if cur==key or solo_test: return
	cur=key
	music.stream=sounds[key]
	music.play()

func environment(zone:int) -> void:
	var next="" if zone<=0 else ("coast" if zone==1 else ("rain" if zone in [9,12] else ("city" if zone in [4,5,7,11,13,14] else "wind")))
	if amb==next or solo_test: return
	ambient.stop()
	amb=next
	if amb!="":
		ambient.stream=sounds["amb_"+amb]
		ambient.play()

func say(id:int,n:int) -> void:
	if speech_level<=0 or solo_test: return
	var key=("hi" if id==1 else "br")+str(posmod(n,5))
	speech.stream=sounds[key]
	speech.volume_db=linear_to_db(speech_level*.024)
	speech.pitch_scale=1+posmod(n,7)*.014
	speech.play()
	counts[key]=counts.get(key,0)+1

func cue(key:String) -> void:
	if key=="reload_cancel":
		reload_voice.stop()
		return
	if not sounds.has(key): return
	counts[key]=counts.get(key,0)+1
	if solo_test or volume==0: return
	var v:AudioStreamPlayer
	var gain:=.058
	if key.ends_with("_shoot"):
		v=shots[round_index]
		round_index=(round_index+1)%shots.size()
		var k=shot_id.get(key,0)
		shot_id[key]=(k+1)%3
		if k>0: key+=str(k+1)
		gain=.035 if key.begins_with("rifle") else .039
	elif key.ends_with("_reload"):
		v=reload_voice
		gain=.074
	else:
		v=fx[index]
		index=(index+1)%fx.size()
		if key in ["hit","slash","loot"]: gain=.037
	v.stream=sounds[key]
	v.volume_db=linear_to_db(volume*gain)
	v.pitch_scale=randf_range(.96,1.04) if key in ["hit","slash","boom"] else 1.0
	v.play()
