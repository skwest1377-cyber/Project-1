extends RefCounted
## A single use worker. No access to nodes, the current playlist or UI from here.
const Library = preload("res://scripts/music_library.gd")
const CACHE = "user://music_cache"
const MAX_BYTES = 96 * 1024 * 1024
const BUDGET = 512 * 1024 * 1024
# No playlist, concat, capture devices, URL protocols or external movie references.
const INPUTS = "mp3,wav,w64,ogg,flac,aac,mov,mp4,m4a,3gp,3g2,mj2,asf,asf_o,aiff,au,caf,ac3,eac3,matroska,webm,ape,wv,mpc,mpc8,amr,tta,dsf,iff,dts,tak,flv,mpeg,mpegts,avi,rm,voc,oma,mxf,nut,spdif"
var _lock := Mutex.new()
var _cancel := false

func cancel() -> void:
	_lock.lock()
	_cancel=true
	_lock.unlock()

func _cancelled() -> bool:
	_lock.lock()
	var value:=_cancel
	_lock.unlock()
	return value

static func converter() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join("../tools/ffmpeg.exe").simplify_path()
	return OS.get_executable_path().get_base_dir().path_join("tools/ffmpeg.exe")

static func cache_path(p:String, size:int) -> String:
	# Cache invalidation also covers an edited file with the same name.
	var identity:="1|%s|%s|%s" % [Library.key(p),size,FileAccess.get_modified_time(p)]
	return CACHE.path_join("pr_"+identity.sha256_text()+".ogg")

static func trim_cache(clear:bool) -> int:
	var bytes:=0
	var removed:=0
	var files:=[]
	if not DirAccess.dir_exists_absolute(CACHE): return 0
	for name in DirAccess.get_files_at(CACHE):
		if not name.begins_with("pr_") or not name.ends_with(".ogg") or name.length()!=71 or not name.substr(3,64).is_valid_hex_number(): continue
		var file := CACHE.path_join(name)
		var f:= FileAccess.open(file,FileAccess.READ)
		if not f: continue
		var size:=f.get_length()
		f.close()
		files.append({"path":file,"time":FileAccess.get_modified_time(file),"size":size})
		bytes+=size
	files.sort_custom(func(a,b):return a.time<b.time)
	for item in files:
		if not clear and bytes<=BUDGET: break
		if DirAccess.remove_absolute(item.path)==OK:
			removed+=1
			bytes-=item.size
	return removed

func _list(dir:String,excluded:Dictionary) -> Array:
	var queue:=[dir]
	var items:=[]
	var visited:={}
	while not queue.is_empty():
		if _cancelled(): return []
		var p:String=queue.pop_back()
		var id:=Library.key(p)
		if visited.has(id): continue
		visited[id]=true
		for entry in Library.scan(p,excluded):
			if entry.folder: queue.append(entry.path)
			else: items.append(entry.path)
	items.sort_custom(func(a:String,b:String):
		var result:=a.get_file().naturalnocasecmp_to(b.get_file())
		return result<0 if result!=0 else a.naturalnocasecmp_to(b)<0)
	return items

func run(request:Dictionary) -> Dictionary:
	var p:String=request.path
	if request.has("excluded"): return {"tracks":_list(p,request.excluded)}
	var file:=FileAccess.open(p,FileAccess.READ)
	if not file: return {"error":"파일을 찾을 수 없습니다"}
	var size:=file.get_length()
	var header:=file.get_buffer(mini(96,size))
	file.close()
	if not size: return {"error":"비어 있는 파일입니다"}
	var cached:=cache_path(p,size)
	var stream:AudioStream
	if FileAccess.file_exists(cached):
		stream=AudioStreamOggVorbis.load_from_file(cached)
		if not stream or stream.get_length()<=0:
			DirAccess.remove_absolute(cached)
			stream=null
	if not stream and size<=MAX_BYTES:
		stream=_native(p,header)
	if not stream or stream.get_length()<=0:
		if _cancelled(): return {}
		if not FileAccess.file_exists(converter()): return {"error":"음악 변환기가 없습니다. tools 폴더를 확인해 주세요"}
		var error:=_convert(p,cached)
		if error!="": return {"error":error}
		stream=AudioStreamOggVorbis.load_from_file(cached)
		trim_cache(false)
	if not stream or stream.get_length()<=0: return {"error":"음악을 열 수 없습니다"}
	if stream is AudioStreamWAV: stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	else: stream.loop=false
	return {"stream":stream}

static func _native(p:String,header:PackedByteArray) -> AudioStream:
	var first := header.slice(0,4)
	if first=="RIFF".to_ascii_buffer() and header.slice(8,12)=="WAVE".to_ascii_buffer():
		return AudioStreamWAV.load_from_file(p)
	if first=="OggS".to_ascii_buffer() and header.slice(29,35)=="vorbis".to_ascii_buffer():
		return AudioStreamOggVorbis.load_from_file(p)
	if p.get_extension().to_lower()=="mp3" and header.size()>=4:
		if header.slice(0,3)=="ID3".to_ascii_buffer() or (header[0]==255 and header[1]&224==224):
			return AudioStreamMP3.load_from_file(p)
	return null

func _convert(source:String,dest:String) -> String:
	if DirAccess.make_dir_recursive_absolute(CACHE)!=OK: return "임시 폴더에 쓸 수 없습니다"
	var tmp:=ProjectSettings.globalize_path(dest)+".%d.%d.part"%[OS.get_process_id(),Time.get_ticks_usec()]
	var args:=PackedStringArray([
		"-nostdin","-hide_banner","-loglevel","quiet","-n","-max_alloc","134217728",
		"-protocol_whitelist","file","-format_whitelist",INPUTS,"-threads","2","-i",source,
		"-map","0:a:0","-vn","-sn","-dn","-map_metadata","-1","-ac","2","-ar","44100",
		"-c:a","libvorbis","-q:a","4","-fs",str(MAX_BYTES),"-f","ogg",tmp])
	var pid:=OS.create_process(converter(),args,false)
	if pid<0: return "음악 변환기를 실행할 수 없습니다"
	var deadline:=Time.get_ticks_msec()+180000
	var error:=""
	while OS.is_process_running(pid):
		if _cancelled() or Time.get_ticks_msec()>deadline:
			OS.kill(pid)
			error="음악 변환이 취소되었거나 시간이 초과되었습니다"
			break
		OS.delay_msec(20)
	if error=="" and OS.get_process_exit_code(pid)!=0: error="손상되었거나 지원하지 않는 형식입니다"
	if error=="":
		var out:=FileAccess.open(tmp,FileAccess.READ)
		if not out or out.get_length()<32: error="변환할 수 없는 음악입니다"
		elif out.get_length()>=MAX_BYTES: error="음악 길이가 임시 보관 한도를 초과합니다"
		if out: out.close()
	if error=="" and DirAccess.rename_absolute(tmp,ProjectSettings.globalize_path(dest))!=OK:
		error="임시 음악을 저장하지 못했습니다"
	if error!="" and FileAccess.file_exists(tmp): DirAccess.remove_absolute(tmp)
	return error
