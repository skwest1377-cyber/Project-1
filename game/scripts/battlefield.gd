extends RefCounted
## Continuous combat plane. The two raised curbs frame the arena without
## drawing over the foot range 224..330. Only the low foreground scrolls
## faster than world space. All wear, spills and tyre marks are baked once.

const Bravo = preload("res://scripts/scenery_bravo.gd")
const Route = preload("res://scripts/combat_route.gd")
const Atlas = preload("res://scripts/atlas.gd")
const W := 1280
# Surface, shadow, rim light, line paint, reflected light.
const SURFACES := [
	[0x78505a,0x291d34,0xf6ae70,0xf7bb68,0xffb568], # wharf
	[0x454d65,0x161c36,0x95c2c0,0xb6d8c7,0x6ceccc], # ramparts
	[0x462c40,0x180e27,0xd17b53,0xefaa65,0xff593e], # nave
	[0x584854,0x201c32,0xfb9c66,0xf8ba5d,0xff8e52], # Los Angeles
	[0x322646,0x100f29,0xd774a7,0xefd193,0x66e9ed], # Las Vegas
	[0x995742,0x422539,0xffb765,0xffdf8b,0xec8550], # Grand Canyon
	[0x606973,0x20304a,0xe7c77a,0xffbe58,0xff7243], # Houston
	[0x544f4c,0x1d2434,0xc29968,0xf2ba59,0xf7ce82], # Kansas
	[0x354766,0x111831,0x8cc5dc,0xffcf7f,0x83deed], # Chicago
	[0x65535c,0x212439,0xe78867,0xfed47c,0xffae75], # Louisville
	[0x594959,0x222037,0xffa778,0xffc565,0xffce8b], # Atlanta
	[0x3e5a6c,0x19263c,0x83decc,0xffe09b,0xff96b8], # Miami
	[0x523a49,0x180f29,0xe28265,0xe4ae68,0xfe603d], # Washington
	[0x392232,0x100b20,0xee634b,0xe69a54,0xfa512b], # New York
]
var s
var zone:int
var road:int
var ink:int
var rim:int
var paint:int
var light:int
var rng := RandomNumberGenerator.new()

func mixc(a:int,b:int,t:float)->int: return s._mix(a,b,t)
func rr(a:int,b:int)->int: return rng.randi_range(a,b)
func r(x:float,y:float,w:float,h:float,c:int,b:=-1)->void: s._rect(x,y,w,h,c,b)
func l(x:float,y:float,u:float,v:float,w:float,c:int)->void: s._line(x,y,u,v,w,c)
func d(x:float,y:float,w:float,h:float,c:int)->void: s._disc(x,y,w,c,h)

func build(stage,sector:int)->void:
	s=stage
	zone=sector
	rng.seed=0xA951+zone*3329
	var p:Array=SURFACES[zone-1]
	road=p[0]
	ink=p[1]
	rim=p[2]
	paint=p[3]
	light=p[4]
	s._z=-1200.0
	r(0,207,W,156,ink)
	_surface()
	_wear()
	_curbs()
	s._flush(1.0)
	_foreground()
	s._flush(1.095)
	# Pools of reflected light tint the worn, otherwise matte, surfaces.
	for i in 7:
		var x:=rr(33,W-10)
		var y:=rr(229,323)
		var strength:=0.12 if zone in [3,5,9,12,14] else 0.072
		var col:=light if i%2 else rim
		s._bloom(x,y,rr(67,113),col,strength,0.52)
		if zone in [5,9,12]:
			s._bloom(x,y,23,col,0.15,1.7)
	s._flush(1.0,0.0,0.0,true)
	_wayfinding()

