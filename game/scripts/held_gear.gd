extends RefCounted
## Source rows are R/L. Actors.draw mirrors the full actor after rasterizing it.
## Normalize the requested row just once, so hands and gear share a coordinate system.
const ATLAS := preload("res://art/gear/Bradley_World_48x24.png")
const CELL := Vector2i(48, 24)
const PIVOT := Vector2i(24, 12)
const GRIP_OFFSETS := [Vector2i(-8, 1), Vector2i(-5, 1), Vector2i(-8, -1)]
const HALF := Vector2i(36, 36)
static var cells: Dictionary = {}
static var turns: Dictionary = {}

static func _cell(slot: int, left: bool, detached: bool) -> Image:
	var key := Vector3i(slot, int(left), int(detached))
	if cells.has(key):
		return cells[key]
	var source := ATLAS.get_image().get_region(Rect2i(Vector2i(slot, int(left))*CELL, CELL))
	source.convert(Image.FORMAT_RGBA8)
	if left:
		source.flip_x()
	if detached:
		if slot == 0:
			source.fill_rect(Rect2i(22, 11, 7, 8), Color.TRANSPARENT)
		elif slot == 1:
			source.fill_rect(Rect2i(15, 16, 7, 2), Color.TRANSPARENT)
	cells[key] = source
	return source

## Inverse map about the glove anchor on the integer sprite grid. No filtering.
static func stamp(target: Image, hand: Vector2i, slot: int, angle: float, left: bool, detached := false) -> void:
	var anchor: Vector2i = PIVOT + GRIP_OFFSETS[slot]
	var source := _cell(slot, left, detached)
	if angle == 0.0:
		target.blend_rect(source, Rect2i(Vector2i.ZERO, CELL), hand - anchor)
		return
	var key := Vector4i(slot, int(left), int(detached), roundi(angle*1000))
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
		turns[key] = rotated
		if turns.size() > 384:
			turns.erase(turns.keys()[0])
	target.blend_rect(turns[key], Rect2i(Vector2i.ZERO, HALF*2), hand - HALF)
