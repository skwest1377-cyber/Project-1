extends RefCounted
## One pose graph for both heroes. Skin, clothing, ribbons, armor and boots
## are cut from field.png, including during attacks and while looking up/down.
const Parts = preload("res://scripts/hero_parts.gd")
const Held = preload("res://scripts/held_gear.gd")
const CELL = Parts.CELL
const PIVOT = Parts.PIVOT
const INK = Parts.INK
const CAPE_INK = 0x180f2a
const STEP = TAU/72.0
var a
var target:Image
var rig:Dictionary
var base:Dictionary
var h:int
var state:int
var origin:Vector2i
var torso:Vector2i
var motion:Vector2i
var frame:int
var action:String
var blade:bool
var slot:int
var pitch:float
var air:int
var stride:int
var step:float
var phase:float
var arc:float
var progress:float
var throat:Vector2i
var shoulder:Vector2i
var skin:Array
var mood:String
var free:bool
var gait:Vector2i
var quarter:int
var braced:bool
var lean:=0.

static func blinking(kind:String,time:float)->bool:
	var opened:=2.410 if kind=="hikari" else 3.150
	var closed:=0.115 if kind=="hikari" else 0.105
	return fposmod(time,opened+closed)>=opened

func paint(actor, kind:String, act:String, f:int, palette:int, run_frame:int, p:Dictionary)->void:
	a=actor
	target=a.img
	h=int(kind=="hikari")
	action=act
	frame=f
	origin=a.BASE-PIVOT
	slot=p.get("slot",3 if h else 0)
	pitch=clampf(p.get("aim",0)*STEP,-PI/2,PI/2)
	gait=p.get("gait",Vector2i.ZERO)
	quarter=signi(p.get("aim",0)) if absi(p.get("aim",0))>=5 else 0
	blade=slot==4 or slot==2
	mood=p.get("emotion","idle")
	free=act in ["vault","revive","pickup","swap"]
	air=p.get("air",0)
	stride=run_frame if run_frame>=0 else (f if act in ["run","crouchwalk"] else -1)
	phase=TAU*f/12.0
	step=TAU*stride/12.0 if stride>=0 else phase
	progress=clampf(float(f)/(15.0 if act=="vault" else 11.0),0,1)
	arc=sin(PI*progress)
	state=Parts.STAND
	if act in ["vault","jump"] or air>0:
		state=Parts.AIR
	elif act in ["crouch","crouchwalk","peek","revive","dodge"] or p.get("low",false):
		state=Parts.LOW
	elif stride>=0:
		state=Parts.RUN
	if act=="down": state=Parts.STAND
	# A backpedal and a depth strafe need a vertical spine over the pelvis.
	# Keep the forward-leaning sprint key for forward and diagonal advances.
	braced=state==Parts.RUN and gait!=Vector2i.ZERO and gait.x<=0
	if braced: state=Parts.STAND
	skin=Parts.shades(h,palette)
	var blink:=bool(p.get("blink",false)) or mood in ["hit","down"] or act=="blink"
	base=Parts.parts(h,Parts.STAND,palette)
	rig=Parts.parts(h,state,palette,blink)
	throat=Parts.NECK[h][state]
	shoulder=Parts.SHOULDER[h][state]
	if state!=Parts.AIR:
		if stride>=0: shoulder.x+=gait.y
		shoulder+=Vector2i(quarter*2,-absi(quarter))
	if not h and not blade and not free and act in ["idle","run","jump","crouch","crouchwalk","peek","attack","alt"]:
		lean=sin(pitch)
		shoulder.x+=roundi(lean*1.5)+roundi(maxf(-lean,0)*2.5)
		shoulder.y+=roundi(lean*2.)-int(p.get("precision",false))
	motion=_travel(p)
	torso=origin+motion
	a.origin(torso.x-a.BASE.x,torso.y-a.BASE.y)
	if h: _cloth()
	_lower()
	if free: _stow(p)
	elif not h: _scout(p,true)
	# Fill the small gaps behind moving seams. These patches are covered in
	# the neutral pose and use the palette of the selected clothing.
	_bridges()
	Parts.blit(target,rig.body,torso)
	if h:
		_chest(p.get("cloth",0))
	else:
		_carrier()
	_yoke()
	_face()
	if free:
		_reach(p)
	elif h:
		_knight(p)
	else:
		_scout(p)
	Parts.clean_edges(target)