func _surface()->void:
	var deep:=mixc(road,ink,0.33)
	var warm:=mixc(road,rim,0.14)
	r(0,211,W,55,deep,warm)
	r(0,266,W,78,warm,road)
	r(0,344,W,14,road,ink)
	# Slight perspective in both material size and texture density.
	if zone in [1,2,3,7,10,13]:
		var wide:int={1:128,2:64,3:80,7:160,10:40,13:80}[zone]
		var high:int={1:11,2:15,3:21,7:30,10:9,13:23}[zone]
		var y:=212
		var row:=0
		while y<348:
			var h:=mini(349-y,high+floori((y-212)/51.0))
			var shift:=floori(wide*0.5)*(row%2)
			for xx in range(0,W,wide):
				var x:=xx-shift
				var c:=mixc(road,rim,rr(0,12)*0.01)
				var edge:=mixc(road,ink,0.48)
				r(x,y,wide,h,edge)
				r(x+1,y+1,wide-1,h-1,c,mixc(c,ink,0.09))
				r(x+1,y+1,wide-2,1,mixc(c,rim,0.19))
				if zone==1:
					for side in [5,wide-6]:
						r(x+side,y+3,2,2,edge)
						r(x+side,y+5,2,1,mixc(c,rim,0.34))
					r(x+rr(9,44),y+rr(4,7),rr(16,64),1,mixc(c,ink,0.16))
			if shift>0:
				r(W-shift,y,shift,h,mixc(road,ink,0.43))
				r(W-shift+1,y+1,shift-1,h-1,road)
			y+=h
			row+=1
	else:
		# Asphalt repairs and gravel shoulders.
		for i in 86:
			var y:=rr(216,336)
			var x:=rr(0,W-90)
			var w:=rr(24,86)
			var col:=mixc(road,ink if i%3==0 else rim,rr(3,18)*0.01)
			r(x,y,w,rr(2,6),col)
			r(x+rr(1,16),y-1,rr(6,w),1,col)
		if zone in [6,8]:
			for i in 210:
				r(rr(0,W),[rr(212,231),rr(329,348)][i%2],rr(4,37),rr(1,5),mixc(road,rim,rr(9,31)*0.01))
	match zone:
		1: _dock()
		2,3,13: _mosaic()
		_: _lanes()
	if zone in [2,5,8,9,12]:
		_wet()
	if zone in [3,14]:
		_embers()

func _stencil(x:int,y:int,txt:String,c:int,sx:int=3,sy:int=2,slant:=true)->void:
	for ch in txt:
		var grid:String=Bravo.FONT[ch]
		for j in 5:
			for k in 3:
				if int(grid[j])&(4>>k):
					r(x+k*sx-(floori(j*0.5) if slant else 0),y+sy*j,sx,sy,c)
		x+=sx*4

func _chevrons(x:int,y:int,n:int,c:int)->void:
	for i in n:
		s._quad(x+7,y,x+14,y,x+7,y+8,x,y+8,c)
		x+=15

func _dock()->void:
	var metal:=mixc(road,ink,0.64)
	for y in [231,321]:
		r(0,y,W,5,metal)
		r(0,y+1,W,1,mixc(road,rim,0.38))
		for x in range(0,W,80):
			r(x+7,y-5,52,2,mixc(road,paint,0.54))
			r(x,y-1,6,7,metal)
			r(x+2,y,2,2,mixc(road,rim,0.63))
	for x in [34,454,892]:
		r(x,214,32,133,metal)
		for i in range(216,347,12):
			r(x+2,i,28,10,mixc(road,ink,0.28))
			for k in [4,26]:
				r(x+k,i+3,2,2,metal)
				r(x+k,i+5,2,1,mixc(road,rim,0.55))
		_chevrons(x+36,238,6,mixc(road,paint,0.47))
		_chevrons(x+36,307,6,mixc(road,paint,0.47))
	_stencil(97,251,"PIER 04",mixc(road,paint,0.69))
	_stencil(525,290,"CARGO",mixc(road,paint,0.57))
	for i in 3:
		_arrow(208+400*i,279,1,mixc(road,rim,0.48))

func _star(x:int,y:int,c:int)->void:
	for sign_x in [-1,1]:
		for sign_y in [-1,1]:
			s._quad(x,y,x+21*sign_x,y,x+5*sign_x,y+sign_y*3,x,y+sign_y*11,c)

