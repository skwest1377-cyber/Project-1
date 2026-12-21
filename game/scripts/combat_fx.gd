extends RefCounted
## Art-only simulation. All positions (including depth) are projected world pixels.
## This system owns its random stream and never advances combat RNG or actor state.
const Actors=preload("res://scripts/actors.gd")
const GROUND:=284.0
const LIMIT:=176
const MARK_LIMIT:=88
const GHOST_LIMIT:=8
const RIPPLE_LIMIT:=14
const DOT_LIMIT:=24
const BRASS=Color("ffb94e")
const GLOW=Color("fff2bc")
const METAL=Color("c8d4d4")
const LICH=Color("bc87ef")
const REDS=[Color("ff423c"),Color("ed202b"),Color("bb1229"),Color("f12e31")]
const CHAR=[Color("99fded"),Color("ffe6a0")]
const DUST=[Color("c59d72"),Color("deb68a"),Color("96867a")]
enum {BLOOD,SPARK,GRIT,CASE,PUFF,STREAK,SMOKE,ASH}
enum {BURST,SLASH,FLARE}

class Bit:
	var type:int
	var pos:Vector2
	var vel:Vector2
	var floor_y:float
	var ink:Color
	var size:int
	var age:=0.0
	var span:float
	var gravity:float
	var unique:float
	var bounce:=false

class Mark:
	var pos:Vector2
	var width:int
	var blood:bool
	var age:=0.0
	var span:float

class Glint:
	var type:int
	var pos:Vector2
	var dir:Vector2
	var ink:Color
	var radius:float
	var age:=0.0
	var span:float

class Echo:
	var pos:Vector2
	var age:=0.0
	var pose:Dictionary
	var kind:String
	var palette:int
	var face:int
	var frame:int
	var id:int

class Trail:
	var hero:Dictionary
	var pos:Vector2
	var dir:Vector2
	var off:float
	var palette:int
	var age:=0.0
	var elapsed:=0.0

var _rng:=RandomNumberGenerator.new()
var _bits:Array[Bit]=[]
var _marks:Array[Mark]=[]
var _glints:Array[Glint]=[]
var _echoes:Array[Echo]=[]
var _trails:Array[Trail]=[]
var _stencils:Dictionary={}
var _blood:=true
var _flash:=true

func _init():
	_rng.seed=0x1f265ec

func clear()->void:
	_bits.clear()
	_marks.clear()
	_glints.clear()
	_echoes.clear()
	_trails.clear()
	_stencils.clear()

func _ink(bank:Array)->Color:
	return bank[_rng.randi_range(0,bank.size()-1)]

func _bit(type:int,at:Vector2,v:Vector2,floor_y:float,tint:Color,size:int,span:float,gravity:=0.0)->void:
	if _bits.size()>=LIMIT: _bits.pop_front()
	var b=Bit.new()
	b.type=type
	b.pos=at
	b.vel=v
	b.floor_y=floor_y
	b.ink=tint
	b.size=size
	b.span=span
	b.gravity=gravity
	b.unique=_rng.randf_range(-1.0,1.0)
	_bits.append(b)

func _mark(p:Vector2,s:int,blood:bool)->void:
	if _marks.size()>=MARK_LIMIT: _marks.pop_front()
	var item=Mark.new()
	item.pos=p
	item.width=s
	item.blood=blood
	item.span=_rng.randf_range(3.1,6.6) if blood else 1.3
	_marks.append(item)

func _glint(type:int,p:Vector2,dir:Vector2,ink:Color,radius:float,duration:float)->void:
	if not _flash: return
	if _glints.size()>=RIPPLE_LIMIT: _glints.pop_front()
	var a=Glint.new()
	a.type=type
	a.pos=p
	a.dir=dir
	a.ink=ink
	a.radius=radius
	a.span=duration
	_glints.append(a)

func _echo(t:Trail)->void:
	var h=t.hero
	if _echoes.size()>=GHOST_LIMIT: _echoes.pop_front()
	var e=Echo.new()
	e.id=int(h.get("id",0))
	e.pos=t.pos
	e.kind=h.get("kind","hikari" if e.id==1 else "brad")
	e.face=int(h.get("face",1))
	e.palette=t.palette
	e.pose=Actors._pose(e.kind,"dodge",t.age,h)
	if e.kind=="brad": e.pose.left_row=e.face<0
	e.frame=clampi(int(t.age*14),0,11)
	_echoes.append(e)

