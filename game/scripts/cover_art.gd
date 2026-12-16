extends RefCounted
## Only parked objects occupy actual world space. The run seed chooses one of
## every four Bravo props as a vehicle, and also determines its paint.
static func width(sector:int,key:int,index:int) -> float:
	return 62.0 if sector>=4 and (index + absi(hash([key,sector,421]))) % 4 == 0 else 40.0

const INK:=Color("102034")
const BRASS:=Color("f8bd64")
const ICE:=Color("9cbdc2")
const BED:=Color("293846")
const FEET:=Color("070e1d99")

static func draw(b:Node2D,box:Rect2,view:Vector2,key:int,index:int) -> void:
	var p:Vector2=(box.position-view).round()
	var h:=int(box.size.y)
	var seed_id:=absi(hash([key,index,b.sector]))
	var variant:=(index+absi(hash([key,b.sector])))%5
	b._rect(p.x-4,p.y+h-2,box.size.x+10,6,FEET)
	b._rect(p.x-1,p.y+h-1,box.size.x+4,3,Color("060c17af"))
	if box.size.x>50:
		_front(b,p.x,p.y,h,seed_id%5)
	elif b.sector==2 or b.sector==3:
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

# Cars in the cover lane face the viewer. The full width is vaultable.
static func _front(b,x:int,y:int,h:int,variant:int)->void:
	var police:=variant<2
	var paint:Color=[Color("c3c8c2"),Color("4c566b"),Color("888560"),Color("aa8c62"),Color("5d7070")][variant]
	var shade:=paint.darkened(.38)
	var gleam:=paint.lightened(.25)
	var glass:=Color("1b3446")
	var beam:=Color("426575")
	b._rect(x+10,y+1,42,17,INK)
	b._rect(x+8,y+7,46,17,INK)
	b._rect(x+6,y+13,50,14,INK)
	b._rect(x+2,y+16,58,h-19,INK)
	b._rect(x+11,y+2,40,3,paint)
	b._rect(x+12,y+2,38,1,gleam)
	b._rect(x+12,y+5,38,10,glass)
	for i in 8:
		b._rect(x+19-i,y+5+i,6,1,beam)
		b._rect(x+24-i,y+6+i,2,1,Color("315162"))
		b._rect(x+44-i,y+5+i,2,1,beam)
	b._rect(x+11,y+14,40,1,BED)
	b._rect(x+13,y+14,12,1,INK)
	b._rect(x+33,y+14,11,1,INK)
	if police or variant==4:
		b._rect(x+18,y,26,3,INK)
		b._rect(x+19,y,11,2,Color("e34f4e"))
		b._rect(x+32,y,11,2,Color("408fe3"))
		b._rect(x+23,y,4,1,Color("ffcd9e"))
		b._rect(x+35,y,4,1,ICE)
	else:
		b._rect(x+29,y+5,3,10,INK)
		for a in [12,26,40]: b._rect(x+a,y,8,2,BED)
	for i in [0,1]:
		var a:int=x+2+51*i
		b._rect(a,y+10,7,6,INK)
		b._rect(a+1,y+11,5,2,shade)
		b._rect(a+1,y+10,5,1,gleam)
		b._rect(x+4+43*i,y+27,11,h-26,INK)
		for j in 4: b._rect(x+5+43*i,y+28+j*3,7,1,BED)
	b._rect(x+4,y+17,54,10,paint)
	b._rect(x+8,y+15,46,2,shade)
	b._rect(x+6,y+17,50,1,gleam)
	b._rect(x+10,y+18,42,2,shade)
	b._rect(x+17,y+20,28,8,INK)
	for j in 3: b._rect(x+18,y+21+j*2,26,1,shade)
	b._rect(x+28,y+22,6,3,gleam)
	for a in [5,46]:
		b._rect(x+a,y+20,11,6,BED)
		b._rect(x+a+1,y+21,9,3,ICE)
		b._rect(x+a+1,y+21,8,1,Color("ffefc5"))
		b._rect(x+a+3,y+25,6,1,BRASS)
	b._rect(x+2,y+28,58,5,shade)
	b._rect(x+2,y+28,58,1,gleam)
	b._rect(x+13,y+31,36,4,BED)
	for a in [15,44]: b._rect(x+a,y+26,3,9,INK)
	b._rect(x+26,y+30,10,4,ICE)
	b._rect(x+27,y+32,8,1,BED)