func _mosaic()->void:
	var tint:=mixc(road,paint,0.48)
	if zone==3:
		# Tattered processional runner.
		r(0,243,W,74,0x762a41,0x54192f)
		for x in range(0,W,32):
			var torn:=rr(0,9)
			r(x,243,rr(8,28),torn,road)
			r(x+13,317-torn,rr(4,18),torn,road)
	for y in [249,306]:
		r(0,y,W,1,tint)
		r(0,y+5,W,1,tint)
		for x in range(0,W,32):
			r(x+7,y+2,9,2,tint)
			r(x+22,y,4,6,tint)
	for x in range(125,W,320):
		d(x,280,39,20,tint)
		d(x,280,37,19,mixc(road,ink,0.31))
		d(x,280,31,16,tint)
		d(x,280,29,15,mixc(road,ink,0.19))
		_star(x,280,tint)
		for x2 in [x-61,x+61]:
			l(x2-11,280,x2,274,2,tint)
			l(x2,274,x2+11,280,2,tint)
			l(x2-11,280,x2,286,2,tint)
			l(x2,286,x2+11,280,2,tint)
	if zone==13:
		_stencil(211,275,"FEDERAL",tint)
		_stencil(835,275,"DISTRICT",tint)

func _arrow(x:int,y:int,dir:int,c:int)->void:
	r(x-18,y-2,36,5,c)
	for j in 9:
		var dx:=(18-j*2)*dir
		r(x+dx-3,y-1-j,10,2,c)
		r(x+dx-3,y+j,10,2,c)

func _lanes()->void:
	var gold:=mixc(road,paint,0.62)
	var white:=mixc(road,0xffe4d3,0.44)
	var split:=zone in [4,5,8,9,11,12,14]
	var grime:=mixc(road,ink,0.33)
	if zone!=6:
		for y in [229,333]:
			r(0,y,W,2,white)
		for y in [275,281]:
			r(0,y,W,2,gold)
		if split:
			for x in range(0,W,96):
				r(x,253,52,2,white)
				r(x+24,306,52,2,white)
		if zone in [4,5,9,11,12,14]:
			var x:=389+((zone*71)%209)
			for i in 12:
				var yy:=231+i*8
				var x2:=x-i*2
				r(x2-6,yy,111,8,road)
				r(x2,yy,80,5,white)
				for k in 4:
					r(x2+rr(0,70),yy+rr(0,4),rr(1,11),1,road)
			l(x-13,231,x-37,327,4,white)
			l(x+109,231,x+85,327,4,white)
		for x in [157,883]:
			_arrow(x,241,-1,white)
			_arrow(x+40,318,1,white)
	if zone in [6,8]:
		# Grooves in the mud, gravel deposits and dune shadow.
		for y in [245,264,298,318]:
			r(0,y,W,6,grime,road)
			for x in range(0,W,11):
				r(x,y+1,7,rr(1,3),mixc(grime,road,rng.randf()))
				r(x,y+rr(6,9),rr(1,9),1,mixc(road,rim,0.24))
		if zone==6:
			for x in [214,741]:
				r(x,272,65,17,mixc(road,ink,0.23))
				_stencil(x+10,275,"US89",gold)
	elif zone==7:
		for y in [219,337]:
			r(0,y,W,7,mixc(road,light,0.58))
			_chevrons(0,y,85,grime)
		for x in [360,806]:
			for i in 6:
				r(x+i*13,232,8,32,white)
				r(x+i*13,293,8,32,white)
			_stencil(x+99,240,"TX  04",white)
	elif zone==12:
		r(0,218,W,10,mixc(road,rim,0.32))
		r(0,336,W,9,mixc(road,rim,0.39))
	elif zone==5:
		for x in [74,701,853,1170]:
			_star(x,242,mixc(road,light,0.46))
			_star(x,317,mixc(road,rim,0.43))
	elif zone in [4,9,11,14]:
		_stencil(254,236,"ONLY",white)
		_stencil(970,312,"BUS",white)
	# Chipped paint along every stripe.
	for i in 380:
		var y:int=[230,253,276,281,306,333][i%6]
		r(rr(0,W),y+rr(-2,1),rr(2,15),rr(1,3),road)

