extends RefCounted
## All offsets are in the same local pixel grid, rooted at the skull.
## Head, ribbon and ponytail use the same anchor even at maximum elevation.
const K:=0x19152b
const D:=0x302038
const W:=0xfffcf2
const PEACH:=0xffd0ad
const SKIN:=0xffdebf
const SHADE:=0xe99977
const LIP:=0x954441
const RIM:=0xad523d
const PINK:=0xff9a8c
const GOLD:=0xffbd73
const GLOW:=0xffefa9
const BLONDE:=0xffd389
const SUN:=0xf19257
const TONE:=0xd56e48
const ROOT:=0x93413a
const STUBBLE:=0x764335
const TAN:=0xe99b6c
const BRONZE:=0xa35b41
const HAIR:=0x4c2b29

static func _head(a,girl:bool):
	var anchor:Vector2i=a.head_anchor(girl)
	a.origin(anchor.x,anchor.y)

# A lock has a dark outside edge and two curls with offset highlights.
static func _lock(a,from:Vector2,bend:Vector2,bend2:Vector2,to:Vector2,width:float,ink:int,body:int,gleam:int):
	var l:=[]
	var r:=[]
	var n:=[]
	for i in 11:
		var t:=i*0.1
		var pos:=from.bezier_interpolate(bend,bend2,to,t)
		var tangent:=from.bezier_derivative(bend,bend2,to,t).normalized()
		var normal:=Vector2(-tangent.y,tangent.x)
		var radius:=width*(0.4+0.6*sin(PI*minf(1.0,t+0.08)))*clampf(3.6*(1-t),0,1)
		var left:=pos-normal*radius
		var right:=pos+normal*radius
		l.append(left.round())
		r.append(right.round())
		n.append(normal)
	var outline:=[]
	var fill:=[]
	var shine:=[]
	for i in 11:
		var j:=10-i
		outline.append_array([l[i].x,l[i].y])
		fill.append_array([roundi(l[i].x+n[i].x),roundi(l[i].y+n[i].y)])
		shine.append_array([roundi(lerpf(l[i].x,r[i].x,0.58)),roundi(lerpf(l[i].y,r[i].y,0.58))])
	for j in 11:
		var i:=10-j
		outline.append_array([r[i].x,r[i].y])
		fill.append_array([roundi(r[i].x-n[i].x),roundi(r[i].y-n[i].y)])
		shine.append_array([roundi(lerpf(l[i].x,r[i].x,0.82)),roundi(lerpf(l[i].y,r[i].y,0.82))])
	a.p(ink,outline)
	a.p(body,fill)
	if width>3: a.p(gleam,shine)

