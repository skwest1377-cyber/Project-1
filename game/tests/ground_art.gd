extends SceneTree
## Draw the 13 front elevations for cover from pixel primitives. The cab and
## hull stay pixel aligned for all four hitbox heights; only tread length varies.
## godot --headless --path game --script res://tests/ground_art.gd
const Index = preload("res://scripts/ground_index.gd")
const PAINT := {
	"m1a2":0xd2b185, "m1126":0x777b42, "m109a7":0xa3856b, "lav25":0x536743,
	"acv":0xb8a27b, "m2_bradley":0x909458, "m977a4":0xc58c55,
	"hmmwv":0xd9b780, "l_atv":0xc28b4e, "m_atv":0xb88757, "m939":0x646b39,
	"m1126_desert":0xc69f72,"m923a2":0x747c43
}
const INK:=0x171728
const BLACK:=0x0d101e
const RUBBER:=0x272538
const GREY:=0x444153
const SILVER:=0x827c7a
const GLASS:=0x264258
const SKY:=0x427599
const LIGHT:=0xffefbc
const BURN:=0xe58a3b
var page:Image
var origin:Vector2i
var height:int
var base:int
var shade:int
var shadow:int
var rim:int
var high:int

func rect(x:int,y:int,w:int,h:int,c:int)->void:
	assert(x>=0 and y>=0 and x+w<=62 and y+h<=height)
	page.fill_rect(Rect2i(origin+Vector2i(x,y),Vector2i(w,h)),Color.hex((c<<8)|255))

func pair(x:int,y:int,w:int,h:int,c:int)->void:
	rect(x,y,w,h,c)
	rect(62-x-w,y,w,h,c)

func plate(x:int,y:int,w:int,h:int)->void:
	rect(x,y,w,h,INK)
	rect(x+1,y+1,w-2,h-2,shade)
	rect(x+1,y+1,w-3,h-3,base)
	rect(x+1,y+1,w-3,1,rim)
	rect(x+1,y+2,1,h-4,high)

func bolt(x:int,y:int)->void:
	pair(x,y,1,2,shadow)
	pair(x,y,1,1,rim)

func lamp(x:int,y:int,w:int=5)->void:
	pair(x-1,y-1,w+2,5,INK)
	pair(x,y,w,3,GREY)
	pair(x,y,w-1,2,0xc7cbba)
	pair(x,y,w-1,1,LIGHT)
	pair(x,y,1,2,BURN)
	pair(x+1,y,1,1,0xffffff)

func angled(x:int,top:int,end_x:int,bottom:int,color:int)->void:
	for y in range(top,bottom+1):
		var side:=roundi(lerpf(x,end_x,float(y-top)/(bottom-top)))
		rect(side,y,62-2*side,1,color)

func tire(x:int,y:int,w:int,track:=false)->void:
	pair(x+1,y,w-2,height-y,BLACK)
	pair(x,y,w,height-y-1,INK)
	for j in range(y+1,height-1,3):
		pair(x+1,j,w-2,2,RUBBER)
		if track:
			pair(x+1,j,w-2,1,GREY)
			pair(x+2,j,2,1,SILVER)
			pair(x+w-3,j,1,1,shade)
		else:
			pair(x+1,j,3,1,GREY)
			pair(x+3,j+1,2,1,GREY)
			pair(x+w-4,j+1,3,1,GREY)

func antenna(x:int,y:int)->void:
	rect(x,0,1,y,INK)
	rect(x,1,1,3,SILVER)
	rect(x-1,y-3,3,4,shadow)
	rect(x-1,y-3,3,1,rim)

func port(x:int,y:int,w:int,h:int)->void:
	rect(x,y,w,h,INK)
	rect(x+1,y+1,w-2,h-2,GLASS)
	rect(x+1,y+1,w-2,1,SKY)
	if h>4:
		for j in range(h-3):
			rect(x+h-j,y+1+j,3,1,SKY)
			rect(x+h+4-j,y+1+j,1,1,0x6093ad)
		rect(x+1,y+h-2,w-2,1,0x233045)
		rect(x+2,y+h-2,int(w*.55),1,INK)
	rect(x+1,y+1,2,1,0xb1d8df)

