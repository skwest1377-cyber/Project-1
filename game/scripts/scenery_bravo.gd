extends RefCounted
## Bravo. All art is built once per sector and submitted to Stage's shared
## repeating meshes. Scrolling never allocates scenery or loads textures.

const Traffic=preload("res://scripts/traffic_bravo.gd")
const W := 1280
# Zenith, cloud shelf, horizon, ink, building, sunlit edge, sign, sun.
const PALETTES := [
	[0x331e50,0xb84c61,0xff9959,0x211d37,0x62344d,0xce6b59,0x8dd9bf,0xffdd88],
	[0x090d30,0x25215a,0xb1417a,0x120e2f,0x382053,0x944d86,0x6ff7eb,0xff6498],
	[0x475878,0xe48657,0xffd78b,0x422538,0x914744,0xf38a4f,0xffda85,0xfff4b7],
	[0x12629e,0x74b7cb,0xffe7a7,0x152c44,0x485b69,0x9fa394,0xf46f3c,0xfff9ce],
	[0x172a45,0x52667a,0xf4ce86,0x202639,0x565352,0xbe8149,0xf2bd61,0xffe8a4],
	[0x091733,0x233763,0x7392ac,0x101b35,0x29375b,0x5d829c,0x84eaff,0xd7feff],
	[0x344964,0x90a2ab,0xffca99,0x182b3b,0x445163,0xbb7b62,0xffbd67,0xffe2a2],
	[0x50497a,0xe17c7b,0xffcf89,0x1e2036,0x604859,0xb9786e,0xabdbbb,0xffedaf],
	[0x1e3359,0x547595,0x78d4ce,0x162444,0x38546e,0xf493a5,0x75fbea,0xd8fdff],
	[0x120f2a,0x4b2546,0xdb5247,0x18112a,0x4c2e47,0xa56b63,0xf24f4d,0xff9e65],
	[0x150d2b,0x731838,0xf65537,0x100d21,0x351930,0xb1454a,0xff7b43,0xffce5d]
]
const FONT := {
	"A":"25755","B":"65656","C":"34443","D":"65556","E":"74647",
	"F":"74644","G":"34553","H":"55755","I":"72227","J":"11152",
	"K":"55655","L":"44447","M":"57755","N":"57555","O":"25552",
	"P":"65644","Q":"25573","R":"65655","S":"34216","T":"72222",
	"U":"55557","V":"55552","W":"55775","X":"55255","Y":"55222","Z":"71247",
	"0":"75557","1":"26227","2":"71247","3":"71317","4":"55711","5":"74617",
	"6":"74757","7":"71122","8":"75757","9":"75717"," ":"00000","-":"00700"
}
var s
var z:int
var rng:=RandomNumberGenerator.new()
var zen:int
var sky:int
var mist:int
var ink:int
var mid:int
var lit:int
var accent:int
var sun:int
var night:bool

func build(stage,sector:int) -> void:
	s=stage
	z=sector
	rng.seed=73154+z*7919
	var p:Array=PALETTES[z-4]
	zen=p[0]; sky=p[1]; mist=p[2]; ink=p[3]; mid=p[4]; lit=p[5]; accent=p[6]; sun=p[7]
	night=z in [5,9,13,14]
	s._weather=["dust","dust","sand","dust","rain","snow","dust","dust","rain","ash","ash"][z-4]
	s._dust_color=[0xffbd73,0xf886c3,0xffc36e,0xfffae0,0xc6dbdb,0xd2eafb,0xffdaac,0xffe589,0xa3e2e5,0xff7543,0xff6d39][z-4]
	s._dust_count=[45,30,175,22,113,132,30,68,208,90,169][z-4]
	_sky()
	match z:
		4: _los_angeles()
		5: _vegas()
		6: _canyon()
		7: _houston()
		8: _kansas()
		9: _chicago()
		10: _louisville()
		11: _atlanta()
		12: _miami()
		13: _washington()
		14: _new_york()
	Traffic.new().build(s,z,p)
	_ground()

func mixc(a:int,b:int,t:float)->int: return s._mix(a,b,t)
func rr(a:int,b:int)->int: return rng.randi_range(a,b)
func rect(x:float,y:float,w:float,h:float,c:int,b:=-1)->void: s._rect(x,y,w,h,c,b)
func line(x:float,y:float,xx:float,yy:float,w:float,c:int)->void: s._line(x,y,xx,yy,w,c)
func disc(x:float,y:float,r:float,c:int,h:=-1.0)->void: s._disc(x,y,r,c,h)
func box(x:float,y:float,w:float,h:float,d:float,c:int,hi:int,lo:int)->void: s._box(x,y,w,h,d,c,hi,lo)
func q(x:float,y:float,u:float,v:float,j:float,k:float,m:float,n:float,c:int,b:=-1)->void: s._quad(x,y,u,v,j,k,m,n,c,b)
func bloom(x:float,y:float,r:float,c:int,p:float,a:=1.0)->void: s._bloom(x,y,r,c,p,a)
func flush(rate:float,speed:=0.0,bob:=0.0,glow:=false)->void: s._flush(rate,speed,bob,glow)

func text(x:int,y:int,message:String,scale:int,c:int,vertical:=false)->void:
	for i in message.length():
		var glyph:String=FONT.get(message[i],"00000")
		for j in 5:
			var bits:=int(glyph[j])
			for k in 3:
				if (bits & (4>>k))!=0:
					rect(x+k*scale,y+j*scale,scale,scale,c)
		if vertical: y+=6*scale
		else: x+=4*scale

func _sky() -> void:
	s._z=-13400
	rect(-2,-640,2060,621,0x07091a,zen)
	rect(-2,-19,2060,112,zen,sky)
	rect(-2,93,2060,96,sky,mist)
	rect(-2,189,2060,468,mist,ink)
	if night or z in [4,11]:
		for i in (217 if night else 48):
			var x:=rr(1,1050)
			var y:=rr(-148,96)
			rect(x,y,1,1,mixc(sky,sun,rng.randf_range(0.25,0.86)))
			if i%23==0:
				rect(x-2,y,5,1,sun)
				rect(x,y-2,1,5,sun)
	var sx:int=[488,582,222,579,529,464,469,570,206,416,392][z-4]
	var sy:int=[91,47,76,48,127,60,87,79,65,64,68][z-4]
	var radius:int=[52,22,37,28,33,25,27,39,23,48,56][z-4]
	if z<13:
		for n in range(5,0,-1):
			disc(sx,sy,radius+n*4,mixc(sky,sun,(0.22-n*0.036)*(0.45 if night else 1.0)))
		disc(sx,sy,radius,sun)
		if z==5:
			disc(sx-7,sy-5,radius-2,sky)
		elif z==4:
			for i in range(0,6):
				rect(sx-60,sy+i*8,120,1+i*0.65,mixc(sky,mist,i*0.09))
		elif z==9:
			for i in 9:
				disc(sx+rr(-13,13),sy+rr(-13,13),rr(2,6),0xbbe3eb)
	flush(0.0)
	for j in 2:
		s._z=-12900+j*440
		var storm:=z in [8,12,13,14]
		var shade:=mixc(zen,sky,0.24+j*0.19) if storm or night else mixc(mist,sun,0.23)
		var edge:=mixc(sky,mist,0.65) if storm or night else mixc(sun,mist,0.56)
		for i in (14 if storm else 11):
			var x:=rr(0,W-1)
			var y:=rr(-66,117)
			var h:=rr(7,22) if not storm else rr(28,66)
			var w:=rr(98,208)
			if absf(x-sx)<radius+72 and y>sy-18 and not storm: y=sy-34
			for k in 12:
				var u:=x+(k-6)*w/12.0
				var lift:=sin(k*PI/12.0)*h*rng.randf_range(0.54,1.18)
				var y0:=y+rr(-2,1)
				rect(u,y0-lift,w/12.0+2,lift,shade,edge)
				rect(u,y0,w/12.0+4,2,edge)
			rect(x+w*0.13,y+5,w*0.64,1,edge)
			rect(x-w*0.55,y-3,w*0.28,2,edge)
		flush(0.018+0.027*j,-2.1-j*3.0 if z!=8 else 5.0+j*6.0)
	s._z=-12180
	if z<13:
		bloom(sx,sy,radius*3,sun,0.15 if night or z==8 else 0.32)
		if not night:
			for k in [0,1,2]:
				s._shaft(sx+13*k,sy,-98-k*36,211,18+k*22,sun,0.13)
		flush(0.0,0.0,0.0,true)
	if z in [8,12,13,14]:
		s._z=-12000
		for x in [153,699,1020]:
			var a:float=x
			var b:float=rr(3,57)
			for j in 8:
				var u:=a+rr(-27,17)
				var v:=b+rr(9,22)
				var c:=mixc(sun,0xffffff,0.69) if z<=12 else sun
				line(a,b,u,v,1.8 if j<5 else 1,c)
				if j==2 or j==4:
					line(a,b,a+18,b+6,1,c)
					line(a+18,b+6,a+32,b+25,1,c)
				a=u
				b=v
		flush(0.051)

