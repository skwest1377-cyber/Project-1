extends RefCounted
## BRAVO bestiary. Hull, gait, attack weight and silhouettes are drawn at native resolution.
const K:=0x0c0c1d
const W:=0xfff8dc
const GOLD:=0xffbf56
const FIRE:=0xff583c
const TINT:=[
 [0x252333,0x503e4b,0x92808a,0xe1bd9f,0xff5835,0xffdb67],
 [0x25143f,0x552a72,0xb737a3,0xec88ee,0xff3e88,0x73f9f2],
 [0x43202b,0x894234,0xc66d42,0xf6b65c,0xff4a26,0xffef8c],
 [0x161837,0x273966,0x557fbe,0xbed8fc,0x7141ff,0x6bffff],
 [0x192337,0x425775,0x7597ad,0xf5e7bd,0xe0912e,0xffff91],
 [0x0d2033,0x354058,0x61778c,0xadbdd0,0x009c98,0x5dffd4],
 [0x181928,0x3a3049,0x745473,0xd7beb2,0x8852c5,0xd4ffec],
 [0x311738,0x662355,0xa74572,0xe4829b,0xff78b1,0xffdf7d],
 [0x132044,0x155481,0x16a2b5,0xbee9ff,0xd253bc,0x6bffed],
 [0x231528,0x55203c,0x9b2943,0xf26545,0xdd8e42,0xffeb8a],
 [0x1f113e,0x422065,0x834cb8,0xc8a3ff,0xff176c,0xffd978]]
var a
var dark:int
var base:int
var mid:int
var lit:int
var hot:int
var glow:int
var t:=0.0
var u:=0
var v:=0
var drive:=0
var skin:=0
var xx:=0
var yy:=0

func _p(c:int,pts:Array): a.p(c,pts)
func _o(c:int,x:int,y:int,r:int,h:int): a.orb(c,x,y,r,h)
func _b(c:int,x:int,y:int,w:int=1,h:int=1): a.box(c,x,y,w,h)
func _l(c:int,x:int,y:int,x2:int,y2:int,w:int=1): a.line(c,x,y,x2,y2,w)
func _rod(x:int,y:int,x2:int,y2:int,w:int):
	a.rod(Vector2(x,y),Vector2(x2,y2),w,dark,base,mid)

func _eye(x:int,y:int,r:int=7):
	_o(K,x,y,r+2,r)
	_o(hot,x,y,r,r-1)
	_o(glow,x,y,r-1,maxi(1,r-3))
	_b(K,x+1,y-r+2,2,r*2-4)
	_b(W,x-2,y-2,2,2)

func _gem(x:int,y:int,r:int=6):
	_p(K,[x-r-2,y,x,y-r-4,x+r+2,y,x,y+r+4])
	_p(hot,[x-r,y,x,y-r-2,x+r,y,x,y+r+2])
	_p(glow,[x-r+2,y,x,y-r,x+r-2,y,x,y+r])
	_l(W,x-1,y-2,x-1,y+2,2)

func _arc(x:int,y:int,w:int,h:int,tilt:float,color:int,front:int=-1):
	var last:=Vector2.ZERO
	for i in 33:
		var q:=i*PI/16.0
		var at:=Vector2(x,y)+Vector2(w*cos(q),h*sin(q)).rotated(tilt)
		if i>0 and (front<0 or (front==1 and i<=16) or (front==0 and i>16)):
			a.line(color,roundi(last.x),roundi(last.y),roundi(at.x),roundi(at.y))
		last=at

func _spike(x:int,y:int,tx:int,ty:int,r:int):
	_p(K,[x-r-1,y,x,y+3,x+r+1,y,tx,ty-2])
	_p(mid,[x-r,y,x,y+1,x+r,y,tx,ty])
	_l(lit,x+r-1,y-1,tx,ty)

