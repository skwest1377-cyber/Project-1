extends RefCounted
## Animated ambient silhouettes for Bravo. Each object is batched onto a
## parallax band; just the small animated accents alternate visibility.
## These are background meshes only, independent of decisions in the fight.
const AIR := ["AH-64", "UH-60", "Police helicopter", "F-22", "F-35", "F-15", "F-16", "F/A-18", "A-10"]
const Fleet=preload("res://scripts/ground_fleet.gd")
const ROAD := Fleet.ROAD
const LAMPS := {4:Vector2(74,-15),5:Vector2(75,-15),6:Vector2(76,-15),7:Vector2(75,-15),8:Vector2(82,-20)}
const SEA := ["Gerald R. Ford", "Arleigh Burke", "Aegis cruiser", "Transport", "Frigate"]
# Each row selects a low aircraft, a high aircraft, a convoy and parked vehicles.
const CAST := Fleet.CAST
const POLICE_LENGTHS := [84,85,86,85,91]
const POLICE_SPEED := 180.0
const WHEELED_SPEED := 150.0
const TRACKED_SPEED := 124.0
const TRUCK_SPEED := 104.0
# Unlike the skyline, road traffic has no repeating tiles. A seeded queue
# reuses the same vehicle art and gives the road a real break after each pass.
const REST_MIN:=6.5
const REST_MAX:=13.5
const EXIT_X:=928.
const ENTRY_X:=-36.
var traffic_rng:=RandomNumberGenerator.new()
var pool:={}
var column:Array=[]
var last_pass:=[]
var next_at:=0.
var last_clock:=0.
var last_scroll:=0.
var front_x:=ENTRY_X
var cruise:=0.
var pass_count:=0
var last_exit:=-1.
var armor:Array=[]
var st
var zone:int
var sky:int
var ink:int
var mid:int
var lit:int
var sun:int
var accent:int
var ox:float
var oy:float
var k:float
var dx:int

func build(stage,sector:int,palette:Array) -> void:
	st=stage
	zone=sector
	sky=palette[1]; ink=palette[3]; mid=palette[4]; lit=palette[5]
	accent=palette[6]; sun=palette[7]
	var cast:Array=CAST[zone-4]
	# Behind the skyline for the high pair; rotorcraft drift in the next band.
	st._z=-11300.0
	_place(275+zone%4*91,36+zone%3*5,0.64)
	_jet(cast[1])
	_place(218+zone%4*91,17+zone%3*5,0.51)
	_jet(cast[1])
	_flush(0.106,-108.0-zone%3*11,2)
	st._z=-8030.0
	_place(419+(zone*97)%350,79+zone%4*8,0.96,1 if zone%2==0 else -1)
	_rotorcraft(cast[0])
	if zone in [4,12,14]:
		_ports()
	_convoy(cast)

func _place(x:float,y:float,scale:float,direction:=1)->void:
	ox=x; oy=y; k=scale; dx=direction

func _mix(a:int,b:int,u:float)->int:
	return st._mix(a,b,u)

func _flush(rate:float,speed:=0.0,bob:=0.0,phase:=-1,fps:=0)->void:
	st._flush(rate,speed,bob)
	if phase>=0:
		var band:Dictionary=st._bands.back()
		band.phase=phase
		band.fps=fps

func r(x:float,y:float,w:float,h:float,c:int)->void:
	st._rect(roundf(ox+(x if dx>0 else -x-w)*k),roundf(oy+y*k),maxf(1,roundf(w*k)),maxf(1,roundf(h*k)),c)

func q(x1:float,y1:float,x2:float,y2:float,x3:float,y3:float,x4:float,y4:float,c:int)->void:
	st._quad(ox+x1*k*dx,oy+y1*k,ox+x2*k*dx,oy+y2*k,ox+x3*k*dx,oy+y3*k,ox+x4*k*dx,oy+y4*k,c)