func ridge(base:int,amp:int,c:int,shade:int,rate:float)->void:
	var prev:=base
	for x in range(0,W,16):
		var y:=int(base+sin(x*0.021)*amp*0.6+sin(x*0.058)*amp*0.33+rr(-5,5))
		if x==W-16: y=base
		q(x,prev,x+16,y,x+16,266,x,266,c,shade)
		if y<prev: line(x,prev,x+16,y,1,mixc(c,mist,0.33))
		prev=y
	flush(rate)

func tower(x:int,y:int,w:int,h:int,c:int,windows:int,tier:=0)->void:
	var shade:=mixc(c,ink,0.46)
	var hi:=mixc(c,windows,0.18)
	var top:=y-h
	rect(x,top,w,h,c,shade)
	rect(x+w-7,top,7,h,shade)
	rect(x,top,2,h,hi,c)
	rect(x,top,w,2,hi)
	if tier%2==0:
		rect(x+4,top-5,w*0.5,5,c)
		rect(x+6,top-rr(12,29),1,26,c)
	if tier==2 and w>23:
		rect(x+5,top-20,w-10,20,c,shade)
		rect(x+10,top-29,w-20,10,c)
		rect(x+w/2,top-52,2,30,shade)
		rect(x+w/2,top-52,2,2,sun)
	if tier==3:
		for j in range(4,w-7,7): rect(x+j,top+3,2,h-4,hi,shade)
	else:
		for yy in range(top+5,y-4,7):
			if rr(0,9)==0: continue
			for xx in range(x+4,x+w-8,6):
				var bright:=rr(0,10)<(5 if night else 3)
				if not bright and tier==0: continue
				rect(xx,yy,4,2,mixc(c,windows,rng.randf_range(0.34,0.91)) if bright else shade)
	if tier==1:
		rect(x+2,top+1,w-4,2,windows)
		rect(x+w-4,top+4,1,h-9,windows)

func city(base:int,minimum:int,maximum:int,rate:float,fog:float)->void:
	var x:=0
	while x<W:
		var w:=rr(25,55)
		var h:=rr(minimum,maximum)
		var hue:=mixc(mid,ink,rng.randf_range(0,0.7))
		var c:=mixc(hue,mist,fog)
		var lights:=mixc(c,(sun if rr(0,1)==0 else accent),0.88 if night else 0.40)
		tower(x,base,w,h,c,lights,rr(0,3))
		x+=w-rr(2,8)
	flush(rate)

func water(y:int,c:int,b:int,reflections:bool) -> void:
	rect(0,y,W,267-y,c,b)
	for i in 322:
		var x:=rr(0,W-1)
		var yy:=rr(y+1,254)
		rect(x,yy,rr(2,34),1,mixc(c,b,rng.randf()))
	if reflections:
		for x in range(24,W,49):
			var hue:=accent if rr(0,2)==1 else sun
			for i in 11:
				rect(x+rr(-4,7),y+i*3,rr(2,16),1,mixc(c,hue,rng.randf_range(0.24,0.77)))
	flush(0.23)
	s._z+=100
	for i in 155:
		rect(rr(0,W-1),rr(y+1,254),rr(2,14),1,mixc(c,sun,0.48))
	flush(0.28,-7.0,0.8)

func palm(x:int,y:int,h:int,sign_:int,c:int)->void:
	var lean:=h*0.15*sign_
	var px:=x+lean
	var py:=y-h
	var hl:=mixc(c,lit,0.35)
	q(x-7,y,x+7,y,x+lean*0.33+5,y-h*0.55,x+lean*0.33-5,y-h*0.55,c)
	q(x+lean*0.33-5,y-h*0.55,x+lean*0.33+5,y-h*0.55,px+3,py,px-3,py,c)
	line(x+5,y,x+lean*0.33+4,y-h*0.55,2,hl)
	line(x+lean*0.33+4,y-h*0.55,px+2,py,1.4,hl)
	for i in 9:
		var side:=1 if i%2==0 else -1
		var length:=rr(34,76)*(0.56+h*0.0035)
		var lift:=rr(15,54)
		var fall:=rr(35,97)
		var old:=Vector2(px,py)
		var tint:=mixc(c,hl,0.18*i/2.0)
		for j in range(1,12):
			var t:=j/11.0
			var p:=Vector2(px+side*length*t,py-2.2*lift*t+fall*t*t)
			var w:=maxf(2,8.0*sin(PI*t))
			line(old.x,old.y,p.x,p.y,w,tint)
			if j<10:
				line(p.x,p.y,p.x+side*8,p.y+w+rr(2,9),3,tint)
			old=p
	disc(px,py+4,8,c)

func _tree(x:int,y:int,h:int,c:int,light:int)->void:
	rect(x-4,y-h,8,h,ink)
	for j in 7:
		var u:=x+rr(-26,26)
		var v:=y-h+rr(-6,19)
		line(x,y-h+45,u,v,3,ink)
		var w:=rr(12,27)
		disc(u,v,w,c,w*0.85)
		for k in 6:
			rect(u+rr(-w,12),v-rr(2,15),rr(5,13),rr(4,10),light,c)

func _lamp(x:int,y:int,h:int,side:int)->void:
	var u:=x+side*42
	var top:=y-h
	rect(x-3,top+11,6,h-11,ink)
	rect(x-5,y-18,10,18,mixc(ink,mid,0.5))
	line(x,top+13,x+side*12,top,5,ink)
	line(x+side*12,top,u,top,4,ink)
	rect(u-13,top-3,26,7,ink)
	rect(u-10,top+3,20,3,sun)
	rect(u-6,top+4,12,1,0xfffce7)

func _lamps() -> void:
	s._z=-2450
	for x in [52,676,1060]:
		_lamp(x,258,122,-1 if x==676 else 1)
	flush(0.81)
	s._z=-2350
	for x in [94,634,1102]:
		bloom(x,140,29,sun,0.34)
		s._shaft(x,139,0,125,14,sun,0.09)
	flush(0.81,0.0,0.0,true)

