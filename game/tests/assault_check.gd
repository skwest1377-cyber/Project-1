extends "res://tests/battle_check.gd"
const Zones=preload("res://scripts/assault.gd")
var cases:=0

func check(ok:bool,why:String):
	cases+=1
	_require(ok,why)

func _test_attack(code:String,style:String,fps:int,should_hit:bool,restore:bool):
	var b=_battle(1)
	var h=b.actors[0]
	var a=b.actors[1]
	h.x=260
	h.depth=-11
	a.x=26
	b._spawn_group(code)
	var e=b.enemies[0]
	e.seen=true
	e.depth=0
	e.x=h.x+float({"leap":92,"rake":36,"dive":85,"slam":48,"cleave":44,"sigil":200,"bolt":225}[style])
	e.seq=1 if style in ["rake","cleave"] else 0
	if code=="M": e.seq=int(int(e.id)%2==0) if style=="sigil" else int(int(e.id)%2==1)
	e.cd=0
	e.grace=0
	h.immune=0.0
	var orig:int=h.hp
	var dt:=1.0/fps
	b._enemy(e,dt)
	check(e.wind>0 and e.get("move_type","")==style,"wind "+style)
	var x:float=e.target
	var z:float=e.lock_z
	if style=="bolt":
		b.field.boxes.clear()
	if not should_hit: h.depth=46
	if style=="leap" and restore:
		for i in roundi(.66*fps): b._enemy(e,dt)
		check(e.get("leap_t",-1.0)>=0,"leap in progress")
		var copy:Dictionary=JSON.parse_string(JSON.stringify(b.snapshot()))
		b.free()
		b=_battle(1,0,0,"normal",0,153,copy)
		e=b.enemies[0]
		h=b.actors[0]
	for i in roundi(1.25*fps):
		if e.wind>0: check(h.hp==orig and is_equal_approx(e.target,x) and is_equal_approx(e.lock_z,z),"changed lock "+style)
		h.immune=0.0
		b._enemy(e,dt)
		if (e.attack>0 and e.get("leap_t",-1.0)<0) or e.get("flight","")=="recover": break
	if style=="bolt": check(b.bolts.size()==1 and b.bolts[0].dz<0,"aimed bolt")
	else:
		check(orig-h.hp==(b.DAMAGE[e.kind] if should_hit else 0),"impact %s %d fps hit=%s hp %d"%( [style,fps,should_hit,h.hp] ))
	b.free()

func boss_zones():
	for pattern in [0,3,5,7]:
		for corner in [false,true]:
			var b=_battle(14)
			b._spawn_group("X")
			var e=b.enemies[0]
			e.pattern=pattern
			e.target=301
			e.lock_z=0
			var zones:=Zones.marks(e)
			var h=b.actors[0]
			var hp:int=h.hp
			var pt:Vector2=zones[0][0]
			if corner: pt+=zones[0][1]*.83
			h.x=pt.x
			h.depth=pt.y
			h.immune=0
			b._cast(e)
			check((h.hp==hp)==corner,"elliptical boss "+str(pattern))
			b.free()

func _run():
	for fps in [30,60,120]:
		for pair in [["I","leap"],["I","rake"],["B","dive"],["K","slam"],["K","cleave"],["M","sigil"],["M","bolt"]]:
			for hit in [true,false]: _test_attack(pair[0],pair[1],fps,hit,fps!=60)
	boss_zones()
	print("ASSAULT QA  checks=",cases," failures=",errors)
	quit(int(errors>0))
