extends "res://tests/battle_check.gd"
## Exercise real key states and simulation with no user profile.
const Keys=preload("res://scripts/keys.gd")
var count:=0

func chk(ok:bool,desc:String)->void:
	count+=1
	_require(ok,desc)

func press(keys:Array,down:bool)->void:
	for code in keys:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=down
		Input.parse_input_event(e)
	Input.flush_buffered_events()

func step(b:Node2D,h:Dictionary,n:int,rate:int)->void:
	for i in n:
		b._hero(h,true,1.0/rate,b._at(h)+Vector2(200,-43))
		b.input_edges.clear()

func movement()->void:
	for hz in [30,60,120]:
		for lead in 2:
			for mapping in [[KEY_W,KEY_A,KEY_S,KEY_D],[KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]]:
				for axis in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
					var b=_battle(1,0,lead)
					var h=b.actors[lead]
					var at:Vector2=b._at(h)
					var keys=[]
					if axis.y: keys.append(mapping[0 if axis.y<0 else 2])
					if axis.x: keys.append(mapping[1 if axis.x<0 else 3])
					press(keys,true)
					chk(Keys.movement(b.profile).is_equal_approx(axis.normalized()),"axis "+str(keys))
					step(b,h,hz/10,hz)
					var d:Vector2=b._at(h)-at
					d.y/=b.SIDE_SCALE
					chk(d.distance_to(axis.normalized()*16.1)<.01 and h.anim=="run","motion "+str(d))
					b.input_edges[KEY_SHIFT]=true
					step(b,h,1,hz)
					chk(Vector2(h.dash_x,h.dash_z).is_equal_approx(axis.normalized()) and h.anim=="dodge","directional dash")
					press(keys,false)
					step(b,h,hz/3,hz)
					chk(h.depth>=b.FAR and h.depth<=b.NEAR and h.dash==0 and h.y==b.GROUND,"dash end")
					b.free()
	var b=_battle(1)
	var h=b.actors[0]
	press([KEY_W,KEY_DOWN,KEY_D,KEY_LEFT],true)
	chk(Keys.movement(b.profile)==Vector2.ZERO,"opposing key cancellation")
	press([KEY_W,KEY_DOWN,KEY_D,KEY_LEFT],false)
	press([KEY_UP,KEY_RIGHT],true)
	b.radio_open=true
	b.ui_open=true
	step(b,h,6,60)
	chk(h.depth==0 and h.vx==0,"radio arrow keys only control the radio")
	press([KEY_UP,KEY_RIGHT],false)
	press([KEY_S],true)
	step(b,h,6,60)
	chk(h.depth>0,"WASD while radio is open")
	press([KEY_S],false)
	b.radio_open=false
	b.ui_open=false
	for code in [KEY_UP,KEY_S]:
		press([code],true)
		step(b,h,100,60)
		press([code],false)
		chk(h.depth==(b.FAR if code==KEY_UP else b.NEAR) and h.vdepth==0,"lane bound")
	h.depth=-25
	b.input_edges[KEY_SPACE]=true
	step(b,h,3,60)
	chk(h.y<b.GROUND and h.depth==-25 and b._foot(h).y==259,"jump not lane motion")
	step(b,h,60,60)
	chk(h.y==b.GROUND and h.depth==-25,"jump landing")
	b.free()

func cover()->void:
	for lead in 2:
		var b=_battle(1,0,lead)
		var h=b.actors[lead]
		var x:float=b.field.boxes[0].get_center().x
		if lead==1:
			h.stance=1
			h.slot=4
		for side in [-1,1]:
			h.x=x-39*side
			h.depth=40
			h.face=side
			press([KEY_CTRL],true)
			step(b,h,1,60)
			chk(h.crouch and h.cover==-1,"parallel cover")
			h.depth=0
			step(b,h,2,60)
			chk(h.cover==0,"engage")
			var old:float=h.x
			var toward=KEY_D if side>0 else KEY_A
			press([toward],true)
			step(b,h,20,60)
			chk(is_equal_approx(old,h.x),"cover collision")
			press([toward],false)
			b.mouse_blocked=false
			b.input_edges[MOUSE_BUTTON_LEFT]=true
			for tick in 7:
				b._hero(h,true,1.0/60,b._at(h)+Vector2(220*side,-50))
				b.input_edges.clear()
			chk(h.peek and h.crouch and h.visual_peek>.95 and h.cover==0 and h.attack_t>0,"crouch attack")
			step(b,h,28,60)
			chk(not h.peek and h.visual_peek==0,"recover")
			b.input_edges[KEY_SPACE]=true
			step(b,h,1,60)
			press([KEY_CTRL],false)
			chk(h.vault>0,"vault enabled")
			step(b,h,32,60)
			chk(h.vault==0 and (h.x-x)*side>20 and h.depth==0,"vault arrival")
		h.x=x-39
		h.depth=0
		press([KEY_CTRL,KEY_W],true)
		step(b,h,30,60)
		chk(h.cover==-1 and h.anim=="crouch" and h.vdepth<0 and h.walk_cycle>0,"leave cover by depth")
		press([KEY_CTRL,KEY_W],false)
		b.free()

