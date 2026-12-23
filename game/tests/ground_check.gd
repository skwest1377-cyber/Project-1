extends SceneTree
const Battle=preload("res://scripts/battle.gd")
const Profile=preload("res://scripts/profile.gd")
const Run=preload("res://scripts/expedition.gd")
const Keys=preload("res://scripts/keys.gd")
const Cover=preload("res://scripts/cover_art.gd")
const Fleet=preload("res://scripts/ground_fleet.gd")
const Traffic=preload("res://scripts/traffic_bravo.gd")
const EXPECTED:={
	6:["hmmwv","m_atv","m1126_desert"],7:["lav25","m1a2","m977a4"],
	8:["m109a7","l_atv","m939"],10:["m923a2","Tahoe","Explorer Police Interceptor"],
	13:["m2_bradley","m1126","SWAT"],14:["SWAT","acv","Tahoe"]
}
var errors:=0
var checks:=0
var sounds:=[]
var cases:=0

func _initialize():
	call_deferred("run")

func expect(ok:bool,why:String):
	checks+=1
	if not ok:
		errors+=1
		if errors<16: push_error(why)

func fleet_check():
	var deployed:={}
	var covers:={}
	for s in range(1,15):
		for seed_value in range(1,129):
			for i in 17:
				if Cover.width(s,seed_value,i)<100: continue
				expect(s>=4,"military cover outside Bravo")
				var key:=absi(hash([seed_value,i,s]))
				var id:=Cover.vehicle_id(s,key)
				expect(id.is_empty()==(key%5 in [0,1,4]),"police share changed")
				if not id.is_empty():
					covers[id]=true
					if EXPECTED.has(s): expect(id in EXPECTED[s],"wrong regional color or model")
		if s<4: continue
		var actual:=[]
		for t in Traffic.CAST[s-4].slice(2):
			actual.append(Traffic.ROAD[t])
			if Fleet.military(t): deployed[Traffic.ROAD[t]]=true
			if not EXPECTED.has(s): expect(t>=4 and t<=8,"altered emergency convoy")
		if EXPECTED.has(s): expect(actual==EXPECTED[s],"ground cast "+str(s))
	expect(deployed.size()==13 and covers.size()==13,"all types reachable")
	var ids:={}
	for id in Fleet.ROAD:
		var tex:Image=Cover.vehicle_texture(id).get_image()
		for dir in [-1,1]:
			var crop:=Cover.vehicle_region(id,dir)
			var size:=Cover.vehicle_size(id,dir)
			var hull:=Cover.solid_rect(id,dir)
			var car:=tex.get_region(Rect2i(crop))
			expect(car.get_used_rect().end.y==size.y,"native tire line "+id)
			expect(size.x>=220 and size.y>=85 and Rect2(Vector2.ZERO,size).encloses(hull),"scale or hull "+id)
			expect(hull.end.y==size.y and hull.size.x>170 and hull.size.y>=60,"invalid hull "+id)
			if Fleet.Index.NAMES.has(id):
				var f:Array=Fleet.Index.FRAMES.near[id+("_L" if dir<0 else "_R")]
				expect(crop==Rect2(f[0],f[1],f[2],f[5]),"original native frame "+id)
			ids[hash(car.get_data())]=true
	var sheet:={}
	for tier in Fleet.ATLAS:
		sheet[tier]=Fleet.ATLAS[tier].get_image()
		expect(Fleet.Index.FRAMES[tier].size()==26,"missing source frames")
	for id in Fleet.Index.NAMES:
		var idx:=Fleet.ROAD.find(id)
		for side in [-1,1]:
			for tier in Fleet.ATLAS:
				var k:String=id+("_R" if side>0 else "_L")
				var f:Array=Fleet.Index.FRAMES[tier][k]
				var frame:Image=sheet[tier].get_region(Rect2i(f[0],f[1],f[2],f[3]))
				expect(frame.get_used_rect().end.y==f[5],k+" wheel baseline in "+tier)
				if tier=="near": continue
				var tag:=Fleet.stamp(idx,side,tier=="far",380,245)
				var p:Vector2=tag.pos
				expect(absf(p.y+f[5]/Fleet.Y_SCALE-245)<.001,k+" floating")
				expect(tag.frame==f and tag.tier==tier,k+" tier and direction")
				var lamp:Vector2=tag.lamp-tag.pos
				expect(frame.get_pixel(roundi(lamp.x),roundi(lamp.y*Fleet.Y_SCALE)).a>.5,"light outside hull "+k+" "+tier)
				for j in f[6]:
					expect(frame.get_pixel(j[0],j[1]).a>.5,"missing wheel "+k)
	expect(ids.size()==36,"36 side sprites")
	print("GROUND ASSETS  ",deployed.size()," military, 5 emergency, ",ids.size()," side profiles")

