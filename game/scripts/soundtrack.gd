extends Node
## Two music voices, isolated from world time, ambient sounds, dialogue and effects.
const MusicLibrary = preload("res://scripts/music_library.gd")
const Decoder = preload("res://scripts/music_decoder.gd")
const TITLES = {"haven":"연합 기지", "march":"알파 · 전진", "frontier":"브라보 · 전선", "abyss":"알파 · 심연", "crown":"브라보 · 왕관"}
const FADE_SEC = 0.8
signal notice(message:String)
var library := MusicLibrary.new()
var music := AudioStreamPlayer.new()
var sounds := {}
var cur := ""
var solo_test := false
var current_slot := -1
var _previous := AudioStreamPlayer.new()
var _level := 0.33
var _fade := FADE_SEC
var _paused := false
var _source := {}
var _tracks := []
var _at := -1
var _now_path := ""
var _file_stamp := ""
var _latency := 0.0
var _now_mode := "default"
var _title := ""
var _previewing := false
var _pre_preview_pause := false
var _resume := {}
var _failed := {}
var _rng := RandomNumberGenerator.new()
var _thread:Thread
var _decoder:RefCounted
var _pending := {}
var _job := {}
var _revision := 0

func _start_music() -> void:
	add_child(music)
	add_child(_previous)
	for voice in [music,_previous]:
		voice.finished.connect(_finished.bind(voice))
	library.notice.connect(func(message): notice.emit(message))
	library.changed.connect(_assignment)
	if solo_test or OS.get_cmdline_user_args().has("--verify"): library.path=""
	else: library.restore()
	_mix()

func _stop_music() -> void:
	_cancel()
	if _thread: _thread.wait_to_finish()
	_thread=null
	_decoder=null

func _music_level(value:int) -> void:
	_level=clampf(value*0.056,0,0.56)
	_mix()

func _mix() -> void:
	var t:=clampf(_fade/FADE_SEC,0,1)
	music.volume_db=linear_to_db(_level*t) if _level*t>0 else -100.0
	_previous.volume_db=linear_to_db(_level*(1.0-t)) if _level*(1.0-t)>0 else -100.0

func _process(dt:float) -> void:
	if _thread and not _thread.is_alive():
		var result=_thread.wait_to_finish()
		_decoder=null
		_thread=null
		if _job.id==_revision:
			_decoded(_job,result if result is Dictionary else {"error":"음악을 불러오지 못했습니다"})
		_job={}
	if not _thread and not _pending.is_empty():
		_job=_pending
		_pending={}
		_decoder=Decoder.new()
		_thread=Thread.new()
		if _thread.start(_decoder.run.bind(_job),Thread.PRIORITY_LOW)!=OK:
			_thread=null
			_decoder=null
			notice.emit("음악 처리 스레드를 시작하지 못했습니다.")
			_default()
	if not _paused and _fade<FADE_SEC:
		_fade=minf(FADE_SEC,_fade+dt)
		_mix()
		if _fade>=FADE_SEC:
			_previous.stop()
			_previous.stream=null

func _cancel() -> void:
	_revision+=1
	_pending={}
	if _decoder: _decoder.cancel()

func _request(p:String,folder:bool=false) -> void:
	_cancel()
	_pending={"id":_revision,"path":p}
	if folder: _pending.excluded=library.exclusions()

func _busy() -> bool:
	return not _pending.is_empty() or (_thread!=null and _job.id==_revision)

func _decoded(request:Dictionary,result:Dictionary) -> void:
	if result.has("tracks"):
		_tracks=result.tracks
		if _tracks.is_empty():
			notice.emit("재생할 음악이 없는 폴더입니다.  "+request.path.get_file())
			_default()
			return
		if _source.mode=="shuffle": _shuffle()
		_at=_tracks.find(_now_path) if _source.get("resume",false) else -1
		if _at<0: _at=0
		if _still_playing(_tracks[_at]):
			_now_mode=_source.mode
			return
		_request(_tracks[_at])
	elif result.has("stream"):
		_play(result.stream,request.path,_source.mode)
	else:
		if _failed.is_empty():
			notice.emit(str(result.get("error","음악을 열 수 없습니다"))+"  ·  "+request.path.get_file())
		_failed[request.path]=true
		_tracks.erase(request.path)
		if _tracks.is_empty():
			_default()
		else:
			_at=posmod(_at,_tracks.size())
			_request(_tracks[_at])

func _default_key(index:int) -> String:
	if index<=0: return "haven"
	if index%2==0: return "abyss" if index<=6 else "crown"
	return "march" if index<=6 else "frontier"

func _choice(index:int) -> Dictionary:
	var selection:=library.slot(index)
	selection["fallback"]=_default_key(index)
	return selection

func _scene() -> Dictionary:
	return _choice(current_slot)

func _default() -> void:
	_tracks=[]
	_at=-1
	var fallback:String=_source.get("fallback","haven")
	_play(sounds[fallback],"","default",fallback)

func _stamp(path:String) -> String:
	if path.is_empty(): return ""
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file: return ""
	var size:=file.get_length()
	file.close()
	return "%s:%s"%[size,FileAccess.get_modified_time(path)]

func _still_playing(path:String) -> bool:
	return music.playing and path==_now_path and not _file_stamp.is_empty() and _file_stamp==_stamp(path)

