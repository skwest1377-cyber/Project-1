extends "res://scripts/scenery_preview.gd"
## The field guide uses the same side views, ground anchors and idle pose as combat.
## Pass a PNG output path after --. No campaign or display server is required.
const Fleet := preload("res://scripts/ground_fleet.gd")
const Actors := preload("res://scripts/actors.gd")

# Row-major fleet order. These are stable ROAD indices, not display positions.
const ENTRIES := [4,5,6,7,8,14,3,2,10,1,16,11,0,12,9,13,15,17]
const EMERGENCY := ["포드 몬데오", "포드 익스플로러 인터셉터", "쉐보레 타호", "닷지 듀랑고", "SWAT 장갑차"]
const CLASSES := ["대형 트럭","궤도 차량","차륜형 군용차","경찰·특수 차량"]
const SPEEDS := [Traffic.TRUCK_SPEED,Traffic.TRACKED_SPEED,Traffic.WHEELED_SPEED,Traffic.POLICE_SPEED]
const COLORS := [Color("f79b78"), GOLD, Color("8fc9ff"), CYAN]
const PLATE := Color("14273b")
const RULE := Color("2c485c")
const TREAD := Color("081522")
const EDGE := 44
const GAP := 16
const CW := 620
const TOP := 346
const PAGE_W := EDGE*2+CW*3+GAP*2
var soldier:Image
var atlas_cache:Dictionary={}

func box(x:int,y:int,w:int,h:int,color:Color)->void:
	sheet.fill_rect(Rect2i(x,y,w,h),color)

func right_label(s:String,x:int,y:int,px:int,tint:Color)->void:
	_label(s,x-_measure(s,px),y,px,tint)

func bars(x:int,y:int,rank:int)->void:
	for i in 4:
		var h:=6+5*i
		box(x+10*i,y-h,7,h,COLORS[rank] if i<=rank else RULE)

func family(t:int)->int:
	return SPEEDS.find(Traffic.speed_for(t))

func model_name(t:int)->String:
	if not Fleet.military(t): return EMERGENCY[t-4]
	if Fleet.ROAD[t]=="m1126_desert": return "M1126 Stryker  사막색"
	return Fleet.Index.NAMES[Fleet.ROAD[t]]

func region(t:int)->String:
	var areas:=PackedStringArray()
	var last:=0
	for i in Fleet.CAST.size():
		if t in Fleet.CAST[i].slice(2):
			areas.append("B%02d"%(i+1))
			last=i
	_check(not areas.is_empty(),"missing sector "+str(t))
	if areas.size()==1:
		var slot:int=Fleet.CAST[last].find(t,2)-2
		var mode:String=["주행","주행 · 정차","주행 · 정차"][slot]
		return areas[0]+"   "+Atlas.AREAS[last+3]+"   /   "+mode
	return "   ".join(areas)

func header()->void:
	box(EDGE,39,7,98,CYAN)
	_label("PACIFIC RIFT      /      ALPHA 0.9.0      /      BRAVO",EDGE+28,60,23,CYAN)
	_label("브라보 차량 도감",EDGE+26,132,62,PAPER,true)
	_label("차종별 기준 속도",PAGE_W-887,66,27,PAPER,true)
	right_label("빠른 순서",PAGE_W-EDGE,66,22,DIM)
	box(PAGE_W-887,81,843,1,RULE)
	for i in 4:
		var rank:=3-i
		var x:=PAGE_W-887+224*i
		bars(x,126,rank)
		_label(CLASSES[rank],x+52,126,23,COLORS[rank])

# A small overhead diagram. The grille is on the right, the turquoise
# markers are positions where the actor gets cover.
func diagram(x:int,y:int,index:int)->void:
	var body:=Color("7292a8")
	var tyre:=Color("466579")
	for side in [-1,1]:
		for u in [10,63]: box(x+u,y+side*21-4,17,8,tyre)
	box(x,y-15,91,30,body)
	box(x+4,y-19,82,38,body)
	box(x+8,y-16,72,32,RULE)
	box(x+22,y-14,34,28,body)
	box(x+66,y-15,16,30,body)
	box(x+58,y-14,6,28,INK)
	box(x+86,y-12,5,6,GOLD)
	box(x+86,y+6,5,6,GOLD)
	box(x,y-13,3,6,COLORS[0])
	box(x,y+7,3,6,COLORS[0])
	if index==0:
		for u in [-14,102]:
			box(x+u,y-17,4,34,CYAN)
			box(x+u-3,y-7,10,14,CYAN)
	elif index==1:
		for v in [-31,31]:
			box(x+22,y+v-2,47,4,CYAN)
			box(x+39,y+v-5,13,10,CYAN)
	else:
		box(x+13,y+27,12,12,GOLD)
		box(x+31,y+31,69,4,GOLD)
		for j in 6: box(x+97+j*2,y+22+j*2,3,22-j*4,GOLD)

