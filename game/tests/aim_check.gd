extends "res://tests/continuity_check.gd"
const Held=preload("res://scripts/held_gear.gd")
const Mods=preload("res://scripts/attachments.gd")
var max_arm:=0.
var max_step:=0.
func run():
	var kit:=[[2,6,9,10,13],[15,17,18,21],[],[],[]]
	for weapon in 2:
		for low in [false,true]:
			for active in [false,true]:
				var previous:=Vector2i.ZERO
				for step in range(-18,19):
					var angle:=step*PI/36.
					var grip:=Held.wrist(weapon,angle,low,float(active),6 if active else 0,kit[weapon])
					var start:=Vector2i(6,-53) if not low else Vector2i(12,-39 if active else -32)
					var dest:=Vector2i((grip+Vector2(-3 if weapon else 14,2 if weapon else -1).rotated(angle)).round())
					var joint:=Held.elbow(start,dest,false,angle)
					max_arm=maxf(max_arm,maxf(Vector2(joint-start).length(),Vector2(joint-dest).length()))
					if step> -18: max_step=maxf(max_step,Vector2(joint-previous).length())
					previous=joint
					for facing in [-1,1]:
						for motion in ["idle","run","attack" if not weapon else "alt"]:
							var p:=A._pose("brad",motion,0.,{"crouch":low,"peek":active and low,"precision":active,"slot":weapon,"aim":Vector2.from_angle(angle)*Vector2(facing,1),"sockets":kit})
							p.left_row=facing<0
							var actor:=A.new()
							var im:=actor.paint("brad",p.state,0,0,2 if motion=="run" else -1,p)
							var mask:=BitMap.new()
							mask.create_from_image_alpha(im)
							var tip:=Vector2i(actor.nozzle.round())+A.BASE
							var tip_area:=Rect2i(tip-Vector2i(4,4),Vector2i(9,9))
							var solid:=im.get_region(tip_area).get_used_rect().has_area()
							var detached:=outside(mask)
							if detached!=0 or not solid or im.get_used_rect().end.y>=A.SIZE.y:
								failures+=1
								if failures<=6: push_error("pose %s"%str([weapon,low,active,step,facing,motion,detached,solid,tip]))
							frames+=1
	if max_arm>19.0 or max_step>5.:
		failures+=1
		push_error("unstable arm")
	print("AIM QA frames=",frames," support segment=",max_arm," step=",max_step," failures=",failures)
	quit(int(failures>0))