func _jet(type:int)->void:
	var dark:=_mix(ink,sky,.31)
	var body:=_mix(dark,lit,.19)
	var glint:=_mix(lit,sun,.29)
	var i:=type-3
	var length:int=[79,68,81,70,74,65][i]
	var wing:int=[21,24,27,30,26,33][i]
	var fin:int=[11,12,16,15,13,10][i]
	var f:int=[-4,-2,1,-1,-3,5][i]
	r(-34,1,32,1,_mix(sky,glint,.27))
	r(-18,2,16,1,_mix(sky,glint,.33))
	if type==8:
		q(29,1,22,-13,28,-13,45,0,dark)
		r(6,-7,17,7,dark)
		r(7,-7,15,1,glint)
	else:
		q(wing,0,wing-11,-10,wing-4,-10,wing+21,0,dark)
		r(-2,-1,9,4,dark)
		r(-4,0,4,2,glint)
	if type in [3,4,5,7]:
		q(14,0,11,-fin+1,16,-fin+1,26,1,body)
	q(5,1,3+f,-fin,9+f,-fin,19,0,dark)
	r(3+f,-fin,6,1,glint)
	q(-2,4,9,0,21,0,12,5,dark)
	q(2,-1,length-19,-4,length,2,2,4,body)
	q(9,3,length,1,length-18,5,21,7,dark)
	q(length-33,-3,length-28,-7,length-21,-7,length-13,-2,dark)
	r(length-27,-7,7,1,glint)
	r(length-16,-2,9,1,glint)
	q(wing+1,2,wing+19,0,wing-6,10,wing-17,10,dark)
	r(wing-17,9,9,1,glint)
	if type in [5,6,7]:
		q(16,4,32,3,27,8,18,8,dark)

func _rotorcraft(type:int)->void:
	var speed:float=-float(dx)*(22+zone%3*7)
	var dark:=_mix(ink,sky,.16)
	var body:=_mix(dark,mid,.57)
	var edge:=_mix(body,lit,.46)
	var glass:=_mix(ink,0x142a41,.5)
	var light:=_mix(sun,lit,.52)
	if type==2:
		body=_mix(0x7d99ad,lit,.43)
		edge=_mix(body,sun,.46)
	var belly:=12 if type==1 else 9
	var nose:=33 if type==0 else 29
	var tail:=-53 if type!=2 else -44
	r(-5,-17,3,7,dark)
	r(-8,-17,10,2,dark)
	q(tail,-6,-9,-4,1,5,tail,0,body)
	q(tail,-3,1,4,-9,6,tail,0,dark)
	q(tail,-1,tail-4,-13,tail+1,-13,tail+8,-1,dark)
	r(tail-3,-13,5,1,edge)
	r(tail-3,-1,16,2,dark)
	q(-25,-4,-11,-10,10,-10,22,-4,body)
	r(-16,-11,21,4,body)
	r(-16,-11,20,1,edge)
	r(-18,-10,6,4,dark)
	q(-24,-5,14,-7,nose,3,-11,belly,body)
	q(-12,1,nose,2,nose-4,belly-2,-14,belly,dark)
	q(-24,-2,-14,-5,-12,belly,-16,belly-3,body)
	if type==0:
		q(1,-7,12,-7,24,0,3,0,glass)
		q(2,-7,9,-7,11,-1,3,-1,_mix(glass,edge,.55))
		q(14,-5,20,-5,28,1,17,1,glass)
		r(14,-5,7,1,light)
		r(25,3,9,4,dark)
		r(28,7,5,3,dark)
		q(-10,-2,1,-2,-8,5,-19,6,dark)
		r(-5,-19,4,3,dark)
		r(-10,-21,14,3,dark)
	else:
		q(6,-7,16,-7,25,1,7,1,glass)
		q(12,-6,16,-6,22,0,15,0,_mix(glass,edge,.68))
		r(8,-7,8,1,light)
		r(-15,-6,19,12,body)
		r(-14,-5,7,6,glass)
		r(-5,-5,7,6,glass)
		r(-14,-5,6,1,edge)
		r(-5,-5,6,1,edge)
		r(4,-5,1,12,dark)
		r(2,3,2,1,light)
		if type==2:
			r(-16,2,42,3,glass)
			r(-7,2,4,4,light)
			r(-14,12,38,2,dark)
			r(23,11,4,1,dark)
	if type!=2:
		r(-18,belly+2,5,4,dark)
		r(13,belly+2,5,4,dark)
	r(-16,belly-3,2,6,dark)
	r(14,belly-3,2,6,dark)
	_flush(.175,speed,3.4)
	for frame in 4:
		var span:int=[44,29,10,35][frame]
		r(-span-3,-16,span*2+1,1,dark)
		r(-span-3,-17,7,1,light)
		r(span-10,-16,7,1,edge)
		if frame%2==0:
			r(tail-5,-9,11,1,dark)
			r(tail,-14,1,11,dark)
		else:
			for m in 8:
				r(tail-4+m,-13+m,1,1,dark)
				r(tail-4+m,-6-m,1,1,dark)
		r(tail,-9,2,2,edge)
		r(nose-6,4,2,2,light if frame==0 else edge)
		_flush(.175,speed,3.4,frame,13)