func _legs(size:int=11,animal:bool=false):
	a.origin()
	for side in [1,-1]:
		var s:int=side
		var q:=t+(0.0 if s==1 else PI)
		var f:=roundi(14*sin(q)) if a.run else 13
		var up:=roundi(11*maxf(0,cos(q))) if a.run else 0
		var hip:=xx+10*s
		var ankle:=(5+f)*s
		var knee:=ankle+5+up/2
		var y:=-25-up
		_rod(hip,-48+v,knee,y,size+3)
		if animal:
			_rod(knee,y,ankle-6,y+12,size-2)
			_rod(ankle-6,y+12,ankle,y+20,size-4)
		else: _rod(knee,y,ankle,y+20,size)
		_o(K,knee,y,size-1,9)
		_o(base,knee,y,size-3,7)
		_l(mid,knee-6,y-3,knee+2,y-6,2)
		_l(lit,knee+2,y-6,knee+6,y-3,2)
		_l(hot,knee-6,y,knee+2,y+3,2)
		_l(glow,knee+2,y+3,knee+7,y)
		_p(K,[ankle-9,y+17,ankle+3,y+14,ankle+16,y+24,ankle+15,y+25,ankle-9,y+25])
		_b(base,ankle-7,y+18,13,4)
		_b(mid,ankle-6,y+19,8)
		for i in 3:
			_l(lit,ankle+3+i*3,y+19+i,ankle+6+i*3,y+23,2)
	a.origin(xx,yy)

func _chest(w:int=21):
	_p(K,[-w-3,-20,-8,-27,w-3,-24,w+3,-13,w-4,8,10,25,-12,23,-w-3,-8])
	_p(dark,[-w,-19,-7,-25,w-4,-22,w,-13,w-6,8,8,23,-10,20,-w,-8])
	for i in 4:
		var y:=i*6-3
		_p(base,[-w+6,y-6,3,y,w-4,y-5,w-6,y,3,y+4,-w+7,y])
		_l(mid,-w+7,y-5,3,y)
		_l(hot,3,y,w-4,y-5)
	_p(base,[-w,-13,-13,-22,0,-19,w-4,-21,w,-13,5,6])
	_l(lit,-w+3,-15,-9,-20,2)
	_l(mid,-9,-20,0,-17,2)
	_l(hot,-w,-12,4,6,2)
	_l(glow,4,6,w-1,-12)
	_gem(4,-6,6)

func _arm(side:int,w:int=9,stone:bool=false):
	var x:=(21 if side<0 else 18)*side
	var hx:=x+3+(drive if side>0 else -drive/3)
	var hy:=19+u*side-roundi(drive*0.72) if side>0 else 19-u
	var ex:=x+side*9+(drive/3 if side>0 else 0)
	_rod(x,-16,ex,2,w)
	_rod(ex,2,hx,hy,w+1)
	if stone:
		_rock(x,-13,w+6)
		_rock(ex,5,w+1)
	else:
		_o(K,x,-14,w+5,w+3)
		_o(base,x,-15,w+3,w+1)
		_l(lit,x-7,-20,x,-23,2)
		_l(mid,x,-23,x+7,-20,2)
		_l(hot,x-w,-14,x,-9,2)
		_l(glow,x,-9,x+w,-14,2)
	_o(K,hx,hy,w+2,w)
	_o(base,hx,hy-1,w,w-2)
	for i in 3:
		var px:=hx-6+i*5
		_l(mid,px,hy-3,px+2,hy+4,4)
		_l(lit,px,hy-4,px+2,hy+2)
		_l(glow,px+2,hy+5,px+4,hy+9,2)

func _rock(x:int,y:int,r:int):
	_p(K,[x-r-2,y-r/2,x-r/2,y-r-2,x+r/2,y-r-1,x+r+2,y,x+r/2,y+r,x-r/2,y+r+1,x-r-2,y+r/2])
	_p(base,[x-r,y-r/2,x-r/2,y-r,x+r/2,y-r+1,x+r,y,x+r/2,y+r-2,x-r/2,y+r-1,x-r,y+r/2])
	_p(mid,[x-r,y-r/2,x-r/2,y-r,x+r/2,y-r+1,x+r,y,x,y-1,x-2,y+r-2,x-r,y+r/2])
	_l(lit,x-r+2,y-r/2,x-r/2,y-r+1,2)
	_l(lit,x-r/2,y-r+1,x+r/2,y-r+2,2)
	_l(dark,x+1,y-r+1,x-2,y-1,2)
	_l(hot,x-2,y-1,x+3,y+3,2)
	_l(glow,x+3,y+3,x,y+r-2)

