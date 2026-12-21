extends RefCounted
## Unified inventory renderer for Bradley’s atlases, Hikari’s blades and the support token.
const COLORS := {
	"k":0x0a1020ff, "a":0x1c2a43ff, "b":0x364660ff, "c":0x617491ff,
	"s":0x99b0caff, "v":0xcee3f1ff, "w":0xfffcdaff,
	"n":0x65372cff, "r":0xa55339ff, "o":0xf09353ff, "g":0xffcd73ff,
	"l":0xffebb2ff, "p":0x134877ff, "u":0x2086bcff, "t":0x56e1faff,
	"i":0xb4fdffff, "f":0xf2ffffff
}
const Mods=preload("res://scripts/attachments.gd")
const CARDS := preload("res://art/gear/Bradley_Inventory_120x60.png")
const DETAILS := preload("res://art/gear/Bradley_Inventory_320x160.png")
const ICONS := [
	[], [], [],
	[
		"...........kk",
		"..........ksvk",
		"..........kvck",
		".........kssk",
		".kk......kwckkkkkkkkkkkkkkkkkkkkkkkk",
		"klgkkkkkkkvsvwwwwwwwwwwwwwwwwwwwwwwwskkk",
		"kgcrnrorngsccssvvvvvvvvvvvvvvvvvvvvvsssvsk",
		"krngnrnrngocbbbbbbbbbbbbbbbbbbbbbbbcccccvswk",
		".kkkkkkkkksvcscssssssssssssssssssssscssvsk",
		".........kvakvvvvvvvvvvvvvvvvvvvvvvvskkk",
		".........ksckkkkkkkkkkkkkkkkkkkkkkkk",
		"..........ksbk",
		"..........kvsk",
		"...........kk",
	],
	[
		"...........kk",
		"..........klgk",
		"..........kgok",
		".........kggkkkkkkkk",
		".kk......klovvvvvvvvssskkk",
		"kglkkkkkkklgwwwwwwwwvvvssskkk",
		"kgornrnrngosssssssssssssssssskkk",
		"knonrnrrngobbbbbbbbbbbbbbbbbbssvwk",
		".kkkkkkkkkggcccsssssssssssssskkk",
		".........klokvsvvvvvvvvssskkk",
		".........kogkkkkkkkkssskkk",
		"..........kggk",
		"..........kook",
		"...........kk",
	],
	[
		"..........kk",
		".........kitk",
		"........kitttk",
		".......kifftiuk...t",
		"......kitfffttuk.itf",
		".....kittfffttuuk.t",
		"..i..kittfffituuk",
		".ift.ktttiiitupuuuk",
		"..t.kittuittiuppuuk",
		"....kttutuuiupppuik",
		"....kituuuufitpuiik",
		"....ktuuuiftfiputtk",
		".....kuuuuitiupukk",
		"......kppuuittuk..t",
		".......kpputtuk..ift",
		"........kputuk....i",
		".........ktuk",
		"..........kk",
	],
]
static func _atlas(canvas: CanvasItem, slot: int, center: Vector2, texture: Texture2D, box: Vector2) -> void:
	var size := texture.get_size() / Vector2(3, 2)
	canvas.draw_texture_rect_region(texture, Rect2((center - box * 0.5).round(), box),
		Rect2(Vector2(size.x * slot, 0), size))

## Inventory row 0 is right-facing. Cards/detail views use the native cell dimensions.
static func panel(canvas: CanvasItem, slot: int, center: Vector2, detail := false, ids:Array=[]) -> void:
	if slot in [0,1]:
		Mods.weapon(canvas,slot,center,ids,detail)
	elif slot==2:
		var texture := DETAILS if detail else CARDS
		_atlas(canvas, slot, center, texture, texture.get_size() / Vector2(3, 2))
	else:
		draw(canvas, slot, center, 6.0 if detail else 2.0)

static func draw(canvas:CanvasItem,slot:int,center:Vector2,scale_factor:float=1.0) -> void:
	if slot<0 or slot>=ICONS.size(): return
	if slot < 3:
		_atlas(canvas, slot, center, CARDS, Vector2(44, 22) * scale_factor)
		return
	var rows:Array = ICONS[slot]
	var width:=0
	for row in rows:
		width=maxi(width,row.length())
	canvas.draw_set_transform(center.round(),0,Vector2.ONE*scale_factor)
	var corner:=Vector2i(-width/2,-rows.size()/2)
	for y in rows.size():
		var row:String=rows[y]
		var x:=0
		while x<row.length():
			var letter:String=row[x]
			var start:=x
			x+=1
			while x<row.length() and row[x]==letter: x+=1
			if COLORS.has(letter):
				canvas.draw_rect(Rect2i(corner+Vector2i(start,y),Vector2i(x-start,1)),Color.hex(COLORS[letter]))
	canvas.draw_set_transform(Vector2.ZERO)
