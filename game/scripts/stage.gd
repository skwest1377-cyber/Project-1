extends Node3D
## Orthographic scenery. Coordinates passed to the builders are projected
## logical pixels. Each depth band shares one mesh across all repetitions.

const TILT := 0.13962634
const SIN := 0.1391731
const COS := 0.9902681
const SPAN := 1280
const Bravo = preload("res://scripts/scenery_bravo.gd")

const Ground = preload("res://scripts/battlefield.gd")

var _backdrop := false
var _zone := 0
var _mat := StandardMaterial3D.new()
var _light := StandardMaterial3D.new()
var _rng := RandomNumberGenerator.new()
var _points := PackedVector3Array()
var _colors := PackedColorArray()
var _z := 0.0
var _bands: Array[Dictionary] = []
var _elapsed := 0.0
var _scroll := 0.0
var _dust: MultiMesh
var _cam: Camera3D
var _width := 640.0
var _top := 0.0
var _weather := "dust"
var _dust_color := 0xffeab2
var _dust_count := 40

var road
var road_seed:=0

func setup(zone: int, ticket:=0) -> void:
	road=null
	road_seed=ticket
	for child in get_children():
		child.free()
	_bands.clear()
	_zone = zone
	_elapsed = 0.0
	_scroll = 0.0
	_weather = "dust"
	_top = 0.0
	_width = 640.0 if _zone==0 else 768.0
	_rng.seed = 51213 + zone * 67
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_light.cull_mode = BaseMaterial3D.CULL_DISABLED
	_light.vertex_color_use_as_albedo = true
	_light.vertex_color_is_srgb = true
	_light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var cam := Camera3D.new()
	_cam = cam
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 360.0
	cam.near = 1.0
	cam.far = 16000.0
	cam.rotation.x = -TILT
	cam.position = Vector3(320.0,104.0 / COS,0.0) + cam.basis.z * 1300.0
	add_child(cam)
	cam.current = true
	_backdrop = true
	if _zone>=4:
		Bravo.new().build(self,_zone)
	else:
		_sky()
		_distant_land()
		if zone < 2:
			_harbor()
		elif zone == 2:
			_ramparts()
		else:
			_cathedral()
		if zone == 0:
			_base()
		else:
			_props()
			_alpha_details()
		if zone == 0:
			_backdrop=false
			_base_floor()
			_backdrop=true
		_lighting()
		_dust_color=[0xfff9ce,0xffdf9f,0xb3ffed,0xff754f][_zone]
		_dust_count=[23,42,57,76][_zone]
	_backdrop = false
	if zone > 0:
		Ground.new().build(self,zone)
	_motes()
	camera_view(0,0,_width)

# All faces are projected onto the same coordinate system used by the combat
# simulation. Keep the ground plane at world y=284 even while zooming.
func camera_view(left:float, top:float, width:float=768.0) -> void:
	if not is_instance_valid(_cam): return
	_top = top
	_width = maxf(width,1.0)
	_cam.size = _width*9.0/16.0
	_cam.position = Vector3(_width*0.5,(284.0-_top-_cam.size*0.5)/COS,0.0)+_cam.basis.z*1300.0
	move_to(left)

func move_to(left: float) -> void:
	_scroll = left
	if road!=null: road.update_road(_elapsed,_scroll)
	for band in _bands:
		if band.has("moving_car"): continue
		var offset := _scroll * float(band.rate) + _elapsed * float(band.speed) + float(band.bias)
		if band.tile: offset = fposmod(offset,band.span)
		var root: Node3D = band.root
		if band.has("fps"):
			root.visible = int(_elapsed * band.fps) % 4 == band.phase
			if not root.visible: continue
		root.position.x = -offset if band.rate==1.0 else -roundf(offset)
		root.position.y = roundf(sin(_elapsed * 1.6) * float(band.bob))

func _process(delta: float) -> void:
	if _dust == null:
		return
	_elapsed += delta
	move_to(_scroll)
	for i in _dust.instance_count:
		_dust.set_instance_transform(i,_particle_transform(i))

func _particle_transform(i:int) -> Transform3D:
	var rain:=_weather=="rain"
	var snow:=_weather=="snow"
	var drift:=_weather=="sand"
	var rise:=_weather=="ash" or _zone in [2,3]
	var h:=_width*9.0/16.0
	var t := _elapsed * (0.6 + 0.19 * (i % 5)) + i * 5.81
	var wind:= -98.0 if rain else (84.0 if drift else (14.0 if snow else 8.0))
	var fall:= 324.0 if rain else (30.0 if snow else (-23.0 if rise else -6.0))
	var px := fposmod(i*137.0+sin(t*0.68)*9.0+t*wind-_scroll*0.77,_width+30)-15.0
	var py := _top-12.0+fposmod(i*181.0+t*fall,h+24.0)
	var size := 0.96+sin(t*2.6)*(0.23 if rain else 0.55)
	var basis3 := Basis.from_scale(Vector3(size,size,1))
	if rain: basis3=basis3.rotated(Vector3.FORWARD,0.29)
	return Transform3D(basis3,_v(roundf(px),roundf(py),280.0))

func _motes() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3,1.4 if _zone < 2 else 2.1)
	if _weather=="rain": quad.size=Vector2(0.85,9.0)
	if _weather=="sand": quad.size=Vector2(3.5,1.0)
	if _weather=="snow": quad.size=Vector2(1.9,1.9)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = _col(_dust_color)
	if _weather in ["rain","snow","sand"]:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a=0.35 if _weather=="rain" else 0.72
	quad.material = mat
	_dust = MultiMesh.new()
	_dust.transform_format = MultiMesh.TRANSFORM_3D
	_dust.mesh = quad
	_dust.instance_count = _dust_count
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = _dust
	add_child(inst)

# Convoys use different tile lengths for a shared repeat time. Every child,
# including wheels, lamps and the cloned sprite quads, keeps the same pitch.
func _flush(rate: float, speed := 0.0, bob := 0.0, glow := false, tile := true, span:float=SPAN, bias:=0.0) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0,_light if glow else _mat)
	_points.clear()
	_colors.clear()
	var root := Node3D.new()
	add_child(root)
	var repeat := tile and ((rate != 0.0 and _zone != 0) or speed != 0.0)
	for i in ([-1,0,1] if repeat else [0]):
		var inst := MeshInstance3D.new()
		inst.mesh = mesh
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.position.x = i * span
		root.add_child(inst)
	_bands.append({"root":root,"rate":rate,"speed":speed,"bob":bob,"tile":tile,"span":span,"bias":bias})

func _col(c: int) -> Color:
	return Color.hex((c << 8) | 255)

func _mix(a: int,b: int,t: float) -> int:
	return _col(a).lerp(_col(b),t).to_rgba32() >> 8