func _play(stream:AudioStream,path:String,mode:String,internal:String="",offset:float=0) -> void:
	if music.stream!=stream or not music.playing:
		var swap:=music
		music=_previous
		_previous=swap
		music.stop()
		music.stream=stream
		_fade=0.0 if _previous.playing else FADE_SEC
		_mix()
		music.play(offset)
	cur=internal if path.is_empty() else path
	_title=TITLES.get(internal,internal) if path.is_empty() else path.get_file().get_basename()
	_now_path=path
	_file_stamp=_stamp(path)
	_latency=AudioServer.get_output_latency()
	_now_mode=mode
	music.stream_paused=_paused
	_previous.stream_paused=_paused

func _finished(voice:AudioStreamPlayer) -> void:
	if voice!=music or _busy() or solo_test: return
	if _tracks.size()>1: skip(1)
	elif music.stream:
		music.play()
		music.stream_paused=_paused

func _choose(selection:Dictionary,force:bool=false) -> void:
	if solo_test: return
	var same:bool=selection.get("path")==_source.get("path") and selection.get("mode")==_source.get("mode")
	if not force and same:
		if selection.mode!="default" and _now_mode!="default" or selection.fallback==_source.get("fallback"):
			_source=selection
			return
	_cancel()
	_source=selection
	_failed={}
	_tracks=[]
	_at=-1
	match selection.mode:
		"default": _default()
		"repeat":
			_tracks=[selection.path]
			_at=0
			if _still_playing(selection.path):
				_now_mode="repeat"
				return
			_request(selection.path)
		"order","shuffle":
			_source["resume"]=force and same
			_request(selection.path,true)

func _assignment(slot_index:int) -> void:
	if current_slot<0 or slot_index>=0 and current_slot!=slot_index: return
	if _previewing:
		_resume={}
		if not _source.path.is_empty() and not library.contains(_source.path):
			stop_preview()
		return
	_choose(_scene(),slot_index<0)

func set_scene(sector:int=0,boss:bool=false) -> void:
	if sector<0 or sector>14: return
	var next:=0 if sector==0 else sector*2-(0 if boss else 1)
	if current_slot==next and not _source.is_empty(): return
	_previewing=false
	_resume={}
	current_slot=next
	_choose(_scene())

func track(key:String) -> void:
	match key:
		"haven": set_scene()
		"march": set_scene(1)
		"abyss": set_scene(1,true)
		"frontier": set_scene(4)
		"crown": set_scene(4,true)

func _preview(choice:Dictionary) -> void:
	if not _previewing: _pre_preview_pause=_paused
	if not _previewing and not _busy() and music.stream:
		_resume={"selection":_source.duplicate(),"tracks":_tracks.duplicate(),"at":_at,
			"offset":music.get_playback_position(),"stream":music.stream,"path":_now_path,
			"mode":_now_mode,"internal":cur}
	_previewing=true
	if _paused: toggle_pause()
	_choose(choice,true)

func preview(path:String,mode:String="repeat") -> void:
	var p:=MusicLibrary.clean(path)
	if p.is_empty() or mode not in ["repeat","order","shuffle"]: return
	_preview({"path":p,"mode":mode,"fallback":_default_key(current_slot)})

func preview_slot(index:int) -> void:
	if index>=0 and index<MusicLibrary.COUNT: _preview(_choice(index))

func stop_preview() -> void:
	if not _previewing: return
	_previewing=false
	if _pre_preview_pause!=_paused: toggle_pause()
	if _resume.is_empty():
		_choose(_scene(),true)
		return
	_cancel()
	_source=_resume.selection
	_tracks=_resume.tracks
	_at=_resume.at
	_play(_resume.stream,_resume.path,_resume.mode,_resume.internal,_resume.offset)
	_resume={}

func _shuffle() -> void:
	# Avoid changing the combat random sequence when shuffling a folder.
	for i in range(_tracks.size()-1,0,-1):
		var j:=_rng.randi_range(0,i)
		var t=_tracks[i]
		_tracks[i]=_tracks[j]
		_tracks[j]=t
	if _tracks.size()>1 and _tracks[0]==_now_path:
		_tracks[0]=_tracks[1]
		_tracks[1]=_now_path

func skip(direction:int=1) -> void:
	if _tracks.size()<2: return
	var prev:=_at
	_at=posmod(_at+(1 if direction>=0 else -1),_tracks.size())
	if _source.mode=="shuffle" and _at==0 and prev==_tracks.size()-1 and direction>0: _shuffle()
	_request(_tracks[_at])

func toggle_pause() -> void:
	_paused=not _paused
	music.stream_paused=_paused
	_previous.stream_paused=_paused

func clear_cache() -> int:
	return Decoder.trim_cache(true)

func now() -> Dictionary:
	var length:=music.stream.get_length() if music.stream else 0.0
	var position:=music.get_playback_position() if music.stream else 0.0
	if not _paused and music.playing:
		position+=AudioServer.get_time_since_last_mix()-_latency
	return {"title":_title,"position":clampf(position,0,length),"length":length,"paused":_paused,
		"mode":_now_mode,"path":_now_path,"preview":_previewing,"loading":_busy(),"can_skip":_tracks.size()>1}
