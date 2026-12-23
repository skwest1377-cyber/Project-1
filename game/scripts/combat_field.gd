extends RefCounted
## Solid stage props share one world-space outline with movement, contact, and art.
const CoverArt=preload("res://scripts/cover_art.gd")
const Parking=preload("res://scripts/vehicle_layout.gd")
const Assault=preload("res://scripts/assault.gd")
const LANE:=15.0
const FOOT_DEPTH:=6.0
const WALK_CLEARANCE:=LANE+FOOT_DEPTH
const SIDE_REACH:=32.0
const END_REACH:=23.0
var cached_key:int
var _vehicles:Dictionary={}
var _zone:=0
const FLOOR_Y := 284.0
const RADIUS := 13.0
const VAULT := 0.42
var boxes: Array[Rect2] = []

func arrange(sector:int,key:int,sites:Array)->void:
	cached_key=key
	_zone=sector
	boxes.clear()
	_vehicles.clear()
	var parking:Array[Dictionary]=[]
	if sector>=4: parking=Parking.plan(sector,key,sites,FLOOR_Y)
	var gen:=RandomNumberGenerator.new()
	gen.seed=hash([key,sector,92])
	# Place finite cover once for the entire route. Backtracking never rebuilds it.
	for i in 17:
		var x:=265.0+i*288+gen.randi_range(-41,41)
		for protected in sites:
			if absf(x-protected)<105:
				x=protected+(-105.0 if x<protected else 105.0)
		if sites.any(func(site): return absf(x-site)<104): continue
		if not boxes.is_empty() and x-boxes.back().get_center().x<145: continue
		var height:=float(gen.randi_range(38,41))
		# Preserve the original minor obstacles except those crowding a parked
		# vehicle. Movement lanes stay open on either side of every bumper.
		if parking.any(func(car): return x>car.box.position.x-86 and x<car.box.end.x+86): continue
		var w:=40.0
		# The first barricade is on the arrival line. Later props alternate
		# between foreground and the far edge of the road.
		var offset:=0.0 if boxes.is_empty() else float([-40,26,0,35,-28,10][(boxes.size()+sector+absi(key)%3)%6])
		boxes.append(Rect2(x-w/2,FLOOR_Y+offset-height,w,height))
	for car in parking:
		var i:=boxes.bsearch_custom(car.box,func(a,b):return a.position.x<b.position.x)
		boxes.insert(i,car.box)
		_vehicles[i]=car

func art_index(index:int)->int:
	return _vehicles[index].source if _vehicles.has(index) else index

func body(index:int)->Rect2:
	if _vehicles.has(index) and _vehicles[index].box==boxes[index]: return _vehicles[index].body
	return boxes[index]

func vehicle_name(index:int)->String:
	return CoverArt.model(_zone,cached_key,art_index(index))

func along(i:int,x:float)->bool:
	var hull:=body(i)
	return x>hull.position.x and x<hull.end.x

# x spans the two bumpers, z is the walking plane (never aim height).
func vehicle_at(x:float,z:float)->int:
	for i in _vehicles:
		if not is_vehicle(i) or absf(row(i)-z)>SIDE_REACH: continue
		var hull:=body(i)
		var outside:=maxf(hull.position.x-x,x-hull.end.x)
		if outside<0.0 or (outside<=END_REACH and absf(row(i)-z)<=LANE): return i
	return -1

func beside(x:float,z:float)->int:
	var i:=vehicle_at(x,z)
	return i if i>=0 and along(i,x) else -1

func vehicle_cover(x:float,z:float,crouched:bool)->int:
	var i:=vehicle_at(x,z)
	return i if i>=0 and (crouched or not along(i,x)) else -1

func end_label(index:int,x:float)->String:
	var front:bool=(x>body(index).get_center().x)==(CoverArt.facing(_zone,cached_key,art_index(index))>0)
	return "전방" if front else "후방"

# The painted silhouette may be very tall. Only the footprint occupies the road.
# Expand it by the moving actor's feet, even while dashing or jumping.
func footprint(i:int)->Rect2:
	var hull:=body(i)
	return Rect2(hull.position.x-RADIUS,row(i)-WALK_CLEARANCE,hull.size.x+2*RADIUS,2*WALK_CLEARANCE)

static func _inside(r:Rect2,p:Vector2)->bool:
	return p.x>r.position.x and p.x<r.end.x and p.y>r.position.y and p.y<r.end.y