func _los_angeles()->void:
	s._z=-11100
	ridge(162,42,0xa85659,0x6f4156,0.072)
	s._z=-10500
	city(215,21,85,0.125,0.26)
	s._z=-9200
	for i in [0,685]:
		for j in 8:
			var x:int=i+18+j*42
			tower(x,220,rr(32,50),rr(48,132),mixc(mid,ink,rng.randf()),0xe59166,rr(0,3))
		tower(i+124,224,53,160,0x59324d,0xdc8059,2)
		tower(i+201,219,45,185,0x4f304d,0xcc7964,3)
		disc(i+223,33,21,0x60334b,5)
		rect(i+214,17,17,17,0x784258)
		rect(i+222,6,2,14,0x4b344c)
		for j in 4:
			rect(i+205,47+j*8,34,2,0xe19063)
		var m:int=i+377
		q(m-106,212,m+91,136,m+192,132,m+290,222,0x60344b,0x38263f)
		q(m+72,145,m+227,132,m+330,230,m-12,229,0x5c344a,0x38263f)
		for k in 52:
			rect(m+rr(56,195),rr(132,149),rr(7,20),rr(4,12),0x60384a)
		for k in 19: rect(m+66+k*8,125,1,14,ink)
		text(m+69,117,"HOLLYWOOD",4,0xf9c890)
	flush(0.195)
	s._z=-7500
	for x in range(0,W,128):
		var y:=int(173+sin(x*TAU/W)*13)
		var end:=int(173+sin((x+128)*TAU/W)*13)
		q(x,y,x+128,end,x+128,end+18,x,y+18,0x4a3145,ink)
		line(x,y,x+128,end,2,0xee8d61)
		line(x,y-6,x+128,end-6,2,0x553649)
		for i in 7: rect(x+i*18,lerpf(y,end,i/7.0)-6,2,6,0x553649)
		rect(x+42,y+15,16,95,ink)
		q(x+19,y+13,x+84,y+13,x+57,y+36,x+42,y+36,0x29203c)
	rect(0,226,W,38,0x34213c)
	flush(0.39)
	s._z=-5860
	for x in [298,1014]:
		rect(x-6,114,6,145,ink)
		rect(x-8,117,133,4,ink)
		rect(x-8,145,133,5,ink)
		box(x+6,108,113,47,12,0x265d63,0x719185,ink)
		rect(x+8,110,109,2,0xc3dfb9)
		rect(x+8,150,109,2,0xc3dfb9)
		text(x+15,119,"WEST",3,0xc3dfb9)
		text(x+16,137,"SUNSET",2,0xc3dfb9)
		line(x+88,142,x+103,121,4,0xc3dfb9)
		rect(x+92,120,14,3,0xc3dfb9)
		rect(x+103,120,3,13,0xc3dfb9)
	flush(0.59)
	s._z=-4000
	for x in [47,121,587,692,875,1154]:
		palm(x,265,rr(126,205),1 if x%2 else -1,ink)
	flush(0.72)

func _vegas()->void:
	s._z=-11100
	ridge(173,39,0x512456,0x301b4b,0.062)
	s._z=-10000
	city(230,37,118,0.21,0.08)
	s._z=-8600
	for x in [472,1080]:
		q(x-18,224,x-6,64,x+6,64,x+16,224,0x68405f,mid)
		line(x-5,74,x-12,192,2,0xf7969b)
		rect(x-2,-2,4,44,0x956699)
		rect(x-1,-2,2,6,0xff7698)
		for i in 5:
			var w:=18+i*6 if i<3 else 30-(i-2)*10
			rect(x-w,37+i*6,w*2,6,0x291a47)
			rect(x-w,37+i*6,w*2,2,accent if i%2 else sun)
		disc(x+117,136,67,0x281a40)
		for i in 15:
			var yy:=i*8-56
			var w:=sqrt(67*67-yy*yy)
			rect(x+117-w,136+yy,2*w,3,mixc(sun,accent,i/14.0))
	flush(0.30)
	s._z=-8200
	for x in [472,1080]:
		for i in 4:
			s._shaft(x+48,120,60+i*32,-230,9,accent,0.21)
	flush(0.30,0.0,0.0,true)
	s._z=-6300
	for x in [18,654,868]:
		box(x,74,166,184,30,0x2b1c49,0xff6385,ink)
		rect(x+3,77,158,4,sun)
		for i in range(10,161,12):
			rect(x+i,84,3,150,0x733b73)
			rect(x+i,86,2,113,accent if i%5==0 else 0xbe4582)
		rect(x+42,60,90,31,ink)
		text(x+53,66,"LUCKY",3,sun)
		rect(x+31,151,119,46,0x211633)
		text(x+43,159,"PALACE",4,0xffdf89)
		rect(x+34,186,112,3,accent)
		box(x+3,49,34,151,10,0x6e2252,0xff5598,ink)
		rect(x+5,54,30,142,0x271537)
		text(x+15,55,"CASINO",4,0xff6a8a,true)
		for j in 20:
			rect(x+5,55+j*7,2,2,0xffdf89)
			rect(x+33,55+j*7,2,2,0xffdf89)
	rect(0,217,W,55,0x1d1531,ink)
	flush(0.44)
	s._z=-4850
	for x in [318,1139]:
		rect(x-42,124,12,128,0x233950)
		rect(x+31,124,12,128,0x233950)
		rect(x-38,131,2,113,accent)
		rect(x+39,131,2,113,accent)
		for j in 4:
			var w:=129-j*4
			var h:=62-j*3
			q(x-w,111,x,111-h,x+w,111,x,111+h,[0x301739,0xff598f,0xffd177,0x153b54][j])
		for i in range(-8,9):
			for dy in [-1,1]:
				rect(x+i*14-1,110+dy*(56-absi(i)*6.6),3,3,0xfff7c2)
		text(x-62,89,"LAS VEGAS",4,0xffdc86)
		text(x-45,116,"NEVADA",4,0xff7997)
		text(x-15,139,"777",3,accent)
		for i in 8:
			var arm:=Vector2.from_angle(i*PI*0.25)*(35 if i%2==0 else 18)
			line(x,51,x+arm.x,51+arm.y,4,sun)
		disc(x,51,10,0xffd572)
		disc(x,51,6,0xfff5a5)
	flush(0.56)
	s._z=-4200
	for x in [318,1139]:
		bloom(x,51,70,sun,0.43)
		bloom(x,114,123,0xff4174,0.16,0.64)
	flush(0.56,0,0,true)
	s._z=-3600
	for x in [20,527,673,865,1240]: palm(x,255,rr(59,102),1,ink)
	flush(0.73)

func _mesa(x:int,y:int,w:int,h:int,base:int,shadow:int)->void:
	q(x,y,x+w,y,x+w*1.2,y+h,x-w*0.18,y+h,base,shadow)
	q(x+w*0.67,y,x+w,y,x+w*1.2,y+h,x+w*0.56,y+h,mixc(base,shadow,0.5),shadow)
	for i in range(1,12):
		var u:=x+w*i/13.0
		var height:=rr(0,16)
		rect(u-4,y-height,w/12.0+5,height+7,base)
		rect(u-4,y-height,w/12.0+4,2,mixc(base,sun,0.31))
		rect(u,y+2,rr(2,8),rr(12,41),mixc(base,shadow,0.45),base)
	for j in range(12,h,12):
		var side:=j*0.18
		rect(x-side-3,y+j,w+2*side+7,rr(2,6),mixc(base,shadow,rng.randf_range(0.19,0.79)))
		rect(x-side-4,y+j,w*0.55+side,2,mixc(lit,base,0.36))
		rect(x+rr(0,w-4),y+j,2,rr(2,12),shadow)
	for i in 6:
		var u:=x+rr(0,w)
		q(u,y+h-rr(9,43),u+23,y+h-18,u+34,y+h,u-31,y+h,mixc(base,shadow,0.5),shadow)