func _v(x: float,y: float,z: float) -> Vector3:
	# Fit the skyline and moving convoys above the far curb. Keep lobby,
	# ground, foot positions, particles and camera in world coordinates.
	if _backdrop:
		y = 207.0 + (y - 257.0) * 0.91
	return Vector3(x,(284.0-y+z*SIN)/COS,z)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,top: int,bottom := -1) -> void:
	var t := _col(top)
	var u := t if bottom == -1 else _col(bottom)
	_points.append_array(PackedVector3Array([a,b,c,a,c,d]))
	_colors.append_array(PackedColorArray([t,t,u,t,u,u]))

func _quad(x1: float,y1: float,x2: float,y2: float,x3: float,y3: float,x4: float,y4: float,c: int,b := -1) -> void:
	_z += 0.09
	_face(_v(x1,y1,_z),_v(x2,y2,_z),_v(x3,y3,_z),_v(x4,y4,_z),c,b)

func _rect(x: float,y: float,w: float,h: float,c: int,b := -1) -> void:
	_quad(x,y,x+w,y,x+w,y+h,x,y+h,c,b)

func _line(x: float,y: float,u: float,v: float,w: float,c: int) -> void:
	var p := Vector2(v-y,x-u).normalized()*w*0.5
	_quad(x+p.x,y+p.y,u+p.x,v+p.y,u-p.x,v-p.y,x-p.x,y-p.y,c)

func _disc(x: float,y: float,r: float,c: int,ry := -1.0) -> void:
	if ry < 0.0:
		ry = r
	for i in 14:
		var k := (i / 7.0 - 1.0)
		var j := k + 1.0/7.0
		var a := sqrt(maxf(0,1.0-k*k))*r
		var d := sqrt(maxf(0,1.0-j*j))*r
		_quad(x-a,y+k*ry,x+a,y+k*ry,x+d,y+j*ry,x-d,y+j*ry,c)

# A cuboid with a slightly skewed footprint to reveal the side in orthographic view.
func _box(x: float,y: float,w: float,h: float,d: float,c: int,hi: int,shade: int) -> void:
	var back := _z + 0.4
	_z = back + d
	var a := _v(x,y,_z)
	var b := _v(x+w,y,_z)
	var e := _v(x+w,y+h,_z)
	var off := Vector3(d*0.19,0,-d)
	_face(a+off,b+off,b,a,hi)
	_face(b,b+off,e+off,e,shade)
	_face(a,b,e,_v(x,y+h,_z),c,_mix(c,shade,0.32))

func _sky() -> void:
	_z = -12800
	var sky: Array = [
		[0x385581,0x68a7c0,0xc5e9d7,0xffe6af,0xfff7d4],
		[0x312954,0xa05171,0xf28b61,0xffd690,0xfff1b6],
		[0x152543,0x385077,0x70969e,0xe3c79e,0xffe3b7],
		[0x180f2e,0x502344,0xb03b54,0xff954c,0xffc180]
	][_zone]
	_rect(-1,-520,2050,520,0x0b1129,sky[0])
	_rect(-1,0,2050,80,sky[0],sky[1])
	_rect(-1,80,2050,79,sky[1],sky[2])
	_rect(-1,159,2050,83,sky[2],sky[3])
	_rect(-1,242,2050,520,sky[3],sky[0])
	var sx: int = [390,425,155,465][_zone]
	var sy: int = [91,133,104,146][_zone]
	var sr: int = [22,33,28,18][_zone]
	for i in range(6,0,-1):
		_disc(sx,sy,sr+i*6,_mix(sky[4],sky[2],0.6+i*0.055))
	_disc(sx,sy,sr,sky[4])
	for i in 65:
		_rect(_rng.randi_range(0,950),_rng.randi_range(-110,83),1,1,_mix(sky[4],sky[1],0.55))
	_flush(0.0)
	for j in 2:
		_z = -12500 + j*200
		for i in 16:
			var x := _rng.randi_range(0,SPAN)
			var y := _rng.randi_range(15,138) + j*9
			var c := _mix(sky[2],sky[0],0.28*j + (0.27 if _zone >= 2 else 0.0))
			var edge := _mix(sky[4],c,0.42+j*0.22)
			_rect(x-23,y,120,2,edge)
			for a in 9:
				var h := _rng.randi_range(3,11) * (2 if a in [3,4,5] else 1)
				_rect(x+a*10,y-h,19,h,c,edge)
			_rect(x+61,y+5,62,1,edge)
			_rect(x-40,y+3,22,1,edge)
		_flush(0.024+j*0.02, -1.8-j*2.6)

func _distant_land() -> void:
	var dark: int = [0x39547a,0x533753,0x23334c,0x341a35][_zone]
	var haze: int = [0xb5d8cd,0xf6986e,0x9baab0,0xcc4b4e][_zone]
	for j in 2:
		_z = -11900 + j*500
		var c := _mix(haze,dark,0.26+0.25*j)
		var old := 157 + j*24
		for x in range(0,SPAN,16):
			var n := int(156.0+sin(x*0.029)*18+sin(x*0.061)*8)+_rng.randi_range(-15,10)+j*24
			if x == SPAN-16:
				n = 157 + j*24
			_quad(x,old,x+16,n,x+16,240,x,240,c,haze)
			if n < old:
				_quad(x,old,x+16,n,x+9,n+19,x-6,old+24,_mix(c,haze,0.36),c)
			old = n
		_flush(0.05+j*0.04)
	_z = -10700
	for x in range(0,SPAN,14):
		var h := _rng.randi_range(10,39)
		var tint := _mix(dark,haze,_rng.randf_range(0.21,0.48))
		_rect(x,212-h,15,h,tint)
		_quad(x-2,212-h,x+7,201-h,x+8,201-h,x+17,212-h,tint)
		_rect(x+4,215-h,2,4,haze)
	for center in [266,902]:
		var castle := _mix(dark,haze,0.2)
		for i in range(-5,6):
			var h := 105 - absi(i)*14 + _rng.randi_range(-10,13)
			if _zone == 3:
				h += 25
			_tower(center+i*17,202,h,17+(i%3)*3,castle,haze)
		_tower(center,204,110,35,dark,haze)
		_tower(center-26,201,82,17,dark,haze)
		_tower(center+37,202,76,14,dark,haze)
		for i in range(-6,7):
			_tower(center+i*15,206,_rng.randi_range(16,37),14,castle,haze)
	_flush(0.14)

