extends RefCounted
## Solid stage props share one world-space outline with movement, contact, and art.
const CoverArt=preload("res://scripts/cover_art.gd")
var cached_key:int
const FLOOR_Y := 284.0
const RADIUS := 13.0
const VAULT := 0.42
var boxes: Array[Rect2] = []

func arrange(sector:int,key:int,sites:Array)->void:
	cached_key=key
	boxes.clear()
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
		var w:=CoverArt.width(sector,key,boxes.size())
		# The first barricade is on the arrival line. Later props alternate
		# between foreground and the far edge of the road.
		var offset:=0.0 if boxes.is_empty() else float([-40,26,0,35,-28,10][(boxes.size()+sector+absi(key)%3)%6])
		boxes.append(Rect2(x-w/2,FLOOR_Y+offset-height,w,height))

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

func barrier(a:Vector2, b:Vector2) -> Vector2:
	var delta:=b-a
	var distance:=INF
	for box in boxes:
		if box.end.x<minf(a.x,b.x) or box.position.x>maxf(a.x,b.x) or box.position.y>maxf(a.y,b.y): continue
		var lo:=0.0
		var hi:=1.0
		for axis in 2:
			if absf(delta[axis])<0.0001:
				if a[axis]<box.position[axis] or a[axis]>box.end[axis]: hi=-1.0
				continue
			var t0:float=(box.position[axis]-a[axis])/delta[axis]
			var t1:float=(box.end[axis]-a[axis])/delta[axis]
			lo=maxf(lo,minf(t0,t1))
			hi=minf(hi,maxf(t0,t1))
		if lo<=hi: distance=minf(lo,distance)
	return a+delta*distance if distance<=1.0 else Vector2.INF

func separates(x:float, xx:float,z:float=0) -> bool:
	for box in boxes:
		if absf(box.end.y-FLOOR_Y-z)<=16 and box.get_center().x>minf(x,xx) and box.get_center().x<maxf(x,xx): return true
	return false

func near(x:float, direction:int=0,z:float=0) -> int:
	for i in boxes.size():
		if absf(row(i)-z)>15: continue
		var dx := boxes[i].get_center().x - x
		if absf(dx)<=57 and (direction==0 or direction*dx>0):
			return i
	return -1

func engage(x:float,direction:int,z:float=0.0)->int:
	var i:=near(x,0,z)
	if i<0: return -1
	var delta:=boxes[i].get_center().x-x
	if absf(delta)<20 or direction==0 or signf(delta)==direction:
		return i
	return -1

func edge(index:int,x:float,face:int) -> float:
	var box:=boxes[index]
	var dir:=face if absf(x-box.get_center().x)<1 else (1 if x<box.get_center().x else -1)
	return box.get_center().x-dir*(RADIUS+box.size.x*0.5)

func begin(a:Dictionary,direction:int,limit:float) -> bool:
	if a.y<FLOOR_Y or a.vault>0 or not a.crouch or a.cover<0: return false
	var idx:int=a.cover
	if idx>=boxes.size() or near(a.x,0,a.get("depth",0))!=idx: return false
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
		if x< -64 or x>b.view_width+64: continue
		var y:=p.y
		var h:=box.size.y
		CoverArt.draw(b,box,view,cached_key,index)
		var lead:Dictionary=b.actors[b.active]
		if b.profile.get("tips",true) and absf(lead.depth-row(index))<=15 and absf(lead.x-box.get_center().x)<=50 and lead.vault<=0 and lead.y>=FLOOR_Y and not lead.crouch:
			b._caption(x+box.size.x/2-42,y+h+17,b._label(KEY_CTRL)+" 엄폐",b.GOLD,12,84)