func _wraith(length:int=51):
	for i in 6:
		var x:=i*7-22
		var q:=t+i*0.92
		var shift:=roundi(8*cos(q))-9
		var tip:=length+roundi(6*sin(q))
		_p(K,[x-6,-6,x+7,-10,x+6,18,x+shift+4,tip-6,x+shift-2,tip,x+shift-5,tip-16,x-7,17])
		_p(dark if i%2 else base,[x-4,-6,x+4,-6,x+4,17,x+shift+3,tip-7,x+shift-2,tip-2,x+shift-3,tip-18,x-5,18])
		_l(mid,x+4,16,x+shift+2,tip-8)
		_l(hot,x+shift+2,tip-8,x+shift-2,tip-3)
		_b(glow,x+shift-1,tip+1,1,2)

func _mask(x:int,y:int,r:int):
	_o(K,x,y,r+2,r+3)
	_o(base,x,y-1,r,r+1)
	_p(mid,[x-r,y,x-r+3,y-r+4,x,y-r-1,x+6,y-r+2,x+3,y-2])
	_p(K,[x-r+2,y-4,x+2,y-1,x+r,y-5,x+r-2,y+7,x+2,y+12,x-6,y+6])
	_l(hot,x-7,y-2,x+2,y+2,3)
	_l(hot,x+5,y+2,x+11,y-2,3)
	_l(glow,x-7,y-2,x+2,y+2)
	_l(glow,x+5,y+2,x+11,y-2)
	for i in 3: _b(mid,x+i*3-2,y+6,1,4)

func _wolf():
	# Forward pitched hound with a broken ash mane and a trail of embers.
	for i in 5:
		var x:=-38-i*5
		var y:=4-i*6+u
		_p(hot,[x, y+13,x-6,y+6,x-4,y-9,x,y,x+5,y-5,x+7,y+12])
		_l(glow,x-3,y+5,x-4,y-3)
	_rod(-16,4,-47,6+u,11)
	_rod(-47,6+u,-58,-12+u,8)
	_legs(10,true)
	_arm(1)
	_chest(24)
	for i in 6:
		var x:=-26+i*6
		_spike(x,-16,x-17,-29-i*3,9)
	_arm(-1,10)
	a.origin(xx+12+drive/3,yy-26+u)
	_o(K,0,0,19,17)
	_o(base,1,0,17,15)
	_spike(-8,-8,-16,-25,7)
	_spike(9,-10,11,-26,6)
	_p(K,[-11,-4,8,-10,14,-5,30,-1,24,12,4,15,-16,9])
	_p(mid,[-14,-4,7,-9,15,-3,29,-1,23,4,9,4,2,10,-18,9])
	_p(lit,[-14,-4,8,-9,21,-2,7,-5,-19,4])
	_l(K,-3,-5,9,1,6)
	_l(FIRE,-4,-6,8,0,3)
	_l(glow,1,-4,8,0)
	_b(K,24,-2,6,4)
	for i in 4:
		_p(W,[8+4*i,5,11+4*i,5,10+4*i,10+(i%2)*3])
	_l(hot,5,13,21,11,2)

func _jester():
	for i in 6:
		var q:=t*0.35+TAU*i/6
		var x:=roundi(47*cos(q))
		var y:=roundi(36*sin(q))-5
		_b(K,x-6,y-8,13,17)
		_b(lit,x-5,y-7,11,15)
		_b(W,x-4,y-6,9,13)
		_p(hot if i%2 else dark,[x-4,y,x,y-5,x+4,y,x,y+5])
	_wraith()
	_arm(1,7)
	_chest(16)
	_arm(-1,7)
	for s in [-1,1]:
		_p(K,[0,-28,10*s,-48,29*s,-50,36*s,-29,27*s,-37,13*s,-22])
		_p(hot if s>0 else mid,[0,-30,11*s,-46,28*s,-48,34*s,-33,27*s,-40,12*s,-24])
		_l(glow,12*s,-46,27*s,-48,2)
		_o(K,35*s,-28,5,5)
		_o(GOLD,35*s,-28,4,4)
		_b(W,34*s,-30,2,2)
	_o(K,2,-26,15,18)
	_o(lit,2,-26,13,16)
	_p(W,[-11,-30,0,-39,5,-34,3,-10,-7,-16])
	for x in [-4,8]:
		_p(K,[x-4,-28,x,-36,x+4,-28,x,-23])
		_b(glow,x-1,-29,3,2)
	_p(K,[-7,-22,2,-20,11,-22,5,-15,-1,-15])
	_l(hot,-5,-21,3,-18,2)
	_l(mid,3,-18,10,-21,2)