func _tower(x: int,y: int,h: int,w: int,c: int,light: int) -> void:
	var l := x-w*0.5
	var top := y-h
	var high := _mix(c,light,0.38)
	var shade := _mix(c,0x1d1437,0.3)
	_rect(l,top,w,h,c,high)
	_rect(l,top,w*0.27,h,shade,c)
	_rect(l+w-3,top,3,h,high)
	_rect(l-2,top,w+4,4,shade)
	_rect(l-2,top,w+4,1,high)
	var tip := top - int(w*1.32)
	_quad(l-3,top,x,tip,x+1,tip,x+w*0.5+3,top,shade)
	_quad(x,tip,x+1,tip,x+w*0.5+3,top,x+2,top,c)
	_rect(x,tip-9,1,10,shade)
	if h > 57:
		_quad(x+1,tip-9,x+14,tip-7,x+9,tip-4,x+1,tip-5,0xc44948 if _zone<2 else 0x813044)
	for yy in range(top+8,y-5,16):
		for xx in range(int(l+4),int(l+w-2),6):
			_rect(xx,yy,2,5,light if _rng.randf() < 0.31 else shade)
			_rect(xx,yy-1,1,1,shade)

func _harbor() -> void:
	var sunset := _zone == 1
	var water := 0xb3676a if sunset else 0x468a9f
	var deep := 0x3d3653 if sunset else 0x204b73
	var shine := 0xffda83 if sunset else 0xbcf1df
	_z = -8700
	_face(_v(-10,198,_z),_v(2050,198,_z),_v(2050,265,_z+480),_v(-10,265,_z+480),water,deep)
	_flush(0.0)
	_z = -8130
	for i in 450:
		var x := _rng.randi_range(0,SPAN-1)
		var y := _rng.randi_range(199,255)
		_rect(x,y,_rng.randi_range(3,27),1,_mix(water,shine,_rng.randf_range(0.04,0.56)))
	_flush(0.21,-5.2)
	_z = -8010
	for i in 64:
		var r := _rng.randi_range(0,61)
		var x := (425 if sunset else 400)+_rng.randi_range(-33,33)
		_rect(x,199+r,_rng.randi_range(2,17),1,_mix(water,shine,_rng.randf_range(0.35,1.0)))
	_flush(0.0,0.0,0.7)
	_z = -7700
	for x in [112,541,836,1087]:
		var scale_ship := 0.76 if x == 112 or x == 836 else 1.0
		_ship(x,223 if sunset else 213,scale_ship*(1.0 if sunset else 0.58))
	_flush(0.32,0.0,1.45)
	if sunset:
		_z = -6900
		for x in [32,760]:
			_crane(x)
		for x in range(0,SPAN,32):
			_rect(x,236,31,23,0x573a4b)
			_rect(x,236,31,1,0xba6761)
			_rect(x+2,229,4,12,0x633f51)
			_line(x,231,x+32,231,2,0x633f51)
		_flush(0.48)

func _ship(x: float,y: float,s: float) -> void:
	var hull := 0x4e344b if _zone else 0x364a6b
	var wood := 0x98575c if _zone else 0x596889
	var sail := 0xeb9870 if _zone else 0xfbe4b6
	var shade := 0xb7665d if _zone else 0xb9b7aa
	_quad(x-83*s,y-23*s,x+80*s,y-21*s,x+53*s,y,x-60*s,y,hull)
	_line(x-75*s,y-17*s,x+69*s,y-16*s,3*s,wood)
	for pos in [-48,0,47]:
		var u := x+float(pos)*s
		var top := y-(120-absf(pos)*0.5)*s
		_rect(u-2*s,top,3*s,y-top-15*s,hull)
		_line(u,top+14*s,x-77*s,y-22*s,1,hull)
		_line(u,top+14*s,x+76*s,y-20*s,1,hull)
		_quad(u,top,u+26*s,top+1*s,u+22*s,top+5*s,u,top+7*s,0xae3d46)
		for j in 2:
			var a := top+(12+j*32)*s
			var w := s*(16+j*4)
			_rect(u-w-5*s,a,w*2+9*s,2*s,hull)
			_quad(u-w,a+2*s,u+w,a+2*s,u+w-2*s,a+28*s,u-w-5*s,a+25*s,shade,sail)
			_quad(u-w,a+2*s,u-w+5*s,a+2*s,u-w+2*s,a+26*s,u-w-5*s,a+25*s,shade)
			_line(u,a+4*s,u-2*s,a+26*s,1,shade)
	for i in range(-5,6):
		_rect(x+i*10*s,y-11*s,4*s,3*s,sail)
	_rect(x-62*s,y,114*s,2,hull)
	_rect(x-39*s,y+4,61*s,1,wood)

func _crane(x: int) -> void:
	var dark := 0x54324a
	var lit := 0xb95952
	for i in 8:
		_line(x+2,85+i*20,x+26,105+i*20,3,dark)
		_line(x+26,85+i*20,x+2,105+i*20,2,lit)
	_rect(x,84,5,155,dark)
	_rect(x+25,84,6,155,dark)
	_rect(x+29,84,2,155,lit)
	_line(x+15,46,x+217,81,1,dark)
	_line(x+15,46,x-67,81,2,dark)
	_line(x+15,46,x+26,84,5,dark)
	_line(x+15,46,x,84,3,dark)
	_rect(x-67,81,284,4,dark)
	_rect(x-67,80,284,1,lit)
	_rect(x-67,93,284,4,dark)
	for a in range(-67,209,16):
		_line(x+a,84,x+a+8,94,2,dark)
		_line(x+a+8,94,x+a+16,84,2,dark)
	_rect(x-60,96,34,21,dark)
	_rect(x+29,97,24,26,dark)
	_rect(x+34,100,15,8,lit)
	_rect(x+184,97,1,47,dark)
	_rect(x+193,97,1,47,dark)
	_quad(x+180,143,x+198,143,x+191,153,x+186,153,dark)
	_rect(x+188,153,2,7,dark)
	_rect(x+188,159,5,2,dark)

