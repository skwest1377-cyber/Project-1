extends RefCounted
## Paths belong to the player. Only the catalogue is ever changed here.
signal changed(index:int)
signal notice(message:String)
const COUNT = 29
const DEFAULT = {"path":"","mode":"default"}
const AUDIO = ["mp3","wav","wave","ogg","oga","flac","fla","aac","m4a","m4b","mp4","alac","wma","opus","aiff","aif","aifc","au","snd","ac3","eac3","caf","mka","mkv","webm","ape","wv","mp2","mp1","m4r","mpc","m4v","amr","3gp","3g2","tta","spx","ogv","w64","wvp","mpa","dts","dsf","dff","tak","asf","mov","mxf","ra","rm","aax","aaxc","adts","m4p","flv","mpg","mpeg","ts","vob","avi","ac4","nut","oma","voc","xwma","wve"]
var path := "user://music_library.json"
var _roots := []
var _excluded := {}
var _slots := []
var _listing := {}

func _init() -> void:
	for i in COUNT: _slots.append(DEFAULT.duplicate())

static func clean(item:String) -> String:
	var p := item.replace("\\","/")
	if not p.is_absolute_path() or p.contains("://") or p.begins_with("//"): return ""
	p = p.simplify_path()
	if p.get_base_dir()!=p: p=p.trim_suffix("/")
	return p

static func key(item:String) -> String:
	return item.to_lower() if OS.get_name()=="Windows" else item

static func _under(p:String, directory:String) -> bool:
	return key(p)==key(directory) or key(p).begins_with(key(directory).trim_suffix("/")+"/")

static func _hidden(p:String, excluded:Dictionary, root:String) -> bool:
	var parent := key(p)
	while not parent.is_empty() and parent!=key(root):
		if excluded.has(parent): return true
		var next := parent.get_base_dir()
		if parent==next: break
		parent=next
	return false

func _registered(p:String) -> bool:
	if p.is_empty(): return false
	for root in _roots:
		if key(p)==key(root.path): return true
		if root.folder and _under(p,root.path) and not _hidden(p,_excluded,root.path): return true
	return false

func contains(item:String) -> bool:
	return _registered(clean(item))

func _read_data(filename:String) -> Dictionary:
	if not FileAccess.file_exists(filename): return {}
	var data=JSON.parse_string(FileAccess.get_file_as_string(filename))
	if data is Dictionary and data.get("version")==1 and data.get("roots") is Array and data.get("slots") is Array and data.get("excluded",[]) is Array: return data
	return {}

func restore() -> void:
	if path.is_empty(): return
	var data := _read_data(path)
	if data.is_empty():
		data=_read_data(path+".bak")
		if data.is_empty():
			if FileAccess.file_exists(path): notice.emit("음악 보관함을 열 수 없습니다. 원본 음악은 그대로 보존됩니다.")
			return
		notice.emit("이전 음악 보관함을 복구했습니다.")
	_roots.clear()
	_excluded.clear()
	_listing.clear()
	for x in data.get("excluded",[]):
		if x is String and not clean(x).is_empty(): _excluded[key(clean(x))]=true
	for row in data.roots:
		if not row is Dictionary or not row.get("path") is String: continue
		var p=clean(row.path)
		if not p.is_empty() and not _registered(p): _roots.append({"path":p,"folder":row.get("folder")==true})
	for i in COUNT:
		_slots[i]=DEFAULT.duplicate()
		if i>=data.slots.size(): continue
		var item=data.slots[i]
		if item is Dictionary and item.get("path") is String and item.get("mode") in ["repeat","order","shuffle"]:
			var p=clean(item.path)
			if _registered(p): _slots[i]={"path":p,"mode":item.mode}

func _store() -> bool:
	if path.is_empty(): return true
	var tmp := path+".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify({"version":1,"roots":_roots,"slots":_slots,"excluded":_excluded.keys()}))
	f.close()
	if _read_data(tmp).is_empty(): return false
	var bak:=path+".bak"
	if not _read_data(path).is_empty() and DirAccess.rename_absolute(path,bak)!=OK: return false
	if DirAccess.rename_absolute(tmp,path)==OK: return true
	if FileAccess.file_exists(bak): DirAccess.rename_absolute(bak,path)
	return false

func _commit(index:int=-1) -> void:
	if not _store(): notice.emit("음악 설정을 저장하지 못했습니다. 저장 공간을 확인해 주세요.")
	if index<0: _listing.clear()
	changed.emit(index)

