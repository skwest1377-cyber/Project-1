extends RefCounted
## Relative displacement of the front plate, driven by changes in the torso's
## velocity. Only the final pixel offset is used in a cached drawing.
const LIMIT:=2.0
const OMEGA:=22.0
const DAMP:=.52
var offset:=0.0
var speed:=0.0
var last_v:=0.0
var pixel:=0

func step(dt:float,vertical:float,travel:float,cycle:float,crouch:bool,grounded:bool)->int:
	if dt<=0.0: return pixel
	var velocity:=vertical*.12
	if grounded:
		# Derivative of the same two contacts per stride used by HeroArt.
		var rate:=32.0 if crouch else 20.0
		var phase:=cycle*rate*TAU/6.0
		var omega:=minf(travel/161.0,1.3)*rate*TAU/6.0
		velocity=cos(phase)*omega*(.84 if crouch else 1.36)
	speed=clampf(speed-(velocity-last_v),-89,89)
	last_v=velocity
	var left:=minf(dt,.1)
	while left>.000001:
		var h:=minf(left,1.0/120.0)
		speed-=h*(OMEGA*OMEGA*offset+2*DAMP*OMEGA*speed)
		offset+=speed*h
		if absf(offset)>LIMIT:
			offset=signf(offset)*LIMIT
			speed*=.12
		left-=h
	if is_zero_approx(velocity) and absf(offset)<.025 and absf(speed)<.5:
		speed=0
		offset=0
	if absf(pixel-offset)>.60: pixel=roundi(offset)
	return pixel

func follow(h:Dictionary,dt:float)->int:
	var on_floor:bool=h.y>=283.99 and h.vault<=0
	var travel:=Vector2(h.vx,h.vdepth/.78).length() if h.dash<=0 and h.hp>0 else 0.
	var vertical:float=h.vy
	if h.vault>0: vertical=96.0*(1.0-h.vault*2.0/.42)/.42
	return step(dt,vertical,travel,h.walk_cycle,h.crouch,on_floor)