func _ports()->void:
	# The harbor is in front of the distant skyline and behind palms or signs.
	var tropical:=zone==12
	var water_y:=174 if tropical else 212
	if not tropical:
		st._z=-5950.0 if zone==4 else -5690.0
		var sea:=_mix(ink,0x327587,.37)
		st._rect(0,water_y,1280,45,sea,ink)
		st._rect(0,water_y,1280,1,_mix(sun,mid,.55))
		for i in 158:
			var x:=(i*739)%1280
			var y:=water_y+1+(i*29)%27
			st._rect(x,y,5+i%17,1,_mix(sea,lit,.14+(i%8)*.04))
			if i%3==0:
				st._rect(x+3,y+2,6,1,_mix(sea,sun,.25))
		_flush(.45)
		st._z=-5700.0 if zone==4 else -5590.0
		for i in 61:
			st._rect((i*79)%1280,water_y+1+(i*43)%26,4+i%17,1,_mix(sea,sun,.27))
		_flush(.45,-7.7,1.1)
	st._z=-8210.0 if tropical else (-5640.0 if zone==4 else -5520.0)
	for i in 4:
		var kind:int=[[1,0,3,2],[0,4,2,1],[2,3,1,4]][[4,12,14].find(zone)][i]
		var x:int=[68,312,680,969][i]
		if tropical: x+=142
		_place(x,water_y+11+i%2*5,1.0 if tropical else .76)
		_ship(kind)
	_flush(.294 if tropical else .48,-5.5,1.1)

func _ship(type:int)->void:
	var shadow:=_mix(ink,0x173552,.28)
	var hull:=_mix(shadow,0x607985,.39)
	var panel:=_mix(hull,lit,.24)
	var glint:=_mix(lit,sun,.38)
	var n:int=[177,98,114,126,83][type]
	q(0,-9,n,-11,n-12,0,7,0,shadow)
	q(1,-9,n,-11,n-8,-6,3,-5,hull)
	r(12,-2,n-28,1,_mix(mid,lit,.5))
	r(-12,0,n+16,1,shadow)
	for j in 7:
		r(j*3-22,1+j%3,5+j%5,1,_mix(panel,lit,.5))
		r(32+(j*37)%n,j%4+2,9+j%6,1,_mix(panel,lit,.4))
	if type==0:
		r(-3,-13,184,5,hull)
		r(-2,-13,183,1,glint)
		r(35,-29,24,17,panel)
		r(32,-27,30,5,shadow)
		for i in 6: r(33+i*5,-27,3,1,glint)
		r(38,-35,16,6,hull)
		r(43,-42,2,11,shadow)
		r(37,-39,14,1,shadow)
		r(52,-37,3,4,panel)
		for j in [10,72,89,118,138]:
			r(j,-15,13,2,shadow)
			r(j+1,-18,2,5,shadow)
			r(j+8,-16,3,1,panel)
		r(13,-6,140,1,panel)
		for j in 11: r(21+j*12,-6,8,1,shadow)
	elif type==3:
		r(9,-25,19,16,hull)
		r(6,-24,25,4,panel)
		r(10,-23,16,2,shadow)
		r(17,-31,1,8,shadow)
		for j in 5:
			r(35+j*15,-16,14,6,panel if j%2 else shadow)
			r(35+j*15,-19,14,2,hull)
	else:
		var cabin:int=n-53
		q(cabin-4,-10,cabin+1,-22,cabin+18,-22,cabin+24,-10,hull)
		r(cabin,-21,21,4,panel)
		r(cabin+2,-20,17,1,shadow)
		r(cabin+5,-33,2,11,shadow)
		r(cabin,-31,12,1,shadow)
		r(cabin+6,-34,2,2,glint)
		r(cabin-14,-17,9,9,hull)
		r(cabin-15,-18,11,2,shadow)
		if type!=4:
			r(13,-19,14,11,hull)
			r(13,-17,14,1,panel)
			r(17,-25,2,7,shadow)
		if type==2:
			r(38,-18,9,8,panel)
			r(22,-31,2,12,shadow)
			r(18,-28,10,1,shadow)
		r(n-21,-13,7,3,panel)
		for j in 5: r(n-28+j*4,-7,2,1,glint)

