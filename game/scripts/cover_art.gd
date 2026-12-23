extends RefCounted
## Seeded model candidates are selected before placing any world geometry.
const Fleet=preload("res://scripts/ground_fleet.gd")
const Vehicles=preload("res://scripts/vehicle_art.gd")

static func vehicle_id(sector:int,seed_id:int)->String:
	# Preserve the police, SWAT and military shares, even on an old save.
	return Fleet.cover_id(sector,int(seed_id/5)) if seed_id%5 in [2,3] else ""

static func model(sector:int,key:int,index:int)->String:
	if sector<4 or (index+absi(hash([key,sector,421])))%4!=0: return ""
	var seed_id:=absi(hash([key,index,sector]))
	var id:=vehicle_id(sector,seed_id)
	if not id.is_empty(): return id
	# Maintain the existing law enforcement / SWAT / military distribution.
	if seed_id%5==4: return Fleet.ROAD[8]
	return Fleet.ROAD[4+int(seed_id/5)%4]

static func facing(sector:int,key:int,index:int)->int:
	return 1 if absi(hash([sector,index,key,371]))%2==0 else -1

static func vehicle_size(id:String,face:int)->Vector2:
	return Vehicles.region(id,face).size

static func vehicle_region(id:String,face:int)->Rect2:
	return Vehicles.region(id,face)

static func vehicle_pivot(id:String,face:int)->Vector2:
	return Vehicles.pivot(id,face)

static func vehicle_texture(id:String)->Texture2D:
	return Vehicles.texture(id)

static func solid_rect(id:String,face:int)->Rect2:
	return Vehicles.solid_rect(id,face)

static func is_vehicle(box:Rect2)->bool:
	return box.size.x>=100.0

static func width(sector:int,key:int,index:int)->float:
	var id:=model(sector,key,index)
	return 40.0 if id.is_empty() else vehicle_size(id,facing(sector,key,index)).x

const INK:=Color("102034")
const BRASS:=Color("f8bd64")
const ICE:=Color("9cbdc2")
const BED:=Color("293846")
const FEET:=Color("070e1d99")

static func draw(b:Node2D,box:Rect2,view:Vector2,key:int,index:int)->void:
	if is_vehicle(box):
		Vehicles.draw(b,box,view,model(b.sector,key,index),facing(b.sector,key,index),index)
		return
	var p:Vector2=(box.position-view).round()
	var h:=int(box.size.y)
	var variant:=(index+absi(hash([key,b.sector])))%5
	b._rect(p.x-4,p.y+h-2,box.size.x+10,6,FEET)
	b._rect(p.x-1,p.y+h-1,box.size.x+4,3,Color("060c17af"))
	if b.sector==2 or b.sector==3:
		_masonry(b,p.x,p.y,h,b.sector==3,variant)
	else:
		match variant:
			0,4: _crate(b,p.x,p.y,h,variant==4)
			1: _bags(b,p.x,p.y,h)
			2: _barrier(b,p.x,p.y,h)
			3: _masonry(b,p.x,p.y,h,false,variant)

static func _crate(b,x:int,y:int,h:int,green:bool)->void:
	var main:=Color("57644d") if green else Color("43576a")
	var edge:=Color("96a77b") if green else Color("819db3")
	b._rect(x-1,y-1,43,h+2,INK)
	b._rect(x,y,40,h,main.darkened(.28))
	b._rect(x+2,y+1,36,h-3,main)
	for i in [0,6,14,h-7]:
		b._rect(x,y+i,40,5,main.darkened(.4))
		b._rect(x,y+i,40,1,edge)
		b._rect(x,y+i+1,40,2,main)
	for off in [3,32]:
		b._rect(x+off,y,6,h,INK)
		b._rect(x+off,y,5,h-1,edge.darkened(.13))
		b._rect(x+off+1,y+1,4,h-3,main)
		for row in [2,8,15,h-5]:
			b._rect(x+off+1,y+row,3,3,BED)
			b._rect(x+off+1,y+row,3,1,ICE)
	for j in [0,1,2]:
		b._rect(x+10,y+8+j*2,20,1,INK)
	b._rect(x+13,y+21,14,9,BED)
	if green:
		b._rect(x+18,y+22,4,7,BRASS)
		b._rect(x+16,y+24,8,3,BRASS)
	else:
		for j in 3:
			b._rect(x+15,y+23+j*2,10-j*2,1,ICE)
	b._rect(x+1,y,38,1,ICE)

