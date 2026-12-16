extends SceneTree
## Headless checks and motion sheet for the same paint path used in battle.
const Actors := preload("res://scripts/actors.gd")
const Held := preload("res://scripts/held_gear.gd")
const Kit := preload("res://scripts/kit.gd")
const HeroArt := preload("res://scripts/hero_art.gd")
const BODY_FONT := preload("res://fonts/GothicA1-SemiBold.ttf")
const TITLE_FONT := preload("res://fonts/BlackHanSans-Regular.ttf")
const SHEET_PATH := "res://art/heroes/field.png"
const ART_PATH := "res://art/heroes/"
const CELL := Vector2i(120, 96)
const FOOT := Vector2i(60, 90)
const HEROES := ["brad", "hikari"]
const NAMES := ["Bradley", "Hikari"]
const COLORS := [0x7ddcce, 0xffca87]
const WIDTH := 1920
const HEIGHT := 2228
const CARD_W := 292
const CARD_H := 218
const CARD_STEP := 304
const BODY_Y := 158
const ACTIONS := ["idle", "run", "jump", "crouch", "crouchwalk", "peek", "attack", "alt",
	"melee", "guard", "reload", "dodge", "vault", "land", "pickup", "revive", "swap", "hurt", "down"]

class NativeMirror extends Node2D:
	var action := "idle"
	var time := 0.0
	var input := [{}, {}]
	var palette := 0

	func _draw() -> void:
		for hero in range(2):
			var y := float(hero * 144 + 126)
			Actors.draw(self, HEROES[hero], Vector2(100, y), 1, action, time, palette, 1.0, -1.0, input[hero])
			Actors.draw(self, HEROES[hero], Vector2(300, y), -1, action, time, palette, 1.0, -1.0, input[hero])

var _failures: PackedStringArray = []
var _drawn := 0
var _sheet: Image
var _atlas: Image
var _glyph_cache := {}
var _text_server := TextServerManager.get_primary_interface()

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, label: String) -> void:
	if not value:
		_failures.append(label)

func _texture_image(path: String) -> Image:
	if ResourceLoader.exists(path, "Texture2D"):
		var texture := load(path) as Texture2D
		if texture:
			return texture.get_image()
	return null

func _base_input(hero: int, extra := {}) -> Dictionary:
	var input := {"slot": 0 if hero == 0 else 3}
	input.merge(extra, true)
	return input

func _sample(hero: int, action: String, frame: int, extra := {}, palette := 0) -> Image:
	var input := _base_input(hero, extra)
	var p: Dictionary = Actors._pose(HEROES[hero], action, frame / 24.0, input)
	return _paint(hero, p.state, p.get("f", frame) if p.get("f", -1) >= 0 else frame, palette, p)

func _paint(hero: int, action: String, frame: int, palette: int, pose: Dictionary) -> Image:
	var image := Actors.new().paint(HEROES[hero], action, frame, palette, -1, pose)
	_drawn += 1
	return image

func _source_cell(hero: int, column: int) -> Image:
	return _atlas.get_region(Rect2i(Vector2i(column, hero) * CELL, CELL))