func collisions()->void:
	var b=_battle(1)
	b._spawn_group("I")
	var e=b.enemies[0]
	e.seen=true
	e.x=200
	e.hp=500
	e.depth=40
	var h=b.actors[0]
	h.depth=-40
	b._shot(h,b._origin(h)+Vector2.RIGHT*200,0,10)
	chk(e.hp==500,"miss at wrong height")
	b._shot(h,b._center(e),0,10)
	chk(e.hp<500,"direct projected shot")
	var hp=e.hp
	var a=b.actors[1]
	a.x=172
	a.depth=-40
	b._attack(a,"alt",b._center(e),true)
	step(b,a,32,60)
	chk(e.hp==hp,"melee depth isolation")
	a.depth=40
	b._attack(a,"alt",b._center(e),true)
	step(b,a,14,60)
	chk(e.hp<hp,"melee contact")
	h.immune=0
	hp=h.hp
	b._column(h.x,42,10,40)
	chk(h.hp==hp,"ground attack avoided")
	b._column(h.x,42,10,h.depth)
	chk(h.hp<hp,"ground attack hit")
	h.x=b.depots[0]
	chk(b._nearby()==-1,"supply too far")
	h.depth=0
	chk(b._nearby()==0,"supply reach")
	h.x=b.Route.EXTRACTIONS[0]
	press([KEY_W],true)
	for j in 70: b._advance(1./60)
	press([KEY_W],false)
	chk(not b.extracting,"movement does not extract")
	press([KEY_X],true)
	for j in 70: b._advance(1./60)
	press([KEY_X],false)
	chk(b.extracting,"extraction key")
	b.free()

func save_compatibility()->void:
	var b=_battle(1)
	b.actors[0].depth=34.5
	b.actors[1].depth=-36.0
	b._spawn_group("II")
	b._bolt(Vector2(130,240),Vector2(10,1),5,"orb",28.0,-9.0)
	var data:Dictionary=JSON.parse_string(JSON.stringify(b.snapshot()))
	var loaded=_battle(1,0,0,"normal",0,153,data)
	chk(loaded.actors[0].depth==34.5 and loaded.actors[1].depth==-36.0 and loaded.bolts[0].dz==-9.0,"depth saved")
	loaded.free()
	for h in data.team:
		for k in ["depth","dash_x","dash_z","vdepth","anchor_depth","point_depth","walk_cycle"]: h.erase(k)
	for e in data.enemies:
		e.erase("depth")
		e.erase("lock_z")
	data.shots[0].resize(7)
	data.team[0].cover=1
	loaded=_battle(1,0,0,"normal",0,153,data)
	chk(loaded.actors[0].depth==loaded.field.row(1) and loaded.actors[1].depth==0 and loaded.bolts[0].depth==0 and loaded.enemies[0].lock_z==0,"0.5 snapshot defaults")
	loaded._process(.1)
	loaded.free()
	b.free()
	var store=Profile.new()
	var old=store.initial()
	old.erase("control_revision")
	old.binds={str(KEY_W):KEY_U,str(KEY_B):KEY_S}
	store._restore(old,false)
	chk(Keys.code(store.data,KEY_X)==KEY_U and Keys.code(store.data,KEY_W)==KEY_W and Keys.code(store.data,KEY_B)==KEY_S and Keys.code(store.data,KEY_S)!=KEY_S,"0.5 remapped keys")

func _run()->void:
	movement()
	cover()
	collisions()
	save_compatibility()
	print("PLANE QA  checks=",count," failures=",errors)
	quit(1 if errors else 0)