static func tail(a):
	_head(a,true)
	var q:float=a.phase
	var moving:bool=a.striding or a.act=="dodge"
	var push:=10 if moving else 0
	var high:=12 if moving else 0
	if a.air:
		push=8
		high=(a.air-5)*3
	if a.act=="vault":
		push=14
		high=12+roundi(sin(a.f*PI/15)*8)
	if a.hit:
		push+=roundi(a.swing*5)
		high+=roundi(a.swing*5)
	var flick:=3.0 if moving else 1.8
	var tip_x:float=-33-push+roundi(flick*sin(q-1.3))
	var tip_y:float=43-high+roundi(flick*cos(q-1.9))
	var sweep:float=-28-push*0.44+roundi(1.6*sin(q-0.65))
	var root:=Vector2(-9,5)
	_lock(a,root,Vector2(-28,-9),Vector2(sweep+9,29),Vector2(tip_x+8,tip_y+6),8,ROOT,TONE,GOLD)
	_lock(a,root,Vector2(-26,-10),Vector2(sweep,30-high*0.68),Vector2(tip_x,tip_y),8.8,ROOT,SUN,BLONDE)
	_lock(a,root,Vector2(-28,-12),Vector2(sweep-6,20-high*0.68),Vector2(tip_x-4,tip_y-4),5.8,TONE,GOLD,GLOW)
	_lock(a,root,Vector2(-19,-6),Vector2(sweep+8,10-high*0.25),Vector2(tip_x+1,tip_y-1),5.7,TONE,BLONDE,GLOW)
	_lock(a,root,Vector2(-20,-6),Vector2(sweep+9,20-high*0.5),Vector2(tip_x+11,tip_y+1),3.7,TONE,GOLD,BLONDE)
	_lock(a,root,Vector2(-27,-12),Vector2(sweep-9,17-high*0.64),Vector2(tip_x-8,tip_y-8),1.4,SUN,GOLD,GLOW)
	a.line(GLOW,-23,2,-19,0,2)
	a.line(GLOW,-19,0,-16,0)
	# Loose silk tails trail the tied knot with a different phase.
	var ribbon_x:=roundi(-21-push*0.8+2*cos(q-1.1))
	var ribbon_y:=roundi(29-high*0.7+2*sin(q-0.6))
	a.p(K,[-9,5,-13,6,ribbon_x-5,ribbon_y,ribbon_x+1,ribbon_y-3,ribbon_x+4,ribbon_y+1,-6,9])
	a.p(a.d[1],[-9,6,-13,9,ribbon_x-3,ribbon_y-2,ribbon_x+1,ribbon_y-5,ribbon_x+3,ribbon_y-1,-7,8])
	a.line(a.d[2],-10,9,ribbon_x+1,ribbon_y-7,2)

static func collar(a,girl:bool):
	a.origin(a.lean,a.lift)
	a.p(K,[-6,-72,6,-72,8,-60,3,-56,-6,-59])
	a.p(SHADE if girl else STUBBLE,[-5,-70,5,-70,6,-61,2,-59,-4,-61])
	if girl:
		a.p(a.d[0],[-10,-63,-7,-67,1,-62,8,-64,6,-59,0,-56,-8,-59])
		a.line(a.d[2],-6,-65,1,-61,2)
		a.line(a.G,-5,-60,1,-57)
		a.line(a.GL,1,-57,7,-60)
		a.star(1,-59)
	else:
		a.p(a.c[0],[-8,-66,0,-63,7,-65,8,-58,-7,-58])
		a.line(a.c[3],-8,-66,0,-62,2)
		a.line(a.c[2],0,-62,7,-64)

static func _eyes(a,girl:bool):
	var mood:String=a.emotion
	var eyes_closed:bool=mood in ["hit","down"] or (mood=="idle" and a.f==11)
	var fierce:=mood in ["focus","attack"]
	var raise:=-1 if mood in ["talk","victory"] else 0
	var brow:=RIM if girl else HAIR
	var y:=12 if girl else 13
	var iris:=0x1366aa if girl else 0x375578
	var deep:=0x162553 if girl else 0x32263b
	var light:=0x74e4ff if girl else 0x93c0d0
	var x:=0 if girl else 1
	if mood in ["lowHP","down"]:
		a.line(brow,x-1,y-2,x+4,y-4)
		a.line(brow,8,y-4,10,y-2)
	else:
		a.line(brow,x-1,y+raise-4,x+4,y+raise-(2 if fierce else 3),1 if girl else 2)
		a.line(brow,8,y+raise-(2 if fierce else 3),11,y+raise-4,1 if girl else 2)
	if mood=="hit":
		a.line(D,x-1,y-2,x+4,y,2)
		a.line(D,x-1,y+2,x+4,y)
	elif eyes_closed or (girl and mood=="victory"):
		a.line(D,x-1,y,x+1,y+1)
		a.line(D,x+1,y+1,x+5,y,1)
		a.box(D,x+2,y+1,2)
	else:
		var height:=4 if girl else 3
		if fierce or mood=="lowHP": height-=1
		a.box(W,x,y,6-x,height)
		a.box(deep,2,y,4,height)
		a.box(iris,3,y,2,height)
		a.box(light,3,y+height-1,2)
		a.line(K,x-1,y-1,5,y+(0 if fierce else -1))
		a.box(K,x,y-1,3)
		if girl:
			a.box(K,x-2,y-2,2)
			a.box(K,x-1,y)
			a.box(D,x+1,y+height,3)
		a.box(W,4,y)
		if height>=4: a.box(0xacecff,2,y+2)
	if mood=="hit":
		a.line(D,8,y,11,y-2)
		a.line(D,8,y,11,y+2)
	elif eyes_closed:
		a.line(D,8,y,11,y+1)
	else:
		a.box(W,8,y,3,3 if girl else 2)
		a.box(deep,9,y,2,3 if girl else 2)
		a.box(iris,9,y+1,2)
		if girl:
			a.box(light,9,y+2,2)
			a.box(W,10,y)
		a.line(K,8,y if fierce else y-1,11,y-1)
		a.box(K,11,y)
	if mood=="lowHP":
		a.box(0x9ceeff,-2,y,1,4)
		a.box(0x5edfff,-3,y+2,3,3)
		a.box(W,-3,y+2,1,2)
		a.box(0x397d99,-2,y+5,2)
		a.line(0xb14b4b,1,y+4,2,y+3)