func _giant():
	_legs(14)
	for i in 5:
		var x:=-30+i*15
		_rock(x,-23+absi(i-2)*4,15)
	_rock(3,-26,21)
	_rock(-3,-1,23)
	_arm(1,13,true)
	_arm(-1,13,true)
	_eye(7,-25,10)
	_spike(-26,-22,-30,-37,8)
	_spike(27,-22,38,-41,8)
	_gem(0,1,8)
	for i in 4:
		var x:=(47 if i%2 else -47)
		_rock(x,-11+i*12+u,5-i/2)

func _orbit():
	for s in [-1,1]:
		_b(K,s*31-10,-36,18,54)
		_b(base,s*31-8,-34,14,50)
		for i in 4:
			_b(dark,s*31-6,-32+i*12,10,10)
			_b(mid,s*31-6,-32+i*12,10,2)
			_b(glow,s*31-4,-30+i*12,5,1)
		_l(lit,31*s,-34,s*36,-44,2)
		_o(hot,36*s,-45,2,2)
	_legs()
	_arm(1)
	_chest(20)
	_arm(-1)
	_o(K,2,-25,23,21)
	_o(mid,2,-25,21,19)
	_o(lit,2,-26,20,17)
	_o(K,4,-25,18,15)
	_o(dark,5,-25,15,12)
	for j in 3: _arc(6,-25,13-j*3,10-j*2,0.3*j,hot)
	_o(K,6,-25,6,6)
	_o(glow,7,-25,3,3)
	_b(W,6,-27,2,2)
	_arc(1,-23,49,13,-0.41,glow)
	_arc(1,-23,50,14,-0.41,hot)
	for i in 3:
		var q:=t+TAU*i/3.0
		var pos:=Vector2(48*cos(q),13*sin(q)).rotated(-0.41)
		_o(W,1+roundi(pos.x),-23+roundi(pos.y),2,2)

func _storm():
	for i in 8:
		var y:=52-i*6
		var x:=roundi(7*cos(t+i*0.6))
		_o(base,x,y,7+i*3,5)
		_arc(x,y,11+i*3,5,-0.15,lit)
		_arc(x,y-1,13+i*3,4,-0.15,hot,1)
	_chest(22)
	_arm(1,8)
	_arm(-1,8)
	for i in 8:
		var x:=-34+i*10
		var y:=-28+roundi(5*sin(i+t))
		_o(dark,x,y,12,10)
		_o(base,x,y-4,10,7)
		_o(mid,x,y-6,9,5)
	_mask(2,-23,14)
	for s in [-1,1]:
		var x:int=s*(47+u)
		_p(hot,[x+8*s,-35,x-8*s,-10,x,-12,x-7*s,23,x+12*s,-20,x+3*s,-16])
		_l(glow,x+5*s,-32,x-5*s,-13,2)
		_l(glow,x+5*s,-15,x-6*s,17,2)
		_l(W,x+3*s,-12,x-2*s,-3)
	for i in 5:
		_spike(-10+6*i,-32,-14+8*i,-50+absi(i-2)*5,5)
	_gem(2,-33,4)
	_p(lit,[-9,-17,3,-14,13,-18,11,-4,2,4,-9,-6])
	for i in 4: _l(mid,-7+5*i,-14,-3+4*i,-4,2)

func _iron():
	_wraith(48)
	for i in 4:
		var x:int=[-36,-23,21,34][i]
		var y:=-33-(i%2)*7
		for j in 4:
			_o(hot if j<2 else base,x+roundi(4*sin(t+j)),y-j*4,5-j,4-j)
		_b(K,x-6,y,13,38)
		_b(mid,x-4,y+1,8,35)
		_b(base,x-3,y+2,5,34)
		_b(lit,x-6,y+1,12,2)
	_rod(-33,0,32,0,17)
	_chest(24)
	_arm(-1,9)
	_arm(1,9)
	for s in [-1,1]:
		for i in 3:
			_l(K,s*21-7,-16+i*4,s*21+5,-12+i*4,3)
			_l(glow,s*21-7,-16+i*4,s*21+5,-12+i*4)
	_b(K,-12,-41,31,34)
	_b(base,-10,-39,27,30)
	_b(lit,-9,-38,25,3)
	_b(dark,-8,-32,25,10)
	_b(hot,-7,-29,23,4)
	_b(glow,-6,-28,21,2)
	for i in 5: _b(K,-6+i*5,-19,3,8)
	_gem(4,-5,5)