# A pre-patch save or off-screen spawn may be inside a parked car. Resolve it
# once to the closest accessible edge instead of snapping across the vehicle.
func standable(p:Vector2)->Vector2:
	for i in _vehicles:
		if not is_vehicle(i): continue
		var r:=footprint(i)
		if not _inside(r,p): continue
		var best:=Vector2(r.position.x,p.y)
		for q in [Vector2(r.end.x,p.y), Vector2(p.x,r.position.y), Vector2(p.x,r.end.y)]:
			if q.y>=Assault.BACK and q.y<=Assault.FRONT and p.distance_squared_to(q)<p.distance_squared_to(best):
				best=q
		return best
	return p

# Time and normal axis of first entry into an open rectangle. A tangent
# motion is legal so the free axis can slide all the way around a corner.
static func _entry(r:Rect2,p:Vector2,v:Vector2)->Vector2:
	var first:=-INF
	var last:=1.0
	var axis:=0
	for k in 2:
		if absf(v[k])<.000001:
			if p[k]<=r.position[k] or p[k]>=r.end[k]: return Vector2.INF
			continue
		var a:float=(r.position[k]-p[k])/v[k]
		var b:float=(r.end[k]-p[k])/v[k]
		if minf(a,b)>first:
			first=minf(a,b)
			axis=k
		last=minf(last,maxf(a,b))
	if first<0 or first>=last: return Vector2.INF
	return Vector2(first,axis)

func slide(p:Vector2,to:Vector2)->Vector2:
	if _vehicles.is_empty(): return to
	var v:=to-p
	p=standable(p)
	# With axis-aligned bodies there can be at most two blocked axes.
	for k in 2:
		if v.is_zero_approx(): break
		var hit:=Vector2.INF
		var target:=Rect2()
		for i in _vehicles:
			if not is_vehicle(i): continue
			var r:=footprint(i)
			if minf(p.x,p.x+v.x)>=r.end.x or maxf(p.x,p.x+v.x)<=r.position.x: continue
			var t:=_entry(r,p,v)
			if t.x<hit.x:
				hit=t
				target=r
		if hit==Vector2.INF: return p+v
		var axis:=int(hit.y)
		p+=v*hit.x
		p[axis]=target.position[axis] if v[axis]>0 else target.end[axis]
		v*=1.-hit.x
		v[axis]=0.
	return p

func move_actor(a:Dictionary,goal:Vector2)->void:
	var next:=slide(Vector2(a.x,a.depth),goal)
	a.x=next.x
	a.depth=next.y

# Choose an apron to bypass the nearest obstruction. The chosen side stays
# closer as the unit progresses. Use an end instead for a cross-road route.
func detour(p:Vector2,destination:Vector2)->Vector2:
	if _vehicles.is_empty(): return destination
	var goal:=standable(destination)
	var r:=Rect2()
	var t:=INF
	for i in _vehicles:
		if not is_vehicle(i): continue
		var area:=footprint(i)
		# Steer around one local vehicle at a time. Reacting to a later car
		# before passing this one can flip the selected lane every step.
		if p.x<area.position.x-100. or p.x>area.end.x+100.: continue
		if maxf(p.x,goal.x)<=area.position.x or minf(p.x,goal.x)>=area.end.x: continue
		var hit:=_entry(area,p,goal-p)
		if hit.x<t:
			r=area
			t=hit.x
	if t==INF: return goal
	var c:=r.get_center()
	var left:=r.position.x-9.
	var right:=r.end.x+9.
	var far_z:=maxf(Assault.BACK,r.position.y-7.)
	var near_z:=minf(Assault.FRONT,r.end.y+7.)
	var z:=far_z if p.y<c.y else near_z
	var edge:=left if p.x<c.x else right
	if p.x<=r.position.x or p.x>=r.end.x:
		if goal.x>=r.position.x and goal.x<=r.end.x:
			z=far_z if goal.y<c.y else near_z
		elif p.y==c.y: z=far_z if goal.y<c.y else near_z
		# Clear the corner before driving down the long flank.
		if absf(p.y-c.y)<WALK_CLEARANCE or (p.y-c.y)*(z-c.y)<0:
			# No backpedalling at the bumper. Slide along it if already close.
			return Vector2(clampf(edge,minf(goal.x,p.x),maxf(p.x,goal.x)),z)
		return Vector2(goal.x,z)
	if goal.x<=r.position.x: edge=left
	elif goal.x>=r.end.x: edge=right
	elif absf(p.x-c.x)<.1: edge=left if goal.x<c.x else right
	return Vector2(edge,z)