func _cactus(x:int,y:int,h:int)->void:
	var c:=0x293b37
	rect(x-6,y-h,12,h,c)
	rect(x-4,y-h-3,8,4,c)
	rect(x-3,y-h,2,h,0x8c7651)
	for sign_ in [-1,1]:
		var v:float=y-h*0.58+7*sign_
		rect(x+sign_*17-4,v-24,8,31,c)
		line(x,v+10,x+sign_*16,v+5,9,c)
		rect(x+sign_*17-2,v-24,2,22,0x777750)
		rect(x+sign_*17-1,v-27,4,4,0xe06c4a)

func _canyon()->void:
	s._z=-11100
	ridge(139,49,0xdd7954,0x994b48,0.065)
	s._z=-10500
	for x in [27,263,423,714,945,1136]:
		var h:=rr(58,142)
		_mesa(x,212-h,rr(77,153),h,0xc96a47,0x934446)
	flush(0.15)
	s._z=-9280
	rect(0,195,W,90,0xd0744c,0x823d43)
	for x in [38,484,857,1165]:
		_mesa(x,67,60,160,0xa64f43,0x542b39)
		_mesa(x+52,126,94,112,0xbc6245,mid)
		_mesa(x-32,95,45,109,0xa04c43,0x6b3140)
	flush(0.29)
	s._z=-7600
	for x in [181,877]:
		for i in 23:
			var w:=rr(13,47)+i*3
			var u:float=x+cos(i*0.42)*9
			rect(u-w,219-i*5,w*1.5,1,mixc(0xef9b59,sun,rng.randf_range(0,0.6)))
			rect(u+w,220-i*5,w*0.48,1,sun)
	flush(0.35,-16,4)
	s._z=-6200
	for x in [51,387,806,1118]:
		var span:=65
		_mesa(x,165,65,103,0x9d4843,0x55273b)
		if x==387 or x==1118:
			_mesa(x+196,154,span,124,0x9d4843,0x55273b)
			for i in 15:
				var a:=PI*(1.0+i/15.0)
				var b:=PI*(1.0+(i+1)/15.0)
				var u:float=x+127+cos(a)*112
				var v:float=x+127+cos(b)*112
				var yy:=189+sin(a)*82+rr(-4,3)
				var t:=189+sin(b)*82
				q(u,yy,v,t,v,189+sin(b)*54,u,189+sin(a)*54,0xca7148,0x763342)
				line(u,yy,v,t,3,0xe98a51)
	flush(0.47)
	s._z=-4800
	for x in range(0,W,80):
		q(x-22,264,x+23,rr(222,241),x+57,rr(232,254),x+102,268,0x934441,ink)
	for x in [89,320,689,790,989,1203]: _cactus(x,262,rr(49,102))
	flush(0.72)

func _houston()->void:
	s._z=-10800
	city(224,16,78,0.13,0.48)
	s._z=-9400
	rect(0,206,W,64,0xa9a279,0x526462)
	for cx in [46,548,918,1203]:
		var x:int=cx
		q(x-17,222,x-4,145,x+4,145,x+17,222,0x52657a,ink)
		line(x,139,x+28,105,2,mid)
		line(x-33,101,x+28,105,1,mid)
		line(x+44,156,x+28,105,1,mid)
		for i in 14:
			var k:=i/14.0
			var j:=(i+1)/14.0
			var u:=x-33+77*k
			var v:=x-33+77*j
			var a:=101+k*55
			var b:=101+j*55
			q(u,a,v,b,v,b+sin(j*PI)*24,u,a+sin(k*PI)*24,0xfff6d9,0x839198)
			line(u,a,v,b,2,0xeef7e9)
		disc(x+28,105,4,0xe77d50)
	flush(0.23)
	s._z=-7950
	for x in [298,914]:
		# Outdoor spaceflight exhibit, segmented paint and a lattice gantry.
		rect(x+52,14,31,211,0x92574d)
		for y in range(20,210,17):
			rect(x+49,y,36,3,0xff8343)
			line(x+51,y,x+81,y+17,3,mid)
			line(x+81,y,x+51,y+17,2,0xff9558)
		rect(x+48,13,5,211,0xf78b46)
		rect(x+80,13,5,211,0x8b4540)
		rect(x+49,13,36,5,0xeec994)
		for y in [32,85,154]:
			rect(x+4,y,62,6,0x954738)
			rect(x+4,y,62,2,0xffb35f)
			line(x+34,y+4,x+50,y+22,3,mid)
		for i in [-1,1]:
			var u:int=x+i*21
			rect(u-10,104,20,116,0xb9c8c7,0x818e93)
			rect(u-9,108,7,94,0xfff6da)
			q(u-10,104,u-2,69,u+2,69,u+10,104,0xf7f2d6,0xc0c9c4)
			rect(u-10,178,20,8,mid)
		rect(x-16,61,32,153,0x99a6ae,0x617385)
		rect(x-16,61,20,153,0xfff9df,0xe2dfcb)
		rect(x-7,61,8,153,0xffffff)
		q(x-16,61,x-5,23,x+5,23,x+16,61,0xfff9df,0xd1d0bc)
		q(x-6,24,x-2,4,x+2,4,x+6,24,0xe06440,0xff9e55)
		rect(x-16,69,32,10,0x233245)
		rect(x-10,69,9,10,0xf8fcf5)
		rect(x+6,69,6,10,0xbde1e3)
		rect(x-16,88,32,3,0x43505e)
		rect(x-16,154,32,5,mid)
		rect(x-16,180,32,12,0x1c273d)
		rect(x-9,180,10,12,0xf6e8d3)
		text(x-9,95,"USA",3,0x253859,true)
		box(x-63,211,166,30,16,mid,0xd2caae,ink)
	flush(0.31)
	s._z=-6150
	for x in [4,414,615,1028]:
		var h:=rr(42,90)
		box(x,244-h,182,h,26,0x707d81,0xffdfaa,ink)
		for j in range(0,182,12): rect(x+j,245-h,1,h,0x535f6e)
		rect(x-3,240-h,188,9,0xcbbfa3)
		rect(x,250-h,182,6,0xa14d37)
		rect(x+4,260-h,174,14,ink)
		for j in range(9,172,13): rect(x+j,262-h,10,8,0x708d93,mid)
		if h>58:
			rect(x+19,281-h,110,22,0x21324c)
			text(x+25,287-h,"SPACE CENTER",2,0xffeabd)
	flush(0.52)
	s._z=-3760
	for x in range(0,W,64):
		rect(x,222,4,37,ink)
		line(x,223,x+64,223,2,mid)
		line(x,233,x+64,233,1,mid)
		line(x,246,x+64,246,1,mid)
	flush(0.68)