static func _bags(b,x:int,y:int,h:int)->void:
	for j in 5:
		var top:=y+j*8
		var seams:=[0,18,40] if j%2==0 else [0,10,31,40]
		for i in range(1,seams.size()):
			var a:int=x+seams[i-1]
			var w:int=seams[i]-seams[i-1]
			var c:Color=[Color("948060"),Color("a59064"),Color("82765a")][(i+j)%3]
			b._rect(a,top+1,w,7,INK)
			b._rect(a+1,top,w-2,9,INK)
			b._rect(a+1,top+1,w-2,6,c)
			b._rect(a+2,top+1,w-4,1,Color("d7bc8c"))
			b._rect(a+2,top+5,w-4,2,c.darkened(.23))
			b._rect(a+3,top+3,2,1,c.darkened(.31))
			b._rect(a+w-3,top+1,1,4,c.darkened(.17))
	b._rect(x+1,y+h-1,38,2,INK)

static func _barrier(b,x:int,y:int,h:int)->void:
	b._rect(x-1,y,42,h+1,INK)
	b._rect(x,y,40,h-1,Color("697782"))
	b._rect(x,y,40,2,Color("bac8c3"))
	b._rect(x+1,y+4,38,10,BED)
	for i in 4:
		for j in 5:
			b._rect(x+2+i*9+j,y+4+2*j,5,2,BRASS)
	b._rect(x+1,y+14,39,2,Color("4b5762"))
	for i in [4,33]:
		b._rect(x+i,y+18,3,4,ICE)
		b._rect(x+i,y+18,3,3,INK)
		b._rect(x+i,y+21,1,3,BED)
	for i in 13:
		b._rect(x+3+(i*13)%34,y+18+(i*19)%12,2,1,Color("565e63"))
	b._rect(x,y+h-8,40,8,Color("475563"))
	b._rect(x,y+h-9,40,2,ICE)
	for i in [4,26]:
		b._rect(x+i,y+h-4,10,4,INK)

static func _masonry(b,x:int,y:int,h:int,violet:bool,pattern:int)->void:
	var base:=Color("584764") if violet else Color("676976")
	var high:=Color("b59abf") if violet else Color("a6a9b0")
	b._rect(x-1,y,42,h+1,INK)
	for j in 3:
		var seam:=13 if (j+pattern)%2 else 24
		for i in [0,seam]:
			var size:int=seam if i==0 else 40-i
			var c:=base.lightened(.05) if i==0 else base.darkened(.1)
			b._rect(x+i,y+5+j*11,size-1,10,c)
			b._rect(x+i,y+5+j*11,size-1,1,high)
			b._rect(x+i,y+12+j*11,size-1,3,c.darkened(.18))
			b._rect(x+i+3,y+8+j*11,2+j,1,c.darkened(.26))
	b._rect(x-1,y,42,4,high)
	b._rect(x+2,y+2,38,2,base)
	if violet:
		b._diamond(Vector2(x+20,y+20),11,INK)
		b._diamond(Vector2(x+20,y+20),8,BRASS)
		b._diamond(Vector2(x+20,y+20),5,BED)
	else:
		for j in 6:
			b._rect(x+5+(j*13)%21,y+h-3-(j*7)%6,8,7,base.darkened(.2))
			b._rect(x+5+(j*13)%21,y+h-3-(j*7)%6,8,2,high)