func contact(a:Dictionary,old_x:float,direction:int,dt:float,human:bool,old_z:=INF)->void:
	if not _vehicles.is_empty():
		var start:=Vector2(old_x,a.depth if old_z==INF else old_z)
		var pos:=slide(start,Vector2(a.x,a.depth))
		a.x=pos.x
		a.depth=pos.y
	if a.y<FLOOR_Y or a.dash>0:
		a.cover=-1
		return
	var vehicle:=vehicle_at(a.x,a.depth)
	if vehicle>=0:
		a.cover=vehicle if a.crouch or not along(vehicle,a.x) else -1
		return
	if not a.crouch:
		a.cover=-1
		return
	if is_vehicle(a.cover) or a.cover>=boxes.size() or (a.cover>=0 and absf(a.depth-row(a.cover))>LANE):
		a.cover=-1
	if a.cover<0:
		var candidate:=engage(a.x,direction,a.depth)
		if candidate>=0 and not is_vehicle(candidate) and (not human or in_reach(candidate,a.x)): a.cover=candidate
	if a.cover<0: return
	var center:=boxes[a.cover].get_center().x
	if direction!=0 and direction*(old_x-center)>0:
		a.cover=-1
		return
	var stop:=edge(a.cover,a.x,a.face)
	if human and absf(a.x-center)>absf(stop-center):
		if direction==0: a.x=move_toward(a.x,stop,200.*dt)
	else: a.x=stop

func row(i:int)->float:
	return boxes[i].end.y-FLOOR_Y

func floor_x(x:float,z:float=0.0) -> float:
	for box in boxes:
		if absf(box.end.y-FLOOR_Y-z)<=15 and x>box.position.x-RADIUS and x<box.end.x+RADIUS:
			return box.position.x-RADIUS if x<box.get_center().x else box.end.x+RADIUS
	return x

func crouch_x(old_x:float,desired:float) -> float:
	for box in boxes:
		var edge=box.get_center().x
		if old_x<edge and desired>box.position.x-RADIUS and old_x>=box.position.x-RADIUS-12:
			return box.position.x-RADIUS
		if old_x>=edge and desired<box.end.x+RADIUS and old_x<=box.end.x+RADIUS+12:
			return box.end.x+RADIUS
	return floor_x(desired)

# Resolve an actual segment, independent of a nearby character's stance.
# For vehicles, projected altitude is measured relative to the moving ray's
# depth. Intersect all three intervals at the SAME time along the segment.
func barrier(a:Vector2,b:Vector2,z0:=INF,z1:=INF,vehicles_only:=false)->Vector2:
	var delta:=b-a
	var distance:=INF
	if z1==INF: z1=z0
	for i in boxes.size():
		var car:=is_vehicle(i)
		if vehicles_only and not car: continue
		var box:=body(i)
		if box.end.x<minf(a.x,b.x) or box.position.x>maxf(a.x,b.x): continue
		var lo:=0.0
		var hi:=1.0
		var origin:=a
		var travel:=delta
		if car and z0!=INF:
			var z:=row(i)
			if absf(z1-z0)<.0001:
				if absf(z0-z)>LANE: continue
			else:
				var start:=(z-LANE-z0)/(z1-z0)
				var finish:=(z+LANE-z0)/(z1-z0)
				lo=maxf(lo,minf(start,finish))
				hi=minf(hi,maxf(start,finish))
				if lo>hi: continue
			origin.y+=z-z0
			travel.y-=z1-z0
		for axis in 2:
			if absf(travel[axis])<.0001:
				if origin[axis]<box.position[axis] or origin[axis]>box.end[axis]: hi=-1.
				continue
			var t0:float=(box.position[axis]-origin[axis])/travel[axis]
			var t1:float=(box.end[axis]-origin[axis])/travel[axis]
			lo=maxf(lo,minf(t0,t1))
			hi=minf(hi,maxf(t0,t1))
		if lo<=hi: distance=minf(lo,distance)
	return a+delta*distance if distance<=1.0 else Vector2.INF

func shot_barrier(shooter:Dictionary,a:Vector2,b:Vector2)->Vector2:
	var stop:=barrier(a,b,shooter.depth,shooter.depth)
	if _vehicles.is_empty(): return stop
	# In the side projection a shallow pitch still runs along the lane.
	# A steep shot directly into the adjacent flank must hit the metal even
	# with no enemy under the cursor. Clip distance only, never rotate the ray.
	var v:=b-a
	var across:=absf(v.y)-absf(v.x)*.5
	if across<=0.: return stop
	var car:=beside(shooter.x,shooter.depth)
	if car<0 or (row(car)-shooter.depth)*v.y<=0.: return stop
	var hit:=barrier(a,b,shooter.depth,shooter.depth+signf(v.y)*across,true)
	if hit!=Vector2.INF and (stop==Vector2.INF or a.distance_squared_to(hit)<a.distance_squared_to(stop)): return hit
	return stop