func _wet()->void:
	for i in 15:
		var x:=rr(30,W-30)
		var y:=rr(229,327)
		var col:=light if i%2 else rim
		for j in 11:
			var dx:=rr(-32,0)
			r(x+dx,y+j,rr(13,48),1,mixc(road,ink,0.35))
			r(x+dx+3,y+j,rr(5,31),1,mixc(road,col,rr(6,39)*0.01))
	# Signs stretch across wet tarmac as broken strips of reflected light.
	for i in 8:
		var x:=rr(32,W-32)
		for j in range(219,320,3):
			var col:=mixc(road,light if i%2 else rim,rr(15,54)*0.01*(330-j)/117.0)
			r(x+rr(-24,3),j,rr(4,29),rr(1,2),col)

func _embers()->void:
	for i in 7:
		var x:=rr(0,W-122)
		var y:=rr(231,329)
		for k in 10:
			var u:=x+rr(4,12)
			var v:=clampi(y+rr(-7,7),216,345)
			l(x,y,u,v,5,ink)
			l(x,y,u,v,2,mixc(ink,light,0.8))
			if k%3==0:
				l(x,y,u+3,v-5,1,light)
				r(u,v,2,1,paint)
			x=u
			y=v

func _wear()->void:
	# Braking tracks and islands of broken road leave clear space for
	# combatants. Cracks branch with half-bright lips on the lower edge.
	if zone>=4 and zone!=13:
		for idx in 3:
			var col:=mixc(road,ink,0.45)
			var x:=rr(0,W-210)
			var y:=rr(232,297)
			var dir:=1 if idx%2 else -1
			for j in 23:
				for off in [0,20]:
					var h:int=y+off
					if j%7!=0:
						r(x,h,8,2,col)
					r(x,h+3,8,2,col)
				x+=8
				y+=dir if j>6 else 0
	for i in 18:
		var x:=rr(14,W-117)
		var y:=rr(225,327)
		var mark:=mixc(road,ink,0.71)
		for j in rr(5,11):
			var u:=x+rr(1,11)
			var v:=clampi(y+rr(-6,6),223,331)
			l(x,y+1,u,v+1,1,mixc(road,rim,0.24))
			l(x,y,u,v,1.5,mark)
			if j%3==0:
				l(x,y,x-rr(0,6),y+rr(3,8),1,mark)
			x=u
			y=v
	for i in 650:
		var x:=rr(0,W-15)
		var y:=rr(216,343)
		r(x,y,rr(1,13),rr(1,2),mixc(road,ink if i%3 else rim,rr(9,32)*0.01))
	for i in 80:
		var x:=rr(0,W-22)
		var y:=rr(221,341)
		var col:=mixc(road,rim,rr(22,60)*0.01)
		r(x-3,y+2,14,1,mixc(road,ink,0.38))
		r(x,y,7,3,mixc(road,ink,0.56))
		r(x+1,y-1,5,2,col)
		r(x+8,y+1,3,1,col)
	if zone>=4 and zone not in [6,7,8,13]:
		for x in [115,775,1086]:
			var y:=rr(247,321)
			d(x,y,19,9,mixc(road,rim,0.44))
			d(x,y,19,8,ink)
			d(x,y,16,7,mixc(road,ink,0.36))
			for i in range(-10,11,4):
				r(x+i,y-4,2,8,mixc(road,ink,0.79))