func _visually_equal(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size() or a.get_used_rect() != b.get_used_rect():
		return false
	var region := a.get_used_rect()
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var ap := a.get_pixel(x, y)
			var bp := b.get_pixel(x, y)
			if ap.a == 0.0 and bp.a == 0.0:
				continue
			if ap != bp:
				return false
	return true

func _align_source(image: Image) -> Image:
	var aligned := Image.create_empty(Actors.SIZE.x, Actors.SIZE.y, false, Image.FORMAT_RGBA8)
	aligned.blit_rect(image, Rect2i(Vector2i.ZERO, CELL), Actors.BASE - FOOT)
	return aligned

func _alpha_pattern(image: Image) -> int:
	var pixels := image.get_data()
	var silhouette := PackedByteArray()
	silhouette.resize(image.get_width() * image.get_height())
	for i in silhouette.size():
		silhouette[i] = pixels[i * 4 + 3]
	return hash(silhouette)

# Hikari's full cell and Bradley's unmasked body regions must stay true to
# the supplied character sheet. Gear and both arms are composited separately.
func _matches_body(hero: int, frame: Image, source: Image, column: int) -> bool:
	if hero == 1:
		return _visually_equal(frame,source)
	var start := Actors.BASE - FOOT
	var zones := [Vector2i(39,59),Vector2i(39,59),Vector2i(43,63),Vector2i(23,47),Vector2i(55,76)]
	var safe: Vector2i = zones[column]
	for band: Rect2i in [Rect2i(start.x,start.y,CELL.x,safe.x),Rect2i(start.x,start.y+safe.y,CELL.x,CELL.y-safe.y)]:
		if not _visually_equal(frame.get_region(band), source.get_region(band)):
			return false
	return not _visually_equal(frame,source)

func _check_supplied(hero: int) -> void:
	var key: String = HEROES[hero]
	var stock_slot := 0 if hero == 0 else 3
	var alt_slot := stock_slot + 1
	var stock := Actors._pose(key, "idle", 0.0, _base_input(hero))
	_check(HeroArt.mode(key, "idle", stock) == "idle", key + " stock atlas route")
	var overrides := [{"aim": -2}, {"precision": true}, {"peek": true}]
	if hero == 1: overrides.append({"slot": alt_slot})
	for override in overrides:
		var changed := stock.duplicate()
		changed.merge(override, true)
		_check(HeroArt.mode(key, "idle", changed).is_empty(), key + " cover baked sprite " + str(override))
	var source_idle := _align_source(_source_cell(hero, 0))
	var source_blink := _align_source(_source_cell(hero, 1))
	var idle := Actors._pose(key, "idle", 0.0, _base_input(hero))
	var blink := idle.duplicate()
	blink["blink"] = true
	_check(_matches_body(hero, _paint(hero, "idle", 0, 0, idle), source_idle,0), key + " idle source")
	_check(_matches_body(hero, _paint(hero, "idle", 0, 0, blink), source_blink,1), key + " blink source")
	var open_time := 3.150 if hero == 0 else 2.410
	var closed_time := 0.105 if hero == 0 else 0.115
	for sample in [[0.0, false], [open_time - 0.001, false], [open_time + 0.001, true],
			[open_time + closed_time - 0.001, true], [open_time + closed_time + 0.001, false]]:
		var timed := Actors._pose(key, "idle", sample[0], _base_input(hero))
		_check(timed.get("blink", false) == sample[1], "%s blink %.3f" % [key, sample[0]])
	var source_run := _align_source(_source_cell(hero, 2))
	var seen := {}
	var source_seen := false
	for frame in range(12):
		var shot := _sample(hero, "run", frame)
		var edge := shot.get_used_rect().end.y - Actors.BASE.y
		seen[hash(shot.get_data())] = true
		source_seen = source_seen or _matches_body(hero,shot,source_run,2)
		_check(absi(edge) < 6, "%s run ground frame %d, distance=%d" % [key, frame, edge])
	_check(source_seen, key + " preserves run key pose")
	_check(seen.size() >= 4, key + " run has forward, passing, opposite and return poses")
	for sample in [["jump", 3], ["crouch", 4]]:
		var state: String = sample[0]
		var pose := _motion_input(hero, state, 4)
		var source := _align_source(_source_cell(hero, sample[1]))
		_check(_matches_body(hero,_sample(hero, state, 4, pose), source,sample[1]), key + " source " + state)
	for col in range(5):
		_check(_source_cell(hero, col).get_used_rect().end.y == FOOT.y, key + " source pivot")
	for suffix in ["idle", "blink"]:
		var portrait := _texture_image(ART_PATH + NAMES[hero] + "_" + suffix + "_96.png")
		_check(portrait != null and portrait.get_size() == Vector2i(96, 96), key + " portrait " + suffix)

func _check_frames(hero: int) -> void:
	var key: String = HEROES[hero]
	for action in ACTIONS:
		if hero == 1 and action in ["melee", "reload"]:
			continue
		if hero == 0 and action == "guard":
			continue
		var count := 16 if action == "vault" else 12
		for frame in range(count):
			for palette in range(3):
				var input := _motion_input(hero, action, frame, (frame % 3 - 1) * 3)
				var image := _sample(hero, action, frame, input, palette)
				var bounds := image.get_used_rect()
				var safe := bounds.has_area() and bounds.position.x >= 1 and bounds.position.y >= 1 \
					and bounds.end.x < Actors.SIZE.x and bounds.end.y < Actors.SIZE.y
				_check(safe, "%s %s frame %d color %d" % [key, action, frame, palette])
	for action in ["idle", "crouch", "jump", "run"]:
		for angle in [-3, -1, 0, 1, 3]:
			var input := _motion_input(hero, action, 5, angle)
			var default := _sample(hero, action, 5, input)
			var custom_a := _sample(hero, action, 5, input, 1)
			var custom_b := _sample(hero, action, 5, input, 2)
			_check(default.get_data() != custom_a.get_data() and custom_a.get_data() != custom_b.get_data(),
				"%s %s customization" % [key, action])
			_check(_alpha_pattern(default) == _alpha_pattern(custom_a) and _alpha_pattern(default) == _alpha_pattern(custom_b),
				"%s %s palette silhouette" % [key, action])
			_check_mirror(default, key + " " + action)
	var main := 0 if hero == 0 else 3
	for slot in range(main + 1, 3 if hero == 0 else 5):
		var default := _sample(hero, "idle", 0, {"slot": main, "aim": Vector2(1.0, 0.75)})
		var alternate := _sample(hero, "idle", 0, {"slot": slot, "aim": Vector2(1.0, 0.75)})
		_check(default.get_data() != alternate.get_data(), "%s alternate weapon %d" % [key, slot])
	if hero == 0:
		var stock := _sample(hero, "idle", 5, {"aim": Vector2(1.0, 0.75)})
		var equipped := _sample(hero, "idle", 5, {"aim": Vector2(1.0, 0.75), "sockets": [[0, 4, 8]]})
		_check(_visually_equal(stock,equipped), "0.4 attachments must not change the art")

func _check_gear() -> void:
	_check(Kit.CARDS.get_size()==Vector2(360,120) and Kit.DETAILS.get_size()==Vector2(960,320), "inventory sheet sizes")
	_check(Held.ATLAS.get_size()==Vector2(144,48), "world sheet size")
	for slot in range(3):
		for left in [false,true]:
			var cell := Held.ATLAS.get_image().get_region(Rect2i(Vector2i(slot,int(left))*Held.CELL,Held.CELL))
			var target := Image.create_empty(Held.CELL.x,Held.CELL.y,false,Image.FORMAT_RGBA8)
			Held.stamp(target, Held.PIVOT + Held.GRIP_OFFSETS[slot], slot, 0, left)
			if left: target.flip_x()
			_check(_visually_equal(target,cell),"world atlas orientation and anchor %d / %s" % [slot,left])
		if slot > 0:
			for state in ["idle","run","jump","crouch","blink"]:
				for phase in ([0,3,6,9] if state=="run" else [0]):
					var frame := _sample(0,state,phase,{"slot":slot,"stance":slot})
					# The new short sprites extend through x90 during the stride.
					# The original long silhouette extended through x97.
					var edge := 91 if state=="run" else 90
					var old_tip := frame.get_region(Rect2i(Actors.BASE-FOOT+Vector2i(edge,22),Vector2i(103-edge,45)))
					_check(not old_tip.get_used_rect().has_area(),"old prop absent %s %d %d" % [state,slot,phase])
	for state in ["vault","pickup","revive","swap"]:
		var stowed := {}
		for slot in range(3):
			var gear := _motion_input(0,state,6)
			gear.slot=slot
			stowed[hash(_sample(0,state,6,gear).get_data())]=true
		_check(stowed.size()==3,"stowed equipment during "+state)
	_check(Actors._pose("brad","attack",0.0,{"slot":0,"pickup":0.4}).state=="attack","pickup hides attack")
	_check(Actors._pose("brad","idle",0.0,{"slot":0,"pickup":0.4,"reload_time":0.2}).state=="reload","pickup hides reload")
	for slot in [0,1]:
		var cfg := {"slot":slot,"reload_slot":slot,"reload_total":1.0,"reload_time":1.0-4.0/11.0,"ammo":[0,0]}
		var empty := _sample(0,"reload",4,cfg)
		cfg.ammo=[6,5]
		_check(not _visually_equal(empty,_sample(0,"reload",4,cfg)),"reload token at partial vs empty %d" % slot)
	for hero in range(2):
		for pair in ([[0,1],[1,0],[0,2],[2,0],[1,2],[2,1]] if hero==0 else [[0,1],[1,0]]):
			var seen := {}
			for frame in range(12):
				var config := {"switch_time":maxf(0.001,1.0-frame/11.0),"switch_total":1.0,"switch_to":pair[1],"stance":pair[0]}
				var pose := Actors._pose(HEROES[hero],"idle",0.0,config)
				var slot: int = (3 if hero else 0) + pair[0 if frame < 6 else 1]
				_check(pose.state=="switch" and pose.f==frame and pose.slot==slot, "switch timeline %s %s %d" % [HEROES[hero],pair,frame])
				var shot := _sample(hero,"idle",frame,config)
				seen[hash(shot.get_data())]=true
				for mode in [{"crouch":true},{"y":230.0,"vy":-50.0},{"vx":100.0}]:
					var current := config.duplicate()
					current.merge(mode,true)
					var bounds := _sample(hero,"run",frame,current).get_used_rect()
					_check(bounds.has_area() and bounds.end.y<Actors.SIZE.y,"switch clipping %d %s %s %d" % [hero,pair,mode,frame])
			_check(seen.size()>=9,"switch frame diversity %d %s" % [hero, pair])

func _check_stances() -> void:
	# Exercise both game rows using actual standing, running and crouching
	# pose values. A normal stance must not borrow the short attack gesture.
	for hero in 2:
		for stance in (3 if hero==0 else 2):
			var slot := (3 if hero==1 else 0)+stance
			for action in ["idle","run","crouch","jump","dodge","land","hurt","down"]:
				for angle in [-3,0,3]:
					var cfg := _motion_input(hero,action,4,angle)
					cfg.merge({"slot":slot,"stance":stance,"switch_time":0.0,"reload_time":0.0,"ammo":[8,4]},true)
					var p := Actors._pose(HEROES[hero],action,0.19,cfg)
					var f := 4 if p.f<0 else int(p.f)
					_check(p.slot==slot,"stance %s/%d" % [action,slot])
					var image := _paint(hero,p.state,f,0,p)
					p.left_row=true
					var twin := _paint(hero,p.state,f,0,p)
					_check(_visually_equal(image,twin),"aligned facing %s/%d/%d" % [action,slot,angle])
					_check_mirror(twin,"%s/%d/%d" % [action,slot,angle])

func _check_mirror(image: Image, label: String) -> void:
	var before := image.get_used_rect()
	var left := image.duplicate() as Image
	left.flip_x()
	var after := left.get_used_rect()
	var mirror_foot := Vector2i(left.get_width() - Actors.BASE.x, Actors.BASE.y)
	_check(before.end.y == after.end.y and before.size == after.size
		and before.position.x - Actors.BASE.x == -(after.end.x - mirror_foot.x), label + " mirror pivot")

func _motion_input(hero: int, action: String, frame: int, angle := 0) -> Dictionary:
	var p := {"aim": Vector2.from_angle(angle * Actors.AIM_STEP)}
	match action:
		"alt":
			p.slot = 1 if hero == 0 else 4
		"melee":
			p.slot = 2
		"reload":
			p.reload_time = 1.2 - 1.1 * frame / 11.0
			p.reload_total = 1.2
		"vault":
			p.vault = Actors.VAULT_DURATION * (1.0 - frame / 15.0)
			p.vault_start = 0.0
			p.vault_end = 76.0
		"jump":
			p.vy = 95.0 * (frame - 1) - 382.0
		"guard":
			p.counter = frame % 2 == 0
		"attack":
			p.combo = frame % 3 + 1
		"crouch", "crouchwalk", "peek":
			p.crouch = true
			p.peek = action == "peek"
		"hurt":
			p.emotion = "hit"
		"down":
			p.hp = 0
	return p

func _rect(x: int, y: int, w: int, h: int, rgb: int) -> void:
	_sheet.fill_rect(Rect2i(x, y, w, h), Color.hex((rgb << 8) + 255))

func _glyph(font: Font, code: int, size: int, ink: int) -> Array:
	var key := [font, code, size, ink]
	if _glyph_cache.has(key):
		return _glyph_cache[key]
	var rid: RID = font.get_rids()[0]
	var id := _text_server.font_get_glyph_index(rid, size, code, 0)
	var sq := Vector2i(size, 0)
	_text_server.font_render_glyph(rid, sq, id)
	var index := _text_server.font_get_glyph_texture_idx(rid, sq, id)
	var result := [null, Vector2i(_text_server.font_get_glyph_offset(rid, sq, id)),
		_text_server.font_get_glyph_advance(rid, size, id).x]
	if index >= 0:
		var rect := Rect2i(_text_server.font_get_glyph_uv_rect(rid, sq, id))
		if rect.has_area():
			var bitmap := _text_server.font_get_texture_image(rid, sq, index).get_region(rect)
			bitmap.convert(Image.FORMAT_RGBA8)
			var color := Color.hex((ink << 8) + 255)
			for y in bitmap.get_height():
				for x in bitmap.get_width():
					color.a = bitmap.get_pixel(x, y).a
					bitmap.set_pixel(x, y, color)
			result[0] = bitmap
	_glyph_cache[key] = result
	return result

func _text(label: String, x: int, y: int, size: int, ink: int, heading := false) -> void:
	var pen := float(x)
	var font := TITLE_FONT if heading else BODY_FONT
	for i in label.length():
		var glyph := _glyph(font, label.unicode_at(i), size, ink)
		var image: Image = glyph[0]
		if image != null:
			_sheet.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(roundi(pen), y) + glyph[1])
		pen += float(glyph[2])