func _wind(t:Trail,n:int)->void:
	var dir=t.dir
	var center=t.pos-Vector2(0,25)
	var color:Color=CHAR[t.hero.get("id",0)]
	var side:=dir.orthogonal()
	for i in n:
		var d=dir.rotated(_rng.randf_range(-.034,.034))
		var split=(_rng.randf_range(8,28) if i%3 else _rng.randf_range(2,11))*(-1 if i%2 else 1)
		var p=center+side*split-dir*_rng.randf_range(1,18)
		_bit(STREAK,p,-d*_rng.randf_range(62,126),INF,color if i%3 else GLOW,
			_rng.randi_range(14,36),_rng.randf_range(.081,.162))

func dash(h:Dictionary,foot:Vector2,dir:Vector2,palette:int)->void:
	var t=Trail.new()
	t.hero=h
	t.pos=foot
	t.off=foot.y-float(h.get("y",GROUND))
	t.dir=dir.normalized() if dir.length_squared()>.0001 else Vector2(h.get("face",1),0)
	t.palette=palette
	if _trails.size()>=2: _trails.pop_front()
	_trails.append(t)
	_echo(t)
	_wind(t,7)
	if h.get("y",GROUND)>=GROUND-3:
		dust(foot,t.dir,1.25)
		_mark(foot,14,false)

func _trail_step(t:Trail,dt:float)->bool:
	t.age+=dt
	t.elapsed+=dt
	var h=t.hero
	if h.is_empty() or h.get("hp",1)<=0: return false
	var now:=Vector2(h.x,float(h.y)+float(h.get("depth",t.off)))
	var shift:=now-t.pos
	if shift.length_squared()>100*100: return false
	if shift.length_squared()>1:
		t.dir=shift.normalized()
		t.pos=now
	if t.age>=.18 or h.get("dash",.18)<=0:
		if h.y>=GROUND-3: dust(t.pos,-t.dir,.55)
		return false
	if t.elapsed>=.040 and shift.length_squared()>.01:
		t.elapsed-=.040
		_echo(t)
		_wind(t,3)
		if h.y>=GROUND-3: _puff(t.pos-Vector2(0,3),-t.dir*32+Vector2.UP*22,6)
	return true

func _puff(p:Vector2,v:Vector2,size:int)->void:
	_bit(PUFF,p,v,INF,_ink(DUST),size,_rng.randf_range(.25,.46))

func dust(foot:Vector2,dir:Vector2=Vector2.ZERO,power:float=1.0)->void:
	power=clampf(power,.3,1.8)
	dir=dir.normalized()
	for i in roundi(4*power):
		var sign_x=-1 if i%2 else 1
		var push:=Vector2(sign_x*_rng.randf_range(16,58),-_rng.randf_range(7,22))-dir*46
		push.y=minf(push.y,-13.0)
		_puff(foot+Vector2(sign_x*_rng.randf_range(0,8),-3),push*power,_rng.randi_range(5,10))
	for i in roundi(6*power):
		var leap:=Vector2(_rng.randf_range(-74,74)-dir.x*100,-_rng.randf_range(34,95))
		_bit(GRIT,foot-Vector2(0,2),leap*power,foot.y+_rng.randf_range(0,3),
			_ink(DUST),_rng.randi_range(1,3),.52,480)

func spark(point:Vector2,normal:Vector2=Vector2.UP)->void:
	var axis:=normal.normalized() if normal.length_squared()>.001 else Vector2.UP
	_glint(BURST,point,axis,BRASS,12,.112)
	for i in 8:
		var jet=axis.rotated(_rng.randf_range(-1.33,1.33))*_rng.randf_range(73,215)
		jet.y-=51.0
		_bit(SPARK,point,jet,point.y+33,BRASS if i%3 else GLOW,1+i%2,_rng.randf_range(.12,.32),384)
	for i in 4:
		_bit(GRIT,point,axis.rotated(_rng.randf_range(-1.38,1.38))*_rng.randf_range(18,79)+Vector2.UP*59,
			point.y+32,METAL,_rng.randi_range(2,3),.57,540)