func _travel(p:Dictionary)->Vector2i:
	var d:=Vector2i.ZERO
	if braced:
		d=Vector2i(gait.x*2+roundi(gait.y*sin(step)),3+roundi(sin(2*step))+gait.y)
	elif state==Parts.RUN:
		d.y=roundi(1.35*sin(step*2.0))
		d.x=-4 if gait.x<0 else (-2 if gait.y!=0 else 0)
		if gait.y!=0:
			d+=Vector2i(roundi(sin(step)*1.4),gait.y)
	elif state==Parts.LOW:
		if stride>=0: d.y=-5+roundi(1.45*sin(step*2))
		var rise:int=p.get("rise",6 if p.get("peek",false) else 0)
		d+=Vector2i(roundi(rise*0.5),-rise if stride<0 else -roundi(rise*.5))
		if not h:
			# The pelvis rises just 2-3 px. Straightening the spine and
			# lifting the stock account for the remaining height.
			var lift:int=[0,1,2,3,5,6,6][clampi(rise,0,6)]
			d=Vector2i(roundi(lift*.35),-lift) if stride<0 else Vector2i(gait.x,-5+roundi(sin(step*2))-roundi(lift*.33))
	elif state==Parts.AIR:
		d.y=clampi(roundi((air-4)*0.4),-1,2)
	elif action=="idle":
		d.y=-roundi(0.5-0.5*cos(phase))
	if p.get("precision",false) and not (state==Parts.LOW and not h): d+=Vector2i(1,-1)
	if not h and not blade:
		d.x+=roundi(lean*2.7)
		d.y+=roundi(lean*1.5)
	elif state!=Parts.LOW: d.x+=quarter
	match action:
		"attack","alt","melee":
			if h or blade: d+=Vector2i(roundi(4*arc),roundi(2*arc))
			else:
				var shove:=maxi(0,2-frame)
				d+=Vector2i((-Vector2.from_angle(pitch)*shove).round())
		"switch","swap": d+=Vector2i(-roundi(2*arc),roundi(2*arc))
		"revive": d+=Vector2i(4,roundi(sin(phase)))
		"pickup": d+=Vector2i(roundi(5*arc),roundi(11*arc))
		"dodge": d+=Vector2i(4,-roundi(3*arc))
		"vault": d=Vector2i(roundi(8*arc),roundi(7*arc))
		"land": d=Vector2i(roundi(3*arc),roundi(7*arc))
		"guard": d+=Vector2i(-1,2)
		"hurt": d+=Vector2i(-3,2)
	return d


func _bridges()->void:
	# Anatomy under the neck, sleeve cap and belt. The shadow layer sits
	# behind the imported drawing, never over an exposed waist or shoulder.
	var collar:=throat+Vector2i(0,3)
	a.orb(INK,collar.x,collar.y,6,6)
	a.orb(0x452531,collar.x,collar.y-1,5,5)
	a.orb(skin[0],shoulder.x+3,shoulder.y+3,6,6)
	if h:
		match state:
			Parts.STAND:
				a.p(INK,[52,38,68,36,69,47,67,52,71,62,54,64,50,56])
				a.p(skin[1],[53,42,64,37,68,44,65,51,67,60,52,61])
			Parts.LOW:
				a.p(INK,[53,61,62,55,70,55,70,66,66,73,69,77,55,80,47,77])
				a.p(skin[1],[55,60,68,59,68,67,62,72,64,76,53,79,49,76])
			Parts.RUN:
				a.p(INK,[47,60,57,42,71,39,72,51,66,59,69,65,50,68])
				a.p(skin[1],[49,60,58,44,70,43,65,56,65,64,51,66])
			Parts.AIR:
				a.p(INK,[47,55,52,36,62,31,69,37,62,50,66,58,56,62])
				a.p(skin[1],[49,52,54,39,61,33,67,39,60,49,63,57,56,59])
	else:
		var waist:=_waist()
		a.rod(shoulder+Vector2i(6,0),waist,13,skin[0],skin[1],0)
		if state==Parts.LOW:
			a.p(INK,[48,65,60,54,66,53,69,57,65,69,60,73,48,74,46,71])
			a.p(skin[1],[49,65,61,54,67,56,64,66,59,71,48,72])
		else:
			a.orb(skin[0],shoulder.x+8,shoulder.y+5,7,7)

func _waist()->Vector2i:
	return [Vector2i(58,54),Vector2i(59,59),Vector2i(57,47),Vector2i(56,70)][state]

func _carrier()->void:
	# Complete the occluded plate carrier with sloped reinforced seams,
	# individual webbing loops, magazine flaps and the source hip pouch.
	var belt:=_waist()
	var x:=belt.x
	var y:=belt.y
	var slant:int=[1,4,1,4][state]+roundi(lean*2.)
	var edge:=x+10+slant
	a.p(INK,[x-9,y-3,x-6+slant,y-16,x+7+slant,y-18,edge,y-15,edge,y-6,x+8,y+2,x+2,y+4,x-7,y+2])
	a.p(skin[1],[x-8,y-4,x-6+slant,y-15,x+6+slant,y-17,edge-1,y-14,edge-1,y-6,x+7,y+1,x,y+3,x-6,y+1])
	for i in 3:
		var v:=y-14+i*3
		var u:=x-4+slant-roundi(i*.65)
		a.line(skin[0],u,v,u+12,v-1,2)
		a.line(skin[2],u,v-1,u+12,v-2)
		for n in 3: a.box(skin[3] if n!=2 else skin[2],u+n*4,v-1,3)
	for i in 3:
		var u:=x-5+i*5
		var v:=y-9-int(i==2)
		a.p(INK,[u-1,v+2,u+1,v,u+5,v-1,u+5,v+5,u+3,v+7,u-1,v+7])
		a.p(skin[2],[u,v+2,u+1,v+1,u+4,v,u+4,v+5,u+3,v+6,u,v+6])
		a.box(skin[3],u+1,v+1,3)
		a.box(skin[4],u+1,v+1,1)
		a.box(skin[0],u,v+3,4)
		a.box(skin[1],u+1,v+4,2,2)
	a.line(INK,x-9,y-1,x+8,y,3)
	a.line(skin[1],x-9,y-1,x+8,y)
	a.box(skin[3],x+2,y-1,4,2)
	a.box(skin[0],x+3,y,2)
	if state!=Parts.AIR:
		var spot:=Vector2i(x-8,y+3)
		if state==Parts.LOW: spot+=Vector2i(-1,1+clampi(roundi(-motion.y*.52),0,4) if stride<0 else 1)
		Parts.blit(target,base.pouch,torso+spot-Vector2i(50,59))