func _place(image: Image, x: int, y: int, left: bool, magnification: int) -> void:
	var pivot := Actors.BASE
	if left:
		image = image.duplicate()
		image.flip_x()
		pivot.x = image.get_width() - pivot.x
	var used := image.get_used_rect()
	var crop := image.get_region(used)
	crop.resize(crop.get_width() * magnification, crop.get_height() * magnification, Image.INTERPOLATE_NEAREST)
	var origin := Vector2i(x, y) + (used.position - pivot) * magnification
	_sheet.blend_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), origin)

func _card(hero: int, column: int, y: int, spec: Array) -> void:
	var x := 54 + column * CARD_STEP
	var action: String = spec[1]
	var frame: int = spec[2]
	var custom: Dictionary = spec[3] if spec.size() >= 4 else {}
	var palette: int = spec[4] if spec.size() >= 5 else 0
	var left: bool = spec[5] if spec.size() >= 6 else false
	var p := _motion_input(hero, action, frame)
	p.merge(custom, true)
	var ground := y + BODY_Y + 18
	_rect(x, y, CARD_W, CARD_H, 0x101f33)
	_rect(x, y, CARD_W, 2, 0x2d4c63)
	_rect(x + 15, ground, CARD_W - 30, 1, 0x344b61)
	_rect(x + CARD_W / 2 - 1, ground - 3, 3, 7, 0x52687a)
	if action == "vault":
		_rect(x + 157, ground - 50, 56, 50, 0x2b4157)
		_rect(x + 157, ground - 50, 56, 3, 0x697d90)
		for mark in 5:
			_rect(x + 164 + mark * 9, ground - 41, 4, 3, 0xd2a45f)
		ground -= 12
	var image := _sample(hero, action, frame, p, palette)
	_place(image, x + CARD_W / 2 + (22 if action == "vault" else 0), ground, left, 2)
	_rect(x + 15, y + 194, 14, 3, COLORS[hero])
	_text(spec[0], x + 38, y + 206, 21, 0xe5edf4)

