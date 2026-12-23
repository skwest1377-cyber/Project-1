extends SceneTree
## Pixel drawing source for the five emergency vehicles. Re-run once after a
## design change. Both directions have their own legible markings and numbers.
const V=preload("res://scripts/vehicle_art.gd")
const INK:=0x121424
const BLACK:=0x090d18
const RUBBER:=0x1b1d29
const GROOVE:=0x2d2e3d
const GUN:=0x42485a
const METAL:=0x677386
const SILVER:=0xadb8c1
const ICE:=0xe1ecec
const WHITE:=0xfffcf2
const AMBER:=0xf08b33
const GOLD:=0xeaca75
const DARK_GOLD:=0x895b37
const GLASS:=0x1a2c46
const TINT:=0x2c4c69
const BLUE:=0x466d8d
const SHINE:=0x86c2d4
const RED:=0xf95352
const ALERT:=0x439aff
const GLYPH:={
	"P":[30,17,17,30,16,16,16],"O":[14,17,17,17,17,17,14],
	"L":[16,16,16,16,16,16,31],"I":[14,4,4,4,4,4,14],
	"C":[15,16,16,16,16,16,15],"E":[31,16,16,30,16,16,31],
	"S":[15,16,16,14,1,1,30],"W":[17,17,17,21,21,21,10],
	"A":[14,17,17,31,17,17,17],"T":[31,4,4,4,4,4,4],
	"0":[14,17,19,21,25,17,14],"1":[4,12,4,4,4,4,14],
	"2":[14,17,1,2,4,8,31],"3":[30,1,1,14,1,1,30],
	"4":[2,6,10,18,31,2,2],"5":[31,16,16,30,1,1,30],
	"6":[14,16,16,30,17,17,14],"7":[31,1,2,4,8,8,8],
	"8":[14,17,17,14,17,17,14],"9":[14,17,17,15,1,1,14]
}
var atlas:Image
var art:Image
var w:int
var h:int
var id:String
var mirror:bool
var paint:int
var accent:int
var shade:int
var gleam:int

func color(c:int)->Color:
	return Color.hex((c<<8)|255)

func px(x:int,y:int,c:int):
	if x>=0 and y>=0 and x<w and y<h: art.set_pixel(x,y,color(c))

func r(x:int,y:int,width:int,height:int,c:int):
	if width>0 and height>0: art.fill_rect(Rect2i(x,y,width,height),color(c))

func line(x:int,y:int,xx:int,yy:int,c:int):
	var steps:=maxi(absi(xx-x),absi(yy-y))
	if steps==0: return px(x,y,c)
	for i in range(steps+1):
		var t:=float(i)/steps
		px(roundi(lerpf(x,xx,t)),roundi(lerpf(y,yy,t)),c)

func path(coords:Array,c:int):
	for i in range(0,coords.size()-2,2):
		line(coords[i],coords[i+1],coords[i+2],coords[i+3],c)

func poly(coords:Array,c:int,stroke:=-1):
	var top:=h
	var bottom:=0
	var n:=coords.size()
	for i in range(1,n,2):
		top=mini(top,coords[i])
		bottom=maxi(bottom,coords[i])
	for y in range(top,bottom):
		var cross:=[]
		for i in range(0,n,2):
			var j:=(i+2)%n
			var a:int=coords[i+1]
			var b:int=coords[j+1]
			if y<mini(a,b) or y>=maxi(a,b): continue
			cross.append(roundi(lerpf(coords[i],coords[j],(y+.5-a)/(b-a))))
		cross.sort()
		for k in range(0,cross.size()-1,2):
			r(cross[k],y,cross[k+1]-cross[k],1,c)
	if stroke>=0: path(coords+[coords[0],coords[1]],stroke)

func disc(x:int,y:int,radius:int,c:int):
	for j in range(-radius,radius+1):
		var a:=int(sqrt(float(radius*radius)-j*j+radius*.32))
		r(x-a,y+j,a*2+1,1,c)

func bevel(x:int,y:int,a:int,b:int,c:int,edge:int,lower:int):
	r(x,y,a,b,lower)
	r(x,y,a-1,b-1,c)
	r(x,y,a-1,1,edge)
	r(x,y,1,b-1,edge)