func muzzle(x:int,y:int,r:int)->void:
	for i in range(r,-1,-1):
		var c:int=[BLACK,BLACK,BLACK,shade,rim,INK][clampi(5-r+i,0,5)]
		if r<=3: c=INK if i==r else (rim if i==r-1 else BLACK)
		rect(x-i,y-int(i/2),i*2+1,int(i/2)*2+1,c)
		rect(x-int(i/2),y-i,int(i/2)*2+1,i*2+1,c)
	rect(x-1,y-r+1,2,1,LIGHT)

func turret(id:String)->void:
	var large:=id=="m1a2"
	var arty:=id=="m109a7"
	var ifv:=id=="m2_bradley"
	var lav:=id=="lav25"
	var roof:=5 if arty or ifv else 7
	antenna(9 if large or arty else 51,19)
	if large or ifv or lav: antenna(47 if large else 14,15)
	plate(17,roof-3,13,7)
	port(19,roof-2,8,4)
	plate(36,roof-2,9,5)
	rect(39,roof-4,2,3,INK)
	rect(35,roof-5,14,2,INK)
	rect(36,roof-5,9,1,GREY)
	if large:
		angled(14,roof,4,15,INK)
		angled(15,roof+1,6,15,base)
		rect(14,roof+1,34,1,high)
		angled(5,16,10,20,shade)
		pair(8,13,13,2,rim)
		pair(10,15,10,1,shadow)
		pair(18,10,2,2,shade)
		pair(14,11,3,2,shade)
		plate(25,roof,13,12)
	elif arty:
		plate(11,roof,40,18)
		pair(16,7,7,12,shadow)
		pair(17,7,5,11,shade)
		for y in [9,12,15]: pair(13,y,5,1,rim)
		plate(23,5,16,16)
		port(41,7,6,4)
	elif ifv or lav:
		angled(20,6,12,14,INK)
		angled(20,7,14,14,base)
		rect(20,7,22,1,rim)
		rect(13,14,36,6,shade)
		plate(24,8,14,11)
		port(18,10,6,4)
		if ifv:
			plate(41,8,14,9)
			for x in [43,49]:
				rect(x,10,4,5,shadow)
				rect(x,10,4,1,high)
		else:
			rect(35,9,6,4,0x38493c)
			rect(39,12,5,2,0x856349)
			rect(16,14,8,2,0x7f6448)
	muzzle(31,12,5 if large or arty else 3)