func _contacts(hero: int) -> Array:
	var base: Array = [
		["대기", "idle", 0], ["달리기 정면", "run", 1], ["달리기 교차", "run", 5],
		["달리기 반대발", "run", 8], ["왼쪽 방향", "run", 1, {}, 0, true], ["공중", "jump", 5],
		["웅크리기", "crouch", 0], ["엄폐에서 내다보기", "peek", 2, {"aim": Vector2(1, -0.65)}],
		["엄폐물 넘기", "vault", 6], ["착지", "land", 5], ["피격", "hurt", 4], ["동료 소생", "revive", 8]
	]
	if hero == 0:
		base.append_array([
			["소총 격발", "attack", 1, {"aim": Vector2(1, -0.35)}],
			["권총 조준", "idle", 1, {"slot": 1}],
			["장전 전반", "reload", 4], ["장전 후반", "reload", 9],
			["나이프 동작", "melee", 6], ["나이프 대기", "idle", 0, {"slot": 2}]
		])
	else:
		base.append_array([
			["롱소드 첫 타격", "attack", 3, {"combo": 1}],
			["롱소드 연계", "attack", 6, {"combo": 2}],
			["하단 공격", "attack", 7, {"aim": Vector2(1, 1), "combo": 3}],
			["방어", "guard", 3], ["브로드 단검", "alt", 5], ["공중 검술", "attack", 5, {"y": 265.0, "vy": -90.0}]
		])
	base.append_array([
		["교체 시작", "idle", 1, {"switch_total":1.0, "switch_time":0.84, "stance":0, "switch_to":1}],
		["집어넣기", "idle", 4, {"switch_total":1.0, "switch_time":0.55, "stance":0, "switch_to":1}],
		["꺼내기", "idle", 9, {"switch_total":1.0, "switch_time":0.16, "stance":0, "switch_to":1}],
		["위쪽 조준", "idle", 0, {"aim": Vector2(0.5, -1.0)}, 1],
		["아래쪽 조준", "idle", 0, {"aim": Vector2(0.5, 1.0)}, 2],
		["왼쪽 웅크리기", "crouch", 0, {}, 0, true],
	])
	return base