func _cloth()->void:
	# Inner mantle spans the neck-to-hem cut. The hair and outer fold are
	# still free to turn above it, including at the steepest downward pitch.
	if state==Parts.STAND:
		a.p(INK,[48,28,56,30,62,41,57,57,50,72,38,79,33,70,39,55,44,45])
		a.p(skin[0],[49,29,55,31,60,44,55,59,48,71,38,77,34,69,40,54,45,43])
		a.p(skin[1],[50,32,55,35,51,54,43,67,37,72,45,47])
		a.line(skin[2],50,37,43,57,2)
		a.line(skin[3],49,43,46,53)
		a.line(skin[0],54,38,48,62,2)
		a.p(skin[0],[40,53,53,49,59,61,56,69,44,78,39,74])
		a.p(skin[1],[45,56,55,56,52,67,42,73])
		# Shadows behind the skirt overlap the two proximal thighs.
		a.p(INK,[48,56,69,56,72,68,65,68,60,66,53,69,47,68])
		a.p(0xaa5e52,[53,59,66,59,69,66,64,65,61,63,53,67])
	elif state==Parts.RUN:
		a.p(skin[0],[47,41,60,39,57,59,43,59,33,55,36,49])
	elif state==Parts.LOW:
		a.p(skin[0],[43,61,58,58,55,75,42,78,37,70])
	else:
		a.p(skin[0],[42,35,56,37,53,54,40,55,33,48])
	var pivot:=Vector2i(shoulder.x,shoulder.y+5)
	var swing:=sin(step)*0.045
	if state==Parts.RUN: swing=sin(step)*0.085
	if braced: swing=sin(step)*.088+gait.y*.068
	if state==Parts.AIR: swing=0.025*(air-4)
	if action=="vault": swing=0.24*arc
	if action=="dodge": swing=0.19*arc
	if action in ["attack","alt"]: swing=arc*0.12
	var drift:=Vector2i(-gait.x, -1 if gait.y>0 else 1) if stride>=0 else Vector2i.ZERO
	Parts.turn(target,rig.cape,pivot,torso+pivot+drift,snappedf(swing,.055))

func _chest(lift:int)->void:
	# One plate over an underlayer. Never print a second copy of the trim.
	Parts.blit(target,rig.bib,torso+Vector2i(0,clampi(lift,-2,2)))

func _face()->void:
	var tilt:=pitch*0.19
	match action:
		"inspect": tilt=0.18*arc
		"hurt": tilt=-0.16
		"down": tilt=0.08
		"pickup","revive": tilt+=0.18
		"land": tilt+=arc*0.14
		"vault": tilt+=0.27*arc
		"dodge": tilt+=0.12
	if mood=="victory": tilt-=0.09
	if mood=="lowHP": tilt+=0.07
	# Hold the face as a rigid cluster and translate the hair root with it.
	tilt=snappedf(tilt*.82,.065)
	var joint:=torso+throat+Vector2i(-absi(quarter),quarter)
	if h:
		# Rotate knot and head about the same neck pivot. The ponytail
		# settles around the knot, so only its loose end travels further.
		var knot:=throat+Vector2i(-10,-14)
		var point:=joint+Vector2i(Vector2(knot-throat).rotated(tilt).round())
		var bounce:=sin(step)*0.035
		if state==Parts.RUN or braced: bounce=sin(step)*0.074
		if state==Parts.AIR: bounce=(air-4)*0.018
		if action=="vault": bounce=0.12*arc
		Parts.turn(target,rig.hair,knot,point+Vector2i(roundi(bounce*14),roundi(bounce*19)),snappedf(tilt*.70+bounce*.50,.065))
	Parts.turn(target,rig.head,throat,joint,tilt)
	var expression:Vector2i=joint+Vector2i(Vector2(Parts.MOUTH[h][state]-throat).rotated(tilt).round())
	var mx:int=expression.x-torso.x
	var my:int=expression.y-torso.y
	if mood=="attack" or (mood=="talk" and frame%4!=0):
		a.box(0x713c40,mx-1,my,3)
		a.box(0x9e584d,mx,my+1,2)
	elif mood=="victory":
		a.line(0x713c40,mx-2,my,mx+1,my-1)
		a.box(0xffdbbd,mx-1,my-1,2)
	elif mood=="lowHP":
		a.box(0x713c40,mx-1,my+1,2)
	elif mood=="focus" and action!="run":
		a.line(0x36202e,mx-5,my-7,mx-2,my-6)

# The opposite leg uses the same twelve-key stride half a cycle later.
# Each channel specifies knee, ankle and toe rotation in source pixels.
const KNEES := [Vector2i(73,69),Vector2i(72,69),Vector2i(69,69),Vector2i(64,71),
	Vector2i(58,71),Vector2i(54,71),Vector2i(51,70),Vector2i(49,70),
	Vector2i(55,70),Vector2i(63,69),Vector2i(70,65),Vector2i(74,66)]