static func speed_for(t:int)->float:
	if not Fleet.military(t): return POLICE_SPEED
	if ROAD[t] in ["m977a4","m939","m923a2"]: return TRUCK_SPEED
	if ROAD[t] in Fleet.TRACKED: return TRACKED_SPEED
	return WHEELED_SPEED

func _moving_layer(t:int,phase:=-1,glow:=false)->Dictionary:
	st._flush(0.,0.,0.,glow,false)
	var band:Dictionary=st._bands.back()
	band.moving_car=t
	band.phase=phase
	band.root.visible=false
	return band

# Meshes, light spills, shadows and wheel frames share a single position.
# No mesh generation, scene allocation or map RNG use when a column arrives.
func _prepare_car(t:int)->void:
	if pool.has(t): return
	var anchor:=0.
	var length:=0.
	if Fleet.military(t):
		var sample:=Fleet.stamp(t,1,true,0.,240.)
		anchor=-sample.pos.x
		length=sample.frame[2]
	else:
		length=roundf(POLICE_LENGTHS[t-4]*.68)
	_place(anchor,240,.68,1)
	_vehicle(t,.76)
	var base:=_moving_layer(t)
	Fleet.submit(st,armor,base.root)
	var layers:=[base]
	for i in 4:
		_motion(t,i,true)
		layers.append(_moving_layer(t,i))
	_lights(t)
	layers.append(_moving_layer(t,-1,true))
	pool[t]={"length":length,"layers":layers}

func _roster(cast:Array)->Array:
	# Keep the sector's signature models while allowing support vehicles
	# from the same operation to join the column.
	var roster:=cast.slice(2)
	var support:=[4,5,7,8,14,3,1] if zone in [4,5,9,11,12,14] else [6,8,14,2,3,12,15]
	for t in support:
		if not roster.has(t): roster.append(t)
	return roster

func _reset_road()->void:
	for car in pool.values():
		for layer in car.layers: layer.root.visible=false
	traffic_rng.seed=hash([zone,st.road_seed,9086])
	pass_count=0
	column.clear()
	last_pass=[]
	next_at=traffic_rng.randf_range(.65,2.5)
	last_exit=-1.
	last_clock=0.
	last_scroll=0.

