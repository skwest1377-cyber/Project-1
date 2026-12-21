extends SceneTree
## Pure FX checks. Add -- --sheet for an image or --fixed-fps 30 --write-movie <file.avi> -- --movie for the motion reel.
const FX=preload("res://scripts/combat_fx.gd")
const Actors=preload("res://scripts/actors.gd")
const FACE=preload("res://fonts/GothicA1-SemiBold.ttf")
const TITLE=preload("res://fonts/BlackHanSans-Regular.ttf")
var checks:=0
var errors:=0

class Demo extends Node2D:
	var view:=Vector2.ZERO
	var zoom:=1.0
	var held:=[FX.new(),FX.new()]

	func trim_panels():
		for x in [0,314,626]: draw_rect(Rect2(x,205,12 if x==314 else 14,148),Color('0d090c'))

	func label_at(x:int,y:int,caption:String,sz:int,ink:Color,bold:=false):
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*.5)
		draw_string(TITLE if bold else FACE,Vector2(2*x,2*y),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,ink)
		draw_set_transform(Vector2.ZERO)

	func road(x:int,y:int,label:String,tag:String):
		draw_rect(Rect2(x,y,300,140),Color("181820"))
		draw_rect(Rect2(x,y+30,300,54),Color("3c3342"))
		draw_rect(Rect2(x,y+72,300,68),Color("504451"))
		draw_rect(Rect2(x,y+71,300,2),Color("8d706d"))
		draw_rect(Rect2(x,y+74,300,2),Color("282337"))
		draw_rect(Rect2(x,y+121,300,1),Color("2c2834"))
		for i in 5:
			draw_rect(Rect2(x+8+i*60,y+91,29,2),Color("9c8678"))
			draw_rect(Rect2(x+7+i*60,y+92,30,2),Color("796965"))
		for i in 62:
			draw_rect(Rect2(x+6+posmod(i*23,284),y+80+posmod(i*i*17,58),1+i%4,1),Color("685664") if i%3 else Color("413344"))
		draw_rect(Rect2(x+9,y+12,3,8),Color("ff4144"))
		label_at(x+17,y+19,label,21,Color("fff8f4"),true)
		label_at(x+182,y+19,tag,16,Color("cababc"))

	func draw_dash(id:int,at:Vector2,axis:Vector2):
		var v=held[id]
		v.clear()
		var h={"id":id,"kind":"hikari" if id else "brad","x":at.x,"depth":at.y-284.0,
			"y":284.0,"face":1 if axis.x>0 else -1,"dash":.18,"slot":3 if id else 0}
		v.dash(h,at,axis,0)
		for i in 10:
			h.x+=axis.x*7.5
			h.depth+=axis.y*7.5
			h.dash-=1.0/60
			v.tick(1.0/60,{})
		var p:=Vector2(h.x,h.y+h.depth)
		v.ground(self)
		draw_rect(Rect2(p.x-21,p.y-1,42,4),Color("191522"))
		Actors.draw(self,h.kind,p,h.face,"dodge",.166,0,1,-1,h)
		v.air(self)

	func _draw():
		draw_rect(Rect2(0,0,640,360),Color("0d090c"))
		label_at(15,22,"PACIFIC  RIFT    /    ALPHA  0.9.0",17,Color("ff5357"))
		label_at(15,42,"전장의 움직임",32,Color("fff7f5"),true)
		label_at(476,39,"COMBAT    /    PIXEL FX",16,Color("b8afb3"))
		road(14,54,"브래들리 · 회피","01     /    DASH")
		road(326,54,"히카리 · 대각선 회피","02     /    SIDE STEP")
		road(14,205,"사격과 피격","03     /    IMPACT")
		road(326,205,"근접 공격과 잔흔","04     /    BLADE")
		draw_dash(0,Vector2(118,169),Vector2.RIGHT)
		draw_dash(1,Vector2(534,144),Vector2(-.86,.5).normalized())
		var v=FX.new()
		v.hit(Vector2(490,287),322,Vector2.RIGHT,62,"imp",true,true)
		for i in 43: v.tick(1.0/60,{})
		v.hit(Vector2(501,286),317,Vector2(1,-.25),55,"knight",false,true)
		v.hit(Vector2(214,284),322,Vector2.RIGHT,38,"imp",false)
		for i in 5: v.tick(1.0/60,{})
		v.muzzle(Vector2(81,322)+Actors.HeroArt.Held.firing_tip(0,false,0),Vector2.RIGHT,0,322)
		v.spark(Vector2(267,279),Vector2(-.9,-.2))
		v.tick(.015,{})
		v.ground(self)
		Actors.draw(self,"brad",Vector2(81,322),1,"attack",.04,0,1.0,-1.0,{"slot":0})
		Actors.draw(self,"imp",Vector2(205,322),-1,"hurt",.06)
		Actors.draw(self,"hikari",Vector2(426,317),1,"attack",.12,0,1.0,-1.0,{"slot":3})
		Actors.draw(self,"knight",Vector2(499,317),-1,"hurt",.06)
		v.air(self)
		trim_panels()