func make_battle(lead:int,zone:=7):
	var p=Profile.new().initial()
	p.run=Run.create(zone,lead,71)
	var b=Battle.new()
	root.add_child(b)
	b.set_process(false)
	b.start(zone,Run.config(p),ThemeDB.fallback_font)
	# Translate the actual first vehicle to a known centre, preserving both
	# the source frame and its narrower body even for long gun barrels.
	var f=b.field
	var item:Dictionary=f._vehicles.values()[0]
	var shift:=Vector2(800.-item.body.get_center().x,b.GROUND-item.body.end.y)
	item.body.position+=shift
	item.box.position+=shift
	f.boxes=[item.box,Rect2(1080,244,40,40)] as Array[Rect2]
	f._vehicles={0:item}
	b.mouse_blocked=false
	b.sound.connect(func(event): sounds.append(event))
	sounds.clear()
	return b

func key(b,code:int):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	b._input(event)

func step(b,h,dt:float):
	b._hero(h,true,dt,Vector2(800,226))
	b.input_edges.clear()

func crouch_case(lead:int,dir:int,toggle:bool,remap:bool,simultaneous:bool,rate:int):
	var b=make_battle(lead)
	b.profile.toggle_crouch=toggle
	var ctrl:=KEY_CTRL
	var jump:=KEY_SPACE
	if remap:
		ctrl=KEY_Z
		jump=KEY_U
		Keys.bind_key(b.profile,KEY_CTRL,ctrl)
		Keys.bind_key(b.profile,KEY_SPACE,jump)
	var h:Dictionary=b.actors[lead]
	var dt:=1./rate
	var stop:float=800.-(b.field.body(0).size.x*.5+13)*dir
	h.x=stop
	h.depth=0.
	h.face=dir
	key(b,ctrl)
	if simultaneous: key(b,jump)
	step(b,h,dt)
	expect(h.crouch and h.cover==0 and h.y==284 and h.vy==0,"vehicle crouch entry")
	expect(not b.field.begin(h,dir,b.LENGTH),"direct vault API")
	var hit:Vector2=b.field.barrier(Vector2(800+dir*264,267),Vector2(stop,267))
	expect(hit.is_equal_approx(Vector2(800+dir*b.field.body(0).size.x*.5,267)),"bullet barrier")
	b.hud._hint(b,KEY_SPACE,"vault","old hint")
	b.hud._context(b,h,b.actors[1-lead])
	expect(b.hud.hint_until<0,"stale vault prompt")
	for n in 12:
		if not toggle: key(b,ctrl)
		key(b,jump)
		if n==5 and lead==0: b.input_edges[MOUSE_BUTTON_LEFT]=1
		step(b,h,dt)
		expect(h.cover==0 and h.crouch and h.x==stop and h.vault<=0 and h.y==284 and h.vy==0,"repeated jump escaped")
		expect(h.latch==toggle,"latch changed")
	if lead==0: expect(b.stats.shots==1,"vehicle blocks firing")
	expect("jump" not in sounds and "vault" not in sounds and b.stats.vaults==0,"vehicle sound or stat")
	# Stand up and jump normally away from the cover lane.
	if toggle: key(b,ctrl)
	step(b,h,dt)
	expect(h.cover==0 and not h.crouch,"standing end protection lost")
	h.depth=35
	key(b,jump)
	step(b,h,dt)
	expect(h.y<284 and "jump" in sounds,"normal jump")
	cases+=1
	b.free()