func _curbs()->void:
	var edge:=mixc(road,ink,0.53)
	var cap:=mixc(road,rim,0.39)
	r(0,207,W,7,ink)
	r(0,214,W,6,edge,road)
	r(0,343,W,9,edge,ink)
	for x in range(0,W,40):
		var tint:=mixc(road,rim,rr(9,27)*0.01)
		r(x,206,39,3,tint)
		r(x,209,39,4,edge)
		r(x,206,39,1,cap)
		r(x,345,39,4,tint)
		r(x,345,39,1,cap)
		r(x,349,39,3,edge)
	if zone==1:
		for x in range(0,W,160):
			r(x,205,52,6,ink)
			_chevrons(x,205,3,paint)
			r(x+72,202,24,7,edge)
			r(x+77,192,14,11,ink)
			r(x+74,189,20,4,edge)
			r(x+75,189,17,1,cap)
			r(x+79,194,3,8,cap)
	elif zone in [2,3,13]:
		for x in range(0,W,160):
			r(x,201,42,7,edge)
			r(x+5,194,32,7,ink)
			r(x+9,195,24,3,mixc(ink,light,0.66))
			r(x,201,42,1,cap)
	elif zone in [6,8,9,11]:
		for i in 73:
			var x:=rr(0,W)
			var y:=rr(206,210) if i%2 else rr(344,350)
			if zone==9:
				r(x,y-2,rr(8,40),5,0x7f96b0)
				r(x+5,y-4,rr(6,16),3,0xa0c8de)
			else:
				_grass(x,y,0x987048 if zone==6 else 0x5f6142)
	else:
		for x in range(0,W,320):
			for y in [210,338]:
				r(x+67,y,51,9,ink)
				for i in 9:
					r(x+70+i*5,y+1,2,7,edge)
					r(x+70+i*5,y+1,2,1,cap)
			_cone(x+177,208)
			if x%640==0:
				_cone(x+214,208)
	for i in 130:
		var y:=rr(210,218) if i%2 else rr(338,344)
		r(rr(0,W),y,rr(4,16),rr(1,3),mixc(road,ink,rr(15,59)*0.01))

func _grass(x:int,y:int,c:int)->void:
	r(x-5,y-2,13,4,ink)
	for j in range(-4,5,2):
		var u:=x+j*2
		var v:=y-rr(4,11)
		l(x+j,y,u,v,2,c)
		r(u,v,2,1,mixc(c,rim,0.51))

func _cone(x:int,y:int)->void:
	var tint:=mixc(0xf5633f,rim,0.29)
	r(x-8,y-3,16,4,ink)
	for i in 6:
		r(x-i-1,y-15+i*2,2*i+2,2,0xfbe0b7 if i==2 or i==4 else tint)
		r(x+i-1,y-15+i*2,2,2,mixc(tint,ink,0.62))

func _foreground()->void:
	# A shallow parallax strip extends below the largest zoom and camera shake.
	var black:=mixc(ink,0x080816,0.71)
	var edge:=mixc(ink,road,0.39)
	var cap:=mixc(ink,rim,0.52)
	r(0,352,W,230,ink,black)
	r(0,352,W,4,edge)
	r(0,356,W,2,black)
	for x in range(0,W,80):
		r(x+2,360,77,16,edge,ink)
		r(x+2,360,76,1,mixc(road,ink,0.64))
		r(x+32,378,77,17,edge,ink)
	for x in range(0,W,160):
		if zone==1:
			r(x,354,18,92,edge,black)
			r(x+2,354,13,24,ink)
			r(x,354,16,3,cap)
			for i in 8:
				var y:=374+mini(i,7-i)*5
				l(x+10+i*20,y,x+30+i*20,374+mini(i+1,6-i)*5,4,black)
		elif zone in [2,3,13]:
			r(x,349,40,10,edge)
			r(x,349,40,2,cap)
			r(x+5,359,30,68,black)
			r(x+8,360,4,60,ink)
		elif zone in [6,8,11]:
			for i in 4:
				_grass(x+i*23,rr(356,363),mixc(ink,rim,0.27))
			for i in 11:
				var h:=rr(6,20)
				var xx:=x+rr(0,153)
				var w:=rr(15,50)
				r(xx,383-h,w,h+37,black)
				r(xx+2,383-h,w-5,1,edge)
		else:
			r(x,370,13,55,black)
			r(x,370,2,28,edge)
			if x%640!=0:
				r(x-5,364,169,11,black)
				r(x-5,364,169,2,edge)
				r(x-5,368,169,2,ink)
				r(x,366,4,4,cap)
	if zone in [1,6,7,8]:
		for x in [227,792,1140]:
			for i in 2:
				var y:=358+i*14
				r(x,y,54,15,black)
				r(x+3,y,48,2,edge)
				for j in range(1,51,6):
					r(x+j,y+5,3,6,ink)
			r(x+8,355,39,4,edge)
	elif zone not in [2,3,13]:
		for x in [157,734,1092]:
			# Collapsed traffic barricades with chipped reflector stripes.
			for i in [8,67]:
				r(x+i,360,7,46,black)
				r(x+i,360,1,28,edge)
			r(x,357,82,15,black)
			r(x+2,358,78,1,cap)
			_chevrons(x+2,361,5,mixc(ink,paint,0.44))
			for j in 14:
				r(x+rr(2,74),rr(361,368),rr(2,6),1,black)
	for i in 140:
		r(rr(0,W),rr(368,414),rr(5,51),rr(2,9),black)


