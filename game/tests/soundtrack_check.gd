extends SceneTree
# Run with a temporary APPDATA. Fixtures are generated tones, never personal files.
const Sound=preload("res://scripts/music.gd")
const Library=preload("res://scripts/music_library.gd")
const Decode=preload("res://scripts/music_decoder.gd")
var failures:=0
var warnings:=[]
var snd=Sound.new()

func _initialize() -> void:
	call_deferred("test")

func check(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		push_error(label)

func settle() -> void:
	var end:=Time.get_ticks_msec()+10000
	while snd.now().loading and Time.get_ticks_msec()<end: await process_frame
	check(not snd.now().loading,"music job completed")

func tone(path:String,freq:int) -> void:
	var stream:=AudioStreamWAV.new()
	stream.mix_rate=22050
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	var buffer:=PackedByteArray()
	buffer.resize(22050*4)
	for i in 44100: buffer.encode_s16(i*2,int(9000*sin(i*TAU*freq/22050)))
	stream.data=buffer
	check(stream.save_to_wav(path)==OK,"fixture "+path)

func test() -> void:
	var folder:=ProjectSettings.globalize_path("user://music_qa_"+str(Time.get_ticks_usec()))
	var child:=folder.path_join("하위 한국어 & (2)")
	DirAccess.make_dir_recursive_absolute(child)
	var a:=folder.path_join("01 봄.wav")
	var b:=child.path_join("02 여름.wav")
	var c:=child.path_join("03 가을.wav")
	tone(a,440)
	tone(b,550)
	tone(c,660)
	var list=snd.library
	list.path=folder+".json"
	snd.notice.connect(func(s): warnings.append(s))
	root.add_child(snd)
	snd.level({"music":7,"sounds":3})
	snd.set_scene()
	check(snd.cur=="haven" and snd.current_slot==0,"main")
	check(list.add([folder,a,b,c])==1,"dedupe hierarchy")
	check(list.entries().size()==1 and list.entries(folder)[0].folder,"roots sorted")
	check(list.add([a,b,c])==0,"repeat import")
	for i in 29:
		check(list.assign(i,[a,b,c][i%3],"repeat"),"assign "+str(i))
	await settle()
	check(snd.now().path==a,"title assignment")
	var second=Library.new()
	second.path=list.path
	second.restore()
	for i in 29:
		var item=second.slot(i)
		check(item.path==[a,b,c][i%3] and item.mode=="repeat","roundtrip "+str(i))
		snd.set_scene((i+1)/2,i>0 and i%2==0)
		await settle()
		check(snd.current_slot==i and snd.now().path==[a,b,c][i%3] and snd.music.playing,"scene "+str(i))
		var current=snd.music
		snd.set_scene((i+1)/2,i>0 and i%2==0)
		check(snd.music==current and not snd.now().loading,"no restart "+str(i))
	check(snd.music.playing and snd._previous.playing,"two players")
	await create_timer(.38).timeout
	check(snd.music.volume_db>-20 and snd._previous.volume_db>-20,"overlap")
	await create_timer(.50).timeout
	check(snd._fade==.8 and not snd._previous.playing and snd.now().position>.5,"0.8 fade")
	snd.toggle_pause()
	var paused_at=snd.music.get_playback_position()
	await create_timer(.2).timeout
	check(snd.now().paused and absf(snd.music.get_playback_position()-paused_at)<.07,"pause timeline")
	snd.preview_slot(0)
	await settle()
	check(snd.now().preview and not snd.now().paused and snd.now().path==a,"a preview while paused")
	snd.stop_preview()
	check(not snd.now().preview and snd.now().paused and snd.now().path==b,"restore paused")
	snd.toggle_pause()
	snd.preview(c)
	await settle()
	check(list.copy_slot(0,28),"copy slot")
	snd.stop_preview()
	await settle()
	check(snd.now().path==a,"slot assignment while previewing")
	check(list.assign(28,folder,"order"),"order folder")
	await settle()
	check(snd.now().can_skip and snd.now().path==a,"first in order")
	snd.skip(1)
	await settle()
	check(snd.now().path==b,"second in order")
	snd.skip(-1)
	await settle()
	check(snd.now().path==a,"previous")
	snd.skip(-1)
	await settle()
	check(snd.now().path==c,"previous wraps")
	await create_timer(2.25).timeout
	await settle()
	check(snd.now().path==a,"end of track auto-next")
	check(list.assign(28,folder,"shuffle"),"shuffle folder")
	await settle()
	for i in 12:
		var prior=snd.now().path
		snd.skip(1)
		await settle()
		check(snd.now().path!=prior,"shuffle no repeat")
	check(list.assign(28,"","default"),"back to default")
	check(snd.cur=="crown" and not snd.now().can_skip,"boss default")
	var bad:=child.path_join("00 손상.WAV")
	var file:=FileAccess.open(bad,FileAccess.WRITE)
	file.store_string("not an audio stream")
	file.close()
	list.refresh()
	list.assign(28,bad,"repeat")
	await settle()
	check(snd.cur=="crown" and not warnings.is_empty(),"invalid fallback")
	list.assign(28,child,"order")
	await settle()
	check(snd.now().path==b,"skip broken song")
	list.assign(28,b,"repeat")
	var moved:=folder.path_join("새 곡.wav")
	check(DirAccess.rename_absolute(b,moved)==OK,"test fixture moved")
	list.refresh()
	await settle()
	check(snd.cur=="crown","missing original fallback")
	check(list.relink(b,moved),"file relink")
	await settle()
	check(snd.now().path==moved and list.slot(28).path==moved,"relinked")
	for i in 5:
		snd.preview(c)
		await process_frame
		snd.stop_preview()
		snd.set_scene(i+1)
		snd.set_scene(14,true)
	await settle()
	check(snd.now().path==moved,"rapid scene changes")
	var encoded:=child.path_join("변환 대상.flac")
	if FileAccess.file_exists(Decode.converter()):
		check(OS.execute(Decode.converter(),["-nostdin","-hide_banner","-loglevel","error","-y","-i",c,encoded])==0,"fixture flac")
		list.assign(28,encoded,"repeat")
		await settle()
		check(snd.now().path==encoded and snd.music.stream is AudioStreamOggVorbis,"async conversion")
		var cache=Decode.cache_path(encoded,FileAccess.open(encoded,FileAccess.READ).get_length())
		check(FileAccess.file_exists(cache),"cached")
		check(snd.clear_cache()>0 and not FileAccess.file_exists(cache) and FileAccess.file_exists(encoded),"cache only")
		check(snd.music.playing,"playback continues")
		snd.preview(c)
		await process_frame
	snd.free()
	await create_timer(.18).timeout
	print("SOUNDTRACK QA slots=29 failures=",failures," notices=",warnings)
	quit(1 if failures else 0)