func muzzle(start:Vector2,ray:Vector2,slot:int,floor_y:float,mod_id:=-1)->void:
	var axis:=ray.normalized() if ray.length_squared()>.0001 else Vector2.RIGHT
	var long_gun:=slot==0
	var quiet:=mod_id in [10,18]
	var ported:=mod_id in [12,20]
	var hidden:=mod_id==11
	var extra:int={10:8,11:1,12:2,18:14,20:2}.get(mod_id,0)
	var casing:=start-axis*((21 if long_gun else 12)+extra)
	var roll:=-1 if axis.x>=0 else 1
	_bit(CASE,casing,Vector2(roll*_rng.randf_range(46,79),-_rng.randf_range(109,143)),floor_y,BRASS,2,1.12,584)
	if quiet:
		_bit(SMOKE,start+axis*2,axis*19+Vector2.UP*10,INF,Color("b7cacd"),3,.22)
		_bit(SMOKE,start+axis*5,axis*31+Vector2.UP*7,INF,Color("8899ac"),2,.15)
		return
	if hidden:
		_glint(FLARE,start,axis,Color("e09360"),6.,.041)
		_bit(SMOKE,start+axis*2,axis*22+Vector2.UP*18,INF,Color("9eabc2"),4,.28)
		return
	if ported:
		for side in [-1,1]:
			_glint(FLARE,start,axis.rotated(1.23*side),BRASS,11 if long_gun else 8,.048)
	_glint(FLARE,start,axis,BRASS,8 if ported else (19 if long_gun else 14),.077)
	_bit(SMOKE,start+axis*4,axis*30+Vector2.UP*21,INF,Color("b6c0c6"),6,.33)
	if _flash:
		for i in 2:
			_bit(SPARK,start+axis*7,axis.rotated(_rng.randf_range(-.35,.35))*_rng.randf_range(89,199),INF,
				BRASS,1,_rng.randf_range(.09,.15),117)

func hit(center:Vector2,floor_y:float,dir:Vector2,damage:int,kind:String,killed:bool,melee:bool=false)->void:
	var axis:=dir.normalized() if dir.length_squared()>.001 else Vector2.RIGHT
	if kind=="mirror":
		spark(center,-axis)
		return
	var strong:=killed or damage>=48
	var big:=kind=="boss"
	var count:=16 if killed else (10 if strong or melee else 7)
	if killed and big: count+=10
	var contact:=center+Vector2(_rng.randf_range(-3,3),_rng.randf_range(-5,3))
	_glint(SLASH if melee else BURST,contact,axis,Color("ffcc7b") if melee else BRASS,25 if strong else 17,.136 if melee else .097)
	for i in count:
		# Exit spray follows the impulse, smaller drops recoil toward the attacker.
		var recoil:=i%5==0
		var flight:=axis.rotated(_rng.randf_range(-.87,.87))*_rng.randf_range(68,193)
		if recoil: flight*=-.63
		flight.y-= _rng.randf_range(33,118)
		if killed: flight*=1.17
		var at:=contact+Vector2(_rng.randf_range(-6,6),_rng.randf_range(-5,5))
		if _blood:
			_bit(BLOOD,at,flight,floor_y+_rng.randf_range(-3,4),_ink(REDS),_rng.randi_range(2,4) if i%3 else 1,1.51,525)
		elif i%2:
			_bit(SPARK,at,flight,floor_y,METAL if i%3 else BRASS,2,.23,420)
	for i in (4 if strong else 2):
		_bit(SPARK,contact,axis.rotated(_rng.randf_range(-2.6,2.6))*_rng.randf_range(100,225),
			floor_y,BRASS if i%2 else GLOW,1+i%2,.158,120)
	if killed:
		for i in (13 if big else 6):
			var lift:=Vector2(_rng.randf_range(-88,88),-_rng.randf_range(34,135))
			_bit(ASH,contact,lift,INF,LICH if i%2 else Color("632f6f"),_rng.randi_range(2,4),_rng.randf_range(.44,.85),-20)
		_puff(Vector2(contact.x,floor_y-3),Vector2(0,-23),10)