func _ramparts() -> void:
	_z = -8200
	for x in range(0,SPAN,8):
		var h := _rng.randi_range(12,48)
		_quad(x,229,x+8,224-h,x+9,224-h,x+15,229,0x28344d,0x49637a)
	_rect(0,219,SPAN,60,0x303f5a)
	_flush(0.28)
	_z = -7000
	for x in range(0,SPAN,160):
		var h := _rng.randi_range(38,97)
		var base := 239-h
		for i in 6:
			var xx := x+i*27
			var y := base+_rng.randi_range(-7,10)
			_rect(xx,y,28,h+40,0x495878,0x242941)
			_rect(xx,y,28,3,0xb2b7ab)
			_rect(xx+2,y-12,14,12,0x3a465e)
			_rect(xx+2,y-12,14,2,0x7c909a)
			_rect(xx+4,y+15,4,12,0x182236)
			_line(xx+1,y+1,xx+1,y+60,2,0x3e4969)
	for x in [88,525,713,990,1113]:
		var y := _rng.randi_range(60,133)
		_rect(x-43,y,87,254-y,0x273048,0x1f2539)
		_rect(x-28,y,52,254-y,0x434e69,0x252b45)
		for i in 7:
			var xx: int = x-43+i*12
			var h := _rng.randi_range(-4,25)
			_rect(xx,y-h,13,h+15,0x394762)
			_rect(xx,y-h,13,3,0x90a2a7)
		for yy in range(y+29,216,52):
			_rect(x-47,yy,95,6,0x202940)
			_rect(x-47,yy,95,2,0x778490)
			for i in [-1,0,1]:
				_rect(x+i*23,yy+16,5,18,0x192237)
				_rect(x+i*23,yy+17,1,15,0x5a7784)
		_banner(x-23,y+16,17,63,false,true)
	_flush(0.39)
	_z = -6000
	for i in 30:
		var x := _rng.randi_range(0,SPAN)
		var y := _rng.randi_range(39,159)
		var w := _rng.randi_range(3,14)
		_quad(x,y,x+w,y-3,x+w-2,y+w,x+3,y+w+5,0x45526c,0x202237)
		_line(x,y,x+w,y-3,1,0x88cecf)
	_flush(0.46,-1.3,3.0)
	_z = -5700
	for i in [0,1,3,4,5,7]:
		var x: int = i*160+30
		var y: int = [91,137,0,99,112,75,0,128][i]
		_pillar(x,y,263,32,true)
		var direction := 1 if i%2 == 0 else -1
		for j in range(5 if i%3 == 0 else 3):
			var a := PI*0.5 + j*0.22
			var b := a+0.186
			var pivot := x+direction*97
			var u := pivot-sin(a)*100*direction
			var v := pivot-sin(b)*100*direction
			var p := y+cos(a)*100
			var q := y+cos(b)*100
			var m := pivot-sin(a)*74*direction
			var n := pivot-sin(b)*74*direction
			_quad(u,p,v,q,n,y+cos(b)*74,m,y+cos(a)*74,0x555973,0x2b324c)
			_line(u,p,v,q,2,0xbeb297)
			_line(u,p,m,y+cos(a)*74,2,0x242a45)
			_line(m,y+cos(a)*74,n,y+cos(b)*74,2,0x1f2338)
		_ivy(x-18,y+5,19,4)
		_line(x+7,y+22,x+2,y+44,2,0x1f283d)
		_line(x+2,y+44,x+11,y+49,2,0x1f283d)
		_line(x+11,y+49,x-2,y+72,1,0x658490)
		_line(x+2,y+44,x-13,y+55,1,0x1f283d)
	_flush(0.61)

func _cathedral() -> void:
	_z = -8100
	for x in range(0,SPAN,80):
		_rect(x,183,80,78,0x512039,0x23152f)
		_quad(x,184,x+38,132,x+41,132,x+80,184,0x421932)
		_line(x,184,x+38,132,1,0xd4534a)
		for i in 5:
			var y := _rng.randi_range(185,209)
			_rect(x+i*15,y,3,24,0x953947)
			_rect(x+i*15,y,1,15,0xff7843)
	_flush(0.29)
	_z = -7000
	for x in range(55,SPAN,320):
		if x==1015 or x==55:
			_rift(x+245,124,x==1015)
		_rect(x+7,-8,172,271,0x24132b,0x4f1c39)
		_arch(x+165,320+x,0,142,20,0x28152d,0x6d2e43,0xb44542)
		for j in 3:
			var xx := x+j*43+47
			var top := 86 if j != 1 else 56
			_quad(xx-18,top,xx,top-38,xx+1,top-38,xx+18,top,0xeb5940,0x983044)
			_rect(xx-18,top,36,189-top,0x983044,0xfd6943)
			_rect(xx-2,top-33,4,222-top,0x3b1934)
			for yy in range(top,176,19):
				_line(xx-18,yy,xx+18,yy+19,2,0x451938)
				_line(xx+18,yy,xx-18,yy+19,2,0x451938)
			_rect(xx-18,189,36,4,0xaf4852)
		_disc(x+90,95,32,0x381734)
		_disc(x+90,95,29,0x9e3450)
		for j in 12:
			var a := Vector2(x+90,95)+Vector2.from_angle(j*TAU/12)*21
			_line(x+90,95,a.x,a.y,6,0x451431)
			_line(x+90,95,a.x,a.y,3,0xf06a45)
			_disc(a.x,a.y,3,0xffb861)
		_disc(x+90,95,10,0x511633)
		_disc(x+90,95,6,0xffb263)
		_pillar(x+10,-16,262,27,true)
		_pillar(x+173,-16,262,27,true)
	_flush(320.0/720.0)
	_z = -4900
	for i in range(98,SPAN,320):
		_arch(i,i+320,-31,85,34,0x160f24,0x401931,0x81213b)
		_pillar(i,0,253,38,true)
		_banner(i+28,34,27,112,false,true)
		for j in [66,137,258]:
			var x: int = i+j
			var h := _rng.randi_range(53,163)
			_rect(x,-4,2,h+4,0x181125)
			for y in range(0,h,8):
				_rect(x-1,y+2,4,4,0x28152b)
			_line(x,h,x+10,h+16,1,0x211129)
			_line(x,h,x-10,h+16,1,0x211129)
			_brazier(x,h+17)
	_flush(0.59)

func _rift(x: int,y: int,open: bool) -> void:
	# The far end of the nave lines up with the fourth encounter.
	var r := 47 if open else 28
	_disc(x,y,r+8,0x571534)
	_disc(x,y,r+7,0xee5748)
	_disc(x,y,r+5,0x4e1230)
	_disc(x,y,r+2,0xffb95d)
	_disc(x,y,r,0xff442f)
	_disc(x,y,r-3,0x89182f)
	_disc(x,y,r-6,0x300e25)
	_disc(x,y,r-11,0x170c21)
	for i in 32:
		var a := Vector2.from_angle(i*TAU/32)
		var p := Vector2(x,y)+a*(r+5)
		var q := p+a*(13 if i%4==0 else 6)
		var n := a.orthogonal()*2.5
		_quad(p.x-n.x,p.y-n.y,q.x,q.y,q.x+1,q.y+1,p.x+n.x,p.y+n.y,0xffc05e,0xe74532)
		if i%4==0:
			_rect(q.x-1,q.y-1,3,3,0xffeeb3)
	var length := r*1.82
	_quad(x,y-length,x+11,y+6,x,y+length,x-11,y+6,0xe82a39,0xfd8e47)
	_quad(x,y-length*0.8,x+4,y,x,y+length*0.86,x-5,y,0xffffba,0xffef87)
	_quad(x-r+7,y,x,y-3,x+r-7,y,x,y+3,0xffd657)
	_disc(x,y,5,0xffffd2)

func _ivy(x: int,y: int,w: int,count: int) -> void:
	for i in count:
		var u := x+_rng.randi_range(0,w)
		var h := _rng.randi_range(9,38)
		_line(u,y,u+2,y+h,1,0x20393c)
		for j in range(0,h,5):
			var t := _rng.randi_range(-4,3)
			_rect(u+t,y+j,4,4,0x20393f)
			_rect(u+t+1,y+j,3,2,0x66896a if j%3 else 0xb7b169)