func _barn(x:int,y:int,w:int)->void:
	var h:=w*0.54
	var roof:=y-h
	box(x,roof,w,h,17,0x953f37,0xefaf6b,ink)
	for i in range(3,w,8):
		rect(x+i,roof,1,h,0x653339)
	q(x-6,roof,x+w*0.5,roof-40,x+w*0.5+1,roof-40,x+w+6,roof,0xb55446,0x75403b)
	line(x-6,roof,x+w*0.5,roof-40,7,ink)
	line(x+w*0.5,roof-40,x+w+7,roof,7,ink)
	line(x-8,roof-2,x+w*0.5,roof-42,2,0xffcc7b)
	rect(x+w*0.5-8,roof-21,16,16,0xe0c696)
	rect(x+w*0.5-5,roof-18,10,10,ink)
	rect(x+w*0.5-23,roof+9,46,h-9,0x4a2830)
	for i in [-23,0,23]: rect(x+w*0.5+i,roof+7,3,h-7,0xe6b67a)
	rect(x+w*0.5-23,roof+6,49,4,0xe6b67a)
	line(x+w*0.5-23,roof+7,x+w*0.5+23,y,3,0xd5aa7b)
	line(x+w*0.5+23,roof+7,x+w*0.5-23,y,3,0xd5aa7b)

func _kansas()->void:
	s._z=-10900
	ridge(181,11,0x807952,0x52544f,0.08)
	s._z=-9800
	for x in range(0,W,155):
		var h:=rr(87,141)
		q(x-4,210,x+4,210,x+1,210-h,x-1,210-h,0xcec6aa,mid)
		for i in 3:
			var a:=Vector2.from_angle(x*0.043+i*TAU/3)
			var p:=Vector2(x,210-h)
			var b:=p+a*48
			var c:=p+a*12+a.orthogonal()*4
			q(p.x,p.y,b.x,b.y,b.x,b.y+1,c.x,c.y,0xe8d5b3,0xc29e75)
		disc(x,210-h,4,0xffe6bc)
	rect(0,184,W,78,0xb79457,0x715440)
	flush(0.18)
	s._z=-8010
	for x in [121,798]:
		for i in 3:
			var u:int=x+44*i
			var top:=90+12*i
			rect(u,top,47,211-top,0xa69682,0x5c5a57)
			rect(u,top,7,211-top,0x5b5e5e)
			rect(u+31,top,11,211-top,0xd0b789,0x85725d)
			for yy in range(top+4,209,9):
				rect(u,yy,47,2,0x595354)
				rect(u+8,yy+1,28,1,0xc7ad79)
			q(u-4,top,u+21,top-24,u+29,top-24,u+51,top,mid,0x9a815c)
			line(u+29,top-24,u+51,top,3,sun)
			rect(u+21,top-29,8,7,ink)
		rect(x-2,58,146,6,ink)
		rect(x-2,58,145,1,sun)
		for j in [22,71,113]: rect(x+j,62,4,34,mid)
		_barn(x+107,219,119)
	flush(0.32)
	s._z=-6900
	for x in range(0,W,15):
		var y:=rr(182,197)
		rect(x,y,17,74,0xdbab56,0x88503b)
		for i in 4:
			rect(x+i*4,y-rr(1,9),2,10,0xffcf6a)
	flush(0.51)
	s._z=-4900
	for x in range(0,W,5):
		var h:=rr(15,41)+int(sin(x*0.031)*6)
		var c:=0xe8b74d if rr(0,2) else 0xae7339
		line(x,261,x+9,257-h,2,c)
		line(x+7,263-h,x+11,251-h,4,c)
		rect(x+8,253-h,3,3,0xffdf80)
	flush(0.72,0,1.3)
	s._z=-3650
	for x in range(0,W,80):
		rect(x,210,7,53,ink)
		rect(x+4,211,2,50,lit)
		for i in [217,238]:
			rect(x,i,81,8,0x493636)
			rect(x,i,80,2,0xa97146)
	flush(0.84)

func _chicago()->void:
	s._z=-11000
	city(197,49,142,0.093,0.24)
	s._z=-9400
	for x in [202,878]:
		for dx in [-97,88]:
			tower(x+dx,215,61,rr(101,147),0x233352,accent,1)
		tower(x-37,214,76,169,0x141c36,0x84c8df,0)
		tower(x-20,214,53,196,0x172340,0xffc695,0)
		tower(x-13,214,28,217,0x1d2846,0x6c9bad,0)
		for j in [0,13]:
			rect(x+j,-34,2,32,0x849bb5)
			rect(x+j,-35,2,2,0xff634b)
		for j in range(-38,38,15):
			rect(x+j,55,2,133,0x36435e)
		rect(x+111,114,87,97,mid)
		for i in 14:
			disc(x+154,111+i*7,46,0x17223d,7)
			disc(x+154,108+i*7,46,0x51647e,5)
			for j in 7:
				rect(x+120+j*10,108+i*7,6,2,0xabbbcf if rr(0,2)==0 else mid)
	flush(0.195)
	s._z=-8140
	water(183,0x356381,0x172842,true)
	s._z=-6630
	# Steel viaduct with a separate, constantly passing local train.
	for x in range(0,W,160):
		rect(x,174,160,20,ink)
		rect(x,176,160,2,lit)
		for i in 6:
			var xx:=x+i*26
			line(xx,190,xx+14,179,2,mid)
			line(xx+14,179,xx+26,191,2,mid)
		rect(x+35,194,16,72,ink)
		rect(x+38,194,2,68,lit)
		line(x+40,224,x+10,189,6,ink)
		line(x+40,224,x+88,189,6,ink)
	flush(0.41)
	s._z=-5530
	for x in range(40,869,143):
		box(x,131,139,40,8,0x56738d,0x97c5d0,0x172238)
		rect(x+1,136,138,19,0x11213a)
		for j in 9:
			rect(x+4+j*15,139,11,12,0xffdda0 if rr(0,3) else 0x7e8689,0xc07861)
			if j%3==1: rect(x+10+j*15,141,5,10,0x474050)
		rect(x+1,157,137,4,0x9c4358)
		for j in [9,93]:
			rect(x+j,167,37,6,ink)
	rect(891,140,5,8,0xffeec0)
	rect(891,149,4,5,0xffeec0)
	flush(0.41,-72)
	s._z=-4970
	bloom(894,146,33,0xffcf84,0.57)
	flush(0.41,-72,0,true)
	s._z=-3900
	for x in range(0,W,64):
		rect(x,223,5,38,ink)
		rect(x,223,64,3,lit)
		rect(x,227,64,3,ink)
		for i in range(7,64,8): rect(x+i,230,2,33,ink)
	flush(0.68)
	_lamps()

func _brick(x:int,y:int,w:int,h:int,tone:int)->void:
	var top:=y-h
	box(x,top,w,h,19,tone,mixc(tone,sun,0.5),ink)
	for i in range(h):
		var u:=x+rr(4,w-14)
		var v:=top+rr(2,h-2)
		rect(u,v,rr(6,11),2,mixc(tone,ink,rng.randf_range(0.1,0.37)))
	for u in range(x+9,x+w-19,28):
		for v in range(top+12,y-22,32):
			rect(u-2,v-2,20,26,0x442e37)
			rect(u,v,16,21,ink)
			for j in 2:
				rect(u+2+j*7,v+2,5,16,0xf1b268 if rr(0,3)==0 else 0x405363,ink)
			rect(u,v+9,16,2,ink)
			rect(u-3,v+22,22,2,mixc(tone,sun,0.32))
	rect(x-4,top-4,w+8,6,ink)
	rect(x-5,top-5,w+10,2,mixc(sun,tone,0.5))