static func _mouth(a,girl:bool):
	var mood:String=a.emotion
	var y:=18
	var open_mouth:bool=(a.talking and a.f%5!=0) or mood=="attack"
	if open_mouth:
		a.box(0x732d40,4,y,5,2)
		if a.f%4<3:
			a.box(PINK,5,y+1,3)
			a.box(LIP,5,y+2,3)
		a.box(W,5,y,3)
	elif mood=="victory":
		a.box(0x6b3133,3,y-1,6,3)
		a.box(W,3,y-1,6,2)
		a.box(0x743f32,2,y-2,1,2)
		a.box(PINK,5,y+1,2)
	elif mood=="idle" and girl:
		a.line(LIP,3,y-1,5,y)
		a.line(LIP,5,y,8,y)
	elif mood=="hit":
		a.box(0x692637,4,y-1,5,4)
		a.box(W,5,y-1,4)
		a.box(PINK,5,y+1,3)
	elif mood in ["lowHP","hit","down"]:
		a.line(LIP,4,y+1,5,y)
		a.box(LIP,5,y,3)
		a.box(LIP,8,y+1)
	else:
		a.box(LIP if girl else HAIR,4,y,5)

static func hikari(a):
	collar(a,true)
	_head(a,true)
	# Full cranium, jaw and ear. The lower face overlaps the scarf.
	a.p(K,[-11,7,-6,1,3,0,10,3,13,10,12,17,6,23,0,22,-8,17])
	a.p(SHADE,[-8,7,3,1,10,4,12,11,11,17,6,22,1,21,-7,16])
	a.p(SKIN,[-4,6,7,4,11,8,12,15,9,19,6,21,2,20,-3,16])
	a.orb(RIM,-5,15,3,3)
	a.orb(PEACH,-5,15,2,2)
	a.box(PINK,-2,16,4)
	a.box(0xffb296,1,17,2)
	a.box(PINK,9,16,2)
	a.box(SHADE,7,16)
	a.box(W,-5,18,2)
	_eyes(a,true)
	_mouth(a,true)
	# Hair cap, swept bangs, cheek locks and star bow.
	a.p(ROOT,[-12,10,-10,4,-4,0,5,0,10,2,14,7,14,14,11,8,9,6,7,12,4,6,-2,12,-9,18])
	a.p(GOLD,[-11,10,-9,4,-3,1,5,1,10,3,13,7,14,11,9,5,7,10,4,5,-3,11,-8,15])
	a.p(BLONDE,[-11,10,-8,4,-2,1,5,1,8,4,7,9,5,3,1,6,-5,10,-10,13])
	a.p(GLOW,[-9,7,-6,3,0,2,3,2,-2,4,-4,6])
	a.line(SUN,-9,9,-4,7)
	a.line(GLOW,-8,11,-2,7)
	a.line(TONE,5,1,6,6)
	a.line(GLOW,7,2,8,5)
	a.p(ROOT,[-7,8,-2,7,-3,14,-1,20,0,28,-4,23,-7,15])
	a.p(BLONDE,[-6,9,-2,7,-4,14,-2,20,-1,26,-5,20])
	a.line(GLOW,-5,13,-4,18,2)
	a.line(GOLD,-4,17,-2,24)
	a.p(SUN,[-11,9,-8,6,-6,16,-8,22,-10,16])
	a.line(GOLD,-10,10,-9,18)
	a.line(TONE,1,1,5,-3)
	a.box(SUN,5,-3,4)
	a.line(GOLD,6,-2,9,-2)
	a.line(GOLD,10,-2,12,1)
	a.p(K,[-9,5,-13,-2,-17,-3,-17,2,-15,6,-21,8,-17,14,-11,11,-8,7])
	a.p(a.d[1],[-10,5,-13,-1,-16,-2,-16,2,-13,7,-19,9,-16,13,-11,10])
	a.p(a.d[2],[-11,6,-15,0,-15,3,-13,7,-18,9,-16,11])
	a.line(a.d[3],-15,0,-12,3)
	a.line(a.d[2],-17,9,-12,8)
	a.star(-10,6)