func instructions()->void:
	var titles:=["앞뒤 자동 엄폐","측면 엄폐","측면 사격"]
	var hints:=[
		["앞뒤에 붙으면 자동 엄폐됩니다.","W / S로 차체를 돌아가세요."],
		["차량 옆에서는 Ctrl로 웅크리세요.","서 있으면 엄폐가 풀립니다."],
		["차량 옆을 따라 사격할 수 있습니다.","차체를 가로지르는 탄은 막힙니다."]
	]
	for i in 3:
		var x:=EDGE+i*(CW+GAP)
		box(x,175,CW,145,Color("102c3b"))
		box(x,175,CW,3,CYAN if i!=2 else GOLD)
		diagram(x+39,245,i)
		_label(titles[i],x+178,221,29,CYAN if i!=2 else GOLD,true)
		for n in 2: _label(hints[i][n],x+178,260+n*32,23,PAPER)

func plate(i:int,t:int,y:int,height:int)->void:
	var id:String=Fleet.ROAD[t]
	var x:=EDGE+(i%3)*(CW+GAP)
	var rank:=family(t)
	_check(rank>=0,"unlisted speed "+id)
	var bottom:=y+height-47
	box(x,y,CW,height,PLATE)
	box(x,y,CW,2,RULE)
	box(x+18,y+16,44,30,COLORS[rank])
	_label("%02d"%(i+1),x+25,y+40,22,INK,true)
	_label(model_name(t),x+76,y+41,28,PAPER,true)
	bars(x+CW-59,y+41,rank)
	var tex:Texture2D=Cover.vehicle_texture(id)
	if not tex:
		_check(false,"missing texture "+id)
		return
	if not atlas_cache.has(tex): atlas_cache[tex]=tex.get_image()
	var atlas:Image=atlas_cache[tex]
	var rect:=Rect2i(Cover.vehicle_region(id,1))
	var actor:=soldier.get_used_rect()
	var space:=27
	var left:=x+int((CW-rect.size.x-actor.size.x-space)/2)
	_check(rect.size.x+actor.size.x+space<CW-20 and rect.size.y<=bottom-y-52,"layout "+id)
	_check(Rect2i(Vector2i.ZERO,atlas.get_size()).encloses(rect),"frame "+id)
	var visible:=atlas.get_region(rect).get_used_rect()
	_check(visible.size.x>rect.size.x*.75 and visible.end.y>=rect.size.y-2,"missing body or contact line "+id)
	# A dotted datum through Bradley's helmet stays at one height on all 18 panels.
	var helmet:=bottom-actor.size.y
	for mark in range(x+21,x+CW-20,10): box(mark,helmet,4,1,RULE)
	box(x+17,bottom,CW-34,1,Color("476173"))
	box(left-5,bottom-2,actor.size.x+10,5,TREAD)
	sheet.blend_rect(soldier,actor,Vector2i(left,bottom-actor.size.y))
	var vx:=left+actor.size.x+space
	var hull:=Rect2i(Cover.solid_rect(id,1))
	box(vx+hull.position.x+7,bottom-2,hull.size.x-14,5,TREAD)
	sheet.blend_rect(atlas,rect,Vector2i(vx,bottom-rect.size.y))
	_label(region(t),x+21,y+height-13,20,DIM)
	right_label(CLASSES[rank],x+CW-21,y+height-13,20,COLORS[rank])

func _run()->void:
	# Give every row equal headroom above its tallest vehicle. Compact police
	# cars do not need a turret-sized blank area over the roof.
	var heights:Array[int]=[]
	var page_h:=TOP+62
	for first in range(0,ENTRIES.size(),3):
		var tallest:=0
		for i in range(first,first+3):
			var id:String=Fleet.ROAD[ENTRIES[i]]
			tallest=maxi(tallest,int(Cover.vehicle_size(id,1).y))
		heights.append(tallest+116)
		page_h+=heights.back()+GAP
	sheet=Image.create_empty(PAGE_W,page_h,false,Image.FORMAT_RGBA8)
	sheet.fill(INK)
	var pose:=Actors._pose("brad","idle",0.,{"slot":0})
	soldier=Actors.new().paint("brad",pose.state,0,0,-1,pose)
	header()
	instructions()
	_check(ENTRIES.size()==Fleet.ROAD.size(),"roster size")
	for i in range(1,SPEEDS.size()):
		_check(SPEEDS[i]>SPEEDS[i-1],"speed order "+CLASSES[i])
	for t in Fleet.ROAD.size():
		_check(ENTRIES.count(t)==1,"entry "+str(t))
	var y:=TOP
	for i in ENTRIES.size():
		var h:=heights[int(i/3)]
		plate(i,ENTRIES[i],y,h)
		if i%3==2: y+=h+GAP
	_label("모든 차량과 브래들리를 같은 배율로 표시했습니다. 표시된 주 구역 외에도 지원 차량으로 등장합니다.",EDGE,page_h-29,22,DIM)
	right_label("차량은 Space로 넘을 수 없습니다.",PAGE_W-EDGE,page_h-29,22,GOLD)
	var args:=OS.get_cmdline_user_args()
	var output:=args[0] if args.size() else "user://Ground_Fleet_0.9.0.png"
	if not errors: _check(sheet.save_png(output)==OK,"cannot write field guide")
	print("GROUND SHEET   models=",ENTRIES.size(),"   size=",sheet.get_size(),"   errors=",errors)
	quit(errors)