func bolt(x:int,y:int,c:=SILVER):
	r(x,y,2,2,INK)
	px(x,y,c)

func glyphs(x:int,y:int,text:String,c:int,scale:=1,bold:=false,slant:=false):
	if mirror: x=w-x-(6*text.length()-1)*scale-int(bold)-int(slant)*3
	for letter in text:
		var rows:Array=GLYPH[letter]
		for iy in 7:
			var off:=int((6-iy)/2) if slant else 0
			for ix in 5:
				if int(rows[iy])&(16>>ix): r(x+ix*scale+off,y+iy*scale,scale+int(bold),scale,c)
		x+=6*scale

func wheel(cx:int,rad:int,swat:=false):
	var cy:=h-rad-1
	disc(cx,cy,rad+3,BLACK)
	# Preserve a small space between the wheel arch and the ground.
	for row in range(cy+1,h): art.fill_rect(Rect2i(cx-rad-4,row,rad*2+9,1),Color.TRANSPARENT)
	disc(cx,cy,rad,BLACK)
	disc(cx,cy,rad-1,RUBBER)
	for i in (40 if swat else 30):
		var a:=Vector2.from_angle(i*TAU/(40.0 if swat else 30.0))
		var b:=a.rotated(.053)
		var o:=Vector2(cx,cy)
		var s:Vector2=(o+a*(rad-1)).round()
		var t:Vector2=(o+b*(rad-3)).round()
		line(s.x,s.y,t.x,t.y,0x343746 if a.x+a.y<0 else 0x272838)
		if i%3==0: px(t.x,t.y,GUN)
	var rim:=int(rad*.6)
	disc(cx,cy,rim+2,GROOVE)
	disc(cx,cy,rim+1,BLACK)
	disc(cx,cy,rim,0x727e8d)
	disc(cx,cy,rim-1,GUN if not swat else 0x4b5c65)
	disc(cx,cy,rim-3,GROOVE)
	for i in (10 if swat else 8):
		var a:=Vector2.from_angle(i*TAU/(10.0 if swat else 8.0))
		var pos:=Vector2(cx,cy)+(a*(rim-3)).round()
		disc(pos.x,pos.y,2 if swat else 1,INK)
		px(pos.x,pos.y,BLACK)
		px(pos.x,pos.y+1,METAL)
	disc(cx,cy,6 if swat else 4,INK)
	disc(cx,cy,5 if swat else 3,METAL if swat else SILVER)
	disc(cx,cy,3 if swat else 2,GUN if swat else METAL)
	px(cx-1,cy-1,WHITE)
	if swat:
		for i in 8:
			var d:=Vector2.from_angle(i*PI/4)*5
			px(cx+roundi(d.x),cy+roundi(d.y),SILVER)
	for side in [-1,1]:
		var x:int=cx+side*(rad+3)
		if side==1: r(x,cy-2,1,4,INK)
	# Thin painted lip follows the fender, behind the rubber.
	for i in 100:
		var a:=Vector2.from_angle(PI+PI*i/100.)
		var s:=Vector2(cx,cy)+(a*(rad+4)).round()
		px(s.x,s.y,accent if i<48 else shade)
		var t:=Vector2(cx,cy)+(a*(rad+5)).round()
		if i in range(11,36): px(t.x,t.y,gleam)

func window(x:int,top:int,x2:int,bottom:int,left:int,right:int,armored:=false):
	# Sloped safety glass and reflected skyline stripes within the seals.
	poly([x-2,top-2,x2+2,top-2,right+2,bottom+1,left-2,bottom+1],BLACK,INK)
	for y in range(top,bottom):
		var t:=float(y-top)/(bottom-top)
		var a:=roundi(lerpf(x,left,t))
		var b:=roundi(lerpf(x2,right,t))
		r(a,y,b-a,1,TINT if t<.3 else GLASS)
		var m:=x2-int((x2-x)*.6)+int(t*9)
		if m>a and m<b: r(m,y,b-m,1,TINT)
		if not armored:
			var post:=a+int((b-a)*.2)
			if y>=bottom-4: r(post,y,3,1,INK)
			if y in [bottom-2,bottom-3]: r(post+4,y,3,1,INK)
		for dx in [1,2,3,7,10]:
			var u:int=x+dx+int(t*14)
			if u>a and u<b: px(u,y,BLUE if dx>3 or t>.75 else 0x5c83a1)
		if y==top: r(a,y,b-a,1,BLUE)
		if y==bottom-1: r(a,y,b-a,1,INK)
	line(left,bottom+1,right,bottom+1,METAL)