func _motion_sheet(path: String) -> void:
	_sheet = Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	_sheet.fill(Color.hex(0x081424ff))
	_rect(54, 45, 10, 94, 0x7ddcce)
	_text("PACIFIC RIFT   /   ALPHA 0.4.0", 88, 71, 22, 0x7ddcce)
	_text("무장과 동작", 86, 130, 55, 0xf2eee5, true)
	_text("게임 렌더러에서 캡처한 동작과 외형", 1293, 126, 24, 0xb2c6d8)
	for hero in range(2):
		var top := 183 + hero * 1010
		var tint: int = COLORS[hero]
		_rect(54, top, 1808, 1, 0x3b566e)
		_rect(54, top, 122, 3, tint)
		var portrait := _texture_image(ART_PATH + NAMES[hero] + "_idle_96.png")
		if portrait:
			portrait.resize(53, 53, Image.INTERPOLATE_NEAREST)
			_sheet.blend_rect(portrait, Rect2i(0, 0, 53, 53), Vector2i(54, top + 9))
		var title := "브래들리 메이슨" if hero == 0 else "히카리"
		_text(title, 124, top + 50, 36, tint, true)
		var specs := _contacts(hero)
		for i in specs.size():
			_card(hero, i % 6, top + 76 + (i / 6) * 231, specs[i])
	_check(_sheet.save_png(path) == OK, "save motion sheet " + path)

