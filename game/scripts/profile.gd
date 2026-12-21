extends RefCounted
## Persistent campaign. Transactions on equipment keep the same Dictionary
## object as the front end, including after a failed disk write.
const Equipment = preload("res://scripts/equipment.gd")
const Keys = preload("res://scripts/keys.gd")
const DEFAULT_PATH := "user://campaign_v4.json"
const V3_PATH := "user://campaign_v3.json"
const PREVIOUS_PATH := "user://campaign_v2.json"
const LEGACY_PATH := "user://campaign.json"
const ICE_ID := 22
const SETTINGS := ["music","sounds","voices","text_speed","shake_power","scope_zoom","tips","fullscreen","shake","flash","blood","impact","toggle_crouch","binds","resolution","vsync","fps"]
const WINDOWS := [Vector2i(800,450),Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)]
const LIMITS := [30,60,90,120,144,165,240,0]
var path := DEFAULT_PATH
var valid := false
var data := {}
var problem := false
var migrated := false
var refund := 0
var from_version:=0

func initial() -> Dictionary:
	return {
		"version":4, "started":false, "money":100, "cleared":0, "mark":1,
		"best":[0,0,0,0,0,0,0,0,0,0,0,0,0,0],"old_best":[0,0,0], "kills":0, "seen":[false,false,false,false,false,false,false,false,false,false,false,false,false,false,false],
		"colors":[0,0], "support":0, "ice":false, "owned":Equipment.STARTER.duplicate(),
		"sockets":Equipment.defaults(), "presets":[[[],[],[]],[[],[],[]]],
		"voices":6,"tips":true,"text_speed":20,"shake_power":100,"scope_zoom":135,"music":6, "sounds":7, "fullscreen":false, "shake":true, "flash":true,"blood":true,"control_revision":6,
		"impact":true, "toggle_crouch":false, "binds":{}, "resolution":2, "vsync":true, "fps":60,
		"run":{}, "last_id":"", "extracts":0
	}

# JSON represents all numbers as doubles. Preserve fractional timers while
# restoring integer blueprint IDs, scene indices and nested run selections.
func _restore_numbers(value:Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			if is_finite(value) and value==floorf(value) and absf(value)<9.22e18:
				return int(value)
		TYPE_ARRAY:
			for i in value.size():
				value[i]=_restore_numbers(value[i])
		TYPE_DICTIONARY:
			for key in value:
				value[key]=_restore_numbers(value[key])
	return value

func _parse(file:String,version:int) -> Dictionary:
	if not FileAccess.file_exists(file): return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file))!=OK: return {}
	if not json.data is Dictionary: return {}
	var values:Dictionary = _restore_numbers(json.data)
	if values.get("version",0)!=version or not values.get("money") is int: return {}
	return values

func _sockets(slot:int,values:Variant) -> Array:
	var result:Array = Equipment.defaults()[slot]
	if not values is Array or result.size()!=values.size(): return result
	for i in result.size():
		var item = values[i]
		if item is int and data.owned.has(item) and Equipment.fits(slot,i,item):
			result[i]=item
	return result

# Resolve collisions in release order. A player may already have assigned J
# to an action in an older version. Keep that key and move only the radio.
func _ensure_card_key() -> void:
	var used:={}
	var reserved:={}
	for action in Keys.CODES: reserved[Keys.code(data,action)]=true
	for action in Keys.CODES:
		if used.has(Keys.code(data,action)):
			for key in [KEY_P,KEY_K,KEY_L]+range(KEY_A,KEY_Z+1)+range(KEY_0,KEY_9+1):
				if not used.has(key) and not reserved.has(key) and key not in Keys.RESERVED:
					data.binds[str(action)]=key
					break
		used[Keys.code(data,action)]=true