class Reel extends Demo:
	const AXES=[Vector2.RIGHT,Vector2.LEFT,Vector2(1,-1),Vector2(-1,1),Vector2.UP,Vector2.DOWN,Vector2(-1,-1),Vector2(1,1)]
	const NAMES=["오른쪽","왼쪽","우상단","좌하단","위","아래","좌상단","우하단"]
	var current:=-1
	var figures:=[]
	var fight=FX.new()
	var frame:=0

	func setup()->void:
		for i in 2:
			figures.append({"id":i,"kind":"hikari" if i else "brad","x":(462.0 if i else 149.0)/.83,
				"depth":180.0/.83-284.0,"y":284.0,"face":1,"dash":0.0,"slot":3 if i else 0})

	func step(t:int):
		frame=t
		current=t/30
		var k=t%30
		for id in 2:
			var h=figures[id]
			var v=held[id]
			var axis:Vector2=AXES[posmod(current+id*2,8)].normalized()*Vector2(1,.39)
			var advance:Vector2=AXES[posmod(current+id*2,8)].normalized()*Vector2(1,.39)*6.9
			if k==4:
				h.face=-1 if axis.x<0 else (1 if axis.x>0 else h.face)
				h.dash=.18
				v.dash(h,Vector2(h.x,h.y+h.depth),axis,0)
			for j in 2:
				if h.dash>0:
					h.x+=advance.x
					h.depth+=advance.y
					h.dash=maxf(h.dash-1.0/60,0)
				v.tick(1.0/60,{})
		if k in [4,11,18]:
			fight.muzzle(Vector2(72,322)+Actors.HeroArt.Held.firing_tip(0,false,0),Vector2.RIGHT,0,322)
			fight.hit(Vector2(177,293),322,Vector2(1,.32),38,"imp",k==18)
		if k==9:
			fight.hit(Vector2(490,296),319,Vector2(1,-.12),54,"knight",true,true)
		if k==22: fight.spark(Vector2(253,303),Vector2(-.7,-.25))
		for j in 2: fight.tick(1.0/60,{})
		queue_redraw()

	func _draw():
		draw_rect(Rect2(0,0,640,360),Color("0d090c"))
		label_at(15,22,"PACIFIC  RIFT    /    ALPHA  0.9.0",17,Color("ff5357"))
		label_at(15,42,"전장의 움직임",32,Color("fff7f5"),true)
		label_at(500,39,"COMBAT    /    PIXEL FX",16,Color("b8afb3"))
		draw_rect(Rect2(15,49,610,1),Color("382634"))
		draw_rect(Rect2(15,49,610*(frame+1)/240.0,1),Color("fd4148"))
		var k=frame%30
		if current<0: return
		road(14,54,"브래들리 · 회피","SHIFT   /   "+NAMES[posmod(current,8)])
		road(326,54,"히카리 · 회피","SHIFT   /   "+NAMES[posmod(current+2,8)])
		road(14,205,"사격과 피격","03     /    IMPACT")
		road(326,205,"근접 공격과 잔흔","04     /    BLADE")
		zoom=.83
		for id in 2:
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE*zoom)
			var h=figures[id]
			var v=held[id]
			var p:=Vector2(h.x,h.y+h.depth)
			v.ground(self)
			draw_rect(Rect2(p.x-21,p.y-1,42,4),Color("191522"))
			var state="dodge" if h.dash>0 else "idle"
			Actors.draw(self,h.kind,p*zoom,h.face,state,.18-h.dash if h.dash>0 else frame/30.0,0,zoom,-1,h)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE*zoom)
			v.air(self)
		zoom=1.0
		draw_set_transform(Vector2.ZERO)
		fight.ground(self)
		var primary:=k>=4 and k<22
		var elapsed:=posmod(k-4,7)/30.0
		var shooting:=primary and elapsed<.12
		var slice:=k>=5 and k<17
		Actors.draw(self,"brad",Vector2(72,322),1,"attack" if shooting else "idle",elapsed,0,1.0,-1,{"slot":0})
		if k<=18:
			Actors.draw(self,"imp",Vector2(170,322),-1,"hurt" if shooting else "idle",elapsed)
		Actors.draw(self,"hikari",Vector2(427,317),1,"attack" if slice else "idle",maxf(0,k-5)/30.0,0,1,-1,{"slot":3})
		if k<10: Actors.draw(self,"knight",Vector2(491,317),-1,"hurt" if k==9 else "idle",k/30.0)
		if primary and elapsed<.05: draw_line(Vector2(110,272),Vector2(171,288),Color("ffcd7a"),1)
		fight.air(self)
		trim_panels()