func add(paths:Array) -> int:
	var count:=0
	for raw in paths:
		var p:=clean(str(raw))
		if p.is_empty() or _registered(p): continue
		var folder:=DirAccess.dir_exists_absolute(p)
		if not folder and not FileAccess.file_exists(p): continue
		_excluded.erase(key(p))
		if not _registered(p):
			if folder:
				for i in range(_roots.size()-1,-1,-1):
					if _under(_roots[i].path,p): _roots.remove_at(i)
			_roots.append({"path":p,"folder":folder})
		count+=1
	if count: _commit()
	return count

func remove(item:String) -> bool:
	var p:=clean(item)
	if not _registered(p): return false
	for i in range(_roots.size()-1,-1,-1):
		if _under(_roots[i].path,p): _roots.remove_at(i)
	for k in _excluded.keys():
		if _under(k,p): _excluded.erase(k)
	if _registered(p): _excluded[key(p)]=true
	for i in COUNT:
		if _under(_slots[i].path,p): _slots[i]=DEFAULT.duplicate()
	_commit()
	return true

func relink(old_path:String,new_path:String) -> bool:
	var p:=clean(old_path)
	var dest:=clean(new_path)
	if not _registered(p) or dest.is_empty(): return false
	var is_folder:=DirAccess.dir_exists_absolute(dest)
	if not is_folder and not FileAccess.file_exists(dest): return false
	var idx:=-1
	for i in _roots.size():
		if key(_roots[i].path)==key(p):
			if is_folder!=_roots[i].folder: return false
			idx=i
			break
	if idx>=0: _roots.remove_at(idx)
	elif key(p)!=key(dest): _excluded[key(p)]=true
	for x in _excluded.keys():
		if key(p)!=x and _under(x,p):
			_excluded.erase(x)
			_excluded[key(dest)+x.substr(p.length())]=true
	_excluded.erase(key(dest))
	if not _registered(dest): _roots.append({"path":dest,"folder":is_folder})
	for item in _slots:
		if _under(item.path,p): item.path=dest+item.path.substr(p.length())
	_commit()
	return true

func refresh() -> void:
	_listing.clear()
	changed.emit(-1)

func slot(index:int) -> Dictionary:
	return (_slots[index] if index>=0 and index<COUNT else DEFAULT).duplicate()

func assign(index:int,item:String,mode:String) -> bool:
	if index<0 or index>=COUNT or not mode in ["default","repeat","order","shuffle"]: return false
	var p:=clean(item) if mode!="default" else ""
	if mode!="default":
		if not _registered(p): return false
		if DirAccess.dir_exists_absolute(p) and mode=="repeat": return false
		if FileAccess.file_exists(p) and mode!="repeat": return false
	if _slots[index].path!=p or _slots[index].mode!=mode:
		_slots[index]={"path":p,"mode":mode}
		_commit(index)
	return true

func copy_slot(source:int,target:int) -> bool:
	if source<0 or source>=COUNT: return false
	var value:=slot(source)
	return assign(target,value.path,value.mode)

func entries(dir:String="") -> Array:
	var p:=clean(dir)
	if not dir.is_empty() and not _registered(p): return []
	if not _listing.has(p):
		var rows:=[]
		if p.is_empty():
			for item in _roots:
				var exists:=DirAccess.dir_exists_absolute(item.path) if item.folder else FileAccess.file_exists(item.path)
				var label:String=item.path.get_file()
				rows.append({"path":item.path,"folder":item.folder,"name":item.path if label.is_empty() else label,"missing":not exists})
		else: rows=scan(p,_excluded)
		rows.sort_custom(func(a,b):
			if a.folder!=b.folder: return a.folder
			return a.name.naturalnocasecmp_to(b.name)<0)
		_listing[p]=rows
	return _listing[p].duplicate()

func exclusions() -> Dictionary:
	return _excluded.duplicate()

static func scan(dir:String, excluded:Dictionary) -> Array:
	var rows:=[]
	var reader:=DirAccess.open(dir)
	if not reader or reader.list_dir_begin()!=OK: return rows
	while true:
		var name:=reader.get_next()
		if name.is_empty(): break
		var folder:=reader.current_is_dir()
		var p:=dir.path_join(name)
		if excluded.has(key(p)) or reader.is_link(name): continue
		if folder or name.get_extension().to_lower() in AUDIO:
			rows.append({"path":p,"folder":folder,"name":name,"missing":false})
	reader.list_dir_end()
	return rows