func normal_case(lead:int,dir:int,rate:int):
	var b=make_battle(lead)
	b.profile.toggle_crouch=true
	var h:Dictionary=b.actors[lead]
	h.x=1100.-33.*dir
	h.depth=0.
	key(b,KEY_CTRL)
	step(b,h,1./rate)
	expect(h.cover==1,"normal entry")
	key(b,KEY_SPACE)
	var frames:=0
	for tick in rate:
		step(b,h,1./rate)
		frames+=1
		if h.vault<=0: break
	expect(absf(frames/float(rate)-.42)<1./rate+.0001,"vault duration")
	expect(b.stats.vaults==1 and sounds.count("vault")==1 and h.y==284 and (h.x-1100)*dir>33,"normal landing")
	b.free()

func follow_case(lead:int,dir:int):
	var b=make_battle(lead)
	var mate:Dictionary=b.actors[1-lead]
	b.actors[lead].x=800.+dir*440.
	mate.x=800.-dir*(b.field.body(0).size.x*.5+13.)
	mate.depth=0.
	mate.cover=0
	mate.crouch=true
	for t in 300:
		b.seconds+=1./60.
		b._hero(mate,false,1./60.,Vector2.ZERO)
		expect(mate.vault<=0 and mate.y==284,"companion vaulted")
	expect((mate.x-800)*dir>48 and mate.cover==-1 and b.stats.vaults==0,"companion trapped")
	b.free()

func parking_case():
	var pool:={}
	var snapshots:={}
	var layouts:=0
	var firsts:=0
	var total:=0.
	var min_space:=INF
	var max_space:=0.
	for s in range(4,15):
		var sites:=Battle.Route.EXTRACTIONS.duplicate()
		for task in Battle.Route.objectives(s): sites.append(task.x)
		sites.append_array(Battle.Route.stations(s))
		for seed_value in range(1,301):
			var f:=Battle.Terrain.new()
			f.arrange(s,seed_value,sites)
			layouts+=1
			var prev:=-1.
			var end:=-1.
			var n:=0
			for i in f.boxes.size():
				var box:Rect2=f.boxes[i]
				expect(box.position.x>=end,"props overlap")
				end=box.end.x
				if not f.is_vehicle(i): continue
				n+=1
				var id:=f.vehicle_name(i)
				pool[id]=true
				var face:=Cover.facing(s,seed_value,f.art_index(i))
				expect(box.size==Cover.vehicle_size(id,face),"cover scaled "+id)
				expect(f.body(i).end.y==box.end.y,"body floats")
				if prev>=0.:
					var gap:=box.position.x-prev
					expect(gap>=322,"cars too close")
					if not (s==13 and prev<=2300 and box.position.x>=3816):
						max_space=maxf(max_space,gap)
						min_space=minf(min_space,gap)
						firsts+=1
						total+=gap
						expect(gap<1300,"long stretch without vehicles")
				for x in sites: expect(box.position.x>=x+55 or box.end.x<=x-55,"blocked supply or objective")
				if s==13: expect(box.end.x<=2300 or box.position.x>=3816,"blocked DC escort route")
				prev=box.end.x
				if not snapshots.has(id):
					snapshots[id]=[s,seed_value,i]
			expect(n>=5 and n<=6,"unexpected car density")
			if seed_value<10:
				var old=f.boxes.duplicate()
				f.arrange(s,seed_value,sites)
				expect(old==f.boxes,"reload moved the convoy")
	expect(pool.size()==18,"inaccessible car")
	print("PARKING layouts=",layouts," models=",pool.size()," clear gaps min/mean/max excluding escort=",min_space,"/",roundi(total/firsts),"/",max_space)
	return snapshots