func reel():
	var demo=Reel.new()
	demo.scale=Vector2(2,2)
	demo.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	demo.setup()
	root.add_child(demo)
	for i in 240:
		demo.step(i)
		await process_frame
	demo.free()

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		errors+=1
		push_error(why)

func _initialize():
	call_deferred("run")

func run():
	var v=FX.new()
	for rate in [30,60,120]:
		for i in 8:
			var dt=1.0/rate
			var dir=Vector2.from_angle(i*PI/4)
			var h={"id":i%2,"kind":"hikari" if i%2 else "brad","x":200.0,"y":284.0,"depth":-3.0,"dash":.18,"face":1}
			var old=h.duplicate(true)
			v.dash(h,Vector2(200,281),dir,0)
			check(old==h,"FX changed an actor")
			for j in roundi(.13*rate):
				h.x+=dir.x*430*dt
				h.depth+=dir.y*430*dt
				h.dash-=dt
				v.tick(dt,{})
			check(v._echoes.size()>=3,"not enough trail samples")
			check(v._echoes.back().pos.distance_to(Vector2(h.x,h.y+h.depth))<20,"trail drift")
			for j in rate: v.tick(dt,{})
			check(v._echoes.is_empty() and v._trails.is_empty() and v._bits.is_empty(),"dash did not settle")
			v.clear()
	for kind in ["imp","bat","knight","mage","boss","mirror"]:
		v.hit(Vector2(220,191),268,Vector2.RIGHT,54,kind,true)
		check(v._bits.any(func(d):return d.type==FX.BLOOD)==(kind!="mirror"),"blood rules "+kind)
		for i in 84: v.tick(1.0/60,{})
		if kind!="mirror":
			check(not v._marks.is_empty(),"no floor marks")
			for d in v._marks: check(absf(d.pos.y-268)<=4,"stain detached from ground")
		v.clear()
	v.tick(.016,{"blood":false,"flash":false})
	v.hit(Vector2(110,216),268,Vector2.LEFT,100,"boss",true,true)
	v.muzzle(Vector2(11,128),Vector2.UP,1,222)
	v.spark(Vector2(77,227))
	check(not v._bits.any(func(d): return d.type==FX.BLOOD),"blood when disabled")
	check(v._glints.is_empty(),"flash when disabled")
	v.tick(.016,{})
	for n in 105:
		v.hit(Vector2(220,194),246,Vector2.LEFT,72,"knight",true)
		v.tick(.01,{})
	check(v._marks.size()<=FX.MARK_LIMIT and v._bits.size()<=FX.LIMIT and v._glints.size()<=FX.RIPPLE_LIMIT,"budget exceeded")
	v.tick(.01,{"blood":false,"flash":false})
	check(v._marks.is_empty() and v._glints.is_empty(),"mid-battle graphics toggle")
	for n in 600: v.tick(.016,{})
	check(v._bits.is_empty() and v._marks.is_empty(),"effects leaked")
	if "--sheet" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		var demo=Demo.new()
		demo.scale=Vector2(2,2)
		demo.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		root.add_child(demo)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		var path=ProjectSettings.globalize_path("user://combat_fx.png")
		check(root.get_texture().get_image().save_png(path)==OK,"write preview")
		print("Saved ",path)
		demo.free()
	if "--movie" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless": await reel()
	print("COMBAT FX QA  checks=",checks," failures=",errors)
	quit(1 if errors else 0)