func _restore(source:Dictionary,legacy:bool) -> void:
	data=initial()
	for key in data:
		if not source.has(key) or key in ["owned","sockets","presets","version"]: continue
		if typeof(source[key])!=typeof(data[key]): continue
		match typeof(data[key]):
			TYPE_INT:
				data[key]=maxi(0,source[key])
			TYPE_ARRAY:
				for i in mini(source[key].size(),data[key].size()):
					var v=source[key][i]
					if key=="seen" and v is bool: data[key][i]=v
					elif key!="seen" and v is int:
						data[key][i]=clampi(v,0,2 if key=="colors" else 9999999)
			_:
				data[key]=source[key]
	data.cleared=mini(data.cleared,14)
	data.mark=clampi(data.mark,1,mini(14,data.cleared+1))
	data.music=mini(10,data.music)
	data.voices=mini(10,data.voices)
	data.text_speed=clampi(data.text_speed,10,40)
	data.shake_power=mini(150,data.shake_power)
	data.scope_zoom=clampi(data.scope_zoom,100,135)
	data.sounds=mini(10,data.sounds)
	data.resolution=mini(WINDOWS.size()-1,data.resolution)
	if data.fps not in LIMITS: data.fps=60
	# Before 0.6 W meant interaction. Keep a custom use key if it was changed.
	if int(source.get("control_revision",0))<6:
		var prior:=int(data.binds.get(str(KEY_W),KEY_W))
		data.binds.erase(str(KEY_W))
		if prior!=KEY_W: data.binds[str(KEY_X)]=prior
		data.control_revision=6
	_ensure_card_key()
	if not support_open(data.support):
		data.support=0
	if legacy:
		var levels=source.get("upgrades",[])
		if levels is Array:
			for i in mini(5,levels.size()):
				if levels[i] is int:
					refund+=[0,100,300][clampi(levels[i],0,2)]
	elif source.get("version")==4:
		if source.get("owned") is Array:
			if Equipment.RETIRED in source.owned:
				refund+=Equipment.PRICE
				data.money+=Equipment.PRICE
			for id in source.owned:
				if id is int and id in Equipment.CATALOG and not data.owned.has(id):
					data.owned.append(id)
		if source.get("sockets") is Array:
			for slot in mini(source.sockets.size(),5):
				data.sockets[slot]=_sockets(slot,source.sockets[slot])
		if source.get("presets") is Array:
			for hero in mini(2,source.presets.size()):
				var rows=source.presets[hero]
				if not rows is Array: continue
				var items:Array=Equipment.HERO_ITEMS[hero]
				for n in mini(3,rows.size()):
					if not rows[n] is Array or rows[n].size()!=items.size(): continue
					for i in items.size():
						data.presets[hero][n].append(_sockets(items[i],rows[n][i]))
		# Only equipment arrays contain part IDs. Do not touch perks or enemies.
		if not data.run.is_empty():
			var r:Dictionary=data.run
			for key in ["bag","safe","pending"]:
				var pile:Array=r.get(key,[])
				while Equipment.RETIRED in pile:
					pile.erase(Equipment.RETIRED)
					r.cash=r.get("cash",0)+(40 if 23 in r.get("perks",[]) else 20)
			if r.get("field",[]).size()==2 and r.field[1].size()>=3 and r.field[1][2]==Equipment.RETIRED:
				r.field[1][2]=-2
	valid=data.started

func read() -> void:
	data=initial()
	problem=false
	valid=false
	migrated=false
	refund=0
	from_version=0
	var exists := false
	for file in [path,path+".bak"]:
		if not FileAccess.file_exists(file): continue
		exists=true
		var source:=_parse(file,4)
		if source.is_empty(): continue
		_restore(source,false)
		if file!=path:
			problem=DirAccess.copy_absolute(file,path)!=OK
		return
	# Never silently replace a damaged v4 run with an obsolete campaign.
	if exists:
		problem=true
		return
	if path==DEFAULT_PATH:
		for src in [V3_PATH,PREVIOUS_PATH,LEGACY_PATH]:
			if not FileAccess.file_exists(src) and not FileAccess.file_exists(src+".bak"): continue
			var version:=3 if src==V3_PATH else (2 if src==PREVIOUS_PATH else 1)
			_import_campaign(src,version)
			return