func _dispatch()->void:
	# Begin with one local unit and at least one vehicle of a different
	# class. Shuffle the order separately so the escort is not always first.
	var cast:Array=CAST[zone-4]
	var local:int=cast[traffic_rng.randi_range(2,4)]
	var candidates:=pool.keys()
	candidates.erase(local)
	var others:=candidates.filter(func(t): return speed_for(t)!=speed_for(local))
	var escort:int=others[traffic_rng.randi_range(0,others.size()-1)]
	candidates.erase(escort)
	var selected:=[local,escort]
	var count:=traffic_rng.randi_range(3,5)
	while selected.size()<count:
		selected.append(candidates.pop_at(traffic_rng.randi_range(0,candidates.size()-1)))
	for i in range(selected.size()-1,0,-1):
		var j:=traffic_rng.randi_range(0,i)
		var item:int=selected[i]
		selected[i]=selected[j]
		selected[j]=item
	if not last_pass.is_empty() and selected.front()==last_pass.front(): selected.reverse()
	last_pass=selected
	var lane:=traffic_rng.randi_range(-3,4)
	var tail:=0.
	var total:=0.
	var slowest:=POLICE_SPEED
	for t in selected:
		var pace:=speed_for(t)
		total+=pace
		slowest=minf(slowest,pace)
		var span:float=pool[t].length
		tail+=span
		column.append({"type":t,"x":ENTRY_X-tail,"offset":tail,
			"lane":lane+traffic_rng.randi_range(-3,3),"phase":traffic_rng.randf_range(0.,TAU),
			"speed":pace,"width":span})
		tail+=traffic_rng.randf_range(32.,65.)+(24. if traffic_rng.randf()<.18 else 0.)
	# Mixed groups convoy at a sustainable pace, allowing a little relative
	# motion within the gaps without faster followers clipping slower trucks.
	cruise=lerpf(slowest,total/count,.55)*traffic_rng.randf_range(.95,1.04)
	front_x=ENTRY_X
	pass_count+=1

func update_road(now:float,scroll:float)->void:
	if now<last_clock: _reset_road()
	var dt:=maxf(0.,now-last_clock)
	var pan:=clampf((scroll-last_scroll)*.22,-dt*44.,dt*44.)
	if dt>0.:
		last_clock=now
		last_scroll=scroll
	if column.is_empty():
		if now<next_at: return
		_dispatch()
		dt=now-next_at
		pan=0.
	front_x+=cruise*dt-pan
	var age:=now-next_at
	for unit in column:
		var flex:=sin(age*.73+float(unit.phase))
		var pacing:float=clampf((unit.speed-cruise)*.11,-5.,5.)*minf(age,1.)
		unit.x=front_x-unit.offset+4.*flex+pacing
		var y:=int(unit.lane)+roundi(sin(age*.39+float(unit.phase))*1.4)
		var position:=Vector2(roundf(unit.x),-roundf(y*Fleet.Y_SCALE)/st.COS)
		var phase:=int(age*float(unit.speed)/15.+float(unit.phase))%4
		for band in pool[unit.type].layers:
			var node:Node3D=band.root
			node.visible=unit.x<EXIT_X and (band.phase<0 or band.phase==phase)
			node.position.x=position.x
			node.position.y=position.y
	if column.back().x>=EXIT_X:
		last_exit=now
		column.clear()
		next_at=now+traffic_rng.randf_range(REST_MIN,REST_MAX)

func _convoy(cast:Array)->void:
	st._z=-2220.0
	var asphalt:=_mix(ink,mid,.42)
	var rim:=_mix(asphalt,lit,.43)
	st._rect(0,235,1280,26,asphalt,ink)
	st._rect(0,235,1280,1,rim)
	for i in 20:
		var x:=i*64
		st._rect(x+11,244,31,1,rim)
		st._rect(x+4,254,59,3,_mix(asphalt,lit,.19))
		st._rect(x+4,254,59,1,rim)
		st._rect(x+7,251,23,1,_mix(asphalt,lit,.11))
	_flush(.89)
	# Distant moving lane; parked props nearer the camera never slide past it.
	st._z=-2090.0
	for t in _roster(cast): _prepare_car(t)
	_reset_road()
	st.road=self
	st._z=-1370.0
	for i in 2:
		_place(420+i*634,255,.97,1 if i==0 else -1)
		_vehicle(cast[i+3],1)
	_flush(.934)
	Fleet.submit(st,armor,st._bands.back().root)
	for frame in 4:
		for i in 2:
			_place(420+i*634,255,.97,1 if i==0 else -1)
			_motion(cast[i+3],frame,false)
		_flush(.934,0,0,frame,5)
	for i in 2:
		_place(420+i*634,255,.97,1 if i==0 else -1)
		_lights(cast[i+3])
	st._flush(.934,0.0,0.0,true)