func bar():
	var p:Vector2=V.BEACONS[id]
	var x:=int(p.x)
	var y:=int(p.y)
	r(x+3,y+5,24,4,INK)
	r(x+5,y+6,19,2,shade)
	r(x,y,30,6,INK)
	for dx in [2,17]:
		var is_red:bool=dx==2
		var c:=RED if is_red else ALERT
		r(x+dx,y+1,11,4,0xa32f49 if is_red else 0x274c9c)
		r(x+dx,y+1,11,2,c)
		for j in [0,4,8]:
			r(x+dx+j,y+1,2,1,0xffbaa7 if is_red else 0x9ceaff)
			px(x+dx+j,y+4,c)
	r(x+13,y+1,4,3,SILVER)
	r(x+13,y+1,4,1,ICE)
	r(x+3,y-1,24,1,GUN)

func mast(x:int,top:int):
	line(x,top,x-4,1,INK)
	line(x+1,top-3,x-3,1,METAL)
	r(x-2,top-2,6,2,INK)
	px(x-4,1,ICE)

func badge(cx:int,cy:int):
	disc(cx,cy,8,DARK_GOLD)
	disc(cx,cy,7,GOLD)
	disc(cx,cy,6,0x243454)
	for i in 6:
		var a:=Vector2.from_angle(i*PI/3+PI/2)
		var u:=a.rotated(.72)
		var v:=a.rotated(-.72)
		poly([cx+roundi(a.x*8),cy+roundi(a.y*8),cx+roundi(u.x*4),cy+roundi(u.y*4),cx+roundi(v.x*4),cy+roundi(v.y*4)],GOLD)
	disc(cx,cy,3,LIGHT_GOLD)
	disc(cx,cy,2,GLASS)
	px(cx,cy-1,SHINE)
	px(cx,cy,ICE)

const LIGHT_GOLD:=0xf9ecb3

func light_cluster(x:int,y:int,front:bool):
	var lamp:=WHITE if front else RED
	r(x,y,13,6,INK)
	r(x+1,y+1,11,3,0xe3d3ab if front else 0x962c3a)
	r(x+2,y+1,9,2,lamp)
	r(x+1,y+4,9,1,0x96b4c6 if front else 0xe0394a)
	r(x+1,y+1,2,3,AMBER)
	r(x+4,y+1,2,1,WHITE if front else 0xffbda5)

func pushbar(x:int,y:int):
	line(x-5,y+7,x+5,y+7,INK)
	line(x-8,y+20,x+5,y+20,BLACK)
	r(x+3,y,5,23,INK)
	r(x+4,y+1,2,21,GUN)
	r(x+6,y+4,2,8,RUBBER)
	r(x+6,y+14,2,5,GROOVE)
	r(x+5,y+1,2,1,SILVER)
	bolt(x+4,y+7)
	bolt(x+4,y+17)
