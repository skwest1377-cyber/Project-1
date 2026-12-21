extends RefCounted
## A beacon behind the walkable lane, without any cover collision.
static func draw(b,only:int=-1)->void:
	var states:Array=b.profile.run.get("stations",[])
	for i in b.depots.size():
		if only>=0 and only!=i: continue
		var site:float=b.depots[i]
		if not b._visible(site,-100): continue
		var x:=roundf(site-b.view.x)
		var y:=roundf(b.GROUND+b.depot_depth(i)-b.view.y)
		var near:bool=b.station==i
		var visited:bool=b.awarded.has("station_%d"%i)
		var spent:bool=i<states.size() and states[i] is Array and states[i].is_empty()
		var neon:Color=Color("8a9a97") if spent else b.CYAN if visited else b.GOLD
		var rim:=Color("97a48a")
		var case_color:=Color("45574f")
		var shade:=Color("182533")
		b._rect(x-44,y-3,89,6,Color("030b1ab7"))
		b._rect(x-30,y-74,4,71,shade)
		b._rect(x-29,y-71,1,46,rim)
		b._rect(x-33,y-74,10,9,shade)
		b._rect(x-31,y-73,6,6,neon)
		if not spent:
			b.draw_circle(Vector2(x-28,y-70),11+sin(b.seconds*4)*2,Color(neon,0.2))
			b._rect(x-61,y,122,2,Color(neon,0.52))
		for side in [-1,1]:
			var c:float=x+side*18
			b._rect(c-18,y-24,36,25,shade)
			b._rect(c-16,y-22,32,20,case_color)
			b._rect(c-16,y-22,32,2,rim)
			b._rect(c-16,y-17,32,2,shade)
			b._rect(c-4,y-13,8,3,neon)
			b._rect(c-1,y-15,3,7,neon)
			for dx in [-11,9]:
				b._rect(c+dx,y-22,3,20,shade)
				b._rect(c+dx,y-18,3,5,rim)
		b._rect(x-14,y-44,28,21,shade)
		b._rect(x-12,y-42,24,14,Color("2a4549"))
		b._rect(x-10,y-40,20,1,neon)
		for k in 4: b._rect(x-10+k*5,y-31-(k+1)*2,3,(k+1)*2,neon)
		b._rect(x+9,y-56,2,12,shade)
		var text:String="보급 완료" if spent else ("[ "+b._label(KEY_G)+" ]  특성 선택" if near else "보급지  %02d"%(i+1))
		var ty:=y+22 if near else y-86+sin(b.seconds*3)*2
		b._caption(x-75,ty,text,neon,13,150)
		if not near and not spent:
			b._diamond(Vector2(x,ty+13),5,shade)
			b._diamond(Vector2(x,ty+13),3,neon)
