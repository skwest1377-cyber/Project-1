extends RefCounted
## Adapter from the supplied 120 x 96 artwork to the game's foot-based actor coordinates.
const CELL := Vector2i(120, 96)
const PIVOT := Vector2i(60, 90)
const STATES := {"idle": 0, "blink": 1, "run": 2, "jump": 3, "crouch": 4}
const HEAD_ORIGINS := [Vector2i(60, 9), Vector2i(61, 15)]
const CAMO := [0x2c2529, 0x483a31, 0x705b3c, 0xa87750, 0xc68c5f]
const MANTLE := [0x1c1237, 0x221a49, 0x29255e, 0x424786]
## Horizontal spans of the plate carrier and pauldron in the idle image.
const CARRIER := [[58, 69], [57, 70], [56, 70], [56, 69], [57, 69], [58, 68], [58, 67], [59, 65]]
const PAULDRON := [[51, 55], [50, 56], [49, 58], [49, 59], [49, 59], [48, 59], [48, 59], [49, 57], [51, 56]]
static var images: Dictionary = {}
static var variants: Dictionary = {}

static func row(kind: String) -> int:
	return 1 if kind == "hikari" else 0

static func blinking(kind: String, time: float) -> bool:
	var open_time := 2.410 if kind == "hikari" else 3.150
	var blink_time := 0.115 if kind == "hikari" else 0.105
	return fposmod(time, open_time + blink_time) >= open_time

static func mode(kind: String, action: String, params: Dictionary) -> String:
	if kind not in ["brad", "hikari"] or not STATES.has(action):
		return ""
	if params.get("aim", 0) != 0 or params.get("peek", false) or params.get("precision", false):
		return ""
	if params.get("talking", false) or params.get("emotion", "idle") not in ["idle", "focus"]:
		return ""
	if kind == "hikari" and params.get("slot", 3) != 3:
		return ""
	return "blink" if action == "idle" and params.get("blink", false) else action

static func _source(name: String) -> Image:
	if not images.has(name):
		var path := "res://art/heroes/" + name + ".png"
		if not ResourceLoader.exists(path, "Texture2D"):
			return null
		var texture := load(path) as Texture2D
		if texture == null:
			return null
		var data := texture.get_image()
		if data == null or data.is_empty():
			return null
		data.convert(Image.FORMAT_RGBA8)
		images[name] = data
	return images[name]

static func _dye(color: Color, hero: int, palette: int) -> Color:
	if palette == 0:
		return color
	if hero == 1:
		var value := clampf(color.v * (1.16 if palette == 1 else 1.12), 0, 1)
		return Color.from_hsv(0.976 if palette == 1 else 0.465, color.s, value, color.a)
	if palette == 1:
		return Color.from_hsv(0.575, color.s * 0.72, color.v, color.a)
	return Color.from_hsv(0.606, color.s * 0.24, minf(1.0, color.v * 1.30 + 0.09), color.a)

static func shades(hero: int, palette: int) -> Array:
	var result: Array = []
	for rgb in MANTLE if hero == 1 else CAMO:
		result.append(_dye(Color.hex((rgb << 8) | 255), hero, palette).to_rgba32() >> 8)
	return result

static func _cell(name: String, index: Vector2i, hero: int, palette: int) -> Image:
	var id := "%s/%s/%d/%d" % [name, index, hero, palette]
	if variants.has(id):
		return variants[id]
	var source := _source(name)
	if source == null:
		return null
	var region := Rect2i(index * CELL, CELL)
	var sprite := source.get_region(region)
	if palette > 0:
		var mask: Image
		var mask_cell := index
		match name:
			"rig_heads", "rig_tail":
				mask = _source("field_uniform_mask")
				mask_cell.y = hero
			_:
				mask = _source(name + "_uniform_mask")
		if mask != null:
			var mask_offset := mask_cell * CELL
			for y in CELL.y:
				for x in CELL.x:
					var original := sprite.get_pixel(x, y)
					if original.a == 0:
						continue
					var weight := mask.get_pixelv(mask_offset + Vector2i(x, y)).a
					if weight > 0:
						sprite.set_pixel(x, y, original.lerp(_dye(original, hero, palette), weight))
	variants[id] = sprite
	return sprite

static func field_frame(kind: String, state: String, frame: int, palette: int) -> Image:
	var hero := row(kind)
	if state == "run":
		var stride := posmod(frame, 12) / 3
		if stride > 0:
			var step := _cell("run", Vector2i(stride - 1, hero), hero, palette)
			if step != null:
				return step
	return _cell("field", Vector2i(STATES[state], hero), hero, palette)

## Mask the old prop on the working canvas, never on the shared source.
## Coordinates are in the original 120 x 96 cell. Preserve the face, sleeve,
## legs, belt and elbows; the exposed vest is redrawn in the selected palette.
const CUTS := [
	[Rect2i(54,40,45,15), Rect2i(67,55,9,3)],
	[Rect2i(54,40,45,15), Rect2i(67,55,9,3)],
	[Rect2i(59,46,41,13), Rect2i(69,59,10,4)],
	[Rect2i(68,22,24,9), Rect2i(61,31,31,14), Rect2i(55,37,6,8)],
	[Rect2i(56,56,44,13), Rect2i(69,69,8,5)]
]
const ELBOW := [Vector2i(52,49), Vector2i(52,49), Vector2i(57,53), Vector2i(52,41), Vector2i(53,67)]
const CHEST := [Vector2i(54,40), Vector2i(54,40), Vector2i(59,46), Vector2i(55,33), Vector2i(56,56)]