const ANKLES := [Vector2i(80,84),Vector2i(76,85),Vector2i(68,85),Vector2i(57,85),
	Vector2i(49,82),Vector2i(43,77),Vector2i(38,70),Vector2i(39,68),
	Vector2i(42,68),Vector2i(50,74),Vector2i(62,76),Vector2i(74,79)]
const TOE := [-0.42,0.0,0.0,0.0,0.23,0.74,1.38,1.53,1.32,0.83,0.38,-0.19]


# In the crouched walk the front boot bears weight for six frames while
# the other foot swings forward under the pelvis. Knees step independently.
const LOW_KNEES := [Vector2i(74,68),Vector2i(72,68),Vector2i(70,69),Vector2i(67,70),
	Vector2i(63,71),Vector2i(59,72),Vector2i(56,75),Vector2i(57,76),
	Vector2i(61,73),Vector2i(66,70),Vector2i(72,67),Vector2i(75,66)]
const LOW_ANKLES := [Vector2i(73,85),Vector2i(68,85),Vector2i(63,85),Vector2i(58,85),
	Vector2i(53,85),Vector2i(48,85),Vector2i(43,84),Vector2i(42,82),
	Vector2i(47,80),Vector2i(55,79),Vector2i(64,81),Vector2i(71,83)]
const LOW_TOE := [0.0,0.0,0.0,0.0,0.0,0.0,.28,.5,.34,.12,-.16,-.21]

func _leg(hip:Vector2i,knee:Vector2i,foot:Vector2i,angle:float,front:bool)->void:
	var thigh1:=Vector2i(56,62) if h else Vector2i(68,60)
	var thigh2:=Vector2i(53,70) if h else Vector2i(71,69)
	var dark:int=0x53394b if h else skin[0]
	var mid:int=0xbb7867 if h else skin[1]
	a.rod(hip,knee,6 if h else 7,dark,mid,0)
	a.rod(knee,foot,4 if h else 6,0x372b49 if h else skin[0],0xa492b5 if h else skin[1],0)
	var boot:Dictionary=base if front else base.far
	Parts.fit(target,boot.thigh,thigh1,thigh2,origin+hip,origin+knee)
	Parts.fit(target,boot.shin,Vector2i(70,70),Vector2i(71,82),origin+knee,origin+foot)
	var tilt:=Vector2(foot-knee).angle()-PI*.5
	Parts.turn(target,boot.knee,Vector2i(52,71),origin+knee,snappedf(tilt*.36,.16))
	if gait.x!=0 or gait.y==0:
		Parts.turn(target,boot.foot,Vector2i(71,85),origin+foot,snappedf(angle,.12))
	if h:
		a.line(0xb26142,knee.x-2,knee.y-1,knee.x+2,knee.y-2)
		a.box(0xffce78,knee.x,knee.y-2,2)
	elif front:
		a.line(skin[0],knee.x-3,knee.y+3,knee.x+2,knee.y+4)

# Three linked shapes, all at native pixel density. The front kneepad, rear
# knee and boots never move. The hip slides above the folded rear thigh and
# the carrier can travel independently of the pelvis.
func _kneel()->void:
	Parts.blit(target,rig.legs,origin)
	a.origin(-PIVOT.x,-PIVOT.y)
	var x:=clampi(motion.x,-2,2)
	var lift:=clampi(roundi(-motion.y*.38),0,3)
	var hip:=Vector2i(55+x,72-lift)
	var u:=hip.x
	var v:=hip.y
	var belt:=Vector2i(56,70)+motion
	# Waist under the plate. This is a hidden continuation, not a dark band.
	a.rod(belt,hip,14,INK,skin[1],0)
	a.p(INK,[u-7,v-6,u+8,v-7,74,67,78,71,75,77,u+4,v+8,u-6,v+7,45,80])
	a.p(skin[1],[u-6,v-5,u+7,v-6,74,68,76,72,73,76,u+3,v+7,u-5,v+6,46,80])
	# Top plane of the raised thigh and the diagonal fabric folds.
	a.p(skin[2],[u+1,v-3,69,68,74,68,74,73,u+7,v+3,u+2,v+3])
	a.p(skin[0],[u+2,v+5,67,74,65,77,57,v+7])
	a.line(skin[0],69,70,67,74,2)
	a.line(skin[1],67,69,65,72)
	a.line(skin[3],69,68,73,68)
	a.box(skin[1],71,71,3,2)
	a.box(skin[3],70,72,2)
	a.box(skin[1],71,74,1,2)
	# Padded knee strap, trousers and side pocket, with the boot unmodified.
	a.line(INK,74,69,73,75,2)
	a.line(skin[2],75,69,74,74)
	a.p(INK,[u-6,v-2,u+4,v-2,u+7,v+3,54,82,47,81])
	a.p(skin[2],[u-5,v-1,u+3,v-1,u+5,v+3,54,81,48,80])
	a.line(skin[1],u+3,v+1,53,80,2)
	a.line(skin[3],u-4,v+2,49,79)
	a.line(skin[0],u-5,v+1,u+1,v+2,2)
	a.line(skin[3],u-4,v,u,v+1)
	a.box(skin[1],u-4,v+4,3,2)
	a.box(skin[0],u-2,v+5,3)
	a.origin(torso.x-a.BASE.x,torso.y-a.BASE.y)