func patrol(i:int):
	var sedan:=i==0
	var explorer:=i==1
	var tahoe:=i==2
	var durango:=i==3
	var a:int=[44,45,47,44][i]
	var b:int=[174,182,191,181][i]
	var rad:int=[16,18,19,17][i]
	var waist:int=[42,42,46,41][i]
	var door_l:int=[56,57,59,56][i]
	var door_r:int=[157,162,169,162][i]
	var pillar:int=[102,106,112,106][i]
	var roof:int=[19,18,19,18][i]
	var sill:=h-int(rad*.6)
	var toe:=w-10
	paint=[0x293343,0x222b3c,0x929ead,0x384359][i]
	shade=[0x181f30,0x141c2d,0x4a5869,0x242e44][i]
	accent=[0x4b5a70,0x434f63,0xbac4cc,0x57697e][i]
	gleam=[0x92a5ba,0x899ba7,0xe0e8ea,0x8495a7][i]
	var shape:Array
	match i:
		0: shape=[6,43,18,40,38,38,62,26,77,21,87,19,122,19,138,22,163,38,189,41,204,44,215,49,216,56,218,61,217,71,210,76,197,77,39,77,11,72,4,67,4,53]
		1: shape=[4,47,13,20,27,18,129,18,143,21,165,38,202,40,214,43,223,49,224,62,227,67,225,79,202,85,34,85,9,80,4,76]
		2: shape=[4,74,4,37,9,21,22,19,140,19,150,23,171,42,220,42,232,46,238,51,239,79,231,89,206,92,28,92,6,85]
		3: shape=[4,46,15,22,31,18,126,18,136,20,162,37,195,39,215,44,221,51,222,60,224,66,221,78,207,82,35,82,12,78,4,73]
	poly(shape,paint,INK)
	# Edge-lit roof, rear pillar and reflection along the hood.
	var first:int=shape[0] if not tahoe else 4
	if sedan:
		path([6,44,19,41,39,39,63,27,79,22,87,20,123,20,137,23,162,39,189,42,204,45,214,49],gleam)
		path([18,42,38,41,63,29,78,24],accent)
		r(86,21,35,1,ICE)
		window(79,25,99,40,51,99)
		window(106,25,130,40,106,154)
		mast(66,26)
		r(8,40,24,2,INK)
		r(9,39,16,1,accent)
	else:
		var front:=door_r+5
		var tail:=10 if tahoe else (16 if durango else 14)
		var curb:=23 if tahoe else (21 if explorer else 22)
		path([first+1,45,tail,roof+3,31,roof+1,pillar+20,roof+1,pillar+32,roof+3,front,waist-3,toe-12,waist+1],gleam)
		r(28,roof+2,pillar-6,1,accent)
		r(25,roof-3,63,3,INK)
		r(27,roof-3,60,1,METAL)
		r(35,roof-1,44,1,paint)
		mast(47,roof-1)
		var rear_post:=door_l+5
		window(tail+3,roof+6,rear_post-4,waist-3,10,rear_post-7)
		window(rear_post+1,roof+6,pillar-4,waist-3,rear_post-2,pillar-3)
		window(pillar+3,roof+6,pillar+25,waist-3,pillar+3,door_r-4)
		r(5,curb-4,26,3,INK)
		r(8,curb-4,21,1,accent)
		if explorer:
			poly([54,22,67,22,63,40,51,40],INK)
			line(57,23,53,37,GUN)
		elif durango:
			r(9,waist-3,40,2,INK)
		if tahoe:
			r(172,waist-3,48,1,ICE)
			r(175,waist-2,50,1,accent)
	# Metallic lower panels and rocker molding.
	poly([5,waist+15,19,sill-15,toe-4,sill-15,toe,sill-11,toe-3,sill-4,b+17,sill-1,a-16,sill-1,6,sill-9],shade)
	r(8,waist+2,toe-14,1,accent)
	r(17,waist+3,toe-39,1,gleam)
	r(31,sill-2,b-a+23,4,BLACK)
	r(54,sill-3,b-66,1,GUN)
	r(64,sill-1,b-86,1,METAL)
	if not sedan:
		r(a+13,sill-1,b-a-26,3,INK)
		r(a+17,sill+2,b-a-34,1,GUN)
		r(a+21,sill,b-a-42,1,SILVER if tahoe else METAL)
	# Door paint breaks and belt lines.
	var door_color:int=[0xdadfe1,0xe2e1db,0xbac7d2,0x29364a][i]
	var door_low:int=[0x9faab6,0xa4afb2,0x435570,0x182133][i]
	poly([door_l,waist,pillar,waist+1,door_r,waist,door_r-1,sill-5,door_l+7,sill-5],door_color,INK)
	poly([door_l+5,sill-11,door_r-2,sill-10,door_r-2,sill-5,door_l+7,sill-5],door_low)
	r(door_l+2,waist+1,door_r-door_l-3,1,accent if durango else WHITE)
	line(pillar,waist+1,pillar-1,sill-6,shade if durango else METAL)
	r(pillar+2,waist+2,1,5,accent if durango else WHITE)
	line(door_l+6,sill-5,door_r-1,sill-5,INK)
	if tahoe:
		poly([12,waist+3,60,waist+7,163,waist+7,211,waist+3,182,sill-8,64,sill-8],0x253c5d)
		path([13,waist+3,60,waist+7,163,waist+7,211,waist+3],GOLD)
		r(64,sill-8,103,2,0x517db0)
	elif durango:
		poly([16,waist+2,44,waist+3,70,sill-10,156,sill-10,198,waist+4,213,waist+5,157,sill-7,68,sill-7],0xb59a58)
		path([48,waist+5,75,sill-12,153,sill-12,186,waist+6],GOLD)
	else:
		r(door_l+7,sill-9,door_r-door_l-9,2,0x273a5a)
		r(door_l+7,sill-10,door_r-door_l-9,1,GOLD)
		if explorer:
			poly([24,waist+6,53,waist+6,89,sill-10,65,sill-10],0x536986)
			path([34,waist+6,54,waist+6,89,sill-11,147,sill-11],GOLD)
	for x in [door_l+7,pillar+6]:
		bevel(x,waist+3,11,3,GUN,gleam,INK)
		r(x+2,waist+3,6,1,BLACK)
	if tahoe:
		for x in [14,18,22]: r(x,waist-20,2,12,INK)
		r(9,waist-17,5,21,0xaf3e44)
		r(10,waist-14,1,14,RED)
	elif explorer:
		r(6,waist-12,4,19,0x9d2a42)
		r(6,waist-11,2,13,RED)
		r(7,waist-5,2,2,ICE)
	elif durango:
		r(5,waist+1,21,3,0x75283d)
		r(7,waist+1,18,1,RED)
	# Quarter panels, handles, side mirror, spotlight and bumper.
	light_cluster(5,waist+4,false)
	light_cluster(toe-15,waist+5,true)
	r(toe-6,waist+11,5,8,INK)
	r(toe-13,sill-13,10,4,BLACK)
	r(toe-11,sill-12,5,1,ICE)
	r(toe-5,waist+8,4,2,METAL)
	r(4,sill-12,12,5,INK)
	r(5,sill-11,9,1,GUN)
	r(7,sill-12,6,1,AMBER)
	r(door_r+1,waist+6,6,2,GOLD)
	if not sedan: r(toe-9,waist+10,2,3,AMBER)
	bevel(door_r-13,waist-6,13,7,RUBBER,METAL,INK)
	r(door_r-11,waist-5,7,2,GUN)
	r(door_r-9,waist,8,2,INK)
	disc(door_r-3,waist-8,4,INK)
	disc(door_r-3,waist-8,3,METAL)
	disc(door_r-2,waist-8,2,GLASS)
	px(door_r-2,waist-9,WHITE)
	pushbar(w-9,waist+7)
	wheel(a,rad)
	wheel(b,rad)
	bar()