func _brazier(x: int,y: int) -> void:
	_quad(x-13,y,x+13,y,x+7,y+7,x-7,y+7,0x492139,0x201427)
	_rect(x-14,y-2,28,3,0xbe5941)
	for j in range(-3,4):
		var h := _rng.randi_range(5,18)-absi(j)
		var xx := x+j*3
		_quad(xx-4,y-2,xx+2,y-h,xx+3,y-h,xx+3,y-2,0xff5a32,0xffbc53)
	_rect(x-7,y-4,15,2,0xffff9e)

func _arch(left: int,right: int,top: int,spring: int,thick: int,stone: int,mid: int,rim: int) -> void:
	var rad := (right-left)*0.5
	var center := left+rad
	var h := spring-top
	for i in 19:
		var a := PI*(1.0+i/19.0)
		var b := PI*(1.0+(i+1)/19.0)
		var x := center+cos(a)*rad
		var y := spring+sin(a)*h
		var xx := center+cos(b)*rad
		var yy := spring+sin(b)*h
		var w := thick*1.28 if i == 9 else float(thick)
		var ix := center+cos(a)*(rad-w)
		var iy := spring+sin(a)*(h-w)
		var jx := center+cos(b)*(rad-w)
		var jy := spring+sin(b)*(h-w)
		_quad(x,-30,xx,-30,xx,yy,x,y,stone)
		_quad(x,y,xx,yy,jx,jy,ix,iy,mid,_mix(stone,mid,0.25 if i%2 == 0 else 0.4))
		_line(x,y,ix,iy,1,stone)
		_line(ix,iy,jx,jy,4,rim)
		_line(ix,iy+2,jx,jy+2,1,stone)
		_line(x,y,xx,yy,1,rim)
		if i%2 == 1:
			_rect((x+xx+ix+jx)*0.25-1,(y+yy+iy+jy)*0.25-1,3,3,rim)

func _pillar(x: int,y: int,foot: int,w: int,dark: bool) -> void:
	var red := _zone==3
	var shade := (0x100e22 if red else 0x1b2539) if dark else 0x202e48
	var c := (0x302034 if red else 0x414961) if dark else 0x555d77
	var hi := (0x8a3a46 if red else 0x777a85) if dark else 0xad9a8d
	var edge := (0xc44941 if red else 0x948988) if dark else 0xe2bc84
	var l := int(x-w*0.5)
	_box(l,y,w,foot-y,11,c,hi,shade)
	_rect(l,y,3,foot-y,hi,c)
	_rect(l+3,y,5,foot-y,shade)
	_rect(x+2,y,4,foot-y,hi,c)
	_rect(l+w-5,y,5,foot-y,shade)
	for yy in range(y+20,foot-18,26):
		_rect(l,yy,w,1,shade)
		_rect(l+1,yy+1,w-6,1,hi)
	for yy in [y,y+11,foot-26,foot-13]:
		_box(l-5,yy,w+10,10,16,c,hi,shade)
		_rect(l-5,yy,w+10,2,edge)
		_rect(l-5,yy+7,w+10,3,shade)
	_rect(l-7,foot-4,w+14,5,shade)

func _banner(x: int,y: int,w: int,h: int,un: bool,red := false) -> void:
	var c := (0x853044 if red else 0x263c7b)
	var hi := (0xbc4651 if red else 0x5765b3)
	var gold := 0xffbb61 if red else 0xf2c273
	var end := y+h
	var m := x+w*0.5
	if un:
		c = 0x266cb0
		hi = 0x4dbbe0
		gold = 0xccebf0
	_rect(x-5,y-3,w+10,4,0x9f654f)
	_rect(x-6,y-3,w+13,1,gold)
	_rect(x,y,w,h,hi,c)
	_quad(x,end,m,end+12,m+1,end+12,x+w,end,c)
	_rect(x,y,2,h,gold)
	_rect(x+w-2,y,2,h,gold)
	_line(x,end,m,end+12,2,gold)
	_line(m,end+12,x+w,end,2,gold)
	_rect(x+4,y,2,h,_mix(hi,c,0.65),hi)
	_rect(x+w-7,y,3,h,c)
	if un:
		# Pixel monogram and woven globe.
		var v := y+23
		_disc(m,v,12,gold)
		_disc(m,v,11,c)
		for i in [-6,0,6]:
			_rect(m+i,v-9,1,18,gold)
			_rect(m-9,v+i,18,1,gold)
		_rect(m-4,v-6,8,5,gold)
		_rect(m-1,v-2,3,8,gold)
		_rect(m+4,v+3,3,3,gold)
		for i in [-13,-5,2,11]:
			_rect(m+i,y+46,3,12,0xf7f3e7)
		_rect(m-12,y+56,10,3,0xf7f3e7)
		_line(m+3,y+46,m+12,y+57,3,0xf7f3e7)
	else:
		var v := int(y+h*0.53)
		var s := w*0.38
		_quad(m,v-s*1.8,m+s*0.35,v-2,m,v+s*1.95,m-s*0.35,v-2,gold)
		_quad(m-s,v,m,v-4,m+s,v,m,v+4,gold)
		_quad(m-2,v,m,v-4,m+2,v,m,v+4,c)
		_rect(m-1,y+5,2,5,gold)
		if w > 27:
			_line(m-12,v-12,m-9,v-1,2,gold)
			_line(m+12,v-12,m+9,v-1,2,gold)
			_line(m-9,v+6,m,v+17,2,gold)
			_line(m+9,v+6,m,v+17,2,gold)

