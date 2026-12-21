extends "res://tests/sprites_check.gd"
## Render the same inputs as the 60 Hz simulation, including the garment response.
const Continuity=preload("res://tests/continuity_check.gd")
const Spring=preload("res://scripts/garment_motion.gd")
const MOVES:=["대기","전진","후진","도약","착지","낮은 이동"]

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var qa:=Continuity.new()
	for action in ["idle","run","jump","crouch","attack"]:
		for palette in 3:
			for frame in 12:
				for lift in range(-2,3):
					var input:={"cloth":lift,"crouch":action=="crouch","aim":Vector2.from_angle((frame-6)*.23)}
					if action=="run": input.vx=161.
					if action=="jump": input.vy=frame*60-370
					var img:=_sample(1,action,frame,input,palette)
					var mask:=BitMap.new()
					mask.create_from_image_alpha(img)
					_check(qa.outside(mask)==0,"loose "+str([action,palette,frame,lift]))
	qa.free()
	if not args.is_empty(): board(args[0])
	for msg in _failures.slice(0,6): push_error(msg)
	print("UNIFORM QA  frames=",_drawn," failures=",_failures.size())
	quit(int(not _failures.is_empty()))

func board(path:String)->void:
	_sheet=Image.create_empty(2136,970,false,Image.FORMAT_RGBA8)
	_sheet.fill(Color("071523"))
	_rect(46,40,7,82,0x78e6da)
	_text("PACIFIC  RIFT     /     0.9.0       +       RANGE  07",82,64,22,0x78e6da)
	_text("합동 훈련     대원 동작",78,121,46,0xfff5df,true)
	_text("게임 내 스프라이트    /    3배 확대",1700,107,23,0xa8c2d6)
	for n in 6:
		var x:=46+n*343
		_text("0"+str(n+1),x+7,185,21,0x78e6da)
		_text(MOVES[n],x+60,185,26,0xfff5df,true)
		for hero in 2:
			var y:=203+hero*356
			_rect(x,y,330,344,0x122637 if hero==0 else 0x152A3F)
			_rect(x+19,y+308,292,2,0x455c6e)
			var action:String=["idle","run","run","jump","idle","crouch"][n]
			var tick:int=[0,3,8,3,1,2][n]
			var angle:float=[0.,-.2,.2,-.4,.15,-.5][n]
			var input:={"aim":Vector2.from_angle(angle),"slot":0 if hero==0 else 3}
			var m=Spring.new()
			for f in 60:
				var speed:float=[0,161,161,0,0,64.4][n]
				var vertical:float=0
				if n==3: vertical=-380+(f-56)*16.83 if f>=56 else 0.
				if n==4 and f<57: vertical=360.
				input.cloth=m.step(1./60,vertical,speed,(f-59)/60.*speed/161.+tick/(32. if n==5 else 20.),n==5,vertical==0.) if hero else 0
			if n in [1,2,5]:
				input.vx=-161. if n==2 else 161.
				input.walk_cycle=tick/(32. if n==5 else 20.)
			if n==5: input.crouch=true
			if n==3: input.vy=-330.
			if n==4: input.landing=.083
			var img:=_sample(hero,action,tick,input)
			var offset_x:=3*(Actors.BASE.x-img.get_used_rect().get_center().x)
			_place(img,x+165+offset_x,y+308-(29 if n==3 else 0),false,3)
	_text("브래들리 메이슨    /    MK18",46,947,22,0xffc46b)
	_text("히카리    /    롱소드",425,947,22,0x78e6da)
	_text("연합 작전기지     +     모의 전투 훈련실",1660,947,22,0xa8c2d6)
	_check(_sheet.save_png(path)==OK,"sheet")