static func brad(a):
	collar(a,false)
	_head(a,false)
	a.p(K,[-10,5,4,2,11,6,12,14,13,17,11,22,6,25,-2,24,-9,18])
	a.p(STUBBLE,[-9,6,6,5,11,9,11,15,12,17,10,22,6,24,-2,22,-8,16])
	a.p(BRONZE,[-4,8,10,7,12,17,9,21,4,21,-4,17])
	a.p(TAN,[-2,9,10,8,11,16,9,19,5,20,-3,17])
	a.p(PEACH,[-1,11,7,9,10,11,8,17,4,17,0,15])
	a.line(BRONZE,7,13,9,16)
	a.box(0xffd79a,8,15,2)
	a.box(BRONZE,7,16,3)
	a.box(HAIR,1,20,2)
	a.box(HAIR,4,22,5)
	a.box(BRONZE,4,21,4)
	for i in 4:
		a.box(HAIR,i*3-1,19+(i%2)*2)
	_eyes(a,false)
	_mouth(a,false)
	if a.emotion!="lowHP":
		a.line(0xffcf94,-1,18,2,15)
		a.line(0x843832,-2,17,2,14)
		a.box(0xac4c34,-1,14,1,2)
	# Padded helmet, headset, hair fringe and raised mic.
	a.stamp(-12,0,"......kkkkkkkkkk/....kk3555544333kk/...k34445554433322kk/..k33455444222334332kk/.k31444432211333432112k/.k22332111222112232233k/k123312232211111111112kk/k11112221111122222333443kk/kkk1111111kkkkkkkkkkkkkkkk/...kkkkkkk",{"k":K,"1":a.c[0],"2":a.c[1],"3":a.c[2],"4":a.c[3],"5":a.c[4]})
	a.box(a.c[0],-7,3,8,3)
	a.box(a.c[4],-6,3,6,1)
	a.box(a.c[3],-6,5,6,1)
	a.p(HAIR,[-5,8,4,8,1,10,0,9,-3,13,-3,10,-6,12])
	a.box(K,-6,11,2,10)
	a.line(a.c[2],-4,13,-3,20,2)
	a.line(K,-4,19,1,23,2)
	a.orb(K,-8,13,5,6)
	a.orb(a.c[0],-8,13,4,5)
	a.box(a.c[2],-11,10,6,6)
	a.box(a.c[3],-10,10,5)
	a.box(a.c[1],-10,12,4,4)
	a.box(0x72e2db,-11,14,2)
	a.line(K,-7,17,-3,22,2)
	a.line(K,-3,22,2,21,2)
	a.box(K,1,19,3,3)
	a.box(a.c[2],1,19,2)