static func bradley_base(a, state: String) -> Vector2:
	var pose: int = STATES[state]
	for rect: Rect2i in CUTS[pose]:
		a.img.fill_rect(Rect2i(rect.position + a.BASE - PIVOT, rect.size), Color.TRANSPARENT)
	var torso := Vector2i(CHEST[pose]) - PIVOT
	a.origin(torso.x, torso.y)
	var bottom := 12 if pose == 3 else 15
	var ink: Array = a.c
	a.p(a.INK, [0,0, 15,0, 17,3, 16,bottom, 0,bottom])
	a.p(ink[1], [0,0, 14,0, 16,3, 15,bottom-2, 0,bottom-1])
	for i in range(3):
		var x := i*5
		a.box(ink[0],x,2,5,8)
		a.box(ink[2],x+1,3,4,5)
		a.box(ink[3],x+1,3,3)
		a.box(ink[1],x+1,5,4,2)
		a.box(ink[4],x+1,5,1,2)
	a.box(ink[0],0,bottom-3,16,2)
	a.box(ink[3],5,bottom-3,4,2)
	a.box(ink[1],6,bottom-2,2)
	if state == "crouch":
		a.p(ink[0], [9,14, 18,13, 21,11, 22,17, 16,20, 9,19])
		a.p(ink[1], [9,17, 18,14, 19,13, 20,17, 14,19, 10,19])
		a.line(ink[2],11,18,18,15,2)
	elif state in ["idle", "blink"]:
		a.p(ink[0],[7,14, 14,13, 18,18, 10,18])
		a.line(ink[1],11,16,15,17,2)
	a.origin()
	return Vector2(Vector2i(ELBOW[pose]) - PIVOT)

static func armor_detail(a, girl: bool) -> void:
	var hero := int(girl)
	var source := _cell("field", Vector2i(0, hero), hero, a.uniform)
	if source == null:
		return
	var spans := PAULDRON if girl else CARRIER
	var sample_origin := Vector2i(48, 35) if girl else Vector2i(56, 35)
	var destination := Vector2i(-14, -63) if girl else Vector2i(-8, -60)
	destination += a.BASE + Vector2i(a.lean, a.lift)
	for index in spans.size():
		var left: int = spans[index][0]
		var width: int = spans[index][1] - left + 1
		a.img.blend_rect(source, Rect2i(left, sample_origin.y + index, width, 1),
			destination + Vector2i(left - sample_origin.x, index))

static func head(a, girl: bool) -> bool:
	var hero := int(girl)
	var closed: bool = a.emotion in ["hit", "down"] or a.blinking
	var source := _cell("rig_heads", Vector2i(int(closed), hero), hero, a.uniform)
	if source == null:
		return false
	a.img.blend_rect(source, Rect2i(Vector2i.ZERO, CELL), a.sprite_head - HEAD_ORIGINS[hero] + a.BASE)
	_expression(a, girl)
	return true

static func tail(a) -> bool:
	var source := _cell("rig_tail", Vector2i.ZERO, 1, a.uniform)
	if source == null:
		return false
	var destination: Vector2i = a.sprite_head - HEAD_ORIGINS[1] + a.BASE
	var swing := roundi(sin(a.phase - 0.9) * (3.0 if a.striding else 1.65))
	var lift := -2 if a.striding or a.act == "dodge" else 0
	# Deform only the loose strands below the knot, with the root at the head anchor.
	for y in range(8, 67):
		var progress := clampf(float(y - 22) / 37.0, 0, 1)
		var x_shift := roundi(progress * swing)
		var y_shift := roundi(progress * lift)
		a.img.blend_rect(source, Rect2i(0, y, CELL.x, 1), destination + Vector2i(x_shift, y + y_shift))
	return true

static func _expression(a, girl: bool) -> void:
	var hero := int(girl)
	var origin: Vector2i = a.sprite_head - HEAD_ORIGINS[hero]
	a.origin(origin.x, origin.y)
	var mouth := Vector2i(69, 32) if girl else Vector2i(67, 27)
	match a.emotion:
		"talk", "attack":
			if a.emotion == "attack" or a.f % 5 != 0:
				a.box(0x713c40, mouth.x - 1, mouth.y, 3)
				a.box(0x9e584d, mouth.x, mouth.y + 1, 2)
		"victory":
			a.line(0x713c40, mouth.x - 2, mouth.y, mouth.x + 1, mouth.y - 1)
			a.box(0xffdbbd, mouth.x - 1, mouth.y - 1, 2)
		"lowHP":
			var brow := Vector2i(62, 25) if girl else Vector2i(61, 21)
			a.line(0x6e3a39, brow.x, brow.y, brow.x + 3, brow.y - 1)
			a.box(0x713c40, mouth.x - 1, mouth.y + 1, 2)
		"focus":
			var brow := Vector2i(62, 25) if girl else Vector2i(61, 21)
			a.line(0x36202e, brow.x, brow.y - 1, brow.x + 3, brow.y + 1)