func patrol_markings(i:int):
	var y:int=[51,52,57,50][i]
	var x:int=[79,83,87,81][i]
	var color_text:int=[0x132539,0x17293f,0xecefe9,0xe1c67f][i]
	glyphs(x,y,"POLICE",color_text,2,true,true)
	badge(x-10 if i!=1 else x-9,y+6)
	glyphs(22,[46,46,48,44][i],["27","64","31","85"][i],WHITE)
func swat():
	paint=0x3a4b53
	accent=0x657783
	shade=0x243340
	gleam=0x9babb0
	mast(38,37)
	mast(151,37)
	r(23,29,34,3,INK)
	r(27,29,25,1,accent)
	r(25,32,3,8,INK)
	r(52,32,3,8,INK)
	bevel(83,21,44,18,shade,accent,INK)
	bevel(90,16,30,6,paint,accent,INK)
	r(87,25,36,9,INK)
	for x in [89,101,113]:
		bevel(x,26,9,6,TINT,BLUE,GLASS)
		bolt(x,34)
	# Armored van cabin and engine slab.
	poly([8,41,19,37,202,37,212,41,230,72,266,78,276,87,278,114,259,118,34,119,9,112],paint,INK)
	poly([17,83,205,83,198,111,22,111],shade,INK)
	r(12,42,196,2,accent)
	r(18,38,183,1,gleam)
	r(16,45,137,31,shade)
	r(154,45,3,56,GUN)
	r(12,77,141,1,accent)
	r(16,79,135,1,GROOVE)
	r(101,40,69,1,accent)
	r(18,94,53,6,GUN)
	for x in [21,62,103]:
		bevel(x,48,35,26,paint,accent,INK)
		window(x+7,53,x+29,65,x+7,x+29,true)
		r(x+9,68,16,3,INK)
		bolt(x+2,50)
		bolt(x+30,50)
		bolt(x+2,69)
	bevel(143,45,9,27,paint,accent,INK)
	for y in range(48,70,3): r(145,y,5,1,INK)
	poly([159,46,205,46,219,75,207,104,158,104],paint,INK)
	window(165,51,200,70,165,209,true)
	window(206,47,211,67,215,224,true)
	r(171,58,2,13,INK)
	bevel(164,76,11,5,GROOVE,accent,BLACK)
	bevel(162,88,32,11,shade,accent,BLACK)
	r(7,44,6,67,INK)
	for y in range(49,110,9): r(7,y,9,2,METAL)
	badge(185,81)
	path([225,73,264,79,274,87],gleam)
	path([246,81,265,83,274,90],accent)
	bevel(253,89,21,14,shade,accent,BLACK)
	light_cluster(259,91,true)
	light_cluster(14,83,false)
	r(250,101,37,10,INK)
	r(255,102,32,2,METAL)
	r(17,106,185,12,BLACK)
	r(79,112,120,3,GUN)
	r(87,117,110,3,METAL)
	r(87,118,110,4,GROOVE)
	r(88,118,106,1,accent)
	for x in range(92,194,7): bolt(x,119)
	for x in range(23,211,9):
		bolt(x,40)
		bolt(x,75)
	for x in range(19,142,9): bolt(x,80)
	for y in range(47,100,9): bolt(154,y)
	# Armored fenders with bolt-on edges.
	for x in [55,229]:
		poly([x-36,108,x-29,89,x-15,82,x+18,82,x+32,94,x+36,109],shade,INK)
		path([x-36,106,x-28,89,x-14,83,x+18,83,x+32,95,x+35,108],gleam)
		for off in [-18,-7,7,18]: bolt(x+off,85)
		wheel(x,26,true)
	for y in [80,86,92]: r(128,y,10,1,GUN)
	pushbar(283,87)
	r(281,101,3,19,INK)
	r(266,115,18,3,INK)
	r(216,61,17,2,INK)
	bevel(228,58,8,14,shade,accent,INK)
	disc(173,35,4,INK)
	disc(173,35,3,SILVER)
	bar()

func _initialize():
	atlas=Image.create_empty(592,545,false,Image.FORMAT_RGBA8)
	for i in 5:
		id=V.Fleet.ROAD[i+4]
		var rect:Rect2=V.PATROL[id]
		w=int(rect.size.x)
		h=int(rect.size.y)
		art=Image.create_empty(w,h,false,Image.FORMAT_RGBA8)
		if i==4: swat()
		else: patrol(i)
		var unmarked:=art
		for dir in [1,-1]:
			mirror=dir<0
			art=unmarked.duplicate()
			if mirror: art.flip_x()
			if i==4:
				glyphs(88,87,"SWAT",ICE,2,true)
				glyphs(137,88,"12",GOLD)
				glyphs(161,90,"POLICE",SILVER)
			else:
				patrol_markings(i)
			atlas.blit_rect(art,Rect2i(0,0,w,h),Vector2i(V.region(id,dir).position))
	var err:=atlas.save_png("res://art/ground/Police_near.png")
	print("Police atlas ",atlas.get_size()," ",error_string(err))
	quit(err)
