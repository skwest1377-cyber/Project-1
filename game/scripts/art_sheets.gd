extends SceneTree
const A=preload("res://scripts/actors.gd")
const F=preload("res://fonts/GothicA1-SemiBold.ttf")
const H=preload("res://fonts/BlackHanSans-Regular.ttf")
const ATLAS=preload("res://scripts/atlas.gd")
const BG:=0x071628
const CELL:=0x10263c
const CELL2:=0x132e45
const GRID:=0x244662
const GOLD:=0xffc36c
const CYAN:=0x77e4da
const WHITE:=0xfff6e2
const SOFT:=0xa2b9cc
var server:=TextServerManager.get_primary_interface()
var glyphs:={}
var stage:Image
var cuts:={}
var total:=0
func _pose(hero:String,action:String,frame:int,mood:String="",extra:Dictionary={})->Image:
	var p:Dictionary={}
	var palette:int=extra.get("palette",0)
	if hero in ["brad","hikari"]:
		var h:Dictionary={"emotion":mood,"slot":0 if hero=="brad" else 3}
		h.merge(extra,true)
		p=A._pose(hero,action,frame/24.0,h)
		action=p.state
	var actor:=A.new()
	var image:Image=actor.paint(hero,action,frame,palette,-1,p)
	var rect:=image.get_used_rect()
	if rect.position.x<=0 or rect.position.y<=0 or rect.end.x>=A.SIZE.x or rect.end.y>=A.SIZE.y:
		cuts[hero+" "+action+" "+str(frame)]=rect
	total+=1
	return image

func _place(image:Image,x:int,y:int,scale:int=1):
	var bounds:=image.get_used_rect()
	var crop:=image.get_region(bounds)
	crop.resize(crop.get_width()*scale,crop.get_height()*scale,Image.INTERPOLATE_NEAREST)
	stage.blend_rect(crop,Rect2i(Vector2i.ZERO,crop.get_size()),Vector2i(x,y)+(bounds.position-A.BASE)*scale)

func _rect(x:int,y:int,w:int,h:int,c:int):
	stage.fill_rect(Rect2i(x,y,w,h),Color.hex((c<<8)+255))

func _glyph(font:Font,code:int,size:int,ink:int)->Array:
	var key:=[font,code,size,ink]
	if glyphs.has(key): return glyphs[key]
	var rid:RID=font.get_rids()[0]
	var id:=server.font_get_glyph_index(rid,size,code,0)
	var sq:=Vector2i(size,0)
	server.font_render_glyph(rid,sq,id)
	var idx:=server.font_get_glyph_texture_idx(rid,sq,id)
	var result:=[null,Vector2i(server.font_get_glyph_offset(rid,sq,id)),server.font_get_glyph_advance(rid,size,id).x]
	if idx>=0:
		var rect:=Rect2i(server.font_get_glyph_uv_rect(rid,sq,id))
		if rect.has_area():
			var atlas:=server.font_get_texture_image(rid,sq,idx)
			var icon:=atlas.get_region(rect)
			icon.convert(Image.FORMAT_RGBA8)
			var color:=Color.hex((ink<<8)+255)
			for row in icon.get_height():
				for x in icon.get_width():
					color.a=icon.get_pixel(x,row).a
					icon.set_pixel(x,row,color)
			result[0]=icon
	glyphs[key]=result
	return result

func _text(s:String,x:int,y:int,size:int,ink:int,heading:=false,centered:=false):
	var pen:=float(x)
	var chars:=[]
	for i in s.length():
		var g:=_glyph(H if heading else F,s.unicode_at(i),size,ink)
		chars.append(g)
		if centered: pen-=float(g[2])/2.0
	for g in chars:
		var image:Image=g[0]
		if image:
			stage.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i(roundi(pen),y)+g[1])
		pen+=float(g[2])

func _header(title:String,tag:String,page:String,height:int):
	stage=Image.create(2400,height,false,Image.FORMAT_RGBA8)
	stage.fill(Color.hex((BG<<8)+255))
	_rect(60,48,11,88,CYAN)
	_text("PACIFIC RIFT     /     ALPHA  0.3",94,69,24,CYAN)
	_text(title,92,135,62,WHITE,true)
	_text(tag,1880,98,25,SOFT)
	_text(page,2224,121,54,GOLD,true)
	_rect(60,164,2280,2,GRID)
	for i in 9: _rect(60+i*285,157,2,9,CYAN)