func _louisville()->void:
	s._z=-11100
	ridge(147,24,0x7f8085,0x73646d,0.09)
	s._z=-10300
	city(180,31,75,0.15,0.43)
	s._z=-8940
	water(175,0x938281,0x34485b,true)
	s._z=-7790
	for x in range(0,W,320):
		box(x-14,150,32,58,13,mid,lit,ink)
		rect(x,142,320,12,ink)
		rect(x,143,320,2,0xd29865)
		for j in 10:
			var u:=x+j*32
			var a:=87-47*sin(PI*j/10.0)
			var b:=87-47*sin(PI*(j+1)/10.0)
			line(u,a,u+32,b,9,0x352939)
			line(u,a-4,u+32,b-4,2,0xec9960)
			line(u,a,u,143,5,0x403342)
			line(u+1,a,u+1,143,1,0x9e614b)
			line(u,a,u+32,142,3,0x694044)
			line(u,142,u+32,b,3,0x473345)
			line(u,a+8,u+32,b+8,2,0x443346)
			line(u,130,u+32,130,2,ink)
			rect(u-3,141,6,4,0xb77762)
			if j%2==0: rect(u+3,136,3,2,sun)
	flush(0.32)
	s._z=-7050
	for i in 34:
		var x:=rr(0,W)
		var y:=rr(123,217)
		bloom(x,y,rr(70,210),0xe4dac8,0.084,0.12)
	flush(0.38,-8,0,true)
	s._z=-5600
	for x in [8,508,910]:
		for u in [21,70]: rect(x+u,121,7,96,ink)
		for y in [134,163]:
			line(x+23,y,x+74,y+30,3,ink)
			line(x+74,y,x+23,y+30,3,ink)
		_brick(x,264,122,rr(80,127),0x834845)
		_brick(x+110,264,106,rr(63,93),0x6f4141)
		rect(x+16,99,64,34,0x81443a)
		q(x+11,100,x+46,84,x+49,84,x+86,100,ink,mid)
		rect(x+15,105,65,3,ink)
		rect(x+15,127,65,3,ink)
		if x==8: text(x+25,111,"OHIO",3,0xfbb981)
		else: text(x+20,111,"RIVER",3,0xfbb981)
	flush(0.56)
	_lamps()

func _home(x:int,y:int,w:int,c:int,light:int)->void:
	box(x,y,w,260-y,18,c,light,ink)
	for j in range(y+3,259,6): rect(x,j,w,1,mixc(ink,c,0.59))
	rect(x+24,y-41,13,31,0x654144)
	rect(x+22,y-44,17,4,ink)
	q(x-9,y,x+19,y-30,x+w*0.78,y-30,x+w+11,y,0x62424d,0x2d293e)
	rect(x-9,y-3,w+18,4,ink)
	rect(x-8,y,w+16,3,light)
	q(x+w*0.34,y+2,x+w*0.66,y-46,x+w*0.67,y-46,x+w+1,y+2,c)
	line(x+w*0.34,y+3,x+w*0.66,y-46,5,light)
	line(x+w*0.66,y-46,x+w+2,y+2,5,light)
	rect(x+w*0.66-7,y-22,16,14,ink)
	rect(x+w*0.66-5,y-20,12,10,sun)
	for j in [9,w-27]:
		rect(x+j,y+12,22,29,light)
		rect(x+j+2,y+14,18,24,0xf5ab65,0x8c5549)
		rect(x+j+10,y+12,2,29,ink)
		rect(x+j,y+25,22,2,ink)
	rect(x+w*0.5-12,215,24,45,ink)
	rect(x+w*0.5-9,217,18,43,0x83433d)
	rect(x+w*0.5-6,219,12,14,0xefbd75)
	for k in [0,1]:
		rect(x+w*0.5-25+k*49,210,4,50,light)
	rect(x+w*0.5-30,206,61,6,ink)
	rect(x+w*0.5-30,206,61,2,light)

func _atlanta()->void:
	s._z=-10900
	ridge(152,16,0x8e6574,mid,0.068)
	s._z=-9840
	city(200,24,106,0.15,0.24)
	s._z=-8320
	for x in [287,944]:
		tower(x-35,207,64,132,0x724355,0xffad71,1)
		tower(x-22,207,38,153,0x653650,0xf79a66,3)
		q(x-22,53,x-4,17,x,17,x+16,53,0xd58363,0x835060)
		line(x-4,17,x-4,-1,2,mid)
		for i in 7:
			rect(x-20+i*2,50-i*4,34-i*4,1,0xffd97a)
		tower(x-93,212,51,117,0x563b55,accent,0)
		tower(x+52,212,43,103,0x4f344c,0xf9bd8a,2)
	flush(0.24)
	s._z=-7190
	for x in range(0,W,47):
		_tree(x,248,rr(78,124),0x37383e,0x716349)
	flush(0.39)
	s._z=-5350
	for x in [24,176,407,563,750,954,1103]:
		_home(x,rr(157,182),rr(116,139),[0xa86951,0x728484,0x7b6d77][rr(0,2)],0xf1c087)
	flush(0.57)
	s._z=-4260
	for x in [108,348,707,1099]:
		_tree(x,260,rr(125,161),0x20283a,0x525539)
	for x in range(0,W,320):
		rect(x+10,91,6,172,ink)
		rect(x-5,100,36,4,ink)
		for j in 10:
			var h:=sin(PI*j/10)*28
			var h2:=sin(PI*(j+1)/10)*28
			line(x+13+j*32,99+h,x+45+j*32,99+h2,1.3,ink)
	flush(0.68)
	s._z=-2960
	for x in range(0,W,10):
		if x%320>232: continue
		rect(x,237,7,22,0x847177,0x463745)
		q(x,237,x+3,232,x+4,232,x+7,237,0xb4937f)
		rect(x,245,10,3,0x493f4b)
	flush(0.85)

func _miami()->void:
	s._z=-10600
	for x in [23,507,926]:
		for i in 5:
			tower(x+29*i,168,29,rr(27,89),0x536b84,0x98cecf,3)
	flush(0.12)
	s._z=-9610
	water(165,0x399798,0x164975,true)
	s._z=-8470
	for x in [438,1125]:
		q(x-39,183,x+40,183,x+30,193,x-28,193,mid,ink)
		rect(x-1,111,2,74,mid)
		q(x-37,178,x-3,116,x-3,177,x-30,179,0xffbdb1,0xe57f94)
		q(x+3,117,x+4,117,x+33,176,x+3,176,0x97e2de,0x4b7194)
	flush(0.26,-2.6,1.3)
	s._z=-7490
	for x in range(0,W,80):
		disc(x,216,77,0xbee6d5,9)
	rect(0,216,W,55,0xd6b69e,0x93667b)
	flush(0.36)
	s._z=-6300
	for x in [42,518,827]:
		var tint:=0xb77586 if x!=518 else 0x459995
		var edge:=0xf9c79e if x!=518 else 0xb5fdf0
		box(x,111,210,135,26,tint,edge,mid)
		rect(x+53,83,115,41,tint)
		rect(x+64,75,94,17,tint)
		rect(x+64,75,94,4,edge)
		rect(x+48,87,127,5,edge)
		for i in 3:
			var y:=110+i*35
			rect(x-6,y,222,7,edge)
			rect(x-8,y+3,226,3,0xff92af)
			rect(x+4,y+10,203,18,0x413f62)
			for j in range(7,193,19):
				rect(x+j,y+11,14,15,accent if rr(0,4)==0 else 0x537392,0x264569)
			rect(x,y+28,210,4,edge)
		box(x+82,89,46,156,15,0x4a486d,0xffa19b,0x26304c)
		rect(x+84,90,3,143,accent)
		rect(x+123,90,3,143,accent)
		text(x+99,92,"HOTEL",4,0xff90af,true)
		rect(x-12,211,238,7,0x42647b)
		rect(x-10,210,235,3,0xff8cae)
		for i in [0,1,2,3,4]:
			rect(x+4+i*44,218,31,30,0x514465)
			rect(x+5+i*44,219,26,28,0xf1a78d,0x414565)
	flush(0.49)
	s._z=-5100
	for x in [147,623,932]:
		bloom(x,156,122,0xff4686,0.22)
		bloom(x,213,123,accent,0.3,0.16)
	flush(0.49,0,0,true)
	s._z=-3520
	for x in [18,257,482,759,890,1210]:
		palm(x,263,rr(132,203),-1,ink)
	for x in range(0,W,160):
		var top:=rr(193,220)
		rect(x+59,top,3,264-top,0x2b3a4b)
		for i in range(-3,3):
			var color:=0xe5727e if i%2==0 else 0xd6ddd0
			q(x+60,top-19,x+61,top-19,x+76+i*16,top,x+60+i*16,top,color)
			rect(x+60+i*16,top,16,4,mixc(mid,color,0.66))
	flush(0.69)

