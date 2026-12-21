extends SceneTree

const Decode=preload("res://scripts/music_decoder.gd")
const Library=preload("res://scripts/music_library.gd")
var failures:=0

func _initialize() -> void:
	call_deferred("_test")

func check(ok:bool, what:String) -> void:
	if not ok:
		failures+=1
		push_error(what)

func _test() -> void:
	print("Converter ",Decode.converter())
	var decode:=Decode.new()
	var src:=ProjectSettings.globalize_path("user://음악 검증/세부 폴더")
	DirAccess.make_dir_recursive_absolute(src)
	var original:=src.path_join("원곡.wav")
	var audio:AudioStreamWAV=load("res://audio/heavy.wav")
	var gen:=AudioStreamWAV.new()
	gen.mix_rate=22050
	gen.format=AudioStreamWAV.FORMAT_16_BITS
	var buf:=PackedByteArray()
	buf.resize(22050*2)
	for i in 22050: buf.encode_s16(i*2,int(9000*sin(i*TAU*440/22050)))
	gen.data=buf
	check(gen.save_to_wav(original)==OK,"fixture")
	var formats={"flac":"flac","m4a":"aac","mp3":"libmp3lame","wma":"wmav2","aac":"aac","ogg":"libvorbis","opus":"libopus","aiff":"pcm_s16be","alac.m4a":"alac","wav":"pcm_s16le"}
	for ext in formats:
		var p:=src.path_join("01 들꽃 & 해 ("+ext+")."+ext)
		var code:=OS.execute(Decode.converter(),["-nostdin","-hide_banner","-loglevel","error","-y","-i",original,"-c:a",formats[ext],p])
		check(code==0,"fixture "+ext)
		var result:=decode.run({"path":p})
		print(ext," ",result)
		check(result.has("stream") and absf(result.stream.get_length()-1.0)<0.15,"decode "+ext)
	var lib:=Library.new()
	lib.path="user://music_decoder_test.json"
	check(lib.add([src.get_base_dir()])==1,"folder registration")
	check(lib.entries(src).size()==formats.size()+1,"entries")
	check(lib.entries(src.get_base_dir()).size()==1,"subfolder")
	var sorted:=decode.run({"path":src.get_base_dir(),"excluded":{}})
	check(sorted.tracks.size()==formats.size()+1,"scan")
	check(lib.assign(0,src,"order"),"subfolders as playlists")
	check(lib.copy_slot(0,28),"copy-slot")
	check(lib.remove(original),"nested exclusions")
	check(lib.entries(src).size()==formats.size(),"remove entry")
	check(FileAccess.file_exists(original),"do not remove originals")
	lib.restore()
	check(lib.slot(28).path==src,"slot persistence")
	check(lib.entries(src).size()==formats.size(),"nested exclusions saved")
	print("MUSIC DECODE QA failures=",failures)
	quit(1 if failures else 0)