func tick(dt:float,profile:Dictionary)->void:
	_blood=profile.get("blood",true)
	_flash=profile.get("flash",true)
	if not _flash: _glints.clear()
	for i in range(_marks.size()-1,-1,-1):
		var mark=_marks[i]
		mark.age+=dt
		if mark.age>=mark.span or (mark.blood and not _blood): _marks.remove_at(i)
	for i in range(_echoes.size()-1,-1,-1):
		_echoes[i].age+=dt
		if _echoes[i].age>=.155: _echoes.remove_at(i)
	for i in range(_glints.size()-1,-1,-1):
		_glints[i].age+=dt
		if _glints[i].age>=_glints[i].span: _glints.remove_at(i)
	for i in range(_bits.size()-1,-1,-1):
		var d=_bits[i]
		d.age+=dt
		if d.age>=d.span or (d.type==BLOOD and not _blood):
			_bits.remove_at(i)
			continue
		d.pos+=d.vel*dt+Vector2(0,.5*d.gravity*dt*dt)
		d.vel.y+=d.gravity*dt
		if d.type in [SMOKE,PUFF,ASH]:
			d.vel.x*=exp(-dt*5.0)
			d.vel.y*=exp(-dt*2.2)
			if d.type==ASH: d.pos.x+=sin(16*d.age+d.unique*TAU)*33*dt
		if d.pos.y<d.floor_y or d.vel.y<0: continue
		if d.type==BLOOD:
			if d.size>=2: _mark(Vector2(d.pos.x,d.floor_y),d.size+_rng.randi_range(0,3),true)
			_bits.remove_at(i)
		elif d.type==CASE or d.type==GRIT:
			d.pos.y=d.floor_y
			if d.bounce:
				d.vel=Vector2.ZERO
				d.gravity=0.0
			else:
				d.bounce=true
				d.vel.y*=-.28
				d.vel.x*=.6
		else: _bits.remove_at(i)
	for i in range(_trails.size()-1,-1,-1):
		if not _trail_step(_trails[i],dt): _trails.remove_at(i)

## Integer-aligned spans avoid thin diagonal seams, even on the moving camera.
static func _box(b,at:Vector2,w:int,h:int,c:Color):
	b.draw_rect(Rect2(at.round(),Vector2(w,h)),c)

static func _line(b,p:Vector2,q:Vector2,ink:Color,width:int=1):
	var span:=q-p
	var n:=maxi(1,roundi(minf(absf(span.x),absf(span.y)))+1)
	var hor:=absf(span.x)>=absf(span.y)
	var dx:=maxi(width,ceili(absf(span.x)/n)) if hor else width
	var dy:=maxi(width,ceili(absf(span.y)/n)) if not hor else width
	var a:=p-Vector2(dx-1,dy-1)*.5
	for i in n: _box(b,a+span*((i+.5)/n),dx,dy,ink)

func _ghost(b,e:Echo,at:Vector2):
	# Alpha stencil captured from the same hero rig and equipment as the live frame.
	var key:=[e.kind,e.palette,e.frame,e.face,e.pose]
	if not _stencils.has(key):
		var src:=Actors.new().paint(e.kind,"dodge",e.frame,e.palette,-1,e.pose)
		var used:=src.get_used_rect()
		if not used.has_area(): return
		var chip:=src.get_region(used)
		var mask:=Image.create(used.size.x,used.size.y,false,Image.FORMAT_RGBA8)
		mask.fill(Color.TRANSPARENT)
		var white:=Image.create(used.size.x,used.size.y,false,Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		mask.blit_rect_mask(white,chip,Rect2i(Vector2i.ZERO,used.size),Vector2i.ZERO)
		if _stencils.size()>=DOT_LIMIT: _stencils.erase(_stencils.keys()[0])
		_stencils[key]=[ImageTexture.create_from_image(mask),ImageTexture.create_from_image(chip),Vector2(used.position-Actors.BASE)]
	var stamp:Array=_stencils[key]
	var life:=clampf(1.0-e.age/.155,0,1)
	var intensity:=.27 if not _flash else .43
	var ink:=Color(CHAR[e.id],intensity*life)
	var zoom:float=b.zoom
	b.draw_set_transform((at*zoom).round(),0,Vector2(e.face,1)*zoom)
	b.draw_texture(stamp[0],stamp[2],ink)
	b.draw_texture(stamp[1],stamp[2],Color(1,1,1,.38*life))
	b.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*zoom)

func ground(b):
	var clip:=Rect2(-120,-130,640/b.zoom+240,360/b.zoom+250)
	for d in _marks:
		var at:Vector2=d.pos-b.view
		if not clip.has_point(at): continue
		var fade:=minf(1.0,(d.span-d.age)*1.75)
		var w:=d.width
		if d.blood:
			var a:=clampf(d.age*.72,0,1)
			var ink:=Color(Color("ac1526").lerp(Color("510f24"),a),.81*fade)
			_box(b,at-Vector2(w/2,0),w,2,Color("300f23",.78*fade))
			_box(b,at-Vector2(w/2,1),w-1,2,ink)
			if w>=5:
				_box(b,at+Vector2(1,-2),2,2,ink)
				_box(b,at+Vector2(w/2+1,0),2,1,ink)
		else: _box(b,at-Vector2(w/2,0),w,2,Color("231923",.44*fade))
	for e in _echoes:
		var p:Vector2=e.pos-b.view
		if clip.has_point(p): _ghost(b,e,p)