func _gash(x:int,y:int,radius:int,large:bool)->void:
	# A rift behind the city. Jagged, nested facets keep the eye readable
	# at camera pull-back and do not rely on full-screen flashes.
	var deep:=0x190d28
	for j in 5:
		var w:=radius+12-j*6
		disc(x,y,w,[0x641534,0xf74d36,0xff9551,0x8a182f,deep][j],w*1.12)
	for i in 29:
		var a:=i*TAU/29.0
		var p:=Vector2(x,y)+Vector2.from_angle(a)*radius
		var endpoint:=p+Vector2.from_angle(a+rr(-2,2)*0.04)*rr(12,52)
		var edge:=Vector2.from_angle(a).orthogonal()*rr(2,8)
		q(p.x-edge.x,p.y-edge.y,endpoint.x,endpoint.y,endpoint.x+1,endpoint.y+1,p.x+edge.x,p.y+edge.y,0xfa5635,0xb42339)
		if i%2:
			line(p.x,p.y,endpoint.x,endpoint.y,2,sun)
		if i%4==0 and large:
			var u:=endpoint
			for j in 5:
				var v:=u+Vector2.from_angle(a+rr(-7,7)*0.12)*rr(12,48)
				line(u.x,u.y,v.x,v.y,rr(1,4),0xff633d)
				u=v
	for i in 16:
		var a:=i*TAU/16.0
		var p:=Vector2(x,y)+Vector2.from_angle(a)*(radius-20)
		var v:=p+Vector2.from_angle(a)*7
		line(p.x,p.y,v.x,v.y,3,0xeb5044)
	q(x-radius+5,y,x,y-9,x+radius-5,y,x,y+9,0xff6335,0xffa343)
	var height:=radius*(2.6 if large else 1.74)
	q(x,y-height,x+19,y,x,y+height,x-19,y,0xef2743,0xff7536)
	q(x,y-height*0.86,x+7,y,x,y+height*0.86,x-7,y,0xffec8a,0xff9b36)
	disc(x,y,7,0xffffc5,18)

func _rift_sky(big:bool)->void:
	var sx:=401 if big else 481
	var sy:=68 if big else 75
	var radius:=72 if big else 53
	s._z=-11740
	_gash(sx,sy,radius,big)
	flush(0.0)
	s._z=-11600
	bloom(sx,sy,206,0xff3320,0.43)
	bloom(sx,sy,65,0xff8243,0.56)
	bloom(sx,sy,29,0xff763e,0.32,6.0)
	flush(0.0,0,0,true)
	s._z=-11550
	for i in 51:
		var x:=rr(0,W-1)
		var y:=rr(-42,141)
		var w:=rr(3,14)
		q(x,y,x+w,y-3,x+w-3,y+w,x+2,y+w+3,0x59233a,ink)
		line(x,y,x+w,y-3,1,0xfe8145)
	flush(0.17,-5,3)

func _washington()->void:
	_rift_sky(false)
	s._z=-10840
	for x in [83,852]:
		q(x-19,204,x-11,9,x+10,9,x+20,204,0xf5cda7,0x806478)
		q(x+2,9,x+11,9,x+20,204,x+3,204,0x9c716b,0x553551)
		q(x-11,9,x,-13,x+1,-13,x+11,9,0xffca93,0x9e7675)
		for j in [-6,5]: rect(x+j,16,3,6,ink)
		disc(x,0,2,sun)
	for x in [671,1150]:
		rect(x-61,127,122,83,0x986470)
		rect(x-41,92,82,52,0xb58580)
		disc(x,91,40,0xd19786,35)
		for i in range(-35,38,7):
			line(x+i,88,x+i*0.58,65,2,0x97616a)
			rect(x+i,94,3,28,0x59405a)
		rect(x-43,88,86,6,0xf9ae89)
		rect(x-10,50,20,10,0xc47768)
		rect(x-4,34,8,17,0x63455c)
	flush(0.152)
	s._z=-9100
	for x in range(0,W,38):
		_tree(x,220,rr(41,72),0x342239,0x623847)
	flush(0.225)
	s._z=-7760
	for x in [284,918]:
		# Twin wings and the central six-column portico.
		box(x-141,139,282,80,18,0xb49189,0xe8c59e,0x624956)
		rect(x-149,136,299,8,0xf0c39b)
		rect(x-145,148,290,4,0x6c4b5c)
		for y in [159,185]:
			for dx in range(-129,134,21):
				rect(x+dx,y,11,19,0x614854)
				rect(x+dx+2,y+2,7,14,0xf5ba7a if rr(0,2)==0 else 0x252034)
				rect(x+dx+4,y+1,1,17,0x806265)
				rect(x+dx-1,y+18,14,2,0xffd1a5)
		for dx in [-121,-75,75,121]:
			rect(x+dx,116,10,21,0xb6837c)
			rect(x+dx-2,114,14,4,0xe1b39a)
		rect(x-62,139,124,80,0x6b4e5e)
		for j in 6:
			var u:int=x-58+21*j
			rect(u,145,10,68,0xf4c59f,0xb98881)
			rect(u+7,145,3,68,0x9e7575)
			rect(u-2,144,14,6,0xf4d7b2)
			rect(u-2,209,14,6,0xf4d7b2)
		q(x-76,137,x-1,99,x+1,99,x+76,137,0xe8ba97,0xf7d3a9)
		q(x-55,133,x,107,x+1,107,x+54,133,0xbf8f7e)
		disc(x,122,6,0xa87869)
		rect(x-77,137,155,8,0xeec6a9)
		rect(x-76,142,153,3,0x966773)
		rect(x,67,2,35,0xd6a795)
		rect(x-30,68,31,17,0xbd4d49)
		for j in 4: rect(x-30,69+j*4,31,2,0xffdeb1)
		rect(x-13,68,14,10,0x263558)
		for j in 4:
			rect(x-72-j*4,215+j*3,144+j*8,3,0xecbe98,0x9d7378)
	flush(0.368)
	s._z=-5960
	rect(0,224,W,40,0x352539,ink)
	for x in [18,582,743,1238]: _tree(x,259,rr(89,150),ink,0x412539)
	flush(0.58)
	s._z=-3940
	for x in range(0,W,16):
		rect(x,210,4,51,ink)
		q(x-3,211,x+1,199,x+2,199,x+7,211,ink)
		rect(x,216,16,3,ink)
		rect(x,233,16,3,ink)
		if x%160==0:
			box(x-4,192,15,72,10,0x513243,0xb66b57,ink)
			disc(x+3,188,6,0xff9957)
	flush(0.76)

