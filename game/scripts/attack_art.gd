extends RefCounted
## Hazard graphics live on the ground plane. No damage timers live here.
const Assault=preload("res://scripts/assault.gd")
const DARK:=Color("270d29")
const HOT:=Color("ff484a")
const VIOLET:=Color("ca69ff")
const GOLD:=Color("ffcb64")
const CORE:=Color("fff2ce")

static func _rim(b,p:Vector2,half:Vector2,ink:Color,width:float,start:=0.0,amount:=1.0,ground:=false)->void:
	var line:=PackedVector2Array()
	var count:=maxi(3,ceili(amount*44))
	for j in count+1:
		var v:Vector2=(p+Vector2.from_angle(start+TAU*amount*j/count)*half).round()
		if ground: v.y=clampf(v.y,b.GROUND+b.FAR-b.view.y,b.GROUND+b.NEAR-b.view.y)
		if line.is_empty() or line[-1]!=v: line.append(v)
	if line.size()>1: b.draw_polyline(line,ink,width)

static func mark(b,p:Vector2,r:Vector2,t:float,col:Color)->void:
	if p.x+r.x<0 or p.x-r.x>b.view_width: return
	var back:float=b.GROUND+b.FAR-b.view.y
	var front:float=b.GROUND+b.NEAR-b.view.y
	var heat:=smoothstep(.0,1.,t)
	# Stepped fill, interrupted secondary ring, two halves of a fuse.
	for dy in range(-int(r.y),int(r.y),2):
		if p.y+dy<back or p.y+dy>=front: continue
		var w:=r.x*sqrt(maxf(0,1.-pow(float(dy)/r.y,2)))
		b._rect(p.x-w,p.y+dy,w*2,2,Color(col,.135+.14*heat))
	_rim(b,p,r,Color(DARK,.9),4,0,1,true)
	_rim(b,p,r,col,2,0,1,true)
	for direction in [-1,1]:
		if t>.01: _rim(b,p,r,CORE if t>.84 else GOLD,2,-PI*.5+t*PI*minf(0,direction),t*.5,true)
		_rim(b,p,r*(.86-.47*heat),Color(col,.95),2,t*1.4+direction*PI*.5,.36,true)
		var x:float=p.x+direction*(r.x+5)
		b.draw_polyline(PackedVector2Array([Vector2(x+direction*4,p.y-4),Vector2(x,p.y),Vector2(x+direction*4,p.y+4)]),GOLD,2)
	# Short vertical shards reinforce height without obscuring the silhouette.
	for i in 6:
		var d:=Vector2.from_angle(i*TAU/6.+.45)*r*.94
		var q:Vector2=(p+d).round()
		if q.y<back or q.y>front: continue
		var height:=4+roundi(heat*12)
		var k:=fposmod(t*2+.37*i,1.0)
		b._rect(q.x-1,q.y-height,3,height,Color(col,.47))
		b._rect(q.x-1,q.y-3-height*k,2,3,GOLD)
	b._diamond(p,4+heat*2,DARK)
	b._diamond(p,2+heat*2,CORE if t>.84 else col)

static func lane(b,start:float,end:float,z:float,half:float,t:float,diverge:bool=false)->void:
	var l:=minf(start,end)
	var r:=maxf(start,end)
	var far:float=b.GROUND+maxf(b.FAR,z-half)-b.view.y
	var near:float=b.GROUND+minf(b.NEAR,z+half)-b.view.y
	var centre:float=(far+near)*.5
	b._rect(l,far,r-l,near-far,Color(HOT,.115+.12*t))
	for y in [far,near]:
		b._rect(l,y-1,r-l,4,Color(DARK,.86))
		b._rect(l,y,r-l,2,HOT)
		b._rect(l if start<end else r-(r-l)*t,y,(r-l)*t,2,GOLD)
	for side in [l,r]:
		b._rect(side,far,2,near-far,HOT)
		b._rect(side,near-7-12*t,2,7+12*t,CORE)
	var d:=signf(end-start)
	for i in range(0,int((r-l)/32)):
		var x:=l+16+i*32.0
		var f:=signf(x-(r+l)*.5)*d if diverge else d
		x+=f*20*(fposmod(t*2,1.0)-.5)
		if x<0 or x>b.view_width: continue
		b.draw_polyline(PackedVector2Array([Vector2(x-7*f,centre-7),Vector2(x,centre),Vector2(x-7*f,centre+7)]),Color(GOLD,.6+t*.38),2)

static func _ribbon(b,from:Vector2,to:Vector2,alt:float,t:float,col:Color)->void:
	var previous:=from
	for j in range(1,21):
		var k:=j*.05
		var p:=from.lerp(to,k)-Vector2(0,alt*4*k*(1-k))
		if j%2 or t>.84: b.draw_line(previous.round(),p.round(),Color(col,.86),2)
		if j==1+floori(fposmod(2.0*t,1.0)*20): b._diamond(p,4,CORE)
		previous=p