func heavy(id:String)->void:
	var tracked:=id in ["m1a2","m2_bradley","m109a7"]
	var boat:=id=="acv"
	var apc:=id in ["m1126","m1126_desert"]
	var lav:=id=="lav25"
	rect(11,24,40,12,BLACK)
	tire(3 if tracked else 6,22,12 if tracked else 9,tracked)
	if apc or boat:
		antenna(9,17)
		antenna(50,17)
		plate(13,11,36,10)
		port(16,12,11,4)
		port(35,12,11,4)
		plate(27,7,10,9)
		rect(29,4,5,6,shadow)
		rect(26,3,14,2,INK)
		rect(26,3,11,1,GREY)
		rect(30,5,3,2,GLASS)
		if boat:
			pair(6,12,7,7,INK)
			for j in [7,9,11]: pair(j,13,1,5,rim)
			rect(23,9,16,2,rim)
	else: turret(id)
	# Top deck and side skirts
	var top:=19 if tracked else 16
	angled(10,top,0,top+4,INK)
	angled(10,top+1,2,top+4,base)
	rect(10,top+1,42,1,rim)
	rect(0,top+4,62,5,INK)
	rect(1,top+4,60,3,shade)
	pair(1,top+4,10,1,high)
	var lip:=23 if not tracked else 25
	angled(9,top+2,5 if boat else 10,lip,base)
	if apc or lav:
		angled(14,top+2,7,lip,shade)
		angled(17,top+2,11,lip,base)
		pair(15,19,6,1,rim)
		pair(21,20,4,1,shade)
		rect(30,19,1,4,rim)
	if lav:
		rect(19,20,7,3,0x3b483a)
		rect(24,21,4,4,0x3b483a)
		rect(39,18,5,5,0x85644a)
		rect(15,23,6,3,0x886146)
	if id=="m1a2":
		pair(12,21,8,2,shade)
		pair(13,21,6,1,shadow)
		for x in range(22,41,3): rect(x,22,1,2,rim)
	if id=="m2_bradley":
		for x in range(12,52,8):
			plate(x,19,7,6)
			rect(x+2,22,2,1,shadow)
	if id=="m109a7":
		pair(12,22,7,2,shadow)
		plate(23,20,16,6)
	if boat:
		plate(7,17,48,8)
		for x in range(10,55,6): rect(x,18,1,5,shade)
		rect(8,19,46,1,rim)
		lip=25
	var edge:=1 if boat else (7 if not tracked else 9)
	var end:=35 if boat or tracked else 33
	angled(edge,lip,16,end,INK)
	angled(edge+2,lip+1,17,end-1,shade)
	rect(edge+1,lip,60-2*edge,1,rim)
	angled(edge+4,lip+2,17,end-3,base)
	pair(17,lip+3,2,3,shadow)
	bolt(20,lip+2)
	if boat:
		for j in 4: pair(9+2*j,lip+2+j*2,4,1,rim)
		rect(30,26,2,7,rim)
	elif tracked:
		pair(22,28,6,1,shade)
		pair(19,31,6,2,shadow)
		pair(20,31,3,1,rim)
	else:
		pair(22,29,4,1,shadow)
		pair(25,30,2,2,INK)
	lamp(4,top+4,5)
	pair(1,top+3,2,5,shadow)
	pair(1,top+2,2,2,rim)