func flank_case(id:String,config:Array):
	var b=make_battle(0,config[0])
	b.run_seed=config[1]
	b._layout()
	var f=b.field
	var i:int=config[2]
	var body:Rect2=f.body(i)
	var z:float=f.row(i)
	expect(f.vehicle_name(i)==id,"wrong sprite")
	# Isolate this car. Keep its actual body and original art identity.
	var parked:Dictionary=f._vehicles[i]
	f.boxes=[parked.box] as Array[Rect2]
	f._vehicles={0:parked}
	for lead in 2:
		var h:Dictionary=b.actors[lead]
		for d in [-1,1]:
			var middle:=body.get_center().x
			var x:float=middle+d*(body.size.x*.5+13)
			h.x=x
			h.depth=z
			h.crouch=false
			f.contact(h,x,0,1./60,true)
			expect(h.cover==0 and not h.crouch,"standing end "+id)
			expect(f.protected_from(h,2*middle-x,z) and not f.protected_from(h,x+20*d,z),"directional end shield")
			expect(f.shot_barrier(h,b._origin(h),Vector2(2*middle-x,b._origin(h).y))!=Vector2.INF,"blocked line through hull")
			h.x=x-d*1.5
			h.crouch=true
			f.contact(h,x,-d,1./60,true)
			expect(is_equal_approx(h.x,x) and h.cover==0 and f.blocks_jump(h,true,-d),"crouched bumper stop")
			for off in [-24,24]:
				h.x=middle
				h.depth=z+off
				for low in [false,true]:
					h.crouch=low
					f.contact(h,middle,0,1./60,true)
					expect(h.cover==(0 if low else -1) and h.x==middle,"flank standing/crouch "+id)
					expect(f.blocks_jump(h,low,0)==low,"flank jump rules")
					expect(f.protected_from(h,x,z-off),"solid hull on opposing flank")
					if lead!=0: continue
					h.face=d
					h.peek=low
					for slot in 2:
						var src:Vector2=b._origin(h)
						var cross_ray:=Vector2(0,-signf(off))
						b._shot(h,src+cross_ray*260,slot,20)
						var stop:Vector2=b.fx.back().data
						expect(stop.distance_to(src)<12. and stop.distance_to(src)>1.,"empty broadside shot: "+id)
						expect(b._laser_end(src,cross_ray,h).is_equal_approx(stop),"broadside laser "+id)
						expect(b._laser_end(src,-cross_ray,h).distance_to(src)>900.,"free outward shot "+id)
						for slope in [-.45,0.,.45]:
							var ray:=Vector2(d,slope).normalized()
							b._shot(h,src+ray*500.,slot,20)
							var trace:Dictionary=b.fx.back()
							expect(trace.kind=="trace" and trace.data.distance_to(src+ray*960.)<.001,"flank bullet at "+id)
							expect(b._laser_end(src,ray,h).distance_to(trace.data)<.001,"laser/shot mismatch")
			# Walking away along another row removes automatic cover.
			h.x=x
			h.depth=z+22
			f.contact(h,x,0,1./60,true)
			expect(h.cover==-1,"latched in a different lane")
	var hero:Dictionary=b.actors[0]
	hero.x=body.get_center().x
	hero.depth=z+24
	hero.y=b.GROUND
	hero.crouch=false
	hero.peek=false
	var pt:Vector2=b._origin(hero)
	var enemy:=Vector2(body.position.x-33,pt.y)
	for low in [false,true]:
		hero.crouch=low
		f.contact(hero,hero.x,0,1./60,true)
		expect(f.barrier(enemy,pt,z+24,z+24)==Vector2.INF,"same side shot should pass")
		expect(f.barrier(enemy-Vector2(0,48),pt,z-24,z+24)!=Vector2.INF,"far side shot must stop")
	# Only an unobstructed same-side shot can reach the next obstacle.
	var wall:=Rect2(body.end.x+98,pt.y-20,40,80)
	f.boxes.append(wall)
	expect(b._laser_end(pt,Vector2.RIGHT,hero).distance_to(Vector2(wall.position.x,pt.y))<.01,"shot passed a second obstacle")
	# Cross the parked car in one leap, then with a shallow diagonal. Neither
	# can tunnel. Diagonal movement retains the unblocked component.
	var r:Rect2=f.footprint(0)
	for d in [-1,1]:
		var near:=r.get_center()+Vector2(d*(r.size.x*.5+38),0)
		var far:=r.get_center()-Vector2(d*(r.size.x*.5+38),0)
		var stop:=Vector2(r.get_center().x+d*r.size.x*.5,z)
		expect(f.slide(near,far).is_equal_approx(stop),"swept end "+id)
		expect(f.slide(near,far+Vector2(0,10)).is_equal_approx(stop+Vector2(0,10)),"slide "+id)
		var side:=r.get_center()+Vector2(0,d*32)
		expect(f.slide(side,side-Vector2(0,d*64)).is_equal_approx(Vector2(side.x,z+d*21)),"swept side "+id)
		expect(f.slide(near+Vector2(0,24*d),far+Vector2(0,24*d))==far+Vector2(0,24*d),"clear bypass "+id)
		# Recreate an existing save inside an overlapping vehicle.
		var old:=r.get_center()+Vector2(0,d*8)
		expect(f.standable(old)==Vector2(old.x,z+d*21),"legacy de-overlap "+id)
		for stance in ["idle","crouch","jump","dash"]:
			hero.crouch=stance=="crouch"
			hero.y=b.GROUND-(43 if stance=="jump" else 0)
			hero.dash=.1 if stance=="dash" else 0.
			hero.depth=z
			hero.x=far.x
			f.contact(hero,near.x,-d,.016,true,z)
			expect(hero.x==stop.x and hero.depth==z,"motion pierced hull "+id+" "+stance)
	b.free()