func through_car(a:Vector2,b:Vector2,z0:float,z1:float)->bool:
	return not _vehicles.is_empty() and barrier(a,b,z0,z1,true)!=Vector2.INF

func separates(x:float,xx:float,z:float=0)->bool:
	for i in boxes.size():
		if absf(row(i)-z)>16: continue
		var hull:=body(i)
		if is_vehicle(i):
			if not along(i,x) and hull.end.x>minf(x,xx) and hull.position.x<maxf(x,xx): return true
		elif hull.get_center().x>minf(x,xx) and hull.get_center().x<maxf(x,xx): return true
	return false

func protected_from(a:Dictionary,sx:float,sz:float)->bool:
	if through_car(Vector2(sx,FLOOR_Y+sz-30),Vector2(a.x,a.y+a.depth-30),sz,a.depth): return true
	var i:int=a.cover
	return i>=0 and i<boxes.size() and not is_vehicle(i) and separates(a.x,sx,a.depth)

func near(x:float, direction:int=0,z:float=0) -> int:
	var car:=vehicle_at(x,z)
	if car>=0 and (direction==0 or direction*(body(car).get_center().x-x)>0): return car
	for i in boxes.size():
		if is_vehicle(i) or absf(row(i)-z)>15: continue
		var dx := boxes[i].get_center().x - x
		if absf(dx)<=57 and (direction==0 or direction*dx>0):
			return i
	return -1

func engage(x:float,direction:int,z:float=0.0)->int:
	var i:=near(x,0,z)
	if i<0: return -1
	var delta:=body(i).get_center().x-x
	if absf(delta)<20 or direction==0 or signf(delta)==direction:
		return i
	return -1

func edge(index:int,x:float,face:int) -> float:
	var box:=body(index)
	var dir:=face if absf(x-box.get_center().x)<1 else (1 if x<box.get_center().x else -1)
	return box.get_center().x-dir*(RADIUS+box.size.x*0.5)

func is_vehicle(index:int)->bool:
	return index>=0 and index<boxes.size() and CoverArt.is_vehicle(boxes[index])

func can_vault(index:int)->bool:
	return index>=0 and index<boxes.size() and not is_vehicle(index)

# Resolve simultaneous crouch + jump before the cover latch is updated. Use
# the same reach and lane test as normal entry, including a remapped jump.
func blocks_jump(a:Dictionary,crouching:bool,_direction:int)->bool:
	return vehicle_cover(a.x,a.depth,crouching or a.crouch)>=0

func in_reach(index:int,x:float)->bool:
	var box:=boxes[index]
	return absf(x-box.get_center().x)<=box.size.x*.5+RADIUS+10

func begin(a:Dictionary,direction:int,limit:float) -> bool:
	if a.y<FLOOR_Y or a.vault>0 or not a.crouch or a.cover<0: return false
	var idx:int=a.cover
	if not can_vault(idx) or near(a.x,0,a.get("depth",0))!=idx: return false
	var box:=boxes[idx]
	var end:=box.end.x+RADIUS+4 if box.get_center().x>a.x else box.position.x-RADIUS-4
	if end<24 or end>limit-24 or floor_x(end,row(idx))!=end: return false
	if direction!=0 and (end-a.x)*direction<0: return false
	a.face=1 if end>a.x else -1
	a.depth=row(idx)
	a.vault_start=a.x
	a.vault_end=end
	a.vault=VAULT
	a.cover=-1
	return true

func travel(a:Dictionary,dt:float) -> bool:
	a.vault=maxf(a.vault-dt,0)
	var u:float=1.0-a.vault/VAULT
	a.x=lerpf(a.vault_start,a.vault_end,u)
	a.y=FLOOR_Y-24.0*4*u*(1.0-u)
	if a.vault<=0:
		a.x=a.vault_end
		a.y=FLOOR_Y
		return true
	return false

func draw(b:Node2D,view:Vector2,only:int=-1) -> void:
	for index in ([only] if only>=0 else range(boxes.size())):
		var box:=boxes[index]
		var p:=box.position-view
		var x:=p.x
		if x+box.size.x< -10 or x>b.view_width+10: continue
		var y:=p.y
		var h:=box.size.y
		CoverArt.draw(b,box,view,cached_key,art_index(index))
		var lead:Dictionary=b.actors[b.active]
		if is_vehicle(index): continue
		if b.profile.get("tips",true) and absf(lead.depth-row(index))<=15 and absf(lead.x-box.get_center().x)<=50 and lead.vault<=0 and lead.y>=FLOOR_Y and not lead.crouch:
			b._caption(x+box.size.x/2-42,y+h+17,b._label(KEY_CTRL)+" 엄폐",b.GOLD,12,84)