func _wayfinding()->void:
	# These marks and signs are in absolute route coordinates. Repeating
	# them with scenery would advertise a landing zone in the wrong place.
	var here:=mixc(road,0x9bfff6,0.65)
	var leg:=mixc(ink,rim,0.36)
	var edge:=mixc(ink,rim,0.66)
	for x in Route.EXTRACTIONS:
		for sign_x in [-1,1]:
			for sign_y in [-1,1]:
				var y:int=284+sign_y*30
				r(x+sign_x*54-1,y+min(0,-12*sign_y),3,12,here)
				r(x+sign_x*54+min(0,-23*sign_x),y-1,23,3,here)
		for j in 13:
			r(x-49+j*8,253,4,2,here)
			r(x-49+j*8,313,4,2,here)
		_stencil(x-16,300,"EVAC",here,2,1)
	# Different points of the route have different wayfinding signs. Warm
	# light over a worn steel frame, plus a cold evacuation gate.
	var xs:=[97,1394,3435,5131]
	var lamps:=PackedVector2Array()
	var labels:=[Atlas.code(zone), "WEST", "EAST", "RIFT"]
	for i in xs.size():
		var x:int=xs[i]
		var h:=rr(148,163)
		var c:=mixc(ink,0x23605f,0.51) if i<3 else 0x5f2535
		r(x-4,h,8,207-h,ink)
		r(x-3,h,2,207-h,leg)
		r(x-10,201,20,6,ink)
		for yy in range(h+27,196,6):
			r(x-3,yy,3,2,edge)
		r(x-32,h,64,26,ink)
		r(x-30,h+2,60,21,edge)
		r(x-29,h+3,58,19,c,mixc(c,ink,0.48))
		r(x-25,h-2,29,2,ink)
		r(x-23,h,25,1,mixc(rim,0xffeeac,0.78))
		r(x-20,h-4,17,2,leg)
		var text:=mixc(0xf2eaec,rim,0.25)
		_stencil(x-23,h+8,labels[i],text,2,2,false)
		for j in 6:
			r(x+16+j,h+7+j,4,2,text)
			r(x+16+j,h+17-j,4,2,text)
		for j in 6:
			r(x+rr(-28,23),h+rr(5,22),rr(1,4),1,mixc(c,leg,0.51))
		lamps.append(Vector2(x-10,h+1))
	s._flush(1.0,0.0,0.0,false,false)
	for pt in lamps:
		s._bloom(pt.x,pt.y,21,rim,0.19,0.67)
		s._bloom(pt.x,pt.y,10,0xffdb9e,0.25,0.43)
	for x in Route.EXTRACTIONS:
		s._bloom(x,284,82,0x62eed7,0.074,0.65)
	s._flush(1.0,0.0,0.0,true,false)

