extends "res://tests/sprites_check.gd"
## Sample the support elbow, lining and hip directly. A connected outline
## alone would not find these interior holes in the old poses.
func _run()->void:
	var least:=999
	for angle in range(0,91,5):
		for f in 12:
			for palette in 3:
				var pose:={"aim":Vector2.from_angle(deg_to_rad(angle))}
				var hikari:=_sample(1,"idle",f,pose,palette)
				var pivot:=Actors.BASE-FOOT
				var rows:=[Rect2i(46,48,7,11),Rect2i(53,60,11,4)]
				for box in rows:
					var solid:=true
					for y in range(box.position.y,box.end.y):
						for x in range(box.position.x,box.end.x):
							if hikari.get_pixelv(pivot+Vector2i(x,y)).a<.9:
								solid=false
								break
					_check(solid,"interior seam "+str([angle,f,palette,box.position]))
				if angle<40: continue
				for weapon in 2:
					pose.slot=weapon
					var brad:=_sample(0,"idle",f,pose,palette)
					var mass:=0
					for y in range(42,57):
						for x in range(76,86):
							if brad.get_pixelv(pivot+Vector2i(x,y)).a>.9: mass+=1
					least=mini(least,mass)
					_check(mass>=34,"arm support "+str([angle,f,palette,weapon,mass]))
	for line in _failures.slice(0,5): push_error(line)
	print("SEAM QA ",_drawn," frames min_arm=",least," failures=",_failures.size())
	quit(int(not _failures.is_empty()))