# Near and far strides use different tracks for the two feet. An incoming
# toe has a toe cap, an outgoing one a spur/heel and a darker outsole.
func _end_boot(foot:Vector2i,incoming:bool,near:bool)->void:
	var x:=foot.x
	var y:=foot.y
	var rim:int=0x362845 if h else skin[0]
	var top:int=0xd8cfea if h else skin[2]
	var accent:int=0xffcb77 if h else skin[3]
	var w:=3 if h else 4
	var leather:int=0x645685 if h else skin[1]
	var shine:int=top if near else leather
	var toe:=x+(2 if incoming else 1)
	a.p(INK,[x-w,y-4,x+w-1,y-4,x+w,y,toe+w,y+2,toe+w-1,y+5,x-w+1,y+5,x-w,y+2])
	a.p(rim,[x-w+1,y-3,x+w-2,y-4,x+w-1,y,toe+w-1,y+2,toe+w-2,y+4,x-w+2,y+4])
	a.line(leather,x-w+1,y-3,x+w-2,y-4,2)
	a.box(shine,x-2,y-3,3)
	a.box(accent if near else top,x+1,y-4)
	if incoming:
		a.line(shine,x-1,y+1,toe+1,y+1,2)
		a.box(leather,toe-w+1,y+2,w*2-2)
		a.box(accent if near else top,toe,y,2)
		a.line(INK,x-w+1,y+3,toe+w-2,y+3)
		a.box(leather,x-2,y-1,3)
	else:
		a.line(INK,x-w+1,y,x+w-1,y-1)
		a.line(shine,x-w+2,y+1,x,y)
		a.box(leather,x+w-2,y+1,2,2)
		a.box(INK,x-1,y+3,4)
		if h: a.line(accent,x-1,y-1,x+1,y+1)
		else: a.box(top,x-1,y-1,2)


func _stride_leg(index:int,hips:Vector2i,low:bool)->void:
	var n:=posmod(stride+index*6,12)
	var foot:Vector2i=LOW_ANKLES[n] if low else ANKLES[n]
	var knee:Vector2i=LOW_KNEES[n] if low else KNEES[n]
	var angle:float=LOW_TOE[n] if low else TOE[n]
	var side:=1 if index==1 else -1
	var hip:=hips+Vector2i(4*side,0)
	var front:=index==0
	# Reverse the contact stroke for a backpedal, keeping the knee forward.
	if gait.x<0:
		foot.x=60+roundi((60-foot.x)*.76)
		knee.x=hips.x+(9 if low else 6)+roundi((foot.x-60)*.41)
		foot.y=roundi(lerpf(85,foot.y,.44))
		knee.y-=1 if n>=7 else 0
		angle=-angle*.38
	if gait.y!=0:
		var track:float=(LOW_ANKLES[n].x-58)/15.0 if low else (ANKLES[n].x-59)/21.0
		var z:=track*gait.y
		var straight:=gait.x==0
		var spread:=8 if straight else 3
		var plant:=roundi(z*1.65)
		var step_x:=roundi((foot.x-60)*(.0 if straight else .68))
		hip.x=hips.x+side*(5 if straight else 3)
		foot.x=60+spread*side+step_x+roundi(z*side*1.5)
		foot.y=roundi(lerpf(85,foot.y,.41 if straight else .61))+plant
		knee.x=hips.x+spread*side+(3 if low else 1)+roundi(step_x*.49+z*side*2.0)
		knee.y+=plant-1
		if low: knee.y+=1
		angle=0.0 if straight else angle*.63
		front=z>0.0 if absf(z)>.12 else index==0
	_leg(hip,knee,foot,angle,front)
	if gait.x==0 and gait.y!=0:
		_end_boot(foot,gait.y>0,front)

# A quarter turn toward or away from the viewer changes the near shoulder,
# the visible edge of the carrier / pauldron, and the far side of the neck.
func _yoke()->void:
	if state==Parts.AIR: return
	var view_side:=quarter if quarter!=0 else gait.y
	if view_side==0: return
	var x:=shoulder.x
	var y:=shoulder.y
	if h:
		a.p(INK,[x-6,y+1,x-3,y-4,x+3,y-5,x+7,y,x+5,y+5,x-4,y+4])
		a.p(0x9994b5,[x-5,y+1,x-2,y-3,x+3,y-4,x+6,y+1,x+2,y+4,x-4,y+3])
		a.line(0xfff5ee,x-3,y-1,x+2,y-3,2)
		a.line(0xe39b58,x-4,y+2,x+4,y+3)
		if view_side<0:
			a.line(0x362454,x-3,y+4,x-7,y+11,3)
			a.line(0xf4bd6b,x-4,y+4,x-8,y+10)
	else:
		if view_side<0:
			a.line(skin[0],x-1,y-3,x+2,y+4,3)
			a.line(skin[2],x,y-3,x+3,y+3)
		else:
			a.line(skin[0],x-1,y-4,x+4,y+7,4)
			a.line(skin[2],x,y-4,x+5,y+7,2)
			a.box(skin[3],x+3,y+2,2,2)