# Keep the soft spill and the point light on the same parallax/speed as
# each set of headlights. Road glare is strongest on the wet night maps.
func _lights(t:int)->void:
	if Fleet.military(t):
		var item:=Fleet.stamp(t,dx,k<.8,ox,oy)
		var light:Vector2=item.lamp
		st._bloom(light.x,light.y,10*k,0xffd398,.27,.64)
		st._bloom(light.x+dx*13*k,oy-2,20*k,0xffd398,.14,.14)
		return
	var lamp:Vector2=LAMPS[t]
	var front:=ox+dx*lamp.x*k
	var hue:=_mix(sun,0xffe8cd,0.81)
	var power:=0.44 if zone in [5,8,9,12,14] else 0.29
	st._bloom(front,oy+lamp.y*k,12*k,hue,power,0.72)
	st._bloom(front+dx*15*k,oy-3*k,26*k,hue,power*0.54,0.14)
	var x:=ox+dx*(32 if t==8 else 24)*k
	var y:=oy+(-29 if t==4 else (-46 if t==8 else -35))*k
	st._bloom(x,y,16*k,0xff3f44,0.32,0.87)
	st._bloom(x+dx*12*k,y,16*k,0x32acff,0.32,0.87)

func _axles(t:int)->Array:
	match t:
		8: return [17,74]
		_: return [16,68]

func _wheel(x:int,radius:int,rubber:int,hub:int,rim:int)->void:
	var d:=2*radius
	r(x-radius+3,-d,d-6,d,rubber)
	r(x-radius+1,-d+2,d-2,d-4,rubber)
	r(x-radius,-radius-3,d,6,rubber)
	r(x-radius+3,-d+4,d-6,d-8,hub)
	r(x-radius+4,-d+3,d-8,d-6,hub)
	r(x-radius+4,-d+3,d-8,1,rim)
	r(x-2,-radius-2,4,4,rubber)

func _vehicle(t:int,strength:float)->void:
	if Fleet.military(t):
		var item:=Fleet.stamp(t,dx,k<.8,ox,oy)
		armor.append(item)
		var shadow:=_mix(ink,0x080f1d,.36*strength)
		st._rect(item.left-4,oy-1,item.right-item.left+8,2,shadow)
		st._rect(item.left,oy,item.right-item.left,2,shadow)
		return
	var length:int=POLICE_LENGTHS[t-4]
	var base:int=[0x2d455d,0x3e5066,0x7d8d91,0x43515b,0x384755][t-4]
	var dark:=_mix(ink,0x080f1d,.36*strength)
	var tint:=_mix(ink,base,.82*strength)
	var shade:=_mix(dark,tint,.53)
	var line:=_mix(tint,lit,.46)
	var glass:=_mix(dark,0x2b526a,.41*strength)
	var glint:=_mix(glass,0x79cbd5,.27*strength)
	var chrome:=_mix(tint,0xc2ced0,.47*strength)
	var lamp:=_mix(sun,lit,.51)
	r(3,-2,length-6,3,dark)
	r(-4,-1,length+13,1,dark)
	if t==8:
		var roof:=-42
		var cab:int=length-31
		r(4,-20,length-9,12,dark)
		r(2,roof,cab-2,-roof-18,tint)
		q(cab,roof,cab+10,-24,cab+9,-16,cab-2,-16,tint)
		q(cab-1,roof+2,cab+2,roof+3,cab+9,-25,cab,-25,glass)
		r(1,roof,cab,2,line)
		r(1,roof+3,cab-1,1,shade)
		r(cab,-24,28,10,tint)
		r(cab+9,-24,19,2,line)
		r(2,-24,cab-1,11,shade)
		r(6,-13,length-16,2,line)
		for i in 3:
			var x:=6+int((cab-5)/3)*i
			var w:=int((cab-5)/3)-2
			r(x,roof+5,w,-roof-19,tint)
			r(x+1,roof+5,w-2,-roof-26,dark)
			r(x+2,roof+6,w-4,-roof-28,glass)
			r(x+2,roof+6,w-5,1,glint)
			r(x+2,-20,3,1,dark)
			r(x,-16,w,1,line)
		for j in range(0,12,3): r(cab+13+j,-21,1,6,dark)
		r(cab+22,-20,6,3,lamp)
		r(length-7,-15,7,4,shade)
		r(1,-17,4,2,0xa45349)
		r(10,roof-3,14,3,shade)
		r(7,roof-8,1,10,dark)
		r(31,roof-4,17,3,dark)
		r(3,-24,52,3,shade)
		_mark(31,-23,chrome,true)
	else:
		var sedan:=t==4
		var roof:int=-26 if sedan else -32
		var trim:=_mix(chrome,0xe3e6da,.23*strength)
		r(1,-18,length-4,11,tint)
		r(1,-16,length-4,7,shade)
		r(2,-9,length-4,4,dark)
		r(3,-10,length-6,2,tint)
		q(7,-17,21 if sedan else 8,roof,47,roof,65,-17,tint)
		r(21 if sedan else 8,roof,26 if sedan else 39,1,line)
		q(12,-18,23 if sedan else 10,roof+2,46,roof+2,60,-18,glass)
		r(20 if sedan else 12,roof+3,25,1,glint)
		r(33,roof+2,3,17,dark)
		r(17,roof+2,2,11,dark)
		q(42,roof+2,46,roof+2,56,-18,51,-18,glint)
		r(1,-18,length-6,2,line)
		r(0,-16,5,4,0xb0504e)
		r(length-11,-16,8,3,lamp)
		r(25,-17,34,10,trim if t in [4,5] else tint)
		r(41,-17,1,10,shade)
		r(28,-16,4,1,dark)
		r(43,-16,4,1,dark)
		r(24,roof-3,16,3,dark)
		r(53,-20,5,3,dark)
		r(length-5,-14,3,8,dark)
		r(1,-10,7,2,chrome)
		_mark(34,-14,shade if t in [4,5] else chrome,false)
		if t==6:
			r(6,roof-2,15,2,shade)
			r(7,-17,17,3,chrome)
		if t==7:
			r(4,roof,7,2,line)
			r(7,-16,14,2,0xad6553)
	for axle in _axles(t):
		var radius:=10 if t==8 else 8
		r(axle-radius,-radius*2-1,radius*2,4,dark)
		r(axle-radius+1,-radius*2-2,radius*2-2,2,line)
		_wheel(axle,radius,dark,shade,line)