func _base() -> void:
	_z = -5200
	# Low harbor balustrade. Keep the central arch open to the skyline.
	for x in range(0,641,16):
		_rect(x,223,6,27,0x4d5877)
		_rect(x+1,224,2,25,0xc09779)
		_rect(x-1,225,9,3,0x3d4b69)
	_box(-3,219,649,6,17,0x646781,0xe1bb8f,0x22354d)
	_box(-2,246,648,12,28,0x3c4762,0x8a8290,0x202d4b)
	var limits := [-11,211,428,650]
	for i in 3:
		_arch(limits[i],limits[i+1],-13,104,25,0x19283f,0x4c5a72,0xbc9574)
	for x in limits:
		_pillar(x,85,258,33,false)
		_lantern(x,124)
	for x in [107,531]:
		_line(x,9,x,60,2,0x25273d)
		_lantern(x,59)
	_banner(23,43,42,83,true)
	_banner(575,43,42,83,false)
	for x in [185,439]:
		_banner(x,47,16,48,false)
	for x in [4,191,405,618]:
		_ivy(x,86,22,6)
	for x in [80,144,498,533]:
		_ivy(x,12,20,3)
	# Supply stacks and radio terminal.
	_crate(12,213,48,25,false)
	_crate(24,193,33,18,false)
	_crate(7,236,62,22,false)
	_crate(68,229,28,29,true)
	_box(57,202,26,20,9,0x25334a,0x91acc1,0x101c36)
	_rect(59,204,22,12,0x2c5972)
	_rect(61,206,12,2,0x59e7d6)
	_rect(61,209,9,1,0x51aab8)
	_rect(61,211,17,1,0x51aab8)
	_rect(60,218,4,2,0xffbe5d)
	_rect(76,186,1,15,0x1a253c)
	# Cloth market stall, jars and goods.
	for x in [122,192]:
		_rect(x,189,4,67,0x472c3d)
		_rect(x,185,5,4,0xf5b663)
	_rect(120,192,78,3,0x623846)
	for i in 9:
		var x := 117+i*9
		var light := 0xdb6252 if i%2==0 else 0xf7d799
		var dark := 0x994645 if i%2==0 else 0xc98766
		_quad(x+5,189,x+13,189,x+9,201,x,201,light,dark)
		_rect(x,201,9,4,dark)
		_rect(x+1,205,7,2,dark)
		_rect(x,201,9,1,light)
	_box(121,228,74,29,12,0x875244,0xe4aa6a,0x502d39)
	for x in range(126,191,9):
		_rect(x,233,2,23,0x5b3443)
	_box(117,227,80,5,16,0x633a3a,0xf4c77d,0x332537)
	for j in 7:
		var x := 129+j*9
		var tint: int = [0xe87c53,0x77dfc9,0xffb948][j%3]
		_rect(x,218,6,7,tint,0x734045)
		_rect(x+2,214,3,4,tint)
		_rect(x+1,213,5,2,0xc69b74)
		_rect(x+1,219,1,3,0xffe1ba)
	# Departure stairs and heraldic arch.
	for i in 4:
		_box(236-i*3,239+i*5,61+i*6,5,12,0x53627d,0xa9bdc5,0x182943)
	for x in [232,297]:
		_pillar(x,201,253,10,false)
		_rect(x-1,185,2,16,0x9b7f71)
		_quad(x-4,195,x,184,x+4,195,x,202,0xffd378)
	for i in 2:
		_line(238,209+i*6,264,195+i*6,3,0x9af5dc)
		_line(264,195+i*6,291,209+i*6,3,0x9af5dc)
	# Cartography station.
	_box(338,231,73,27,14,0x344962,0x7d9eaf,0x1d273c)
	_box(333,229,82,6,16,0x44516b,0xdac198,0x1c263b)
	_box(342,188,67,40,11,0x33445c,0x997c67,0x18233a)
	_rect(345,191,61,34,0x235877,0x287381)
	for i in range(349,406,7):
		_rect(i,191,1,34,0x377887)
	for i in range(195,225,7):
		_rect(345,i,61,1,0x377887)
	for i in range(9):
		_rect(355+i*4,206+int(cos(i*0.66)*5),6,5+int(sin(i*0.4)*10),0x94bea0)
	_line(357,213,379,199,1,0xffd562)
	_line(379,199,393,208,1,0xffd562)
	for p in [Vector2(357,213),Vector2(379,199),Vector2(393,208)]:
		_disc(p.x,p.y,2,0xffe398)
	_rect(350,239,23,2,0x5cdad3)
	_rect(376,239,6,2,0xfbb267)
	# Wardrobe rack.
	for x in [436,492]:
		_rect(x,193,4,63,0x4b3241)
		_rect(x-4,252,12,4,0x272139)
		_rect(x,190,4,4,0xffc66c)
	_rect(433,195,67,3,0x794d4d)
	for i in 3:
		var x := 446+i*16
		var c: int = [0x89424c,0x294980,0x275f6b][i]
		_rect(x+2,195,2,8,0xffd778)
		_quad(x-4,202,x+9,202,x+15,242,x-8,242,c,0x171e3e)
		_rect(x-4,202,13,4,0xbcc7db)
		_line(x-3,207,x-6,242,1,0xfeb95f)
		_rect(x,209,4,4,0xffc767)
	_crate(474,239,29,19,true)
	# Archive. Small brass labels, binders and ledgers.
	_box(506,181,51,77,14,0x553944,0xce8c58,0x332335)
	for row in 3:
		var y := 184+row*23
		_rect(510,y,43,20,0x251e36)
		var x := 511
		while x < 548:
			var w := _rng.randi_range(3,7)
			var h := _rng.randi_range(12,19)
			var c: int = [0xa95b47,0x376079,0x805066,0x866049,0x398180][_rng.randi_range(0,4)]
			_rect(x,y+20-h,w,h,c)
			_rect(x,y+23-h,w,1,0xffce75)
			_rect(x,y+18,w,1,0xc98d64)
			x += w+1
		_rect(509,y+20,46,2,0xc58561)
	# Transition from the archive to the concrete training wing.
	_crate(570,218,36,40,false)
	_crate(562,231,30,26,true)
	_box(634,123,282,135,14,0x354653,0x8595a3,0x172234)
	for x in range(637,920,27):
		_rect(x,128,25,125,0x344352,0x263548)
		_rect(x,128,1,125,0x56616a)
		for y in [133,200,249]: _rect(x+2,y,2,2,0x172337)
	_box(635,117,282,7,14,0x172335,0x81959a,0x263b50)
	_rect(637,212,278,6,0xa7713a)
	_rect(637,221,278,1,0xe5b26e)
	_box(665,151,80,48,8,0x142133,0x8598a2,0x0e1725)
	_rect(669,154,72,41,0xe1c8a1)
	for i in 7: _rect(669,154+i*6,72,3,0xad4a43)
	_rect(669,154,32,22,0x273f66)
	for i in 5:
		for j in 6: _rect(672+j*5+(i%2)*2,156+i*4,1,1,0xffe6ba)
	for x in [651,754]:
		_rect(x,126,5,130,0x172636)
		_rect(x,126,1,130,0x6e808d)
	_box(677,236,43,21,10,0x414b45,0x75816b,0x1b292d)
	_crate(659,231,31,27,false)
	_crate(709,226,39,32,false)
	_rect(667,135,76,6,0x172233)
	_rect(669,137,72,3,0xb4fffb)
	_flush(1.0,0.,0.,false,false)

func _lantern(x: int,y: int) -> void:
	_rect(x-6,y,12,17,0x212538)
	_rect(x-4,y+2,8,12,0xff9a4a,0xffe886)
	_rect(x-2,y+4,4,8,0xfffed0)
	_rect(x-8,y-1,16,3,0xb07a52)
	_rect(x-4,y-4,8,3,0x473240)
	_rect(x-7,y+15,14,2,0x90604a)
	_rect(x-3,y+17,6,3,0x1a2238)