static func warn(b,e:Dictionary,view:Vector2)->void:
	var p:Vector2=b._center(e)-view
	var t:=Assault.progress(e,b.WIND[e.kind])
	var floor_y:float=b.GROUND-view.y
	var x:float=e.target-view.x
	var point:=Vector2(x,floor_y+e.lock_z)
	var type:String=e.get("move_type","")
	var zones:=Assault.marks(e)
	var active:bool=e.get("leap_t",-1.0)>=0 or e.get("flight","")=="dive"
	var col:=VIOLET if (e.kind=="mage" or e.kind=="boss") else HOT
	for zone in zones: mark(b,zone[0]+Vector2(-view.x,floor_y),zone[1],t,col)
	if type=="leap" or e.kind=="bat":
		if not active: _ribbon(b,p,point,32.0 if type=="leap" else 17.0,t,GOLD)
		else:
			var origin:=Vector2(e.sx-view.x,e.get("sy",b.GROUND)+e.sz-view.y-b.HEIGHT[e.kind])
			var tail:Vector2=p.lerp(origin,.34)
			for j in [-5,1,7]:
				b.draw_line(tail+Vector2(0,j*1.5),p+Vector2(0,j),Color(HOT,.72),2)
	elif e.kind=="mage":
		p.y=floor_y+e.depth-49
		if type=="sigil": _ribbon(b,p,point,42,t,col)
		else:
			var goal:=point-Vector2(0,33)
			var hit:Vector2=b.field.barrier(p+view,goal+view,e.depth,e.lock_z)
			_ribbon(b,p,goal if hit==Vector2.INF else hit-view,0,t,col)
	elif e.kind=="boss":
		match int(e.pattern):
			1: lane(b,p.x-b.view_width,p.x+b.view_width,e.lock_z,20,t,true)
			2:
				var end:float=b._dash_end(e)-view.x
				var d:=signf(end-p.x)
				lane(b,p.x-19*d,end+19*d,e.depth,24,t)
			4:
				for offset in [-56,0,56]: _ribbon(b,p,point+Vector2(0,-42+offset),0,t,VIOLET)
			6: lane(b,x+243,x-243,e.lock_z,20,t,true)
			7: lane(b,x,x-e.face*b.view_width,e.lock_z,20,t)
	if not active:
		var marker:=p-Vector2(0,b.HEIGHT[e.kind]+24)
		b._diamond(marker,9,DARK)
		b._diamond(marker,7,GOLD if t<.68 else HOT)
		b._rect(marker.x-1,marker.y-4,2,5,DARK)
		b._rect(marker.x-1,marker.y+2,2,2,DARK)
		_rim(b,marker,Vector2(11,11),CORE,1,-PI*.5,t)

static func impact(b,kind:String,p:Vector2,r:Vector2,c:Color,f:float)->void:
	var u:=1.0-f
	match kind:
		"rake":
			var d:=signf(r.x)
			for k in 3:
				var path:=PackedVector2Array()
				for j in 14:
					var q:=float(j)/13
					var a:float=lerpf(-1.9,1.5,q)*.84+.52*u
					var x:float=r.x*(cos(a)*1.22-.35)-5*d*k
					path.append((p+Vector2(x,sin(a)*r.y-36+6*k+u*10)).round())
				b.draw_polyline(path,Color(DARK,.82*f),5)
				b.draw_polyline(path,c,3.0*f+1)
				b.draw_polyline(path.slice(3,10),Color(CORE,f),1)
		"rupture":
			_rim(b,p,r*(1.-f*f),c,1+f*3)
			_rim(b,p,r*(.5+u*.63),Color(GOLD,f*.77),2)
			for k in 11:
				var d:=Vector2.from_angle(k*TAU/11.0+.15)
				var q:=p+d*r*(.56+u*.59)
				var height:float=sin(u*PI)*(8+k%4*5)
				b.draw_line(q,q-Vector2(-d.x*6,height),Color(c,f*.7),3)
				b._diamond(q-Vector2(-d.x*6,height),1+f*2,Color(CORE,f))
		"fire":
			for j in range(-4,5):
				var z:=j*.225
				var x:=p.x+r.x*z
				var y:=p.y+sqrt(1-z*z)*r.y*(.64 if j%2 else -.42)
				var h:=maxf(1,sin(pow(u,.55)*PI)*(96-absf(z)*42+12*sin(j*1.7)))
				var w:=r.x*.17
				var tip:=Vector2(x+sin(j*3.8)*10,y-h)
				b.draw_colored_polygon(PackedVector2Array([Vector2(x-w,y),Vector2(x-w*.5,y-h*.63),tip,Vector2(x+w,y-h*.38),Vector2(x+w*.64,y)]),Color(c,.55*f))
				b.draw_line(Vector2(x,y),tip.lerp(Vector2(x,y),.21),Color(CORE,.8*f),2)

