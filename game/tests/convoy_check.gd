extends SceneTree
## Run headless with --path game --script res://tests/convoy_check.gd.
const Traffic=preload("res://scripts/traffic_bravo.gd")
const Stage=preload("res://scripts/stage.gd")
const Fleet=preload("res://scripts/ground_fleet.gd")
var errors:=0
var checks:=0
var samples:=0
var min_gap:=INF

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=10: push_error(why)

func exercise(stage,zone:int,ticket:int)->Array:
	stage.setup(zone,ticket)
	var road=stage.road
	var groups:=[]
	var lanes:={}
	var intervals:={}
	var last_id:=0
	var previous:={}
	var hidden_since:=-1.
	var max_count:=0
	var parked:=[]
	for band in stage._bands:
		if band.rate==.934: parked.append(band)
		if band.has("moving_car"):
			check(not band.tile and band.speed==0.,"tiled road unit")
	check(parked.size()>=6,"parked vehicles")
	for tick in 2400:
		var now:=tick*.1
		stage._elapsed=now
		var scroll:=clampf(1900.+sin(now*.72)*2000.+(4096. if tick%127==0 else 0.),0.,5040.)
		stage.camera_view(scroll,-22.,[570.,768.,864.][tick%3])
		samples+=1
		if tick%70==0:
			for part in parked: check(part.speed==0. and part.bias==0.,"parked drift")
		if road.column.is_empty():
			if hidden_since<0. and last_id>0:
				hidden_since=now
				var rest:float=road.next_at-now
				intervals[roundi(rest*10.)]=1
				check(rest>=Traffic.REST_MIN and rest<=Traffic.REST_MAX,"rest length")
				for car in road.pool.values():
					for layer in car.layers: check(not layer.root.visible,"vehicle visible during break")
			continue
		if last_id!=road.pass_count:
			if last_id>0:
				check(hidden_since>0. and now-hidden_since>=Traffic.REST_MIN-.0001,"column repeated too soon")
			hidden_since=-1.
			previous={}
			last_id=road.pass_count
			var types:=[]
			var speeds:={}
			for unit in road.column:
				check(not types.has(unit.type),"duplicated model")
				types.append(unit.type)
				speeds[unit.speed]=1
				lanes[unit.lane]=1
			check(speeds.size()>=2 and types.size() in [3,4,5],"uniform column")
			check(types==road.last_pass,"wrong draw order")
			if not groups.is_empty(): check(groups.back()[0]!=types.front(),"identical leader")
			groups.append(types)
			max_count=maxi(types.size(),max_count)
		var back:=INF
		for unit in road.column:
			if previous.has(unit.type): check(unit.x>previous[unit.type],"reversed on camera pan")
			previous[unit.type]=unit.x
			var gap:float=back-unit.x-unit.width
			min_gap=minf(min_gap,gap)
			check(gap>=13.5,"overlapping column")
			back=unit.x
			var visible:=0
			var y:float=road.pool[unit.type].layers[0].root.position.y
			for layer in road.pool[unit.type].layers:
				if layer.root.visible: visible+=1
				check(layer.root.position.x==roundf(unit.x) and layer.root.position.y==y,"headlamp or wheel drift")
			check(visible==(3 if unit.x<Traffic.EXIT_X else 0),"active layers")
	check(groups.size()>=8 and groups.size()<=19,"column frequency")
	check(lanes.size()>=5 and intervals.size()>=4,"constant lane or wait")
	check(max_count>=4,"missing larger columns")
	return groups

func run()->void:
	var previous:=0.
	for types in [[13,15,17],[0,9,12],[1,2,3,10,11,14,16],[4,5,6,7,8]]:
		var speed:=Traffic.speed_for(types[0])
		for id in types: check(Traffic.speed_for(id)==speed,"incorrect speed class")
		check(speed>previous,"vehicle pace")
		previous=speed
	var vp:=SubViewport.new()
	vp.size=Vector2i(768,432)
	root.add_child(vp)
	var world:=Stage.new()
	vp.add_child(world)
	var groups:=0
	for zone in range(4,15):
		var a:=exercise(world,zone,91)
		var b:=exercise(world,zone,4327)
		check(a!=b,"ticket did not change traffic")
		groups+=a.size()+b.size()
		print("B%02d passes per 4 min %d, %d"%[zone-3,a.size(),b.size()])
	vp.free()
	print("CONVOY  samples=",samples," groups=",groups," min gap=",snappedf(min_gap,.01)," checks=",checks," errors=",errors)
	quit(1 if errors>0 else 0)