func _hunter():
	# A low silhouette hangs behind a long porcelain beak.
	for i in 6:
		var x:=-57+roundi(6*sin(t+i*0.8))
		_p(base,[-4,-16+i*5,x+8,-15+i*9,x-6,-7+i*9,x+9,-10+i*9,-8,-8+i*5])
		_l(mid,x+9,-10+i*9,-9,-8+i*5)
	_wraith(44)
	_legs(8,true)
	_chest(17)
	_arm(-1,8)
	_arm(1,7)
	_p(K,[-21,-4,-15,-32,-21,-43,2,-51,20,-40,20,-17,13,-5])
	_p(base,[-19,-6,-13,-33,-18,-42,3,-49,18,-39,17,-17,12,-9])
	_p(dark,[-12,-8,-5,-36,6,-43,17,-34,17,-16,8,-9])
	_l(mid,-17,-40,2,-49,3)
	_l(hot,3,-48,18,-39,2)
	_p(K,[1,-29,14,-34,30,-25,37,-12,24,-17,4,-17])
	_p(lit,[2,-28,16,-32,29,-24,35,-15,24,-20,7,-19])
	_l(mid,15,-26,31,-20,2)
	_eye(6,-28,7)
	_o(glow,18,-32,3,2)
	_l(hot,-19,-12,8,-6,4)
	_l(glow,-17,-13,6,-8)
	for i in 3: _l(lit,24+drive+i*4,23-drive/2,35+drive+i*4,34-drive/2,2)

func _mind():
	# The archivist's loose memory shards orbit eight tendrils.
	for i in 8:
		var x:=-27+i*8
		var last:=Vector2(x,-4)
		for j in 8:
			var q:=t+i*0.86+j*0.52
			var tip:=Vector2(x+sin(q)*(10+j),j*7+cos(i*0.9)*6)
			var width:=maxi(1,9-j)
			a.rod(last,tip,width,dark,base,mid)
			last=tip
		_o(glow,roundi(last.x),roundi(last.y),2,2)
	for i in 12:
		var angle:=TAU*i/12
		var x:=roundi(27*cos(angle))
		var y:=-16+roundi(23*sin(angle))
		_o(K,x,y,11,11)
		_o(base,x,y,10,10)
		_o(mid,x-2,y-2,7,7)
		_o(hot,x-3,y-4,4,4)
		_o(lit,x-4,y-5,2,2)
	_o(K,0,-17,29,23)
	_o(dark,0,-17,26,21)
	_eye(4+u,-16,16)
	_eye(-20,-8,6)
	_eye(21,-4,6)
	_eye(10,-36,5)
	for i in 6:
		var q:=i*PI/3+t*0.3
		var x:=roundi(43*cos(q))
		var y:=-4+roundi(42*sin(q))
		_gem(x,y,4)

func _queen():
	for s in [-1,1]:
		for i in 4:
			var x:int=s*(44+i*4)
			var y:=-34+i*16+u
			_p(dark,[0,-8,x,y,x-s*13,y+13,x-s*10,y+21,0,12])
			_p(base,[0,-8,x-s*4,y+2,x-s*21,y+8,x-s*15,y+17,0,12])
			_l(mid,5*s,-8,x,y,2)
			_l(glow,x-s*4,y+3,x-s*16,y+12)
		for i in 6:
			var x:int=s*(17+roundi(5*sin(t+i*0.4)))
			_o(dark,x,-23+i*9,11,12)
			_o(mid,x,-25+i*9,9,9)
			_o(base,x+s*4,-24+i*9,6,7)
			_l(glow,x+s*4,-31+i*9,x+s*8,-28+i*9)
	_wraith(48)
	_chest(14)
	_arm(-1,6)
	_arm(1,6)
	_o(K,1,-24,15,19)
	_o(lit,1,-24,13,16)
	_p(mid,[-14,-9,-15,-31,-4,-40,11,-39,15,-27,5,-33,-8,-23])
	_p(base,[-14,-15,-8,-34,9,-36,-6,-29])
	for x in [-4,6]:
		_l(K,x-3,-24,x+3,-23,3)
		_b(hot,x,-23,3,3)
		_b(W,x,-23)
	_l(hot,0,-15,6,-16,2)
	for i in 5:
		_p(GOLD,[-15+i*6,-35,-20+i*10,-53+absi(i-2)*5,-8+i*6,-34])
	_gem(0,-35,5)
	var pole:=36+drive/2
	_l(K,pole,-28,pole,46,5)
	_l(GOLD,pole,-28,pole,46,3)
	for i in [-1,0,1]:
		_l(GOLD,pole,-13,pole+8*i,-23,3)
		_l(glow,pole+8*i,-23,pole+8*i,-39+absi(i)*6,3)
	_gem(pole,-18,4)