func _billboard(x:int,y:int,w:int,h:int,c:int,label:String,scale:int)->void:
	box(x,y,w,h,13,0x171728,c,ink)
	rect(x+3,y+4,w-6,h-7,mixc(c,ink,0.56),ink)
	for dy in range(8,h-4,6): rect(x+3,y+dy,w-6,1,mixc(c,ink,0.70))
	rect(x+2,y+3,w-4,1,c)
	rect(x+2,y+h-4,w-4,1,c)
	if label!="":
		text(x+(w-(label.length()*4-1)*scale)/2,y+(h-5*scale)/2,label,scale,c)
	else:
		var u:=x+w*0.50
		var v:=y+h*0.53
		for k in 4:
			var offset:=k*9-18
			line(u+offset-11,v-14,u+offset+3,v,4,c)
			line(u+offset+3,v,u+offset-11,v+14,4,c)
	for j in [11,16,rr(19,h-4)]:
		rect(x+rr(1,15),y+j,rr(8,w-16),rr(1,3),0x180e1f)
	line(x+w*0.63,y,x+w*0.55,y+h*0.20,2,0x160e21)
	line(x+w*0.55,y+h*0.20,x+w*0.66,y+h*0.36,2,0x181121)

func _new_york()->void:
	_rift_sky(true)
	s._z=-10700
	city(233,41,86,0.09,0.18)
	s._z=-9120
	for x in [26,629,1190]:
		tower(x,225,79,192,0x321a38,0xfd724c,1)
		tower(x-43,228,49,240,0x271932,0xff8551,2)
		tower(x+65,225,52,154,0x42223a,0xff743d,3)
	for x in [245,839]:
		tower(x,218,64,144,0x442037,0xff8058,0)
		tower(x+9,211,46,176,0x321932,0xffb465,2)
		rect(x+31,-31,3,58,0x331731)
	flush(0.20)
	s._z=-7610
	for x in [55,539,915]:
		tower(x,253,115,316,0x231329,0xff9549,3)
		tower(x+108,253,85,186,0x231a35,0x86dbea,1)
		for i in 7:
			var u:int=x+12+i*15
			var v:int=-14+rr(-19,26)
			rect(u,v,12,35-v,0x572438)
			rect(u+1,v,12,2,0xff6936)
		_billboard(x+7,28,101,57,0x60e2f5,"NY",7)
		_billboard(x+1,88,111,71,0xff476e,"RIFT",6)
		_billboard(x+108,130,84,60,0xffaf58,"",3)
		_billboard(x+2,161,109,49,0xffc36e,"ALERT",5)
		line(x+45,13,x+145,128,7,0x161022)
		line(x+40,14,x+141,121,2,0x8a4547)
	rect(0,230,W,38,0x241325)
	flush(0.38)
	s._z=-6110
	for x in [55,539,915]:
		bloom(x+56,56,85,0x43a5fb,0.20)
		bloom(x+56,122,92,0xfd2162,0.30)
		bloom(x+136,168,95,0xff7627,0.19)
	flush(0.38,0,0,true)
	s._z=-5400
	for x in [5,265,525,825,1220]:
		line(x,259,x+21,126,7,ink)
		line(x+21,126,x+101,146,5,ink)
		rect(x+82,141,15,39,ink)
		disc(x+89,149,4,0xff4936)
		disc(x+89,160,4,0x503241)
		disc(x+89,171,4,0x303646)
		for i in 11:
			var u:int=x+rr(-35,72)
			var y:=rr(207,246)
			q(u,y,u+21,y+11,u+38,263,u-11,265,0x392037,ink)
			line(u,y,u+21,y+11,2,0x92504b)
		for i in 5:
			var u:int=x+rr(-12,46)
			q(u-8,244,u+6,rr(178,224),u+6,215,u+9,245,0xed4122,0xff9e48)
	flush(0.68)
	s._z=-4800
	for x in [5,265,525,825,1220]:
		bloom(x+21,223,50,0xff5128,0.42,1.3)
		bloom(x+89,149,19,0xff3425,0.35)
	flush(0.68,0,1.5,true)

func _ground()->void:
	var road:int=[0x524059,0x292744,0x96513c,0x68717a,0x735646,0x333b52,0x46414b,0x634753,0x374762,0x4e3548,0x41243b][z-4]
	var seam:=mixc(road,ink,0.73)
	var edge:=mixc(lit,sun,0.32)
	var wet:=z in [5,9,10,12,14]
	var dirt:=z==6 or z==8
	var line_color:=mixc(edge,road,0.47)
	s._slab(0,257,W,49,seam)
	for x in range(0,W,64):
		var tone:=mixc(road,mid,rng.randf_range(0.04,0.21))
		s._slab(x,257,63.4,47,tone,mixc(road,ink,0.17),0.34)
		s._slab(x,257,64,3,ink,road,0.58)
		s._slab(x,260,63,2,line_color,-1,0.6)
		s._slab(x,300,63,4,edge,road,0.76)
		for j in 19:
			var col:=mixc(road,ink,rng.randf_range(0.23,0.52))
			if j%3==0: col=mixc(edge,road,0.65)
			s._slab(x+rr(1,49),rr(263,298),rr(2,15),1,col,-1,0.94)
		if wet:
			var u:=x+rr(4,19)
			var hue:=accent if rr(0,1)==0 else sun
			for i in 10:
				var intensity:=rng.randf_range(0.06,0.41)
				s._slab(u+rr(0,15),rr(262,298),rr(4,31),1,mixc(road,hue,intensity),-1,1.2)
		if dirt:
			for j in 8:
				var u:=x+rr(0,54)
				var v:=rr(265,298)
				s._slab(u,v,rr(2,7),2,seam,-1,1.3)
				s._slab(u,v,rr(2,5),1,line_color,-1,1.4)
		elif z in [7,13]:
			for j in [271,283,295]:
				s._slab(x,j,64,1,mixc(ink,road,0.58),-1,1.25)
		elif x%128==0:
			s._slab(x+12,294,80,2,line_color,-1,1.3)
	if not dirt:
		s._slab(0,266,W,1.5,mixc(edge,road,0.4),-1,1.5)
	s._z=165
	rect(0,303,W,493,seam,0x050913)
	rect(0,306,W,4,road)
	rect(0,310,W,2,ink)
	for x in range(0,W,64):
		rect(x+1,313,62,12,mixc(road,ink,0.53),seam)
		rect(x+1,313,62,1,line_color)
		for u in [7,54]: rect(x+u,316,3,3,seam)
		if z in [4,7,9,10,14]:
			for i in range(8,55,14):
				q(x+i,315,x+i+7,315,x+i+2,323,x+i-5,323,mixc(lit,ink,0.40))
	s._z=190
	rect(0,326,W,250,ink,0x060b16)
	for x in range(0,W,128):
		if dirt:
			for i in 8:
				var u:=x+rr(0,110)
				q(u,326,u+31,326,u+20,rr(336,373),u-4,353,mixc(road,ink,0.37),ink)
		else:
			rect(x+2,331,123,47,0x080e1c,ink)
			for j in range(2,124,8):
				rect(x+j,332,2,46,mixc(ink,road,0.43),ink)
			line(x+3,379,x+125,332,8,mixc(ink,road,0.25))
			line(x+1,333,x+125,379,8,mixc(ink,road,0.25))
			rect(x+5,323,16,74,seam,ink)
			rect(x+6,323,14,2,line_color)
			rect(x+8,326,10,3,mixc(edge,ink,0.37))
			rect(x+10,334,6,34,ink)
			rect(x,379,128,4,mixc(ink,road,0.32))
	flush(1.0)
