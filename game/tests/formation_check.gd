extends SceneTree
const Profile=preload("res://scripts/profile.gd")
const Run=preload("res://scripts/expedition.gd")
const Battle=preload("res://scripts/battle.gd")
const Garment=preload("res://scripts/garment_motion.gd")
const Parts=preload("res://scripts/hero_parts.gd")
var failures:=0
var checks:=0

func _initialize(): call_deferred("run")

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func exercise(leader:int,rate:int):
	var p=Profile.new().initial()
	p.run=Run.create(1,leader,4075)
	var b=Battle.new()
	root.add_child(b)
	b.set_process(false)
	b.start(1,Run.config(p),ThemeDB.fallback_font)
	var dt:=1./rate
	var h=b.actors[1-leader]
	var user=b.actors[leader]
	user.x=800.
	h.x=810.
	user.depth=0.
	h.depth=0.
	var flips:=0
	var face=h.face
	# March, stop and make short corrections. Cursor turns every frame.
	for i in 4*rate:
		b.seconds+=dt
		var mouse:=Vector2(1200 if i%2 else 200,18 if i%2 else 301)
		b._hero(h,false,dt,mouse)
		if i>2*rate and h.face!=face: flips+=1
		face=h.face
	var gap:float=absf(h.x-user.x)
	var lane:float=absf(h.depth-user.depth)
	check(gap>112 and gap<200 and lane>23,"lateral spacing")
	check(flips==0 and h.anim=="idle" and absf(h.visual_aim)<.01,"do not mirror cursor")
	var rest:=Vector2(h.x,h.depth)
	var still:=0
	for i in rate*2:
		b.seconds+=dt
		user.x+=1 if i%2 else -1
		user.vx=161. if i%2 else -161.
		b._hero(h,false,dt,Vector2.ZERO)
		if h.anim=="idle": still+=1
	check(still==rate*2 and rest==Vector2(h.x,h.depth),"small player corrections")
	var transitions:=0
	var last=h.anim
	var nearest:=900.
	for i in rate*6:
		b.seconds+=dt
		user.vx=161.
		user.x+=user.vx*dt
		b._hero(h,false,dt,Vector2.ZERO)
		if h.anim!=last: transitions+=1
		last=h.anim
		nearest=minf(nearest,absf(h.x-user.x))
	check(transitions<=2 and h.anim=="run" and nearest>54.,"continuous follow")
	user.vx=0.
	for i in rate*3:
		b.seconds+=dt
		b._hero(h,false,dt,Vector2.ZERO)
	check(h.anim=="idle" and absf(h.x-user.x)>76,"brake and settle")
	print("AI ",h.id," fps=",rate," gap=",snapped(gap,.1)," lane=",snapped(lane,.1)," idle flips=",flips," transitions=",transitions," nearest=",snapped(nearest,.1))
	b.input_edges={KEY_E:true}
	var fixed:=Vector2(user.x+100,303)
	b._order(h,fixed)
	for i in 3*rate:
		b.seconds+=dt
		b._hero(h,false,dt,Vector2.ZERO)
	check(absf(h.x-fixed.x)<5 and h.anchor==fixed.x,"hold")
	b.input_edges={KEY_T:true}
	b._order(h,fixed+Vector2.RIGHT*75)
	check(h.point==fixed.x+75 and h.defend==6,"defend")
	b.input_edges={KEY_Q:true}
	b._order(h,fixed)
	check(h.anchor<0 and h.defend==0 and b.wing.owner==-1,"regroup")
	b._swap()
	b._hero(user,false,dt,Vector2.ZERO)
	check(b.active==h.id and b.wing.owner==leader,"controller changed on swap")
	b.free()

func spring(rate:int):
	var m=Garment.new()
	var peak:=0
	var floor:=0
	var dt:=1./rate
	for frame in 2*rate:
		var value=m.step(dt,0,161,frame*dt,false,true)
		peak=maxi(value,peak)
		floor=mini(value,floor)
	check(peak>=1 and peak<=2 and floor<=-1 and floor>=-2,"stride upper and lower bounds")
	for f in rate: m.step(dt,0,0,0,false,true)
	check(m.pixel==0 and m.offset==0,"no independent idle cycle")
	var recoil=m.step(dt,-382,0,0,false,false)
	for f in int(.35*rate): recoil=maxi(recoil,m.step(dt,-382+1010*(f+1)*dt,0,0,false,false))
	for f in int(.35*rate): m.step(dt,1010*(f+1)*dt,0,0,false,false)
	var fall=m.step(dt,0,0,0,false,true)
	for f in ceili(.15*rate): fall=maxi(fall,m.step(dt,0,0,0,false,true))
	check(recoil>0 and fall>0,"jump and landing inertia")
	for f in rate: m.step(dt,0,0,0,false,true)
	check(m.pixel==0,"landing settles")
	print("cloth ",rate," fps range ",floor,"..",peak," recoil=",recoil," landing=",fall)

func run():
	for rate in [30,60,120]:
		spring(rate)
		for i in 2: exercise(i,rate)
	var masks:=[Rect2i(45,24,3,7),Rect2i(55,31,3,5),Rect2i(46,28,2,2),Rect2i(50,44,3,6)]
	for palette in 3:
		for pose in 4:
			var art=Parts.parts(0,pose,palette)
			check(art.body.get_region(masks[pose]).is_invisible(),"antenna removal")
	await process_frame
	print("FORMATION checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