func _lower()->void:
	var low:=state==Parts.LOW
	var origin_x:int=origin.x-a.BASE.x
	var origin_y:int=origin.y-a.BASE.y
	if braced or (state==Parts.RUN and (gait!=Vector2i.ZERO or stride%12!=0)) or (low and stride>=0):
		a.origin(origin_x,origin_y)
		var hips:=Vector2i(57,73) if low else (Vector2i(60,58) if braced else Vector2i(61,62))
		hips+=Vector2i(clampi(motion.x,-2,3),clampi(motion.y,-6,2)) if low else Vector2i(clampi(motion.x,-2,3),motion.y)
		var near_first:=gait.y!=0 and gait.y*cos(step+.27)<0
		for i in ([0,1] if near_first else [1,0]): _stride_leg(i,hips,low)
		a.origin(torso.x-a.BASE.x,torso.y-a.BASE.y)
	elif state==Parts.AIR:
		var bend:float=(air-4)*0.034 if air else 0.0
		if action=="vault": bend=0.56*arc
		var hip:=Vector2i(58,55)
		Parts.turn(target,rig.left,hip,origin+hip,bend)
		Parts.turn(target,rig.right,hip,origin+hip,-bend)
	elif low:
		if h: Parts.planted(target,rig.legs,origin,motion,75)
		else: _kneel()
	elif h:
		# Let the thigh roots follow the moving skirt seam. Keep boots locked.
		Parts.planted(target,rig.legs,origin,Vector2i(clampi(motion.x,-2,2),clampi(motion.y,-2,4)),64)
	else:
		Parts.blit(target,rig.legs,origin)

func _glove(grip:Vector2i)->void:
	var col:int=0x221a30 if h else 0x312736
	a.orb(INK,grip.x,grip.y,3,3)
	a.orb(col,grip.x,grip.y,3,2)
	Parts.blit(target,base.glove,torso+grip-(Vector2i(74,58) if h else Vector2i(60,50)))


func _upper_arm(start:Vector2i,joint:Vector2i)->void:
	a.rod(start,joint,6,skin[0],skin[1],0)
	Parts.fit(target,base.sleeve,Vector2i(49,37),Vector2i(45,48),torso+start,torso+joint)

func _lower_arm(start:Vector2i,hand:Vector2i,near:bool)->void:
	var wrist:=Vector2i(Vector2(start).lerp(hand,0.68).round())
	if h:
		a.rod(start,hand,5,0x584762,0xbbadc8,0xeee8f2)
		Parts.fit(target,base.cuff,Vector2i(52,48),Vector2i(48,54),torso+start,torso+wrist)
		a.line(0xa65d46,wrist.x-1,wrist.y+1,wrist.x+1,wrist.y-1,2)
	else:
		a.rod(start,wrist,5,skin[0],skin[1],0)
		Parts.fit(target,base.cuff,Vector2i(45,49),Vector2i(55,49),torso+start,torso+wrist)
		var span:=Vector2(hand-start)
		if span.length_squared()>49:
			var band:=Vector2i((span.normalized().orthogonal()*2.5).round())
			var at:=wrist+Vector2i(span.normalized().round())
			a.line(INK,at.x-band.x,at.y-band.y,at.x+band.x,at.y+band.y,3)
			a.line(skin[2],at.x-band.x,at.y-band.y,at.x+band.x,at.y+band.y)
		a.rod(wrist,hand,5,0x211a2a,0x443842,0x594b51 if near else 0)

func _stow(p:Dictionary)->void:
	if h:
		if slot==3:
			Parts.turn(target,base.sword,Vector2i(74,58),torso+shoulder+Vector2i(-6,2),1.95 if state==Parts.LOW else 1.19)
		else:
			a.blade(shoulder.x-5,shoulder.y+8,1.95,21,true)
	else:
		var mount:=shoulder+Vector2i(-4,4 if slot==0 else 10)
		Held.stamp(target,torso+mount,slot,1.89,p.get("left_row",false),false,p.get("mods",[]))

func _reach(p:Dictionary)->void:
	for near in [false,true]:
		var offset:=1 if near else -1
		var start:=shoulder if near else throat+Vector2i(6,7)
		var goal:=start+Vector2i(8+offset*4,18)
		match action:
			"vault":
				var u:=progress
				var edge:=float(p.get("reach",76))*(1-u)-37
				var box:=Vector2(edge+offset*6,-42.0+96*u*(1-u))+Vector2(PIVOT-motion)
				var release:=clampf((u-(0.49 if near else 0.66))/0.23,0,1)
				var anchor:=Vector2(69 if near else 76,51).lerp(box,clampf((u-0.02)/0.18,0,1))
				anchor=anchor.lerp(Vector2(43 if near else 80,48),release)
				anchor.y-=sin(PI*release)*7
				goal=Vector2i(anchor.round())
			"swap": goal=Vector2i(64-offset*10,50-roundi((21 if near else 7)*arc))
			"pickup": goal=Vector2i(67-offset*5,47+roundi(19*arc))
			"revive": goal=Vector2i(69-offset*5,80-roundi(cos(phase)*3))
		var joint:=Vector2i(Vector2(start).lerp(goal,0.52).round())+Vector2i(-3,3)
		if h: a.rod(start,joint,7,skin[0],skin[1],skin[2])
		else: _upper_arm(start,joint)
		_lower_arm(joint,goal,near)
		if h and near:
			var turn:=Vector2(goal-start).angle()-(1.97 if h else 1.58)
			Parts.turn(target,rig.sleeve,shoulder,torso+shoulder,turn*0.9)
		_glove(goal)