func _character_sheet():
	_header("캐릭터 도감","CHARACTER ART","01",1720)
	var tags:=["평상시","집중","공격","피격","체력 저하","대화","승리","전투 불능"]
	for j in 2:
		var y:=195+j*323
		var tint:=CYAN if j==0 else GOLD
		var kind:="brad" if j==0 else "hikari"
		var name:="브래들리 메이슨" if j==0 else "히카리"
		_rect(60,y,350,300,CELL2)
		_rect(60,y,350,4,tint)
		_rect(96,y+279,280,2,GRID)
		_place(_pose(kind,"idle",0),210 if j==0 else 227,y+279,3)
		_text(name,440,y+39,38,WHITE,true)
		_text("미 해군 특수전 부대" if j==0 else "왕국 기사단",750 if j==0 else 595,y+36,21,tint)
		for i in 8:
			var x:=440+i*239
			_rect(x,y+58,223,242,CELL)
			_rect(x,y+58,223,2,GRID)
			_rect(x,y+252,223,48,CELL2)
			var img:=_pose(kind,"idle",1,A.EMOTES[i])
			var crop:=img.get_region(Rect2i(A.BASE.x-19,A.BASE.y-91,38,35))
			crop.resize(190,175,Image.INTERPOLATE_NEAREST)
			stage.blend_rect(crop,Rect2i(0,0,190,175),Vector2i(x+16,y+71))
			_text(tags[i],x+111,y+284,25,WHITE,false,true)
	_text("구역 수호자",60,897,43,WHITE,true)
	_text("ALPHA   /   03      +      BRAVO   /   11",355,893,23,SOFT)
	for i in 14:
		var x:=60+(i%7)*327
		var y:=927+(i/7)*374
		var tint:=CYAN if i<3 else GOLD
		_rect(x,y,315,352,CELL)
		_rect(x,y,315,3,tint)
		_text(ATLAS.code(i+1),x+16,y+34,22,tint)
		_text(ATLAS.AREAS[i],x+81,y+34,22,SOFT)
		_rect(x+25,y+282,265,2,GRID)
		var image:=_pose("boss","idle",0,"",{"palette":i})
		var used:=image.get_used_rect()
		_place(image,x+158+2*(A.BASE.x-used.get_center().x),y+281,2)
		_text(ATLAS.BOSSES[i],x+157,y+328,28,WHITE,true,true)

