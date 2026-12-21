extends SceneTree
## Input and projection checks with a disposable campaign.
var g
var b
var held:=[]
var failures:=0
var checks:=0
func _initialize(): call_deferred("run")
func test(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(msg)

func keys(now:Array):
	for group in [held,now]:
		for code in group:
			if code in held and code in now: continue
			var k:=InputEventKey.new()
			k.keycode=code
			k.physical_keycode=code
			k.pressed=code in now
			Input.parse_input_event(k)
	Input.flush_buffered_events()
	held=now

func advance(n:int,now:Array=[],fps:=60):
	keys(now)
	for t in n: g._process(1./fps)
	keys([])

func input_check(fps:int):
	for input in [[KEY_W],[KEY_A],[KEY_S],[KEY_D],[KEY_UP],[KEY_LEFT],[KEY_DOWN],[KEY_RIGHT],
		[KEY_D,KEY_W],[KEY_D,KEY_S],[KEY_A,KEY_S],[KEY_A,KEY_W],[KEY_LEFT,KEY_UP],[KEY_RIGHT,KEY_DOWN]]:
		g._lobby(2)
		var h=b.actors[b.active]
		var a:Vector2=b._foot(h)
		advance(int(fps/5.),input,fps)
		var d:Vector2=b._foot(h)-a
		var direct:=Vector2(int(KEY_D in input or KEY_RIGHT in input)-int(KEY_A in input or KEY_LEFT in input),int(KEY_S in input or KEY_DOWN in input)-int(KEY_W in input or KEY_UP in input)).normalized()
		test(g.screen=="lobby" and h.anim=="run" and (d/Vector2(1,b.SIDE_SCALE)).distance_to(direct*32.2)<.5,"movement "+str([fps,input,d]))
	g._lobby(2)
	var h=b.actors[b.active]
	advance(2,[KEY_SHIFT,KEY_D],fps)
	test(h.dash>0 and h.anim=="dodge","dash")
	advance(fps,[],fps)
	advance(2,[KEY_SPACE],fps)
	test(h.y<b.GROUND and h.anim=="jump","jump")
	advance(fps,[],fps)
	test(h.y==b.GROUND,"landing")
	h.x=600.
	h.depth=-3.
	b.pan=250.
	advance(int(fps*.39),[KEY_CTRL,KEY_D],fps)
	test(h.cover==2,"cover "+str([h.cover,h.x]))
	advance(2,[KEY_CTRL,KEY_SPACE],fps)
	test(h.vault>0,"vault")
	advance(fps,[],fps)
	test(h.x>670 and h.y==b.GROUND,"vault finished")
	var other=b.actors[1-b.active]
	var start:Vector2=b._foot(other)
	advance(1,[KEY_TAB],fps)
	test(b.active==other.id and b._foot(other).distance_to(start)<6,"swap in place")
	g._lobby(2)
	advance(4*fps,[KEY_D],fps)
	var u=b.actors[b.active]
	test(b.left>=279 and u.x<=b.Gate.edge(b.GROUND+u.depth)+.01 and g.station==6 and b.door.aperture>.8,"door collision and camera")
	advance(6*fps,[KEY_LEFT],fps)
	test(b.left<=1 and u.x<=25 and b.door.aperture==0,"backtracking")
	g._lobby(2)
	advance(fps,[KEY_S],fps)
	advance(1,[KEY_E],fps)
	test(g.screen=="lobby" and g.station==-1,"depth required")

func run():
	g=load("res://main.tscn").instantiate()
	g.save.path="user://outpost_090_qa.json"
	g.snd.solo_test=true
	g.snd.library.path=""
	root.add_child(g)
	g._new()
	g.comm.reset()
	b=g.hub
	g.p.binds={}
	g.p.toggle_crouch=false
	for fps in [30,60,120]: input_check(fps)
	g._lobby(2)
	g._act("walk/6")
	advance(12)
	advance(2,[KEY_W])
	test(b.use_at<0 and b.walk_to==Vector2.INF,"manual cancellation")
	for n in 7:
		g._lobby(6 if n<4 else 0)
		g._act("walk/"+str(n))
		for f in 400:
			if g.screen!="lobby": break
			g._process(1./60.)
		test(g.screen==["loadout","shop","world","world","style","info","drill"][n],"sign route "+str(n))
		if g.screen=="drill": g._act("sim/exit")
	g._lobby(6)
	advance(1,[KEY_E])
	test(g.screen=="drill","door interact")
	g._back()
	advance(1,[KEY_ENTER])
	test(g.screen=="drill","enter fallback")
	g._back()
	g.lead=0
	g._lobby(0)
	g.p.owned=g.Gear.CATALOG.duplicate()
	g.p.sockets[0]=[1,4,8,12,-1]
	g._facility(0)
	var old:=JSON.stringify(g.p.sockets)
	g._act("arm/preview/2")
	test(JSON.stringify(g.p.sockets)==old and g.arm.preview==2,"nondestructive preview")
	g._act("arm/install")
	g._back()
	test(g.p.sockets[0][0]==2 and b.profile.sockets[0]==g.p.sockets[0],"return with new attachments")
	advance(60,[KEY_2])
	test(b.actors[0].slot==1,"sidearm")
	g.free()
	await process_frame
	print("OUTPOST checks=",checks," failures=",failures)
	quit(1 if failures else 0)