func truck(id:String)->void:
	var hem:=id=="m977a4"
	var cargo:=id in ["m939","m923a2"]
	var hum:=id=="hmmwv"
	var mrap:=id=="m_atv"
	var roof:=4 if hem else (7 if cargo else (12 if hum else 9))
	var sill:=17 if not hum else 19
	var side:=6 if hem else (9 if hum else 12)
	rect(11,25,40,11,BLACK)
	rect(15,33,32,2,GREY)
	tire(4,21,11 if mrap or hum else 9)
	if cargo or hem:
		plate(7,2,48,20)
		rect(9,4,44,13,shadow if hem else INK)
		for x in range(9,54,7): rect(x,3,1,11,rim)
		for y in [3,7,11,15]: pair(6,y,7,1,base)
		if not hem: antenna(48,17)
		else:
			rect(10,0,10,3,INK)
			rect(11,1,8,1,GREY)
	else:
		antenna(53 if mrap else 8,19)
		plate(20,roof-3,22,6)
		plate(22 if hum else 24,2,16 if hum else 14,roof-1)
		port(25,3,10,5)
		rect(28,0,11,2,INK)
		rect(29,0,8,1,GREY)
		muzzle(31,6,2)
	# Windshield with split, wipers, roof clearance lights and mirrors
	angled(side+2,roof,side-2,sill+4,INK)
	angled(side+2,roof+1,side,sill+3,base)
	rect(side+2,roof+1,58-2*side,1,high)
	for x in [side+4,27,30,33,55-side]: rect(x,roof,2,1,BURN)
	port(side+2,roof+2,28-side,sill-roof-1)
	port(32,roof+2,28-side,sill-roof-1)
	pair(side+1,sill+1,16,1,shade)
	pair(3,roof+4,side-2,1,INK)
	pair(1,roof+3,5,6,INK)
	pair(2,roof+4,3,4,GREY)
	pair(2,roof+4,3,1,rim)
	pair(5,roof+8,side-5,1,shadow)
	if hem:
		plate(5,18,52,13)
		pair(9,19,10,2,shade)
		pair(10,19,6,1,rim)
		pair(6,22,3,6,shadow)
		plate(20,15,22,7)
		rect(21,18,20,1,shadow)
	else:
		var nose:=16 if hum else (19 if cargo else 17)
		angled(nose+2,sill+1,nose-3,24,INK)
		angled(nose+2,sill+2,nose-1,24,base)
		pair(nose+2,sill+2,4,1,high)
		pair(nose+3,sill+3,1,3,shade)
		if mrap:
			pair(9,13,2,10,high)
			pair(6,18,5,2,shadow)
		if hum: rect(22,21,18,1,shade)
		for j in 4:
			pair(6-j,21+j,13,2,INK)
			pair(7-j,22+j,10,1,base)
		pair(2,25,15,6,INK)
		pair(3,24,13,6,base)
		pair(3,24,13,1,high)
		pair(5,29,10,1,shade)
		if cargo: pair(11,19,4,4,shade)
	var width:=26 if hum else (16 if cargo else 22)
	var left:=31-int(width/2)
	plate(left-2,22,width+4,10)
	rect(left,24,width,6,INK)
	if hum or mrap:
		for x in range(left+2,left+width,3):
			rect(x,24,1,6,base)
			rect(x,24,1,2,rim)
	else:
		for y in [24,26,28]: rect(left+1,y,width-2,1,shade if not cargo else GREY)
		if cargo:
			rect(30,23,2,7,base)
			rect(30,24,1,6,rim)
		else: rect(28,25,6,2,rim)
	lamp(10 if hem else 6,25,6 if hem else 5)
	pair(4 if hem else 12,26,2,2,BURN)
	plate(0,30,62,5)
	rect(4,32,54,1,shade)
	pair(3,32,5,1,rim)
	pair(12,30,3,6,INK)
	pair(13,31,1,4,rim)
	bolt(17,31)
	if mrap or id=="m939":
		plate(21,29,20,7)
		rect(23,31,16,3,INK)
		for x in range(24,39,2): rect(x,31,1,2,SILVER)
		rect(31,33,2,4,GREY)
		rect(32,35,2,2,BURN)
	else:
		rect(25,31,12,3,shadow)
		rect(26,31,10,2,0xd4ccb1)
	if mrap:
		for x in [5,16]: pair(x,22,2,10,INK)
		pair(5,22,13,2,INK)
		rect(5,28,52,1,INK)
		rect(5,22,52,1,GREY)
	if id=="l_atv":
		pair(11,19,4,3,shade)
		pair(12,19,4,1,high)
		pair(17,26,2,7,INK)

func _initialize()->void:
	page=Image.create_empty(62*Index.NAMES.size(),4*41,false,Image.FORMAT_RGBA8)
	var col:=0
	for id in Index.NAMES:
		base=PAINT[id]
		var paint:=Color.hex((base<<8)|255)
		var dark:=Color("211b32")
		shade=paint.lerp(dark,.32).to_rgba32()>>8
		shadow=paint.lerp(dark,.63).to_rgba32()>>8
		rim=paint.lerp(Color("fff2c0"),.42).to_rgba32()>>8
		high=paint.lerp(Color("fff4d1"),.7).to_rgba32()>>8
		for h in range(38,42):
			height=h
			origin=Vector2i(col*62,(h-38)*41)
			if id in ["m1a2","m1126","m1126_desert","m109a7","m2_bradley","lav25","acv"]:
				heavy(id)
			else: truck(id)
		col+=1
	var err:=page.save_png("res://art/ground/Armor_front.png")
	print("GROUND front sheet ",page.get_size()," ",error_string(err))
	quit(err)