func _smoke(b,d:Bit,p:Vector2,t:float):
	var r:=maxi(1,roundi(d.size*(.42+.63*t)))
	var soot:=d.type==SMOKE
	var alpha:=(1.0-t)*(.46 if soot else .8)
	var base:=Color(d.ink,alpha)
	var side_offset:=roundi(d.unique*3)
	var a:=p-Vector2(r,r/2)
	_box(b,a,r*2,r,base)
	_box(b,a+Vector2(r/2+side_offset,-r/2),r,r/2+1,base)
	_box(b,a+Vector2(r/2,r),r+1,r/3+1,Color(d.ink.darkened(.32),alpha*.65))
	_box(b,a+Vector2(r/2+side_offset,-r/2),r/2+1,1,Color(d.ink.lightened(.35),alpha))

func _shine(b,d:Glint,p:Vector2):
	var t:=d.age/d.span
	var size:=d.radius*(.88+.12*sin(PI*t))
	var alpha:=1.0-t*t
	var c:=Color(d.ink,alpha)
	var white:=Color(GLOW,alpha)
	var axis:=d.dir
	if d.type==FLARE:
		if d.radius<=6.:
			_line(b,p,p+axis*size*(1.-t*.7),c,2)
			_box(b,p,1,1,white)
			return
		for i in [-1,1]:
			_line(b,p+axis*3,p+axis.rotated(.52*i)*size*(1.0-t)*.72,c,2)
		_line(b,p,p+axis*size*.81*(1.0-t),c,6)
		_line(b,p,p+axis*size*(1.0-t*.55),white,3)
		_box(b,p-Vector2(1,3),5,6,white)
	else:
		if d.type==SLASH:
			var cut=axis.rotated(-1.05)
			_line(b,p-cut*size,p+cut*size,c,3)
			_line(b,p-cut*size*.76,p+cut*size*.86,white,2)
		for j in 5:
			var dir=axis.rotated(j*TAU*.2)
			var len=size*(1.0 if j%2==0 else .61)
			var a=p+dir*(len*t*.81)
			_line(b,a,p+dir*len,white if j%2==0 else c,1 if t>.5 else 2)
		if t<.6:
			_box(b,p-Vector2(4,1),9,3,white)
			_box(b,p-Vector2(1,4),3,9,white)

func air(b):
	var clip:=Rect2(-60,-60,640/b.zoom+120,360/b.zoom+120)
	for d in _bits:
		var p:Vector2=(d.pos-b.view).round()
		if not clip.has_point(p): continue
		var t:=clampf(d.age/d.span,0,1)
		var fade:=minf(1.0,(1.0-t)*4.8)
		var c:=Color(d.ink,fade)
		var s:=d.size
		match d.type:
			BLOOD:
				var length:=clampf(d.vel.length()*.019,1,6)
				var tail:=p-d.vel.normalized()*length
				if s>=2:
					_line(b,tail+Vector2.DOWN,p+Vector2.DOWN,Color("5a0f23",fade),s+1)
					_line(b,tail,p,c,s)
					if s>=3 and t<.26:
						_box(b,p-Vector2(1,1),2,1,Color("ff6a4b",fade))
				else: _box(b,p,2,2,c)
			GRIT,ASH:
				_box(b,p+Vector2.DOWN,s,s,Color("2c1728",.7*fade))
				_box(b,p,s,maxi(1,s-1),c)
			SPARK:
				var dist:=clampf(d.vel.length()*.036,2,9)
				var dir:=d.vel.normalized()
				_line(b,p-dir*dist,p,Color(d.ink,.78*(1.0-t)),s)
				_box(b,p,1+s,s,Color(GLOW,fade))
			CASE:
				var v:=Vector2.from_angle(d.age*24*d.unique)*2 if d.vel!=Vector2.ZERO else Vector2(2,0)
				_line(b,p-v+Vector2.DOWN,p+v+Vector2.DOWN,Color("40212b",fade),2)
				_line(b,p-v,p+v,c)
				_box(b,p+v,1,1,Color(GLOW,fade))
			PUFF,SMOKE: _smoke(b,d,p,t)
			STREAK:
				var trail:=d.vel.normalized()*s
				var start:=p+trail*t*.5
				var end:=p+trail*(1.0-.43*t)
				_line(b,start,end,Color(c,(.82 if _flash else .51)*(1.0-t)),2 if t<.38 else 1)
				if t<.48: _box(b,start,3,2,Color(GLOW,.85*(1.0-t)))
	for d in _glints:
		var p:Vector2=(d.pos-b.view).round()
		if clip.has_point(p): _shine(b,d,p)