func _crate(x: int,y: int,w: int,h: int,wood: bool) -> void:
	var c := 0x885142 if wood else 0x415058
	var dark := 0x462c38 if wood else 0x18273b
	var hi := 0xd9925b if wood else 0x87948b
	_box(x,y,w,h,15,c,hi,dark)
	_rect(x,y,w,2,hi)
	_rect(x,y+h-2,w,2,dark)
	if wood:
		_line(x+1,y+2,x+w-1,y+h-3,3,hi)
		_line(x+w-1,y+2,x+1,y+h-3,3,hi)
	else:
		_rect(x+6,y,3,h,dark)
		_rect(x+w-9,y,3,h,dark)
		_rect(x+4,y+3,7,4,hi)
		_rect(x+w-11,y+3,7,4,hi)
		_rect(x+w*0.5-4,y+h*0.5,8,2,0xe5c673)

func _props() -> void:
	_z = -3100
	if _zone == 1:
		for i in [0,1,2,3]:
			var x: int = [8,426,682,952][i]
			var y := 205 if i != 3 else 183
			var w := 126 if i != 3 else 178
			var c: int = [0x385367,0x924548,0x61536b,0x3e505f][i]
			var hi := _mix(c,0xf7a774,0.45)
			var dark := _mix(c,0x14132c,0.6)
			_box(x,y,w,262-y,32,c,hi,dark)
			for xx in range(x+4,x+w-6,8):
				_rect(xx,y+3,4,254-y,dark,c)
				_rect(xx-1,y+3,1,254-y,hi,c)
			_rect(x,y,w,3,hi)
			_rect(x,y+3,w,3,dark)
			_rect(x+w-28,y+12,21,9,0xd9986b)
			for j in 4:
				_rect(x+w-25+j*4,y+13,2,6,dark)
			for j in 2:
				_rect(x+5+j*18,y+4,2,250-y,0x33263b)
				_rect(x+7+j*18,y+4,1,250-y,hi)
		for x in [128,311,607,880,1163]:
			_rect(x,214,5,44,0x29233c)
			_lantern(x+2,208)
			_crate(x+7,234,31,25,true)
			_crate(x+34,240,39,19,false)
	elif _zone == 2:
		_rect(0,234,SPAN,25,0x222c42)
		for x in range(0,SPAN,64):
			var h := _rng.randi_range(6,37)
			_box(x,251-h,46,h+10,18,0x45536b,0x878487,0x26304b)
			_rect(x,251-h,45,4,0x606b7c)
			for j in 3:
				var xx := x+_rng.randi_range(0,53)
				var y := _rng.randi_range(234,254)
				_quad(xx-5,y+4,xx+2,y,xx+13,y+3,xx+16,y+12,0x646674,0x293449)
				_line(xx-5,y+4,xx+2,y,2,0x8d898d)
		for x in [87,378,641,874,1102]:
			_banner(x,210,23,36,false,true)
			_rect(x-3,196,2,61,0x261e34)
			_rect(x-5,194,6,5,0xc48b58)
	else:
		_rect(0,235,SPAN,28,0x1c1529)
		for x in range(0,SPAN,80):
			_box(x,235,77,24,12,0x352237,0x774048,0x22152e)
			_rect(x+4,240,68,2,0x511e32)
			for j in 7:
				var xx := x+_rng.randi_range(7,64)
				var h := _rng.randi_range(4,17)
				_rect(xx,233-h,3,h,0xc58a70,0x633041)
				_rect(xx+1,229-h,1,4,0xffbc57)
				_rect(xx,231-h,3,2,0xffeb98)
		for x in [35,270,503,764,978,1200]:
			_box(x,204,12,54,10,0x392032,0x995048,0x120f24)
			_brazier(x+6,200)
	_flush(0.83)

# New skyline details stay on their own depth band while the party crosses
# the old staging areas. The same geometry also fills the wider camera view.
func _alpha_details() -> void:
	if _zone==1:
		_z=-8900
		for i in 25:
			var x:=_rng.randi_range(0,SPAN)
			var y:=_rng.randi_range(-50,103)
			var h:=_rng.randi_range(1,4)
			_line(x-6,y-h,x,y,1.3,0x6c455b)
			_line(x,y,x+7,y-h,1.3,0x6c455b)
		_flush(0.18,-12.0,1)
		_z=-4200
		for x in [95,741]:
			_rect(x-8,143,16,116,0x3e2c41)
			_rect(x-5,146,6,110,0x704652)
			_rect(x-13,140,26,8,0x4c3042)
			_rect(x-13,140,26,2,0xc6775d)
			for off in [0,78,316]:
				var y:=154 if off!=78 else 130
				_rect(x+off,y,4,109,0x462f45)
				_quad(x+off+4,y,x+off+50,y+4,x+off+37,y+19,x+off+4,y+16,0x8b3946)
				_line(x+off+4,y+4,x+off+43,y+8,2,0xe29c6c)
				_rect(x+off+10,y+7,6,6,0xe4ae79)
		_flush(0.67)
	elif _zone==2:
		_z=-8900
		for x in [158,790]:
			for i in 7:
				var p:=Vector2(x,96)+Vector2.from_angle(i*TAU/7.0)*49.0
				_quad(p.x-2,p.y,p.x,p.y-6,p.x+2,p.y,p.x,p.y+6,0x98eee5)
			_line(x,10,x-6,64,1,0xabedf2)
			_line(x-6,64,x,78,2,0xabedf2)
		_flush(0.16,0,2)
		_z=-4600
		for x in [77,212,433,799,1156]:
			for i in 6:
				var a:int=x+_rng.randi_range(-32,39)
				var h:=_rng.randi_range(22,58)
				var t:=_rng.randi_range(-10,12)
				_line(a,259,a+t,258-h,3,0x222939)
				for j in [8,15,23]:
					_line(a+t,257-h+j,a+t-10,250-h+j,2,0x2a3244)
					_line(a+t,253-h+j,a+t+8,248-h+j,2,0x2a3244)
		_flush(0.78)
	else:
		_z=-4860
		_rect(0,-330,SPAN,306,0x070b18,0x160f24)
		for i in range(0,SPAN,32):
			_rect(i,-180,29,155,0x110f20,0x30192e)
			_rect(i,-38,31,3,0x6c2f42)
			_rect(i,-33,31,1,0x411a32)
		_flush(0.59)
		_z=-4000
		for i in range(0,SPAN,160):
			var y:=_rng.randi_range(8,40)
			_line(i+3,-32,i+3,y,1,0x1c1223)
			_quad(i-2,y,i+3,y-7,i+8,y,i+3,y+15,0xffab52,0xa9203e)
		_flush(0.7,0,1.8)