func _knight(p:Dictionary)->void:
	var short:=slot==4
	var hand:Vector2i=Parts.GRIP[state]
	var tilt:float=[0.57,0.49,-0.76,0.0][state]+pitch*0.46
	var near:=0.0
	var hidden:=false
	var strike:=action in ["attack","melee","alt"]
	if strike:
		var swing:=sin(PI*pow(progress,0.68))
		var q:=clampf(frame/7.0,0,1)
		var release:=smoothstep(7.0,11.0,float(frame))
		var raised:=0.0
		var forward:=0.0
		if p.get("parry",false):
			raised=14*swing
			forward=10*swing
			tilt=0.74-1.93*q
		elif short:
			raised=9*swing
			forward=14*swing
			tilt=0.2-0.3*swing
		elif p.get("combo",0)==2:
			raised=18*q
			forward=6*swing
			tilt=0.88-1.91*q
		elif p.get("combo",0)>=3:
			raised=13*swing
			forward=12*swing
			tilt=-1.21+1.38*swing
		else:
			raised=19-13*q
			forward=9*swing
			tilt=-0.97+1.87*q
		var contact:=throat+Vector2i(11+roundi(forward),21-roundi(raised))
		hand=Vector2i(Vector2(contact).lerp(hand,release).round())
		tilt=lerpf(tilt,0.57,release)+pitch*0.39
		near=0.42*swing
	elif action=="guard":
		hand=throat+Vector2i(18,7)
		tilt=-1.44
		near=-0.92
		if p.get("parry",false):
			hand+=Vector2i(4,-4)
			tilt=-1.0+sin(phase)*0.17
			for i in 4: a.star(hand.x+8+i*4,hand.y-5-i*5,0x82fdfa)
	elif action=="switch":
		var t:=smoothstep(0.0,5.0,float(mini(frame,11-frame)))
		hand=Vector2i(Vector2(hand).lerp(Vector2(shoulder.x-4,shoulder.y+15),t).round())
		tilt=lerpf(tilt,-2.85,t)
		near=t*0.4
		hidden=frame in [5,6]
	elif action=="inspect":
		tilt=lerpf(tilt,-1.0,arc)
		hand.y-=roundi(10*arc)
		near=-arc*0.4
	elif action=="dodge":
		near=0.32
		tilt=2.98
	elif stride>=0:
		near=sin(step)*0.18
	elif action=="hurt":
		near=0.25
		tilt=1.0
	# The original hand, cuff and sword are already aligned at the default
	# angle. They form a movable far arm layer for all four key poses.
	if not short and not strike and action not in ["switch","guard","inspect","dodge","hurt"]:
		var joint:Vector2i=[Vector2i(70,49),Vector2i(71,55),Vector2i(70,38),Vector2i(70,63)][state]
		var delta:=pitch*0.46
		var limit:=asin(clampf((88.0-motion.y-joint.y)/[46.0,43.0,44.0,40.0][state],0,1))
		delta=minf(delta,limit-(tilt-delta))
		Parts.turn(target,rig.prop,joint,torso+joint,delta)
	else:
		var start:=throat+Vector2i(6-quarter*2,8+quarter)
		var elbow:=Vector2i(Vector2(start).lerp(hand,0.43).round())+Vector2i(1,2)
		a.rod(start,elbow,4,0x20152c,0x887492,0xbbadc8)
		_lower_arm(elbow,hand,false)
		if not hidden:
			var cap:=asin(clampf((89.0-motion.y-hand.y)/(21.0 if short else 37.0),0,1))
			if tilt>cap and tilt<PI-cap: tilt=cap if tilt<PI/2 else PI-cap
			if short: a.blade(hand.x,hand.y,tilt,21,true)
			else: Parts.turn(target,base.sword,Vector2i(74,58),torso+hand,tilt-0.57)
		_glove(hand)
	Parts.turn(target,rig.sleeve,Parts.SHOULDER[h][state],torso+shoulder,snappedf(near,.09))
	if state==Parts.LOW:
		var end:=Vector2i(Vector2(Vector2i(51,77)-shoulder).rotated(near).round())
		Parts.turn(target,base.hand,Vector2i(48,57),torso+shoulder+end,near)


