extends RefCounted
## All coordinates in this file are visual. Sights never modify the aim ray.
const G=preload("res://scripts/equipment.gd")
const INK:=Color("07101c")
const WHITE:=Color("f8ffe8")
const RUBY:=Color("ff513c")
const GLASS:=Color("aeedeb")
const MINT:=Color("6fffd7")

static func magnification(profile:Dictionary)->float:
	return clampi(profile.get("scope_zoom",135),100,135)*.01

static func ready(h:Dictionary)->bool:
	return h.id==0 and h.hp>0 and h.stance<2 and h.switch_time<=0 and h.reload_time<=0 and h.vault<=0 and h.dash<=0 and not h.get("rescue",false)

static func optic(b)->int:
	var h:Dictionary=b.actors[b.active]
	return G.mods(b.profile,h.stance)[0] if ready(h) else -1

static func focused(b)->bool:
	return not b.autoplay and not b.ui_open and b.delay<=0 and b.actors[b.active].precision and optic(b)==2

static func _stroke(b,a:Vector2,z:Vector2,c:Color):
	b.draw_line(a.round(),z.round(),INK,3)
	b.draw_line(a.round(),z.round(),c,1)

static func _arc(b,p:Vector2,r:float,start:float,end:float,c:Color):
	b.draw_arc(p,r,start,end,22,INK,3)
	b.draw_arc(p,r,start,end,22,c,1)

static func _dot(b,p:Vector2,color:Color):
	b._rect(p.x-1,p.y-1,3,3,INK)
	b._rect(p.x,p.y,1,1,color)

static func reticle(b,p:Vector2,h:Dictionary,gap:int)->bool:
	var id:=optic(b)
	if id<0: return false
	var ads:bool=h.precision
	var recoil:=int(h.kick*.4)
	if not ads:
		for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			_stroke(b,p+axis*gap,p+axis*(gap+4),GLASS)
		_dot(b,p,WHITE if id in [0,14] else (MINT if id==15 else RUBY))
		return true
	match id:
		0,14:
			# Crisp open notch with contrasting front blade.
			for side in [-1,1]:
				var u:=p+Vector2(side*(7+recoil),2)
				_stroke(b,u+Vector2(0,-4),u+Vector2(0,4),WHITE)
				_stroke(b,u+Vector2(0,4),u+Vector2(5*side,4),GLASS)
			_stroke(b,p+Vector2(0,3),p+Vector2(0,10),WHITE)
			_dot(b,p,Color("ffdb74"))
		1:
			b.draw_circle(p,5.,Color(RUBY,.16))
			b.draw_circle(p,2.5,INK)
			b.draw_circle(p,1.65,RUBY)
			b._rect(p.x,p.y,1,1,Color("fff6dc"))
			for side in [-1,1]:
				var u:=float(side)*(14+recoil)
				b.draw_line(p+Vector2(u,-3),p+Vector2(u,3),Color(WHITE,.75),1)
		2:
			# Glass edge, central chevron, horizontal stadia and drop ticks.
			for k in 4:
				_arc(b,p,38,k*PI/2+.23,k*PI/2+1.34,Color(GLASS,.53))
			for side in [-1,1]:
				_stroke(b,p,p+Vector2(side*5,5),RUBY)
				_stroke(b,p+Vector2(side*(9+recoil),1),p+Vector2(side*30,1),WHITE)
				for x in [15,23]:
					_stroke(b,p+Vector2(side*x,0),p+Vector2(side*x,-2),GLASS)
			_stroke(b,p+Vector2(0,9),p+Vector2(0,27),WHITE)
			for i in 3:
				var y:=12+i*6
				_stroke(b,p+Vector2(-5+i,y),p+Vector2(5-i,y),GLASS)
			_dot(b,p,RUBY)
		15:
			var r:=11+recoil
			for k in 4:
				_arc(b,p,r,k*PI/2+.19,k*PI/2+1.38,MINT)
				var axis:=Vector2.from_angle(k*PI/2)
				_stroke(b,p+axis*(r-2),p+axis*(r+4),WHITE)
			_dot(b,p,MINT)
	if h.kick>0:
		var y:=p.y-12-recoil
		b._rect(p.x-1,y,3,1,b.GOLD)
	return true

static func beam(b,source:Vector2,point:Vector2,hit:bool,own:bool):
	var direction:=source.direction_to(point)
	var strength:=1. if own else .45
	var pulse:=.92+.08*sin(b.seconds*15.)
	b.draw_line(source,point,Color("ff3a28",.14*strength),3.)
	b.draw_line(source,point,Color("ff5944",.83*strength*pulse),1.)
	b.draw_circle(source,2.,Color("ff4828",.4*strength))
	b.draw_line(source,source+direction*minf(7.,source.distance_to(point)),Color("ffab72",.85*strength))
	if hit:
		b.draw_circle(point,5.,Color("fa1b0b",.28*strength))
		b.draw_circle(point,2.4,Color("ff3a23",.9*strength))
		b._rect(roundf(point.x)-1,roundf(point.y)-1,2,2,Color("fff2d9",strength))
