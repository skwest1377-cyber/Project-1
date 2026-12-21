extends RefCounted
## The receding end wall has its own local coordinates. The contact plane
## below is also used to stop both actors at the threshold.
const X=767.
const Y=207.
const SLOPE=.80
var canvas:Node2D
var offset:=0.
var aperture:=0.

static func edge(foot_y:float)->float:
	return X+(foot_y-Y)/SLOPE-11.

func pt(u:float,v:float,inside:=0.)->Vector2:
	return Vector2(X+u+inside-offset,Y+u*SLOPE-v*(1.+u*.0021)-inside*.65).round()

func quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,tint:String):
	canvas.draw_colored_polygon(PackedVector2Array([a,b,c,d]),Color(tint))

func wall(u:float,v:float,w:float,h:float,tint:String,z:=0.):
	quad(pt(u,v,z),pt(u+w,v,z),pt(u+w,v+h,z),pt(u,v+h,z),tint)

func jamb(u:float,a:float,b:float,z0:float,z1:float,color:String):
	quad(pt(u,a,z0),pt(u,a,z1),pt(u,b,z1),pt(u,b,z0),color)

func soffit(a:float,b:float,h:float,z0:float,z1:float,color:String):
	quad(pt(a,h,z0),pt(b,h,z0),pt(b,h,z1),pt(a,h,z1),color)

func draw(b:Node2D,scroll:float):
	canvas=b
	offset=scroll
	# Fold in the corner, top deck and corrugated exterior.
	quad(pt(0,126),pt(0,126,26),pt(195,126,26),pt(195,126),"8999a3")
	wall(0,0,196,126,"101d30")
	for i in range(0,196,14):
		wall(i,3,13,116,"293a50" if i%28==0 else "314257")
		wall(i,6,1,109,"47586b")
		for v in [8,47,112]: wall(i+3,v,2,2,"142035")
	wall(0,119,196,6,"506276")
	wall(0,116,196,2,"9dacae")
	wall(0,36,195,4,"c88943")
	wall(0,0,195,6,"192235")
	# Deep reveal and a lit passage behind the two sliding leaves.
	wall(15,0,99,111,"101b2b")
	wall(17,0,95,109,"66798a")
	wall(20,0,89,106,"0a1422")
	wall(26,0,76,96,"080f1d")
	wall(26,0,76,96,"0c1823",8)
	for i in 4:
		wall(26,8+i*20,76,2,"193044",8)
	wall(26,3,76,4,"7ca1a9",8)
	# Further reveals recede into the training wing. Only the central
	# opening exposes these inner surfaces as the leaves retract.
	for v in [13,31,49,67]:
		wall(28,v,69,1,"273746",8)
	wall(28,35,69,3,"915f34",8)
	for x in [34,51,68,85]:
		wall(x,7,5,78,"142335",8)
		wall(x,11,1,64,"415165",8)
		wall(x,58,2,12,"44737d",8)
		wall(x,77,10,2,"4a7b81",8)
	wall(52,12,32,50,"0a1523",8)
	wall(54,13,27,47,"263c4c",8)
	wall(55,54,25,2,"69d6c4",8)
	wall(58,15,19,36,"142234",8)
	wall(65,15,2,36,"263748",8)
	wall(55,15,25,1,"80683f",8)
	soffit(26,83,0,8,23,"3e5261")
	for u in range(32,81,18): soffit(u,u+1,0,8,23,"172438")
	soffit(32,88,0,10,11,"a78755")
	var w:=roundf(38.-aperture*32.)
	for side in 2:
		var u:=26. if side==0 else 102.-w
		wall(u,0,w,96,"111c2d",7)
		wall(u+1,2,w-2,91,"42556a" if side==0 else "394a5d",7)
		wall(u+1,4,1,88,"849299",7)
		wall(u+w-3,4,2,88,"223248",7)
		wall(u+1,34,w-2,4,"edaf51",7)
		if w>=13:
			wall(u+4,50,w-8,26,"152031",7)
			wall(u+5,52,w-10,22,"497583",7)
			wall(u+5,54,w-10,11,"284454",7)
			wall(u+5,70,w-10,2,"80bec6",7)
			wall(u+4,8,w-8,19,"29374a",7)
			for i in 4: wall(u+5,10+i*4,w-10,2,"121f32",7)
	# Inset surfaces cover the outer edges of the leaves.
	jamb(26,0,96,0,8,"25354a")
	soffit(26,102,96,0,8,"111926")
	soffit(26,102,0,0,8,"778b95")
	soffit(28,100,1,-8,0,"293c4b")
	for u in range(29,98,8): soffit(u,u+4,1,-8,0,"f1b859")
	for u in [20,103]:
		wall(u,0,5,97,"253247")
		wall(u,9,2,39,"76efd9" if aperture>.05 else "6995a1")
		wall(u,51,2,35,"acc1c6")
	wall(34,99,58,5,"162034")
	wall(36,100,54,2,"83fff0" if aperture>.05 else "f0c879")
	wall(7,39,9,17,"101926",-2)
	wall(9,48,5,5,"68eed9",-2)
	for k in 3: wall(9,42+k*2,5,1,"778892",-2)
	# Entry arrows projected on the apron.
	for i in 3:
		var q:=pt(64,0,-19.-9.*i)
		canvas.draw_polyline(PackedVector2Array([q+Vector2(-8,-1),q+Vector2(1,-4),q+Vector2(1,4)]),Color("96fff1" if aperture>.04 else "daa664"),2)