func _native_mirrors() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(400, 288)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var actors := NativeMirror.new()
	actors.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.add_child(actors)
	var variants := [["idle", 0, 0, 0], ["run", 7, 0, 0], ["jump", 5, 0, 0],
			["crouch", 2, 0, 0], ["alt", 6, 3, 1], ["attack", 3, -3, 2], ["vault", 6, 0, 2],
			["idle",0,0,0,{"slot":2,"stance":2},{"slot":4,"stance":1}],
			["run",8,2,1,{"slot":2,"stance":2},{"slot":4,"stance":1}],
			["jump",5,0,2,{"slot":1,"stance":1},{"slot":4,"stance":1}],
			["idle",3,0,1,{"reload_time":0.86,"reload_total":1.36,"ammo":[5,9],"reload_slot":0},{}],
			["idle",4,0,2,{"reload_time":0.34,"reload_total":0.92,"ammo":[9,0],"reload_slot":1},{}],
			["idle",7,0,0,{"switch_time":0.14,"switch_total":0.5,"stance":0,"switch_to":2},
				{"switch_time":0.14,"switch_total":0.5,"stance":0,"switch_to":1}]]
	for variant in variants:
		actors.action = variant[0]
		actors.time = variant[1] / 24.0
		actors.palette = variant[3]
		for hero in range(2):
			actors.input[hero] = _base_input(hero, _motion_input(hero, variant[0], variant[1], variant[2]))
			if variant.size()>4: actors.input[hero].merge(variant[4+hero], true)
		actors.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var captured := viewport.get_texture().get_image()
		for hero in range(2):
			var y: int = hero * 144
			var right := captured.get_region(Rect2i(0, y, 200, 144))
			var left := captured.get_region(Rect2i(200, y, 200, 144))
			left.flip_x()
			_check(right.get_used_rect().has_area(), "%s %s native draw" % [HEROES[hero], variant[0]])
			_check(_visually_equal(right, left), "%s %s native flip" % [HEROES[hero], variant[0]])
	viewport.free()
	print("SPRITE CANVAS  samples=",variants.size()*2)

func _run() -> void:
	_atlas = _texture_image(SHEET_PATH)
	if _atlas == null or _atlas.get_size() != Vector2i(600, 192):
		push_error("Imported sprite atlas not found")
		quit(1)
		return
	for hero in range(2):
		_check_supplied(hero)
		_check_frames(hero)
	if DisplayServer.get_name() != "headless":
		await _native_mirrors()
	_check_gear()
	_check_stances()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_motion_sheet(args[0])
	for message in _failures.slice(0, 30):
		push_error(message)
	print("SPRITE QA  frames=", _drawn, " failures=", _failures.size())
	quit(0 if _failures.is_empty() else 1)
