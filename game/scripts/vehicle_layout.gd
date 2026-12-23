extends RefCounted
## Parking is computed once per expedition. Reserve whole visible frames, even
## the space under overhanging barrels. Bullet/foot contact uses the hull only.
const Art=preload("res://scripts/cover_art.gd")
const START:=202
const FINISH:=5450
const SITE_MARGIN:=55
const MIN_SPACE:=322
const TARGET_STEP:=940
const ESCORT_LEFT:=2300
const ESCORT_RIGHT:=3816
const ESCORT_BAYS:=[400.,1070.,1830.,4410.,5120.]

static func _windows(sector:int,sites:Array)->Array[Vector2]:
	var closed:Array[Vector2]=[]
	for x in sites: closed.append(Vector2(x-SITE_MARGIN,x+SITE_MARGIN))
	# Keep the whole 18 s path, not just the first position, free of vehicles.
	if sector==13: closed.append(Vector2(ESCORT_LEFT,ESCORT_RIGHT))
	closed.sort_custom(func(a,b):return a.x<b.x)
	var result:Array[Vector2]=[]
	var left:float=START
	for item in closed:
		if item.x>left: result.append(Vector2(left,minf(item.x,FINISH)))
		left=maxf(left,item.y)
	if left<FINISH: result.append(Vector2(left,FINISH))
	return result

static func plan(sector:int,key:int,sites:Array,ground:float)->Array[Dictionary]:
	var gen:=RandomNumberGenerator.new()
	gen.seed=hash([key,sector,912])
	var free:=_windows(sector,sites)
	var result:Array[Dictionary]=[]
	var previous:float=START-MIN_SPACE
	var source:=posmod(-absi(hash([key,sector,421])),4)
	for slot in (ESCORT_BAYS.size() if sector==13 else 6):
		var goal:float=ESCORT_BAYS[slot]+gen.randi_range(-25,25) if sector==13 else 400.0+slot*TARGET_STEP+gen.randi_range(-66,66)
		var best:=INF
		var choice:={}
		# Try a different seeded model if the preferred one won't fit a bay.
		# Keep the original identity (source) separate from sorted world indices.
		for pick in 18:
			var index:=source+4*(slot+pick*6)
			var id:=Art.model(sector,key,index)
			var face:=Art.facing(sector,key,index)
			var size:=Art.vehicle_size(id,face)
			for space in free:
				var first:=maxf(space.x,previous+MIN_SPACE)
				var last:=space.y-size.x
				if first>last: continue
				var x:=clampf(roundf(goal-size.x*.5),first,last)
				var score:=absf(x+size.x*.5-goal)+pick*108.
				if not result.is_empty() and sector!=13: score+=maxf(0.,x-previous-840.)*6.
				if score>=best: continue
				best=score
				choice={"x":x,"size":size,"source":index,"id":id,"face":face}
			if best<(pick+1)*108.: break
		if choice.is_empty(): break
		var z:int=[-28,6,-17,12,-32,-4][(slot+sector+absi(key)%6)%6]
		if slot==0: z=0
		var rect:=Rect2(choice.x,ground+z-choice.size.y,choice.size.x,choice.size.y)
		var solid:=Art.solid_rect(choice.id,choice.face)
		solid.position+=rect.position
		result.append({"box":rect,"body":solid,"source":choice.source})
		previous=rect.end.x
	return result