# In v3, ownership and run loot used a different item namespace. Cash out
# each unique discontinued blueprint once and apply old duplicate prices.
func _import_campaign(src:String,version:int) -> void:
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"): return
	for f in [src,src+".bak"]:
		var row:=_parse(f,version)
		if row.is_empty(): continue
		refund=0
		from_version=version
		_restore(row,version==1)
		if version<=2:
			data.cleared=mini(3,data.cleared)
			data.old_best=data.best.slice(0,3)
			data.best.fill(0)
			data.mark=mini(data.cleared+1,4)
		var redeemed:={}
		if version!=1 and row.get("owned") is Array:
			for id in row.owned:
				if id is int and id>=0 and id<20 and not redeemed.has(id):
					redeemed[id]=true
					refund+=100
		var r:Dictionary=data.run
		if not r.is_empty() and r.get("id","")!=data.last_id:
			refund+=maxi(0,int(r.get("cash",0)))
			for key in ["bag","safe","pending"]:
				if not r.get(key) is Array: continue
				for id in r[key]:
					if not id is int or id<0 or id>=20: continue
					if redeemed.has(id):
						refund+=(50 if id%4>=2 else 20)*(2 if 23 in r.get("perks",[]) else 1)
					else:
						refund+=100
						redeemed[id]=true
			data.last_id=r.get("id","")
		data.money+=refund
		data.run={}
		store()
		migrated=not problem
		return
	problem=true

func _import_v3(src:String) -> void:
	_import_campaign(src,3)

func _import_v2(src:String) -> void:
	_import_campaign(src,2)

func _import_legacy(src:String) -> void:
	_import_campaign(src,1)

func reset_campaign() -> void:
	var fresh:=initial()
	for k in SETTINGS:
		if data.has(k): fresh[k]=data[k]
	data=fresh
	data.started=true
	store()

func store() -> void:
	valid=data.started
	problem=true
	var snapshot:=data.duplicate()
	snapshot.erase("bonus")
	snapshot.erase("upgrades")
	var f:=FileAccess.open(path+".writing",FileAccess.WRITE)
	if not f: return
	f.store_string(JSON.stringify(snapshot,"",false,true))
	f.flush()
	var err:=f.get_error()
	f.close()
	if err!=OK: return
	if FileAccess.file_exists(path) and not _parse(path,4).is_empty():
		if DirAccess.copy_absolute(path,path+".bak")!=OK: return
	problem=DirAccess.rename_absolute(path+".writing",path)!=OK

func _commit(changes:Dictionary) -> bool:
	var previous:={}
	for key in changes:
		previous[key]=data[key]
		data[key]=changes[key]
	store()
	if problem:
		for key in previous: data[key]=previous[key]
		return false
	return true

func support_open(id:int) -> bool:
	return id==0 or (id==1 and data.cleared>0) or (id==2 and data.ice)

func choose_support(id:int) -> bool:
	if not support_open(id): return false
	return _commit({"support":id})

func purchase(id:int) -> bool:
	if data.money<Equipment.PRICE: return false
	var changes:={"money":data.money-Equipment.PRICE}
	if id==ICE_ID:
		if data.ice: return false
		changes.ice=true
	else:
		if id not in Equipment.CATALOG or Equipment.rare(id) or data.owned.has(id):
			return false
		changes.owned=data.owned.duplicate()
		changes.owned.append(id)
	return _commit(changes)

func equip(slot:int,socket:int,id:int) -> bool:
	if not Equipment.fits(slot,socket,id) or (id!=-1 and not data.owned.has(id)):
		return false
	var slots:Array=data.sockets.duplicate(true)
	slots[slot][socket]=id
	return _commit({"sockets":slots})

func save_preset(hero:int,index:int) -> bool:
	if not hero in [0,1] or not index in [0,1,2]: return false
	var presets:Array=data.presets.duplicate(true)
	presets[hero][index]=[]
	for slot in Equipment.HERO_ITEMS[hero]:
		presets[hero][index].append(data.sockets[slot].duplicate())
	return _commit({"presets":presets})

func load_preset(hero:int,index:int) -> bool:
	if not hero in [0,1] or not index in [0,1,2]: return false
	var items:Array=Equipment.HERO_ITEMS[hero]
	var preset:Array=data.presets[hero][index]
	if preset.size()!=items.size(): return false
	var slots:Array=data.sockets.duplicate(true)
	for i in items.size():
		slots[items[i]]=_sockets(items[i],preset[i])
	return _commit({"sockets":slots})