func _mark(x:int,y:int,c:int,swat:bool)->void:
	var letters:=[367,365,457,507] if swat else [492,495,295,466,423,487]
	for code in letters:
		for j in 9:
			if int(code)&(1<<(8-j)): r(x+j%3,y+int(j/3),1,1,c)
		x+=4

func _motion(t:int,frame:int,moving:bool)->void:
	if Fleet.military(t):
		Fleet.accent(st,Fleet.stamp(t,dx,moving,ox,oy),frame,_mix(lit,ink,.55))
		return
	var y:int=int(LAMPS[t].y)
	var x:int=int(LAMPS[t].x)
	r(x,y,3,1,_mix(sun,0xffebca,.38))
	if moving:
		for axle in _axles(t):
			var radius:=10 if t==8 else 8
			var u:int=[1,3,0,-3][frame]
			var v:int=[-3,-2,3,-2][frame]
			r(axle+u,-radius+v,2,1,_mix(lit,mid,.61))
		if zone in [6,7,8]:
			for i in 5:
				r(-6-i*3-frame,-2-i%3*frame,4+i,1,_mix(lit,ink,.66))
		else:
			r(x+9,y+4,9,1,_mix(lit,ink,.6))
	var ly:=-29 if t==4 else (-46 if t==8 else -35)
	var lx:=32 if t==8 else 24
	var red:=0xf87865 if frame==0 else 0x904344
	var blue:=0x57c8ff if frame==2 else 0x36608d
	r(lx,ly,7,2,red)
	r(lx+8,ly,7,2,blue)
	if frame==0 or frame==2:
		var a:=lx+2+frame*4
		r(a,ly,3,1,0xffe9d0)
		r(a-3,ly-1,8,1,_mix(mid,red if frame==0 else blue,.58))
		r(a+1,ly-3,1,4,red if frame==0 else blue)
		if zone in [5,9,12,14]:
			r(lx-3,0,18,1,_mix(ink,red if frame==0 else blue,.39))
			r(lx+3,2,9,1,_mix(ink,red if frame==0 else blue,.24))
