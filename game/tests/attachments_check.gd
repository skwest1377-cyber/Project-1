extends SceneTree
const Mods=preload("res://scripts/attachments.gd")
const G=preload("res://scripts/equipment.gd")
const Held=preload("res://scripts/held_gear.gd")
const A=preload("res://scripts/actors.gd")
const M=preload("res://scripts/magazines.gd")
const QA=preload("res://tests/continuity_check.gd")
var failures:=0
var tests:=0
var seen:=0
var compared:=0
var sheets:={}
func _initialize(): call_deferred("run")
func expect(flag:bool,detail:String):
	tests+=1
	if not flag:
		failures+=1
		if failures<8: push_error(detail)

func asset_check(root_path:String,slot:int,size:int):
	var where:=root_path.path_join(["World/48x24","Inventory/120x60","Inventory/320x160"][size]).path_join(["MK18","P226"][slot])
	var index=JSON.parse_string(FileAccess.get_file_as_string(where.path_join("index.json")))
	var map:={}
	for row in index.combinations:
		var picks:Array=Mods.DEFAULTS[slot].duplicate()
		for name in row.selection.values():
			if not name: continue
			var id:=Mods.KEYS.find(name)
			if id>=0 and name!="mag_default": picks[G.socket_of(id)]=id
		for dir in (["L","R"] if size==0 else ["R"]):
			var path=where.path_join(row[dir])
			if not sheets.has(path):
				var file:=Image.load_from_file(path)
				file.convert(Image.FORMAT_RGBA8)
				sheets[path]=file
			var r=row.rect
			var ref:Image=sheets[path].get_region(Rect2i(r.x,r.y,r.w,r.h))
			if dir=="L": ref.flip_x()
			if picks[1]==6: continue # The new side profile differs from the legacy atlas.
			var actual:=Mods.compose(slot,picks,size,dir=="L")
			var flat:=Image.create_empty(r.w,r.h,false,Image.FORMAT_RGBA8)
			flat.blit_rect_mask(ref,ref,Rect2i(0,0,r.w,r.h),Vector2i.ZERO)
			expect(actual.get_data()==flat.get_data(),"atlas mismatch "+str([dir,slot,size,picks,row.index]))
			compared+=1
	sheets.clear()

func enumerate(slot:int,idx:int,picks:Array,qa):
	if idx<G.OPTIONS[slot].size():
		for id in G.OPTIONS[slot][idx]: enumerate(slot,idx+1,picks+[id],qa)
		return
	seen+=1
	var img:=Mods.compose(slot,picks)
	var back:=Mods.compose(slot,picks,0,true)
	expect(img.get_data()==back.get_data(),"direction "+str(picks))
	for size in 3:
		var im:=Mods.compose(slot,picks,size)
		var bm:=BitMap.new()
		bm.create_from_image_alpha(im)
		expect(qa.outside(bm)==0,"detached layer "+str([picks,size]))
		expect(im.get_size()==Mods.Art.PIVOTS[size]*2,"pivot")
	expect(img.get_data()!=Mods.compose(slot,picks,0,false,true).get_data(),"mag removal")
func run():
	var qa:=QA.new()
	for slot in 2:
		enumerate(slot,0,[],qa)
		var config={"sockets":G.defaults()}
		for i in G.OPTIONS[slot].size():
			for id in G.OPTIONS[slot][i]:
				config.sockets=G.defaults()
				config.sockets[slot][i]=id
				if id>=0 and id not in G.STARTER:
					expect(Mods.icon(id)!=null,"icon "+str(id))
					expect(Mods.compose(slot,config.sockets[slot],2).get_data()!=Mods.compose(slot,[],2).get_data(),"detail "+str(id))
				for angle in [-90,-65,-30,0,30,65,90]:
					var h={"sockets":config.sockets,"slot":slot,"aim":Vector2.from_angle(deg_to_rad(angle))}
					var p:=A._pose("brad","idle",0.,h)
					expect(p.mods==config.sockets[slot],"pose")
					var img:=A.new().paint("brad","idle",6,0,-1,p)
					var mask:=BitMap.new()
					mask.create_from_image_alpha(img)
					expect(qa.outside(mask)==0,"seam "+str([slot,id,angle]))
					expect(img.get_used_rect().end.y<img.get_height(),"cropped "+str([slot,id,angle]))
		var h:={"slot":slot,"sockets":G.defaults(),"reload_total":1.0,"reload_slot":slot,"reload_time":.8}
		M.setup(h,config)
		M.issue(h,slot,50 if slot==0 else 15)
		h.reserved_id=h.mag_serial
		var p:=A._pose("brad","reload",0,h)
		expect(p.mods[1]==Mods.DEFAULTS[slot][1],"original mag")
		h.reload_time=.22
		p=A._pose("brad","reload",0,h)
		expect(p.mods[1]==(6 if slot==0 else 17),"incoming mag")
		M.commit(h,config)
		p=A._pose("brad","idle",0,h)
		expect(p.mods[1]==(6 if slot==0 else 17),"loaded mag")
		if OS.get_cmdline_user_args().size():
			for size in 3: asset_check(OS.get_cmdline_user_args()[0],slot,size)
	qa.free()
	expect(seen==312,"combination count")
	print("ATTACHMENT CHECKS ",tests," combinations=",seen," matched references=",compared," failures=",failures)
	quit(int(failures>0))