func _motion_sheet():
	_header("동작 연구","MOTION STUDIES","02",2424)
	var heads:=["이동과 조준","엄폐와 복귀","근접 동작","연계 공격","방어와 반격","도약과 착지","장애물 넘기","장애물 넘기"]
	var subtitle:=["브래들리","브래들리","브래들리","히카리","히카리","히카리","브래들리","히카리"]
	var steps:=[
		["대기","이동","이동","상단","상향","정면","하향","하단"],
		["접근","웅크리기","낮은 이동","엄폐","내다보기","공격","후퇴","복귀"],
		["준비","전환","전진","첫 궤적","접촉","후속 동작","회수","복귀"],
		["준비","첫 타격","내려베기","둘째 타격","올려베기","셋째 타격","돌진","회수"],
		["대기","방어","받아내기","반격","복귀","단검","근접 돌진","복귀"],
		["달리기","도약","상승","정점","하강","착지","자세 회복","대기"],
		["접근","발 구르기","손 짚기","체중 이동","다리 회수","통과","착지","복귀"],
		["접근","발 구르기","손 짚기","체중 이동","다리 회수","통과","착지","복귀"]]
	for j in 8:
		var y:=200+j*266+maxi(0,j-6)*32
		var extra:=32 if j>=6 else 0
		var hero:="brad" if j in [0,1,2,6] else "hikari"
		var tint:=CYAN if hero=="brad" else GOLD
		_rect(60,y,229,252+extra,CELL)
		_rect(60,y,5,252+extra,tint)
		_text("%02d"%(j+1),83,y+55,36,tint,true)
		_text(subtitle[j],83,y+126,25,SOFT)
		_text(heads[j],83,y+169,33,WHITE,true)
		for i in 8:
			var x:=304+i*255
			var foot:=y+206+extra
			var frame:=0
			var action:="idle"
			var p:={}
			var actor_x:=x+114
			_rect(x,y,246,252+extra,CELL2 if i%2 else CELL)
			_rect(x,y+207+extra,246,1,GRID)
			_rect(x+119,y+203+extra,2,9,SOFT)
			_text(steps[j][i],x+123,y+239+extra,22,WHITE,false,true)
			match j:
				0:
					action=["idle","run","run","idle","idle","idle","idle","idle"][i]
					frame=[0,3,7,0,0,0,0,0][i]
					p.aim=Vector2.from_angle([0,0,0,-3,-1,0,1,3][i]*A.AIM_STEP)
				1:
					action=["run","crouch","crouchwalk","crouch","peek","attack","crouchwalk","idle"][i]
					p.crouch=i>0 and i<7
					p.peek=i in [4,5]
					frame=[3,0,5,7,0,1,10,0][i]
					if i in [3,4,5]:
						_rect(x+162,foot-80,76,80,0x314e63)
						_rect(x+162,foot-80,76,5,0x7599ab)
				2:
					action="melee"
					p.slot=2
					frame=[0,2,3,4,5,7,9,11][i]
				3:
					action="attack"
					frame=[0,3,6,2,6,2,5,11][i]
					p.combo=[1,1,1,2,2,3,3,3][i]
				4:
					action=["idle","guard","guard","attack","attack","alt","alt","alt"][i]
					frame=[0,0,2,5,10,1,5,11][i]
					p.counter=i in [2,3,4]
					if i>=5: p.slot=4
				5:
					action=["run","jump","jump","jump","jump","land","land","idle"][i]
					frame=[4,1,3,5,8,2,7,0][i]
					if action=="jump":
						p.vy=95*(frame-1)-382
						foot-=[0,3,10,15,5,0,0,0][i]
				_:
					action="vault"
					frame=[0,2,4,6,8,10,13,15][i]
					var u:=frame/15.0
					p.vault=0.42*(1-u)
					var edge:=actor_x+roundi(152*(1-u))-114
					edge=clampi(edge,x+1,x+165)
					_rect(edge,foot-80,80,80,0x314e63)
					_rect(edge+5,foot-75,70,70,0x233b51)
					_rect(edge,foot-80,80,5,0x7599ab)
					for k in 5: _rect(edge+10+k*13,foot-65,7,4,GOLD)
					foot-=roundi(192*u*(1-u))
			var image:=_pose(hero,action,frame,"",p)
			_place(image,actor_x,foot,2)

func _check_actors():
	for i in 14:
		for action in ["hurt","idle","run","attack"]:
			for frame in 12: _pose("boss",action,frame,"",{"palette":i})
	for kind in ["brad","hikari"]:
		for mood in A.EMOTES:
			for angle in 7:
				_pose(kind,"idle",2,mood,{"aim":Vector2.from_angle((angle-3)*A.AIM_STEP)})
		for action in ["idle","attack","alt","melee","guard","vault","run","crouch","crouchwalk","jump","dodge","reload","pickup","revive","swap","land","down"]:
			for frame in (16 if action=="vault" else 12):
				for i in [-3,0,3]:
					var h:={"aim":Vector2.from_angle(i*A.AIM_STEP),"palette":frame%3,"combo":frame%3+1}
					if action=="vault": h.vault=0.42*(1.0-frame/15.0)
					_pose(kind,action,frame,"",h)

func _initialize():
	var args:=OS.get_cmdline_user_args()
	_character_sheet()
	var cast:=stage.save_png("user://cast.png")
	stage.resize(1440,1032,Image.INTERPOLATE_BILINEAR)
	stage.save_png("user://cast-preview.png")
	_motion_sheet()
	var motion:=stage.save_png("user://motion.png")
	stage.resize(1440,1454,Image.INTERPOLATE_BILINEAR)
	stage.save_png("user://motion-preview.png")
	if args.has("deep"): _check_actors()
	print("Art QA | cast=",cast," motion=",motion," samples=",total," clipping=",cuts)
	quit(0 if cast==OK and motion==OK and cuts.is_empty() else 1)