func _archon(finale:bool):
	for s in [-1,1]:
		var count:=6 if finale else 8
		for i in count:
			var x:int=s*(73-i*4)
			var y:=-52+i*15+u
			if finale:
				_p(K,[s*9,-7,x,y,x-s*13,y+19,x-s*9,y+25,0,23])
				_p(base,[s*11,-8,x-s*4,y+3,x-s*16,y+17,x-s*12,y+20,0,20])
				_p(hot,[s*13,-10,x-s*10,y+8,x-s*27,y+16,0,14])
				_l(lit,s*16,-8,x,y,2)
			else:
				y=-48+i*11+u
				_p(K,[s*8,-8,x,y,x-s*25,y+25,s*7,15])
				_p(mid,[s*12,-8,x-s*4,y+2,x-s*24,y+20,s*7,14])
				_l(lit,s*16,-6,x-s*5,y+3,2)
				_l(hot,x-s*5,y+3,x-s*23,y+20)
	_legs(13)
	_chest(23)
	_arm(-1,11)
	_arm(1,11)
	_mask(2,-26,14)
	if finale:
		for s in [-1,1]:
			_p(K,[s*8,-25,s*25,-31,s*34,-54,s*19,-43,s*10,-41])
			_p(mid,[s*10,-27,s*24,-32,s*31,-49,s*20,-41,s*9,-38])
			_l(lit,s*30,-49,s*18,-37,3)
			_l(hot,s*19,-35,s*10,-30,2)
			for j in 3: _spike(s*(13+j*7),-17,s*(17+j*8),-25-j*4,6)
		for i in 5:
			_p(GOLD,[-13+i*6,-35,-15+i*8,-55+absi(2-i)*5,-6+i*6,-33])
		_gem(2,-36,5)
		_eye(4,-6,9)
		_eye(-22,-14,5)
		_eye(20,-14,5)
	else:
		_arc(1,-44,24,7,0,GOLD)
		_arc(1,-44,25,8,0,glow)
		_l(GOLD,-10,-33,14,-33,3)
		_l(glow,3,-39,3,-18,3)
		_l(lit,-23,-8,-4,7,2)
		_l(lit,-2,9,18,-7,2)
		var staff:=38+drive/2
		_l(K,staff,-27,staff,40,6)
		_l(GOLD,staff,-27,staff,40,3)
		_l(lit,staff-14,-22,staff+14,-22,3)
		for s in [-1,1]:
			var x:int=staff+s*12
			_l(GOLD,x,-22,x-6,-8)
			_l(GOLD,x,-22,x+6,-8)
			_p(glow,[x-7,-8,x+7,-8,x+4,-4,x-4,-4])

func paint(actor,variation:int):
	a=actor
	skin=clampi(variation,0,10)
	var colors:Array=TINT[skin]
	dark=colors[0]
	base=colors[1]
	mid=colors[2]
	lit=colors[3]
	hot=colors[4]
	glow=colors[5]
	t=a.phase
	u=roundi(sin(t)*2)
	v=a.lift
	drive=roundi(a.swing*24)
	xx=a.lean
	yy=-61+v
	a.origin(xx,yy)
	match skin:
		0: _wolf()
		1: _jester()
		2: _giant()
		3: _orbit()
		4: _storm()
		5: _iron()
		6: _hunter()
		7: _mind()
		8: _queen()
		9: _archon(false)
		10: _archon(true)
	if drive>0:
		a.origin(xx,yy)
		_gem(30+drive,-5,4+drive/5)
		for i in 5:
			var q:=t+i*TAU/5
			var x:=roundi(cos(q)*drive*0.8)
			var y:=roundi(sin(q)*drive*0.8)
			_l(glow,30+drive+x,-5+y,30+drive+x*4/5,-5+y*4/5,2)
