extends RefCounted
## Source rows are R/L. Actors.draw mirrors the full actor after rasterizing it.
## Normalize the requested row just once, so hands and gear share a coordinate system.
const ATLAS := preload("res://art/gear/Bradley_World_48x24.png")
const Mods=preload("res://scripts/attachments.gd")
const CELL := Vector2i(48, 24)
const PIVOT := Vector2i(24, 12)
const GRIP_OFFSETS := [Vector2i(-8, 1), Vector2i(-5, 1), Vector2i(-8, -1)]
const HALF := Vector2i(48,48)
# End of the bore measured on the 48 x 24 sheet relative to the grip.
const BORE := [Vector2(29,-6), Vector2(13,-6)]
static func extra_tip(slot:int,ids:Array)->int:
	if ids.is_empty(): return 0
	if slot==0: return {10:8,11:1,12:2}.get(int(ids[3]),0)
	return {18:14,20:2}.get(int(ids[2]),0)

# Wrist relative to the feet. Keys are projections at 30 degree intervals.
# Shoulder, trigger and guard move as a unit even when aiming near vertical.
const RIFLE:=[Vector2(14,-59),Vector2(13,-58),Vector2(10,-55),Vector2(7,-51),Vector2(7,-47),Vector2(8,-43),Vector2(9,-41)]
const PISTOL:=[Vector2(14,-65),Vector2(14,-62),Vector2(15,-58),Vector2(16,-52),Vector2(14,-45),Vector2(10,-41),Vector2(8,-39)]
static func wrist(slot:int,angle:float,low:bool,focus:float,rise:int,ids:Array,kick:=0.)->Vector2:
	var u:=clampf(3.+angle/(PI/6.),0.,6.)
	var i:=mini(5,floori(u))
	var points:Array=RIFLE if slot==0 else PISTOL
	var hand:Vector2=points[i].lerp(points[i+1],u-i)
	hand+=Vector2(-2.0 if slot else 0.,(6. if slot==0 else 7.)*cos(angle))*(1.-focus)
	if low:
		hand+=Vector2(3.,18.-rise)
	if angle>0.:
		var tip:Vector2=BORE[slot]+Vector2(extra_tip(slot,ids),0)
		hand.y=minf(hand.y,-3.-tip.rotated(angle).y)
	if low and slot==0: hand.x+=smoothstep(.65,1.35,absf(angle))*2.
	return hand-Vector2.from_angle(angle)*kick*1.8

static func firing_tip(slot:int,low:bool,angle:float,ids:Array=[],focus:=true,rise:=6,kick:=0.)->Vector2:
	var grip:=wrist(slot,angle,low,float(focus),rise,ids,kick)
	return grip+(BORE[slot]+Vector2(extra_tip(slot,ids),0)).rotated(angle-kick*(.115 if slot else .055))

static func elbow(a:Vector2i,b:Vector2i,near:bool,tilt:float)->Vector2i:
	# Foreshortening limits the projected arc. Folding happens at the
	# elbow rather than by stretching the cuff or moving a fixed endpoint.
	var d:=Vector2(b-a)
	var offset:=sqrt(maxf(0.,13.5*13.5-d.length_squared()*.25))
	var bend:=Vector2(-.66,.96).rotated(tilt*.44) if near else Vector2(.04,1.)
	if not near and tilt>.0:
		bend=Vector2.from_angle(lerpf(1.5,-.08,smoothstep(.12,1.40,tilt)))
	var normal:=Vector2(-d.y,d.x).normalized()
	normal*=clampf(normal.dot(bend)*2.,-1.,1.)
	var flex:=bend.normalized().lerp(normal,.30).normalized()*minf(10.,offset)
	if not near and tilt<-.1: flex.x=absf(flex.x)
	# Limit foreshortening along the upper arm, retaining the lateral fold.
	var axis:=d.normalized()
	var along:=flex.dot(axis)
	var allowance:=maxf(0.,15.-d.length()*.5)
	flex-=axis*(along-clampf(along,-allowance,allowance))
	return a+Vector2i((d*.50+flex).round())

static var cells: Dictionary = {}
static var turns: Dictionary = {}

static func _cell(slot: int, left: bool, detached: bool, mods:Array=[]) -> Image:
	if slot<2: return Mods.compose(slot,mods,Mods.WORLD,left,detached)
	var key := Vector3i(slot, int(left), int(detached))
	if cells.has(key):
		return cells[key]
	var source := ATLAS.get_image().get_region(Rect2i(Vector2i(slot, int(left))*CELL, CELL))
	source.convert(Image.FORMAT_RGBA8)
	if left:
		source.flip_x()
	cells[key] = source
	return source

## Inverse map about the glove anchor on the integer sprite grid. No filtering.
static func stamp(target: Image, hand: Vector2i, slot: int, angle: float, left: bool, detached := false, mods:Array=[]) -> void:
	var anchor: Vector2i = PIVOT + GRIP_OFFSETS[slot]
	var source := _cell(slot, left, detached,mods)
	anchor+=(source.get_size()-CELL)/2
	if angle == 0.0:
		target.blend_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), hand - anchor)
		return
	var key := [slot,left,detached,roundi(angle*1000),mods]
	if not turns.has(key):
		var rotated := Image.create_empty(HALF.x*2, HALF.y*2, false, Image.FORMAT_RGBA8)
		var ink := source.get_used_rect()
		var bounds := Rect2(Vector2(ink.position - anchor).rotated(angle), Vector2.ZERO)
		for corner: Vector2i in [ink.end, Vector2i(ink.position.x, ink.end.y), Vector2i(ink.end.x, ink.position.y)]:
			bounds = bounds.expand(Vector2(corner - anchor).rotated(angle))
		var co := cos(angle)
		var si := sin(angle)
		for y in range(floori(bounds.position.y)-1, ceili(bounds.end.y)+1):
			for x in range(floori(bounds.position.x)-1, ceili(bounds.end.x)+1):
				var uv := Vector2i(roundi(x*co+y*si), roundi(-x*si+y*co)) + anchor
				if ink.has_point(uv):
					rotated.set_pixelv(Vector2i(x, y) + HALF, source.get_pixelv(uv))
		turns[key.duplicate(true)] = rotated
		if turns.size() > 384:
			turns.erase(turns.keys()[0])
	target.blend_rect(turns[key], Rect2i(Vector2i.ZERO, HALF*2), hand - HALF)