func _scout(p:Dictionary,behind:=false)->void:
	var side:=slot==1
	var pivot:Vector2i=Parts.ELBOW[state]
	var tilt:=pitch
	var hidden:=false
	var kick:=0.0
	var reload_pose:=action=="reload"
	if action in ["attack","alt"]:
		kick=maxf(0,1-frame/5.0) if side else float([1.0,0.65,0.28,0.0][mini(3,frame)])
		tilt-=kick*(0.17 if side else 0.075)
	elif reload_pose or action=="inspect": tilt=-0.55*arc
	elif action=="dodge": tilt=0.48
	elif action in ["down","hurt"]: tilt=0.28
	elif action=="jump": tilt-=0.42
	var firing:=action in ["attack","alt"] and not blade
	var focus:bool=p.get("precision",false)
	var lift_ratio:=float(p.get("lift",4 if focus else 0))*.25
	var bore:float=p.get("bore",p.get("aim",0))*STEP if firing else pitch
	if firing or (focus and action=="jump"): tilt=bore-kick*(.115 if side else .055)
	var hand:=pivot
	if not blade:
		var low:=state==Parts.LOW
		var lift:int=p.get("rise",0) if low else 0
		var weight:=1.0 if firing else maxf(lift_ratio,lift/6.)
		if reload_pose or action=="inspect": weight=0.
		var grip:=Held.wrist(slot,bore if firing else tilt,low,weight,lift,p.get("mods",[]),kick)
		if not firing:
			grip+=Vector2(clampi(motion.x,-3,3),clampi(motion.y+(lift if low else 0),-2,2))*.6

		if state==Parts.RUN: grip+=Vector2(4,2)
		if reload_pose or action=="inspect":
			grip+=Vector2(-4.,5. if reload_pose else -2.)*arc
		hand=PIVOT-motion+Vector2i(grip.round())
	var fore:=hand+Vector2i(Vector2(-3 if side else 14,2 if side else -1).rotated(tilt).round())

	if blade and action=="melee":
		tilt=[-0.8,-1.08,-1.21,-0.98,-0.63,-0.19,0.23,0.76,0.96,0.70,0.41,0.26][frame]
		hand=throat+Vector2i([4,5,8,12,16,20,21,19,16,12,9,7][frame],[16,10,3,1,3,8,16,22,25,26,24,20][frame])
		if state==Parts.LOW: hand.y-=6
		fore=throat+Vector2i(12-roundi(11*arc),18-roundi(5*arc))
	elif blade:
		tilt=0.22+pitch*0.4
		hand=pivot+Vector2i(15,0)
		fore=hand+Vector2i(1,-7)
	elif reload_pose:
		var dock:=hand+Vector2i(Vector2(-1 if side else 8,3).rotated(tilt).round())
		var pouch:=pivot+Vector2i(-1,6)
		var reach:float=[0.0,0.0,0.0,0.23,0.65,1.0,1.0,0.8,0.35,0.0,0.0,0.0][frame]
		if frame>0 and frame<11:
			fore=Vector2i(Vector2(dock).lerp(pouch,reach).round())+Vector2i(0,roundi(5*sin(PI*reach)))
	if action=="switch":
		var amount:=smoothstep(0,5,float(mini(frame,11-frame)))
		var rest:=pivot+Vector2i(0 if side or blade else 10,4)
		hand=Vector2i(Vector2(hand).lerp(rest,amount).round())
		fore=Vector2i(Vector2(fore).lerp(pivot+Vector2i(13,4),amount).round())
		tilt=lerpf(tilt,-0.8 if slot==0 else 1.26,amount)
		hidden=frame in [5,6]
	if behind:
		var rear:=throat+Vector2i(6,8+quarter)
		var far_elbow:=Held.elbow(rear,fore,false,tilt)
		if blade: far_elbow=Vector2i(Vector2(rear).lerp(fore,0.52).round())+Vector2i(-1,5)
		if not blade and tilt>.42:
			a.rod(rear,far_elbow,7,INK,skin[1],0)
			a.rod(far_elbow,fore,6,INK,skin[1],0)

		_upper_arm(rear,far_elbow)
		_lower_arm(far_elbow,fore,false)
		return
	if not hidden:
		Held.stamp(target,torso+hand,slot,tilt,p.get("left_row",false),reload_pose and frame>=3 and frame<=8,p.get("mods",[]))
		if slot<2:
			var grip:=Vector2(torso+hand-a.BASE)
			a.emitter=grip+Vector2(23 if slot==0 else 12,-6 if slot==0 else -3).rotated(tilt)
			a.nozzle=grip+(Held.BORE[slot]+Vector2(Held.extra_tip(slot,p.get("mods",[])),0)).rotated(tilt)
	_glove(fore)
	var fold:=Vector2(-6.5,6).rotated(tilt*.5)
	var joint:=Vector2i((Vector2(shoulder).lerp(hand,0.42)+fold).round())
	if not blade: joint=Held.elbow(shoulder,hand,true,tilt)
	if action=="switch": joint=Vector2i(Vector2(joint).lerp(pivot,arc).round())
	_upper_arm(shoulder,joint)
	_lower_arm(joint,hand,true)
	_glove(hand)
	if reload_pose and frame in [3,4,7,8]:
		if frame>=7 or not p.get("empty",false):
			var mag_id:int=p.get("mods",[0,3 if slot==0 else 16])[1]
			if slot==0:
				var bank:Dictionary=Held.Mods.Art.TEXTURES[0][0][0]
				var mag:=Held.Mods.ProfileArt.piece(true,0) if mag_id==6 else Held.Mods.layer(bank[Held.Mods.KEYS[mag_id]])
				var clip:=mag.get_used_rect()
				target.blend_rect(mag,clip,torso+fore-clip.size/2+Vector2i(-1,3))
			else:
				var length:=5 if mag_id==17 else 4
				a.rod(fore+Vector2i(1,-length),fore+Vector2i(-1,length),4,0x0d0e1b,0x394660,0x71839e)
				a.box(0xb0c4d0,fore.x-1,fore.y-length,4)
		_glove(fore)