# Horizontal slabs lie on the world XZ plane. Their surface intersects
# the heroes' line at y = 284, with a beveled lip in front of their feet.
func _slab(x: float,y: float,w: float,h: float,c: int,b := -1,lift := 0.0) -> void:
	var far_z := (y-284.0)/SIN+lift
	var near_z := (y+h-284.0)/SIN+lift
	_face(_v(x,y,far_z),_v(x+w,y,far_z),_v(x+w,y+h,near_z),_v(x,y+h,near_z),c,b)

func _base_floor() -> void:
	# The arcade meets the floor at y=207, the same horizon as the combat streets.
	var dark:=0x19243b
	_slab(0,207,SPAN,144,dark)
	for row in 12:
		var y:=208+row*12
		var shift:=(row%2)*36
		for xx in range(0,SPAN,72):
			var x:=xx-shift
			var c:=_mix(0x354760,0x626783,_rng.randf_range(.18,.58)+row*.017)
			if x>584: c=_mix(c,0x324255,.5)
			_slab(x,y,71,11,c,_mix(c,0x1a233b,.21),.3)
			_slab(x,y,71,1,_mix(c,0xc7c3b1,.36),-1,.5)
			_slab(x,y+1,1,9,_mix(c,0x8d96ac,.45),-1,.5)
			for n in 5:
				_slab(x+_rng.randi_range(2,57),y+_rng.randi_range(2,9),_rng.randi_range(2,11),1,_mix(c,dark,_rng.randf_range(.12,.38)),-1,.8)
	for y in [213,332]:
		_slab(0,y,SPAN,3,0x222c46,-1,1.)
		_slab(0,y+1,SPAN,1,0x90795d,-1,1.2)
	# Navy runner, embroidered edges and center diamonds.
	_slab(0,251,606,43,0x101d35,-1,1.2)
	_slab(0,252,604,39,0x205070,0x17354f,1.5)
	for y in [254,288]:
		_slab(0,y,602,1,0xc89a68,-1,1.8)
		_slab(0,y+2,602,1,0x947356,-1,1.9)
	for x in range(0,600,32):
		for i in range(-5,6):
			var l:=absi(i)*2
			_slab(x+l,272+i,2,1,0x67707c,-1,2.)
			_slab(x+20-l,272+i,2,1,0x67707c,-1,2.)
	for v in [57,160,265,375,461,531]:
		_slab(v-25,208,50,6,0x131f39,-1,2.)
		_slab(v-21,213,42,1,0xe2be8e,-1,2.2)
	# Expansion joint and painted line into the range wing.
	for x in [600,608]:
		_slab(x,209,5,130,0x212e45,-1,2.1)
		_slab(x+1,209,1,130,0x999997,-1,2.3)
	for x in range(628,884,24):
		for y in [236,303]: _slab(x,y,16,2,0xd9aa67,-1,2.4)
	_slab(0,338,SPAN,36,0x18243c,0x0e1221,2.)
	_slab(0,339,SPAN,2,0xc9a27a,-1,2.3)
	_flush(1.0,0.,0.,false,false)

# Soft illumination is a separate additive pass. Depth testing lets the
# columns stop the light before it reaches the front of the scene.
func _bloom(x: float,y: float,r: float,c: int,power: float,aspect := 1.0) -> void:
	var origin := _v(x,y,_z)
	var light := Color(_col(c),power)
	var edge := Color(_col(c),0.0)
	for i in 20:
		var a := Vector2.from_angle(TAU*i/20.0)*r
		var b := Vector2.from_angle(TAU*(i+1)/20.0)*r
		_points.append_array(PackedVector3Array([origin,_v(x+a.x,y+a.y*aspect,_z),_v(x+b.x,y+b.y*aspect,_z)]))
		_colors.append_array(PackedColorArray([light,edge,edge]))

func _shaft(x: float,y: float,dx: float,h: float,w: float,c: int,power: float) -> void:
	for i in [-1,1]:
		var a := _v(x,y,_z)
		var b := _v(x+w*i,y,_z)
		var d := _v(x+dx,y+h,_z)
		var e := _v(x+dx+w*i*1.7,y+h,_z)
		var light := Color(_col(c),power)
		var dim := Color(_col(c),power*0.15)
		var edge := Color(_col(c),0.0)
		_points.append_array(PackedVector3Array([a,b,e,a,e,d]))
		_colors.append_array(PackedColorArray([light,edge,edge,light,edge,dim]))

func _lighting() -> void:
	if _zone == 0:
		_z = -4340
		for p in [Vector2(107,65),Vector2(531,65),Vector2(211,130),Vector2(428,130)]:
			_bloom(p.x,p.y,22,0xff8532,0.34)
			_bloom(p.x,p.y,10,0xffcb6a,0.29)
		_bloom(375,213,42,0x64ffd9,0.16)
		_bloom(264,219,37,0x46ffe7,0.22)
		_z = -5230
		_bloom(391,91,104,0xffebb7,0.25)
		_shaft(389,90,-115,176,30,0xffebad,0.21)
		_shaft(366,62,-142,177,13,0xffebad,0.18)
		_flush(1.0,0.0,0.0,true,false)
	elif _zone == 1:
		_z = -6800
		_bloom(425,133,95,0xffaf63,0.3)
		_bloom(425,133,185,0xc64228,0.18)
		_bloom(424,206,110,0xf96135,0.2,0.24)
		_flush(0.0,0.0,0.0,true)
		_z = -2620
		for x in [128,311,607,880,1163]:
			_bloom(x+2,215,22,0xff9436,0.48)
		_flush(0.83,0.0,0.0,true)
	elif _zone == 2:
		_z = -6020
		_bloom(155,104,128,0xc3f1f6,0.31)
		_shaft(150,104,125,140,18,0xa4eddc,0.24)
		_shaft(150,104,62,140,44,0xa4eddc,0.22)
		_flush(0,0.0,0.0,true)
		_z = -5010
		for x in [87,378,641,874,1102]:
			_bloom(x+9,196,50,0x57e8ea,0.15)
		_flush(0.83,0.0,1.0,true)
	else:
		_z = -4520
		for x in range(55,SPAN,320):
			_bloom(x+90,108,108,0xfb4936,0.23,1.38)
			_shaft(x+74,91,100,175,31,0xff4424,0.19)
			_shaft(x+90,94,-40,163,40,0xff5323,0.23)
			if x==55 or x==1015:
				_bloom(x+245,124,97,0xff341f,0.44)
				_bloom(x+245,124,44,0xff7423,0.36)
				_bloom(x+245,124,16,0xff9423,0.45,4.4)
		_flush(320.0/720.0,0.0,1.0,true)
		_z = -2530
		for x in [35,270,503,764,978,1200]:
			_bloom(x+6,193,40,0xff5833,0.36)
			_bloom(x+6,192,16,0xffaf33,0.40)
		_flush(0.83,0.0,1.8,true)
