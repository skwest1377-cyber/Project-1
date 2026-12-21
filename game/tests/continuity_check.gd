extends SceneTree
## Independent native-pixel checks, with no packaged or legacy sprite fallback.
const A=preload("res://scripts/actors.gd")
var frames:=0
var failures:=0
var smallest:=99
var largest:=0

func _initialize()->void:
	call_deferred("run")

func outside(mask:BitMap)->int:
	# Flood all ink connected to the central figure, including diagonal
	# connections. The scratch image has a clear border on either side.
	var w:=mask.get_size().x
	var pixels:=mask.convert_to_image().get_data()
	var seed:=pixels.find(255)
	if seed<0: return -1
	var pending:=PackedInt32Array()
	pending.append(seed)
	pixels[seed]=0
	var index:=0
	var offsets:=PackedInt32Array([1,-1,w,-w,w-1,w+1,1-w,-1-w])
	while index<pending.size():
		var a:=pending[index]
		index+=1
		for off in offsets:
			var n:=a+off
			if n<0 or n>=pixels.size() or pixels[n]==0: continue
			pixels[n]=0
			pending.append(n)
	return mask.get_true_bit_count()-pending.size()

func test(hero:int,slot:int,state:String,f:int,pitch:int,side:int,stride:int,progress:int):
	var kind:="hikari" if hero else "brad"
	var input:={"aim":Vector2.from_angle(pitch*A.AIM_STEP)*Vector2(side,1),"crouch":true,
		"peek":progress>0,"visual_peek":progress/6.0,"precision":slot<2 and f%2==0,"slot":slot,
		"vx":65.0 if stride>=0 else 0.0,"vdepth":0,"combo":1+f%3}
	var pose=A._pose(kind,state,f/24.0,input)
	pose.left_row=side<0
	var img:=A.new().paint(kind,pose.state,f,frames%3,stride,pose)
	var mask:=BitMap.new()
	mask.create_from_image_alpha(img)
	var loose:=outside(mask)
	var belt:=99
	for y in range(A.BASE.y-33,A.BASE.y-18):
		var w:=0
		for x in range(A.BASE.x-17,A.BASE.x+19):
			if mask.get_bit(x,y): w+=1
		belt=mini(belt,w)
	var foot:=img.get_used_rect().end.y-A.BASE.y
	smallest=mini(smallest,belt)
	largest=maxi(largest,loose)
	frames+=1
	if loose!=0 or belt<5 or foot< -3 or foot>6:
		failures+=1
		if failures<=12:
			push_error("%s/%d %s f%d pitch%d side%d stride%d rise%d loose%d belt%d foot%d"%[kind,slot,state,f,pitch,side,stride,progress,loose,belt,foot])

func run()->void:
	for slot in 5:
		var hero:=int(slot>=3)
		var state:String=["attack","alt","melee","attack","alt"][slot]
		for side in [-1,1]:
			for f in 12:
				test(hero,slot,"crouchwalk",f,(f*3)-16,side,f,0)
				test(hero,slot,state,f,0,side,-1,mini(f*2,6))
				test(hero,slot,state,f,0,side,f,6)
			for pitch in range(-18,19):
				for rise in [0,3,6]:
					var f:=posmod(pitch+rise,12)
					test(hero,slot,"crouch",f,pitch,side,-1,rise)
					test(hero,slot,state,f,pitch,side,-1,rise)
					test(hero,slot,state,f,pitch,side,(f+4)%12,rise)
	print("CROUCH QA  frames=",frames," outside=",largest," min_ink=",smallest," failures=",failures)
	quit(1 if failures else 0)