func projectile_case():
	var b=make_battle(0)
	var h:Dictionary=b.actors[0]
	var f=b.field
	b.actors[1].x=180
	h.x=800.
	h.depth=24.
	h.y=b.GROUND
	h.peek=false
	b.shield=0.
	for d in [-1,1]:
		for fps in [30,60,120]:
			for high in [false,true]:
				for crouch_at in [-1,0,47]:
					b.bolts.clear()
					h.immune=0.
					h.hp=150
					var y:float=b.GROUND+h.depth-(53 if high else 33)
					b._bolt(Vector2(h.x-118*d,y),Vector2(d*173,0),9,"orb",h.depth,0.)
					for tick in fps:
						h.crouch=crouch_at>=0 and tick>=roundi(fps*crouch_at*.01)
						f.contact(h,h.x,0,1./fps,true)
						b._projectiles(1./fps)
					var missed:bool=high and crouch_at>=0
					expect((h.hp==150)==missed,"same side late crouch hit")
					expect((b.bolts.size()==1)==missed,"high shot vanished while ducking")
					if missed: expect((b.bolts[0].p.x-h.x)*d>50,"high shot did not travel past hero")
					b.bolts.clear()
					h.hp=150
					h.immune=0.
					b._bolt(Vector2(h.x-90*d,y-48),Vector2(d*180,96),9,"orb",-24.,96.)
					for tick in fps:
						h.crouch=crouch_at>=0 and tick>=roundi(fps*crouch_at*.01)
						f.contact(h,h.x,0,1./fps,true)
						b._projectiles(1./fps)
					expect(h.hp==150 and b.bolts.is_empty(),"projectile missed physical hull")
		for slot in 2:
			for z in [-24.,24.]:
				b.enemies.clear()
				b._spawn_group("I")
				var e:Dictionary=b.enemies.back()
				e.hp=250
				e.x=h.x+d*86.
				e.depth=z
				e.seen=true
				h.crouch=false
				var target:Vector2=b._center(e)
				var src:Vector2=b._origin(h)
				var end:Vector2=b._laser_end(src,src.direction_to(target),h)
				b._shot(h,target,slot,10)
				expect((e.hp==250)==(z<0),"round on wrong side of vehicle")
				expect((end.distance_to(src)<src.distance_to(target)-5.)==(z<0),"beam crossed car")
	b.free()

func run():
	projectile_case()
	var layouts=parking_case()
	for id in layouts: flank_case(id,layouts[id])
	fleet_check()
	for lead in 2:
		for side in [-1,1]:
			follow_case(lead,side)
			for fps in [30,60,120]:
				normal_case(lead,side,fps)
				for toggle in [true,false]:
					for remap in [true,false]:
						for together in [true,false]:
							crouch_case(lead,side,toggle,remap,together,fps)
	print("GROUND QA  cases=",cases,"  checks=",checks," errors=",errors)
	quit(1 if errors else 0)
