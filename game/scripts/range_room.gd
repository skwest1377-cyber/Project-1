extends Node2D
## Permanent 640 x 360 background for the indoor range. The room is drawn
## once, under the live world, including silhouettes in the control booth.
var font:Font

func camera_view(left:float,_top:float,width:float)->void:
	var ratio:=800./width
	scale=Vector2.ONE*2.*ratio
	position=Vector2(-left*640./width,265.*(1.-ratio))*2.

func box(x:float,y:float,w:float,h:float,c:String):
	draw_rect(Rect2(roundf(x),roundf(y),w,h),Color(c))
func line(x:float,y:float,u:float,v:float,w:float,c:String):
	draw_line(Vector2(x,y),Vector2(u,v),Color(c),w)
func stamp(x:int,y:int,title:String,size:int,c:String):
	draw_string(font,Vector2(x,y),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))
func flag(x:int,y:int):
	box(x-2,y-2,77,44,"0a141f")
	for i in 13: box(x,y+3*i,73,3,"94434a" if i%2==0 else "c5b79a")
	box(x,y,32,21,"2c4168")
	for i in 5:
		for j in 6: box(x+2+j*5+i%2*2,y+i*4+1,1,1,"fff3c2")
	for i in [15,36,54,63]: box(x+i,y,3,39,"17192836")
func tower(x:int):
	box(x-9,48,18,162,"0c1621")
	box(x-6,48,12,159,"364957")
	box(x-4,48,6,159,"243441")
	box(x-6,48,1,160,"64757b")
	for h in [66,116,160,187]:
		box(x-8,h,16,7,"121d2d")
		box(x-8,h,16,2,"617176")
		for d in [-5,4]: box(x+d,h+3,2,2,"475866")
	box(x-7,146,14,2,"e39843")
	box(x-7,150,14,2,"e39843")
	box(x-6,178,12,31,"142534")
func crate(x:int,y:int):
	box(x,y,36,23,"101d23")
	box(x+1,y+1,34,20,"424e3b")
	box(x+1,y+1,34,2,"8c8b61")
	box(x+3,y+5,31,14,"273336")
	for j in [5,27]:
		box(x+j,y,4,22,"19272a")
		box(x+j,y+1,2,21,"686f51")
		box(x+j,y+4,4,3,"aa9560")
	box(x+12,y+9,11,3,"a69e72")
	box(x+12,y+13,7,1,"786e4b")
func target(x:int,y:int):
	box(x-1,92,2,y-92,"121e2a")
	box(x-11,y,22,3,"899698")
	box(x-10,y+3,20,34,"4c514c")
	box(x-9,y+4,18,31,"aba88b")
	box(x-3,y+7,6,7,"26313a")
	box(x-6,y+14,12,16,"27333b")
	for i in [5,3]: draw_arc(Vector2(x,y+20),i,0,TAU,16,Color("ad815f"),1)
	box(x-1,y+19,2,2,"ffc06b")
func _draw():
	box(0,0,640,360,"0b1623")
	for i in 8: box(0,40+i*22,640,22,["101e2e","192a3b","203347","31475a","344b5b","344958","2b3e4f","1b2b3a"][i])
	for x in range(-6,650,30):
		box(x,90,1,111,"1a2939")
		for h in [95,125,155,185]:
			box(x+2,h,2,2,"61727a")
			box(x+26,h,2,2,"51656e")
	for y in [96,123,151,180,192]:
		box(0,y,640,1,"1a2837")
		box(0,y+1,640,1,"495e66")
	for x in range(-10,670,68):
		line(x,0,x+44,66,7,"1f3140")
		line(x+3,0,x+47,66,1,"3b5361")
		line(x,67,x+44,15,4,"172431")
	for y in [18,25,54,58,84,89]:
		box(0,y,640,3,"091420")
		box(0,y,640,1,"3a4e5e")
	box(0,166,640,5,"b47b40")
	box(0,171,640,2,"754837")
	# Observation bay with shaded panes and instrument lights.
	box(223,98,194,74,"0b1722")
	box(226,101,188,67,"596b73")
	box(228,103,184,63,"132432")
	for x in range(231,411,36):
		box(x,106,33,56,"21435a")
		box(x+2,109,28,2,"65a9b6")
		line(x+10,123,x+20,113,2,"476978")
		box(x+2,144,28,18,"0f2635")
		box(x+6,132,20,12,"101e2e")
		box(x+8,134,16,8,"467987")
		box(x+10,136,7,1,"78daca")
		for j in range(4): box(x+6+j*5,149,2,2,"f3b557" if j==1 else "477781")
	for x in [254,356]:
		box(x-5,123,10,12,"101b2a")
		box(x-8,135,16,13,"0d1924")
		box(x-4,133,6,4,"162435")
		box(x,121,4,4,"1a3344")
		box(x+3,127,4,2,"8b6a59")
		line(x+6,137,x+14,142,3,"172839")
	for x in range(230,420,36): box(x-1,104,3,61,"0e1b29")
	for y in [112,146,153,160]: box(229,y,182,1,"77c6d437")
	for x in [54,150,460,556]:
		box(x,102,39,95,"142334")
		for j in 14: box(x+2,105+j*6,35,3,"233649")
	for x in [74,169,480,576]: target(x,122 if x in [169,480] else 139)
	flag(281,112)
	box(241,171,158,19,"102230")
	stamp(249,185,"U.S. ARMY    /    RANGE  07",12,"e5d7b5")
	for x in [19,120,208,431,519,621]: tower(x)
	for x in [81,258,382,558]:
		draw_colored_polygon(PackedVector2Array([Vector2(x-30,76),Vector2(x+30,76),Vector2(x+80,209),Vector2(x-82,209)]),Color("a1ecff0c"))
		box(x-36,63,72,14,"0b1829")
		box(x-36,64,72,2,"3e5666")
		box(x-31,71,62,4,"93c9cb")
		box(x-28,72,56,2,"f5ffe7")
		box(x-32,76,64,3,"77dcf532")
	for x in [22,599]:
		box(x,95,18,8,"0c1d29")
		box(x+2,97,14,3,"f49244")
		box(x+4,98,8,1,"ffebb3")
	box(0,208,640,152,"101a27")
	for i in 10:
		box(0,208+i*14,640,14,["465662","414e58","414d55","414e59","45515c","44505b","3f4d5a","3c4954","323f4e","253444"][i])
	for x in range(-160,820,58):
		line(x,209,320+(x-320)*1.54,350,1,"263442")
	for y in [211,226,247,273,305,339]:
		box(0,y,640,1,"1b2c3a")
		box(0,y+1,640,1,"59616a")
	var rng:=RandomNumberGenerator.new()
	rng.seed=7075
	for i in 385:
		box(rng.randi_range(0,639),rng.randi_range(211,332),rng.randi_range(1,7),1,"0a1b2535" if i%2 else "a5c3c32c")
	for x in range(0,640,32):
		box(x,218,19,2,"bc9159")
		box(x,306,24,3,"c39b5a")
		box(x,267,6,1,"829696")
	for x in [23,103,183,263,343,423,503,583]:
		box(x,310,2,6,"b9915b")
		box(x+5,310,2,3,"b9915b")
	box(0,320,640,40,"111d2c")
	for x in range(0,640,17):
		line(x,326,x+4,320,4,"a2723f")
	box(0,329,640,2,"455361")
	for x in [0,37,566,603]: crate(x,185)
	crate(6,162)
	crate(597,162)
	for x in [105,534]: stamp(x-10,205,"07",14,"98b1b8")
