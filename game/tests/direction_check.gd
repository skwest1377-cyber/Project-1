extends "res://tests/sprites_check.gd"
## A reference board rendered with the same local gait and actor pose as combat.
const Continuous=preload("res://tests/continuity_check.gd")
const AXES:=[Vector2i(1,0),Vector2i(1,1),Vector2i(0,1),Vector2i(-1,1),Vector2i(-1,0),Vector2i(-1,-1),Vector2i(0,-1),Vector2i(1,-1)]
const KEYS:=["D","S + D","S","S + A","A","W + A","W","W + D"]
var detached:=0

func motion(hero:int,slot:int,n:int,tick:int,low:bool,degree:float,face:int,palette:int)->Image:
	var axis:Vector2i=AXES[n]
	var input:={"crouch":low,"slot":slot,"face":face,"vx":axis.x*130.0,"vdepth":axis.y*101.4,
		"aim":Vector2.from_angle(deg_to_rad(degree))*Vector2(face,1),"precision":slot<2}
	var params:=Actors._pose(HEROES[hero],"run",tick/24.0,input)
	params.left_row=face<0
	_check(params.gait==axis*Vector2i(face,1),"local gait")
	_drawn+=1
	return Actors.new().paint(HEROES[hero],params.state,tick,palette,tick,params)

func board(path:String)->void:
	_sheet=Image.create_empty(1904,1202,false,Image.FORMAT_RGBA8)
	_sheet.fill(Color("100e14"))
	_rect(48,38,8,83,0xf54652)
	_text("PACIFIC  RIFT     /     ALPHA  0.9.0",80,65,22,0xff5e60)
	_text("여덟 방향의 발걸음",77,116,42,0xf8eeea,true)
	_text("오른쪽 조준 유지    /    이동 키 기준",1460,107,24,0xc9bfc7)
	for n in 8:
		var x:=48+226*n
		var mid:=x+106
		_text(KEYS[n],x+43,175,23,0xf7f2e6,true)
		var delta:=Vector2(AXES[n]).normalized()
		for i in 23:
			var tip:=Vector2(mid+39,165)+delta*(i-11)
			_rect(roundi(tip.x)-1,roundi(tip.y)-1,3,3,0x71e4da)
			if i==22:
				for k in 10:
					for j in [-1,1]:
						var q:=tip-delta.rotated(.72*j)*k
						_rect(roundi(q.x)-1,roundi(q.y)-1,3,3,0x71e4da)
		for row in 4:
			var y:=201+row*240
			_rect(x,y,217,232,0x25232d if row%2==0 else 0x1f1d28)
			_rect(x+15,y+208,187,1,0x615a66)
			var degree:=0.0 if row%2==0 else float([-45,-30,15,30,5,-20,-40,-50][n])
			var image:=motion(int(row/2),[0,1,3,4][row],n,1 if row%2==0 else 10,row%2==1,degree,1,0)
			_place(image,x+(106 if row>=2 else 88),y+207,false,2)
			if row%2==1: _text("%+d°"%degree,x+15,y+31,16,0xb2a6b2)
	_text("브래들리    /    MK18 · P226                       히카리    /    롱소드 · 브로드 단검",48,1183,21,0xe0d2ce)
	_text("홀수 행  달리기      짝수 행  낮은 이동과 조준",1419,1183,21,0xb9b1bd)
	_check(_sheet.save_png(path)==OK,"sheet")

func thigh()->void:
	var anchor:=Actors.BASE-FOOT
	var knee:=Rect2i(anchor+Vector2i(39,82),Vector2i(47,8))
	for palette in 3:
		var rest:=_sample(0,"crouch",0,{"crouch":true},palette).get_region(knee)
		for rise in 7:
			for deg in [-85,-70,-55,-40,-25,0]:
				for slot in [0,1]:
					var input:={"crouch":true,"peek":true,"slot":slot,"precision":true,"aim":Vector2.from_angle(deg_to_rad(deg)),"visual_peek":rise/6.0}
					var img:=_sample(0,"crouch",3,input,palette)
					_check(_visually_equal(img.get_region(knee),rest),"boot drift "+str([deg,rise,slot]))
					for y in range(69,75):
						for x in range(61,74):
							if img.get_pixelv(anchor+Vector2i(x,y)).a<.9:
								_check(false,"thigh notch "+str([deg,rise,slot,x,y]))
								return

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0: board(args[0])
	if args.has("--board"): quit(0); return
	var qa:=Continuous.new()
	thigh()
	for slot in 5:
		var hero:=int(slot>2)
		for low in [false,true]:
			for face in [-1,1]:
				var tracks:={}
				for n in 8:
					var poses:={}
					for tick in 12:
						var img:=motion(hero,slot,n,tick,low,((n*15+tick*10)%160)-80,face,tick%3)
						var mask:=BitMap.new()
						mask.create_from_image_alpha(img)
						var loose:int=qa.outside(mask)
						if loose>0: detached+=1
						_check(loose==0,"loose pixels "+str([slot,low,face,n,tick,loose]))
						var contact:=img.get_used_rect().end.y-Actors.BASE.y
						_check(contact>=-6 and contact<=6,"contact "+str([slot,low,face,n,tick,contact]))
						var boot:=motion(hero,slot,n,tick,low,0,face,0).get_region(Rect2i(Actors.BASE-Vector2i(35,16),Vector2i(70,21)))
						poses[hash(boot.get_data())]=true
					_check(poses.size()>=9,"lost stride "+str([slot,low,face,n]))
					tracks[hash(poses.keys())]=true
				_check(tracks.size()==8,"independent directions "+str([slot,face,low,tracks.size()]))
	qa.free()
	for message in _failures.slice(0,15): push_error(message)
	print("DIRECTION QA  frames=",_drawn," detached=",detached," failures=",_failures.size())
	quit(int(not _failures.is_empty()))

