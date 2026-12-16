extends RefCounted
## Original pixel actors. Frames are rasterized once on an integer grid.
const BASE := Vector2i(92,124)
const SIZE := Vector2i(196,132)
const INK := 0x141426
const VOID := 0x0d0e1b
const BOOT := 0x272439
const IVORY := 0xfffaed
const W := 0xe8e9ff
const S := 0xa9b4d8
const SH := 0x606990
const G := 0xefae57
const GL := 0xffed9f
const GD := 0x904530
const SK := 0xffc5a3
const SD := 0xcc785d
const HA := 0xffbf76
const HH := 0xffebac
const HS := 0xe27c4c
const HC := 0xa44735
const FIRE := 0xff4449
const F2 := 0xffA04b
const LEAD := 0x43445a
const FLARE := 0x82fdfa
static var frames := {}
static var uniform_shades: Dictionary = {}
var img:Image
var dx := 0
var dy := 0
var d:Array
var c:Array
var phase := 0.0
var f := 0
var act := ""
var swing := 0.0
var motion := 0
var sway := 0
var lift := 0
var lean := 0
var run := false
var hit := false
var step_phase := 0.0
var striding := false
var elevation:=0
var kneel:=false
var peek:=false
var air:=0
var combo:=0
var parrying:=false
var slot:=0
const HeldGear = preload("res://scripts/held_gear.gd")
var left_row := false
var reload_empty := false
var vault_width:=76
var precision:=false
var rescue:=false
var emotion:="idle"
var talking:=false
var uniform := 0
var blinking := false
var sprite_head := Vector2i.ZERO
const HeroArt=preload("res://scripts/hero_art.gd")
const Faces=preload("res://scripts/art_faces.gd")
const Bravo=preload("res://scripts/art_bravo.gd")
const EMOTES:=["idle","focus","attack","hit","lowHP","talk","victory","down"]
const FACE_HEIGHT:=81
const VAULT_DURATION:=0.42
const AIM_STEP:=PI/9.0
const SELF_ACTIONS:=["vault","reload","pickup","revive","swap","switch","land"]

## Only discrete pose values belong in the frame cache, never a cursor or a timer.
static func _pose(kind:String,action:String,t:float,h:Dictionary)->Dictionary:
	var state:=action
	var frame:=-1
	var aim:Vector2=h.get("aim",Vector2.RIGHT)
	var angle:=clampi(roundi(atan2(aim.y,absf(aim.x))/AIM_STEP),-3,3)
	var in_air:=0
	var width:=76
	var chain:int=h.get("combo",0)
	var gear:int=h.get("slot",(0 if kind=="brad" else 3)+(1 if action=="alt" else 0))
	var reload_from_empty := false
	var low:bool=h.get("crouch",false)
	var active_hit:=action in ["attack","alt","melee"]
	var vault_time:float=h.get("vault",0.0)
	if action=="down":
		low=false
	elif vault_time>0.0 or state=="vault":
		state="vault"
		frame=clampi(roundi((1.0-vault_time/VAULT_DURATION if h.has("vault") else t/VAULT_DURATION)*15.0),0,15)
		width=clampi(roundi(absf(h.get("vault_end",76.0)-h.get("vault_start",0.0))*0.25)*4,68,96)
		low=false
	elif action!="dodge":
		if h.get("rescue",false):
			state="revive"
			low=true
		elif h.get("switch_time",0.0)>0.0:
			state="switch"
			var duration:float=maxf(0.01,float(h.get("switch_total",0.5)))
			frame=clampi(roundi(11*(1.0-float(h.switch_time)/duration)),0,11)
			var stance:int=h.get("stance",0) if frame<6 else h.get("switch_to",0)
			gear=stance+(3 if kind=="hikari" else 0)
			if h.get("y",284.0)<283.8:
				in_air=clampi(roundi((h.get("vy",0.0)+382)/95.0)+1,1,9)
		elif h.get("reload_time",0.0)>0.0:
			state="reload"
			gear=clampi(h.get("reload_slot",gear),0,1)
			reload_from_empty=h.has("ammo") and h.ammo[gear]==0
			if h.get("y",284.0)<283.8:
				in_air=clampi(roundi((h.get("vy",0.0)+382)/95.0)+1,1,9)
			frame=clampi(roundi(11*(1.0-float(h.reload_time)/maxf(h.get("reload_total",1.0),0.01))),0,11)
		elif h.get("pickup",0.0)>0 and not active_hit:
			state="pickup"
			frame=clampi(roundi(11*(1.0-float(h.pickup)/0.40)),0,11)
		elif h.get("swapping",0.0)>0.0 and not active_hit:
			state="swap"
			frame=clampi(roundi(11*(1.0-float(h.swapping)/0.25)),0,11)
		elif h.get("landing",0.0)>0.0 and not (low or active_hit):
			state="land"
			frame=clampi(roundi(11*(1.0-float(h.landing)/0.13)),0,11)
		elif (action=="jump" or h.get("y",284.0)<283.8) and not low:
			var vy:float=h.get("vy",t*1010.0-382.0)
			in_air=clampi(roundi((vy+382)/95.0)+1,1,9)
			if not active_hit:
				state="jump"
				frame=in_air
		elif low and state in ["idle","run","crouch","crouchwalk","peek"]:
			state="crouchwalk" if absf(h.get("vx",0.0))>5.0 or action in ["crouchwalk","run"] else "crouch"
	if state in SELF_ACTIONS or state=="down": angle=0
	if action in ["crouch","crouchwalk","peek"]: low=true
	var show_counter:bool=h.get("counter",false) or h.get("parry",0.0)>0.0
	var mood:String=h.get("emotion","")
	if mood not in EMOTES:
		mood="idle"
		if action=="down" or h.get("hp",100)<=0: mood="down"
		elif h.get("victory",false): mood="victory"
		elif action=="hurt" or h.get("flash",0.0)>0: mood="hit"
		elif h.get("speaking",false): mood="talk"
		elif active_hit or show_counter: mood="attack"
		elif h.get("hp",100)<h.get("maxhp",100)*0.25: mood="lowHP"
		elif h.get("precision",false) or action in ["guard","run","dodge","vault","peek"]: mood="focus"
	return {"state":state,"f":frame,"aim":angle,"air":in_air,"reach":width,
		"low":low,"peek":low and (h.get("peek",false) or action=="peek"),
		"slot":gear,"empty":reload_from_empty,"combo":chain if kind=="hikari" and active_hit else 0,
		"parry":show_counter,"precision":h.get("precision",false),"emotion":mood,
		"talking":bool(h.get("speaking",false)) or mood=="talk",
		"blink":state=="idle" and HeroArt.blinking(kind,t)}

static func draw(canvas:CanvasItem,kind:String,pos:Vector2,facing:int,action:String,t:float,palette:int=0,scale_factor:float=1.0,run_time:float=-1.0,pose:Dictionary={}) -> void:
	var params:Dictionary={}
	if kind in ["brad","hikari"]:
		params=_pose(kind,action,t,pose)
		if kind=="brad": params.left_row=facing<0
		action=params.state
	elif kind=="boss" and palette>=3:
		palette=3+clampi(pose.get("boss_skin",palette-3),0,10)
	var rate := 10
	var count := 12
	match action:
		"run": rate=17
		"attack","melee","alt": rate=28
		"jump","guard","hurt","dodge": rate=14
		"down": count=1
	var frame := int(maxf(t,0.0)*rate)%count
	if action in ["attack","alt","melee"]:
		var duration:=0.35
		match kind:
			"brad": duration=0.12 if action=="attack" else (0.38 if action=="alt" else 0.30)
			"hikari": duration=0.46 if action=="alt" else 0.32
			"mage","boss": duration=0.46
			"bat","imp": duration=0.25
		frame=clampi(int(t*12.0/duration),0,11)
		if kind=="brad" and action=="attack" and params.slot==0: frame=mini(3,frame/3)
	if params.get("f",-1)>=0: frame=params.f
	var stride:=int(run_time*17)%12 if run_time>=0.0 else -1
	if action in SELF_ACTIONS or params.get("air",0)>0: stride=-1
	if action in ["reload","switch"] and absf(pose.get("vx",0.0))>15 and not params.get("air",0):
		stride=int((run_time if run_time>=0.0 else t)*17)%12
	if kind not in ["brad","hikari","boss"]: palette=0
	var key := "%s_%s_%d_%d_%d_%s"%[kind,action,palette,frame,stride,params]
	if not frames.has(key):
		var image:Image = new().paint(kind,action,frame,palette,stride,params)
		var used:=image.get_used_rect()
		frames[key] = [ImageTexture.create_from_image(image.get_region(used)),Vector2(used.position-BASE)]
		if frames.size()>1500:
			var expired:=frames.keys().slice(0,120)
			for old in expired: frames.erase(old)
	var flip := -1 if facing<0 else 1
	var rot := 0.0
	if action=="down":
		rot = -flip*PI*0.5
		pos += Vector2(36*flip,-12)*scale_factor
	canvas.draw_set_transform(pos.round(),rot,Vector2(flip,1)*scale_factor)
	canvas.draw_texture(frames[key][0],frames[key][1])
	canvas.draw_set_transform(Vector2.ZERO)

func paint(kind:String,action:String,frame:int,palette:int,stride:int=-1,params:Dictionary={})->Image:
	img=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	uniform=clampi(palette,0,2)
	if kind in ["hikari","brad"]:
		left_row=params.get("left_row",false)
		reload_empty=params.get("empty",false)
		slot=params.get("slot",0 if kind=="brad" else 3)
		var state := HeroArt.mode(kind,action,params)
		if not state.is_empty():
			var imported := HeroArt.field_frame(kind,state,frame,uniform)
			if imported != null:
				img.blit_rect(imported,Rect2i(Vector2i.ZERO,HeroArt.CELL),BASE-HeroArt.PIVOT)
				if kind=="brad":
					c=HeroArt.shades(0,uniform)
					_field_gear(state,frame)
				return img
	if not uniform_shades.has(uniform):
		uniform_shades[uniform]=[HeroArt.shades(0,uniform),HeroArt.shades(1,uniform)]
	c=uniform_shades[uniform][0]
	d=uniform_shades[uniform][1]
	f=frame
	act=action
	run=act=="run" or act=="crouchwalk"
	hit=act in ["attack","alt","melee"]
	phase=TAU*f/12.0
	step_phase=TAU*stride/12.0 if stride>=0 else phase
	striding=run or stride>=0
	motion=roundi(sin(phase)*14) if run else 0
	sway=roundi(2*sin(phase))
	lift=roundi(2*cos(phase*2)) if run else roundi(sin(phase))
	lean=5 if run else 0
	if hit:
		swing=sin(PI*pow(f/11.0,0.68))
		lean=roundi(swing*6)-1
		lift=roundi(swing*3)
		if kind=="brad" and act!="melee":
			lean=-1 if f<2 else 0
			lift=0
		if striding: lift+=roundi(1.2*cos(step_phase*2))
	match act:
		"jump": lean=4; lift=1
		"hurt","down": lean=-6; lift=4
		"dodge": lean=12; lift=12 if kind in ["hikari","brad"] else 2
		"guard": lean=1; lift=5
	if kind in ["brad","hikari"]:
		elevation=params.get("aim",0)
		air=params.get("air",0)
		kneel=params.get("low",act in ["crouch","crouchwalk","peek","revive"])
		peek=params.get("peek",act=="peek")
		parrying=params.get("parry",false)
		combo=params.get("combo",0)
		vault_width=params.get("reach",76)
		precision=params.get("precision",false)
		emotion=params.get("emotion","idle")
		talking=params.get("talking",emotion=="talk")
		blinking=params.get("blink",false)
		rescue=act in ["revive","pickup"]
		if precision: lean+=2
		if parrying and act=="guard": lean=-3
		if air:
			lean+=3
			lift=roundi(2*sin(air*PI/10.0))
		if kneel:
			lean=7 if peek else 5
			lift=(8 if peek else 21)+(roundi(cos(phase*2)) if striding else 0)
		match act:
			"vault":
				lean=[3,7,10,13,15,16,16,14,11,6,1,-2,-2,1,4,6][f]
				lift=[8,9,7,7,6,5,4,5,5,6,7,8,8,6,6,9][f]
			"land":
				lift=roundi(11*sin(PI*(f+2)/13.0)); lean=lift/2
			"switch":
				lean-=roundi(3*sin(PI*f/11.0))
				lift+=roundi(2*sin(PI*f/11.0))
			"swap":
				lean=roundi(-4*sin(PI*f/11.0)); lift+=roundi(3*sin(PI*f/11.0))
			"pickup":
				lift=roundi(19*sin(PI*f/11.0)); lean=roundi(11*sin(PI*f/11.0))
			"revive":
				lift=20+sway; lean=10+sway
			"dodge":
				lean=12; lift=13+sway
		if act=="melee" and kind=="brad":
			lean+=roundi(4*swing)
			lift+=roundi(2*swing)
		if emotion=="hit" and not hit and not kneel and act!="vault":
			lean-=3
			lift+=2
		sprite_head=head_anchor(kind=="hikari")
	match kind:
		"hikari": heroine()
		"brad": soldier()
		"bat": bat()
		"imp": imp()
		_:
			if kind=="boss" and palette>=3: Bravo.new().paint(self,palette-3)
			else: demon(kind,palette)
	return img

func origin(x:int=0,y:int=0):
	dx=BASE.x+x
	dy=BASE.y+y

func head_anchor(girl:bool)->Vector2i:
	var x:=(1 if girl else 2)+(1 if run or act=="vault" or rescue else 0)
	var y:=clampi(elevation,-2,2)+(1 if rescue else 0)
	if emotion in ["lowHP","down","hit"]: y+=1
	if emotion=="victory": y-=1
	return Vector2i(lean+x,lift+y-FACE_HEIGHT)

func box(col:int,x:int,y:int,w:int=1,h:int=1):
	img.fill_rect(Rect2i(x+dx,y+dy,w,h),Color.hex((col<<8)|255))

func orb(col:int,x:int,y:int,rx:int,ry:int):
	for j in range(-ry,ry+1):
		var half:=floori((rx+0.42)*sqrt(maxf(0.0,1.0-pow(j/(ry+0.45),2))))
		box(col,x-half,y+j,2*half+1,1)

func p(col:int,pts:Array):
	var top:int=pts[1]
	var bottom:=top
	for i in range(3,pts.size(),2):
		top=mini(top,pts[i])
		bottom=maxi(bottom,pts[i])
	for y in range(top,bottom):
		var edges:Array[int]=[]
		var j:=pts.size()-2
		for i in range(0,pts.size(),2):
			var a:int=pts[j+1]
			var b:int=pts[i+1]
			if (a<=y and b>y) or (b<=y and a>y):
				edges.push_back(roundi(pts[j]+(y+0.5-a)*(pts[i]-pts[j])/(b-a)))
			j=i
		edges.sort()
		for i in range(1,edges.size(),2):
			box(col,edges[i-1],y,maxi(1,edges[i]-edges[i-1]))

func line(col:int,x:int,y:int,xx:int,yy:int,r:int=1):
	var n:=maxi(1,maxi(absi(x-xx),absi(y-yy)))
	var off:=r>>1
	for i in range(n+1):
		var u:=float(i)/n
		box(col,roundi(lerpf(x,xx,u))-off,roundi(lerpf(y,yy,u))-off,r,r)

func rod(a:Vector2,b:Vector2,w:int,dark:int,mid:int,light:int):
	var x:=roundi(a.x)
	var y:=roundi(a.y)
	var xx:=roundi(b.x)
	var yy:=roundi(b.y)
	line(INK,x,y,xx,yy,w+2)
	line(dark,x,y,xx,yy,w)
	line(mid,x+1,y-1,xx+1,yy-1,maxi(1,w-3))
	if light: line(light,x+2,y-1,xx+2,yy-1,1)

func stamp(x:int,y:int,pat:String,colors:Dictionary):
	var row:=0
	for s in pat.split("/"):
		for i in s.length():
			if colors.has(s[i]): box(colors[s[i]],x+i,y+row)
		row+=1

func star(x:int,y:int,col:int=GL):
	box(GD,x-1,y-2,3,5)
	box(GD,x-2,y-1,5,3)
	box(col,x,y-3,1,7)
	box(G,x-3,y,7)
	box(IVORY,x,y)

func legs(girl:bool):
	origin()
	for side in [1,-1]:
		var near:bool=side<0
		var hip:=Vector2(4*side,-37+lift)
		var foot:=Vector2(8*side,-4)
		var knee:=Vector2(8*side+3,-20+lift*0.5)
		if act=="vault":
			# Lead knee clears the rim first. The trailing leg follows two poses later.
			var q:=clampi(f+(0 if near else -1),0,15)
			var leads:=[Vector2(11,-4),Vector2(11,-17),Vector2(15,-21),Vector2(17,-24),
				Vector2(17,-24),Vector2(20,-25),Vector2(21,-24),Vector2(24,-23),
				Vector2(28,-23),Vector2(31,-22),Vector2(30,-18),Vector2(25,-16),
				Vector2(22,-12),Vector2(19,-8),Vector2(15,-5),Vector2(12,-4)]
			var trails:=[Vector2(-14,-4),Vector2(-18,-8),Vector2(-22,-14),Vector2(-23,-18),
				Vector2(-25,-22),Vector2(-23,-24),Vector2(-18,-25),Vector2(-13,-26),
				Vector2(-8,-26),Vector2(-5,-25),Vector2(-4,-24),Vector2(-7,-24),
				Vector2(-10,-23),Vector2(-10,-18),Vector2(-10,-8),Vector2(-12,-4)]
			foot=leads[q] if near else trails[q]
			if near:
				knee=Vector2(13+roundi(4*sin(f*PI/15.0)),minf(-18,-36+lift*0.55))
			else:
				knee=Vector2(-9+roundi(15*sin(f*PI/15.0)),-16-roundi(12*sin(f*PI/15.0)))
		elif kneel or rescue:
			var fold:=clampf(lift/19.0,0.0,1.0)
			var walk:=roundi(9*sin(step_phase)*side) if striding else 0
			var raised:=roundi(4*maxf(0.0,cos(step_phase)*side)) if striding else 0
			if near:
				foot=Vector2(14+walk,-4-raised)
				knee=Vector2(11+fold*6+walk/2,-19+fold*3-raised)
			else:
				foot=Vector2(-16+walk,-4-raised)
				knee=Vector2(-4+fold*3+walk/2,-19+fold*13-raised)
		elif air or act=="jump":
			var q:=maxi(1,air)
			var tucked:=sin(q*PI/10.0)
			foot=Vector2(12-roundi(7*tucked),-4-roundi(tucked*9)) if near else Vector2(-15-roundi(5*tucked),-6-roundi(12*tucked))
			knee=Vector2(13+roundi(4*tucked),-21-roundi(10*tucked)) if near else Vector2(-7+q,-18-roundi(4*tucked))
		elif striding:
			var u:=step_phase+(PI if near else 0.0)
			foot=Vector2(roundi(sin(u-0.48)*17),-4-roundi(12*maxf(0.0,cos(u))))
			knee=Vector2(roundi(5+sin(u+0.14)*11),-20-roundi(6*maxf(0.0,cos(u))))
		elif act=="dodge":
			knee=Vector2(-7,-10) if near else Vector2(17,-13)
			foot.x=side*16
		elif act=="land":
			knee=Vector2(17 if near else -1,-18+lift/3)
			foot.x=-12*side
		elif hit or act=="guard":
			foot.x=13*side
			knee.x+=side*3+2
		var x:=roundi(foot.x)
		var y:=roundi(foot.y)
		var a:=roundi(knee.x)
		var b:=roundi(knee.y)
		if girl:
			rod(hip,knee,7,SD if near else HC,SK if near else SD,IVORY if near else 0)
			rod(foot,knee,6,d[0],d[1],d[2])
			rod(foot.lerp(knee,0.26),knee,5,SH if near else d[0],W if near else SH,IVORY if near else S)
			p(INK,[a-5,b-3,a+1,b-6,a+5,b-3,a+4,b+3,a,b+6,a-4,b+2])
			p(S if near else SH,[a-4,b-2,a+1,b-5,a+4,b-3,a+3,b+2,a,b+4,a-3,b+1])
			line(GL if near else G,a-3,b-2,a+1,b-4,2)
			line(G,a+1,b-4,a+4,b-2)
			box(W if near else S,a+1,b-2,2,3)
		else:
			rod(hip,knee,9,c[0],c[2 if near else 1],c[3 if near else 2])
			var thigh:=hip.lerp(knee,0.44)
			var tx:=roundi(thigh.x)
			var ty:=roundi(thigh.y)
			box(c[1],tx-4,ty-2,4,2)
			box(c[1],tx-1,ty,3)
			box(c[3 if near else 2],tx,ty-3,4,2)
			box(c[1],tx+1,ty+2,4,2)
			line(c[0],tx-4,ty+3,tx+1,ty+4)
			rod(foot,knee,8,c[0],c[1],c[2])
			line(c[3 if near else 2],a-1,b+5,x,y-2,2)
			var lower:=knee.lerp(foot,0.46)
			box(c[0],roundi(lower.x)-3,roundi(lower.y),4,2)
			box(c[2],roundi(lower.x)-2,roundi(lower.y)-1,3)
			orb(INK,a+1,b,5,5)
			orb(c[0],a+1,b,4,4)
			box(c[2],a,b-3,4,2)
			box(c[1],a+2,b-1,3,3)
			box(c[3],a+2,b-3,2)
			box(c[2],a-1,b+2,4)
			box(c[3],a+3,b,1,2)
			box(INK,x-5,y-4,9,5)
			box(c[1],x-4,y-3,7,2)
		p(INK,[x-5,y-1,x+3,y-2,x+5,y+1,x+8,y+2,x+8,y+4,x-5,y+4])
		box(d[1] if girl else c[1],x-3,y,6,3)
		box(d[2] if girl else c[2],x-3,y,3)
		box(S if girl else c[3],x-2,y+1,2)
		box(G if girl else c[2],x+2,y+1,4,2)
		line(GL if girl else c[3],x+2,y,x+4,y+1)

func blade(x:int,y:int,angle:float,length:int,small:bool=false):
	var v:=Vector2.from_angle(angle)
	var n:=v.orthogonal()
	var h:=Vector2(x,y)
	var start:=h+v*5
	var end:=h+v*length
	var width:=2 if small else 3
	line(INK,x,y,roundi(end.x),roundi(end.y),width+2)
	line(SH,x,y,roundi(end.x),roundi(end.y),width)
	var l:=end-v*3-n
	line(W,x,y,roundi(l.x),roundi(l.y),2)
	var r:=start-n
	line(IVORY,roundi(r.x),roundi(r.y),roundi(l.x),roundi(l.y))
	var a:=start-n*(4 if small else 7)
	var b:=start+n*(4 if small else 7)
	rod(a,b,2,GD,GL,0)
	if not small:
		orb(GL,roundi(a.x),roundi(a.y),1,1)
		orb(G,roundi(b.x),roundi(b.y),1,1)
	star(roundi(start.x),roundi(start.y))
	orb(INK,x,y,4,4)
	orb(BOOT,x,y,3,3)
	box(SH,x+1,y-2,2)
	var tail:=h-v*6
	orb(GD,roundi(tail.x),roundi(tail.y),2,2)
	orb(GL,roundi(tail.x),roundi(tail.y),1,1)

func _free_hands()->bool:
	return act in ["vault","revive","pickup","swap"]

func _palm(front:bool)->Vector2:
	var offset:=1 if front else -1
	if act=="vault":
		# Countertranslate the palms over the box top while body travel advances.
		var u:=float(f)/15.0
		var edge:=float(vault_width)*(1.0-u)-37.0
		var contact:=Vector2(edge+offset*6-lean,-42.0+96.0*u*(1.0-u)-lift)
		var start:=Vector2(9 if front else 16,-39)
		var finish:=Vector2(-16 if front else 20,-42)
		var reach:=clampf((u-0.02)/0.18,0,1)
		var release:=clampf((u-(0.49 if front else 0.66))/0.23,0,1)
		contact=start.lerp(contact,reach).lerp(finish,release)
		contact.y-=sin(PI*release)*7
		return contact.round()
	if act=="switch":
		var amount:=sin(PI*f/11.0)
		return Vector2(13-11*amount,-42+amount*3).round()
	if act=="swap":
		var amount:=sin(PI*f/11.0)
		return Vector2(4+offset*11,-41-(21 if front else 7)*amount).round()
	if act=="pickup":
		var amount:=sin(PI*f/11.0)
		return Vector2(7+offset*5,-43+17*amount).round()
	return Vector2(9+offset*5,-29-roundi(cos(phase)*3))

func _arm(front:bool,girl:bool):
	var shoulder:=Vector2(-6 if front else 6,-56)
	var hand:=_palm(front)
	var length:=shoulder.distance_to(hand)
	var mid:=roundf(sqrt(maxf(4.0,225.0-pow(length*0.5,2))))
	var elbow:=shoulder.lerp(hand,0.5)-shoulder.direction_to(hand).orthogonal()*mid
	if front and act=="swap":
		elbow=Vector2(-8,-44)
	if girl:
		rod(shoulder,elbow,6,d[0],d[1],d[2])
		rod(elbow,hand,5,SH,S,W)
		star(roundi(elbow.x),roundi(elbow.y),GL)
	else:
		rod(shoulder,elbow,7,c[0],c[1],c[2])
		rod(elbow,hand,6,c[0],c[2],c[3])
		orb(c[0],roundi(elbow.x),roundi(elbow.y),3,3)
		box(c[2],roundi(elbow.x)-1,roundi(elbow.y)-1,4)
	var x:=roundi(hand.x)
	var y:=roundi(hand.y)
	orb(INK,x,y,4,3)
	box(BOOT if girl else c[0],x-3,y-1,7,3)
	line(S if girl else c[3],x-2,y-1,x+2,y-1)
	if act=="vault":
		box(INK,x+2,y,5,3)
		box(SH if girl else c[2],x+2,y,4,1)
	elif act=="swap":
		line(INK,x+1,y,x+4,y-6,3)
		line(S if girl else c[3],x+1,y,x+4,y-6)
	elif front:
		if act=="revive":
			box(0x1d8b82,x-9,y-9,9,9)
			box(IVORY,x-6,y-8,3,7)
			box(IVORY,x-8,y-6,7,3)
		elif act=="pickup" and f>=4:
			orb(INK,x-5,y-4,5,5)
			star(x-5,y-4,FLARE)

func _hikari_shoulder():
	p(INK,[-14,-54,-13,-60,-9,-64,-4,-64,0,-59,0,-54,-5,-52])
	p(S,[-13,-55,-12,-60,-8,-63,-4,-63,-1,-58,-1,-55,-5,-54])
	p(IVORY,[-12,-58,-8,-63,-4,-63,-2,-58,-6,-56])
	line(G,-13,-55,-5,-53,2)
	line(GL,-5,-53,-1,-55,2)
	HeroArt.armor_detail(self,true)
	star(-9,-58)

func _side_arm():
	if _free_hands() or act=="switch":
		_arm(false,true)
		return
	var far:=Vector2(16,-42)
	if act=="guard": far=Vector2(15,-53)
	if run: far=Vector2(11+motion*0.67,-45+sway)
	if kneel: far=Vector2(17,-51)
	if hit: far.x-=8*swing
	rod(Vector2(4,-58),Vector2(10,-46),5,d[0],d[1],d[2])
	rod(Vector2(10,-46),far,5,SH,S,W)
	if slot!=4 and act!="alt":
		line(INK,roundi(far.x),roundi(far.y),roundi(far.x)-3,roundi(far.y)+13,4)
		line(S,roundi(far.x),roundi(far.y),roundi(far.x)-3,roundi(far.y)+13,2)
		line(G,roundi(far.x)-4,roundi(far.y)+3,roundi(far.x)+3,roundi(far.y)+4,2)
	orb(INK,roundi(far.x),roundi(far.y),3,3)

func heroine():
	var extra:=8 if striding else 0
	if act=="vault" or act=="dodge": extra=14
	if act=="jump": extra=6
	var tail:=-30+sway-extra
	var y:=mini(sway-7 if striding else sway,8-lift)
	if act=="vault": y=-10-roundi(8*sin(PI*f/15.0))
	if air: y+=roundi((5-air)*1.5)
	origin(lean,lift)
	# Heavy silk mantle with asymmetrical tails, and loose strands behind it.
	p(INK,[-5,-63,-18,-50,tail-5,-34+y,tail,-30+y,tail-4,-11+y,-15,-14+y,-1,-21,4,-44])
	p(d[0],[-6,-62,-17,-49,tail-3,-35+y,tail+2,-30+y,tail-2,-13+y,-15,-15+y,0,-23,2,-44])
	p(d[1],[-5,-61,-20,-43,tail,-35+y,-17,-40,-23,-27,tail,-15+y,-20,-20,-11,-31,-2,-40])
	p(d[2],[-8,-58,-19,-42,tail,-35+y,-19,-45])
	p(d[2],[-9,-46,-19,-26,tail+1,-18+y,-21,-30])
	line(G,tail+1,-14+y,-15,-17+y)
	line(GD,-15,-17+y,-4,-25)
	star(tail+5,-20+y)
	if not HeroArt.tail(self): Faces.tail(self)
	legs(true)
	origin(lean,lift)
	_side_arm()
	# Hip plates sit at the pelvis even when the torso leans.
	origin(0,lift)
	p(INK,[-8,-44,6,-44,13,-36,16,-29,7,-32,3,-27,-2,-31,-12,-28,-8,-35,-17,-32])
	p(d[1],[-7,-43,6,-42,14,-31,6,-35,3,-29,-3,-33,-10,-30,-6,-38,-14,-34])
	p(W,[-3,-41,4,-41,11,-34,5,-35,4,-31,0,-35,-6,-33])
	p(S,[-3,-41,2,-39,0,-35,-6,-33])
	line(GL,-6,-39,-10,-31)
	line(G,-10,-31,-5,-34)
	line(G,6,-40,13,-32)
	origin(lean,lift)
	p(INK,[-9,-60,0,-65,8,-62,12,-56,8,-50,7-lean,-44,10-lean,-39,-10-lean,-40,-7-lean,-46,-10,-54])
	p(d[1],[-7,-60,0,-64,7,-61,10,-56,6,-50,5-lean,-45,8-lean,-41,-8-lean,-41,-5-lean,-46,-8,-54])
	p(d[2],[-1,-59,7,-60,10,-56,6,-53,0,-54])
	p(S,[-2,-52,7,-51,5-lean,-44,8-lean,-42,2-lean,-38,-6-lean,-44])
	p(IVORY,[2,-51,7,-51,5-lean,-44,2-lean,-39,0-lean,-44])
	line(G,-3,-56,0,-52,2)
	line(GL,1,-52,9,-54)
	line(G,-4,-50,1-lean,-39,2)
	line(G,2-lean,-39,7-lean,-45)
	star(1,-53)
	line(INK,-6-lean,-42,6-lean,-45,4)
	line(GD,-6-lean,-42,6-lean,-45,2)
	line(G,-6-lean,-42,6-lean,-45)
	star(0-lean,-43)
	Faces.collar(self,true)
	if not HeroArt.head(self,true): Faces.hikari(self)
	origin(lean,lift)
	if _free_hands():
		_arm(true,true)
		_hikari_shoulder()
		return
	var elbow:=Vector2(-7,-46)
	var fist:=Vector2(5,-38)
	var angle:=0.32+elevation*0.27
	var short:=act=="alt" or slot==4
	if kneel:
		fist=Vector2(12,-47)
		angle=-0.12+elevation*0.15
	if act=="switch":
		var t:=smoothstep(0.0,5.0,float(mini(f,11-f)))
		elbow=Vector2(-7-7*t,-46+3*t)
		fist=Vector2(5-14*t,-38+2*t)
		angle=lerpf(0.32,-2.9,t)
	elif act=="guard":
		elbow=Vector2(2,-49); fist=Vector2(15,-44); angle=-1.44
		if parrying:
			elbow=Vector2(4,-55)
			fist=Vector2(19,-53)
			angle=-1.0+sway*0.09
			for j in 4:
				star(26+j*4,-59-j*5+sway,FLARE)
	elif hit:
		var q:=clampf(f/7.0,0.0,1.0)
		if parrying:
			elbow=Vector2(1,-46-8*swing)
			fist=Vector2(11+12*swing,-40-15*swing)
			angle=0.74-1.93*q
		elif short:
			elbow=Vector2(-2+7*swing,-52)
			fist=Vector2(10+12*swing,-48-4*swing)
			angle=0.2-0.3*swing
		elif combo==2:
			elbow=Vector2(0,-46-8*swing)
			fist=Vector2(14+3*swing,-39-17*q)
			angle=0.88-1.91*q
		elif combo>=3:
			elbow=Vector2(-3+8*swing,-48-7*swing)
			fist=Vector2(5+17*swing,-43-11*swing)
			angle=-1.21+1.38*swing
		else:
			elbow=Vector2(2,-53+5*swing); fist=Vector2(16,-53+12*q)
			angle=-0.97+1.87*q
		var release:=clampf((f-7)/4.0,0.0,1.0)
		angle=lerpf(angle,0.36,release)+elevation*0.13
		fist=fist.lerp(Vector2(6,-41),release)
		fist.y+=elevation*1.3
	elif run:
		elbow=Vector2(-11+motion*0.55,-47); fist=Vector2(-2+motion*0.72,-42+sway)
		angle=3.07+0.22*cos(phase)
	elif act=="jump": angle=0.77
	elif act=="dodge": angle=2.96
	rod(Vector2(-6,-57),elbow,6,d[0],d[1],d[2])
	_hikari_shoulder()
	rod(elbow,fist,6,SH,S,IVORY)
	line(W,roundi(elbow.x),roundi(elbow.y)-1,roundi(fist.x)-1,roundi(fist.y)-2,2)
	star(roundi(elbow.x)+1,roundi(elbow.y))
	if act=="switch" and f in [5,6]:
		orb(INK,roundi(fist.x),roundi(fist.y),4,4)
		orb(BOOT,roundi(fist.x),roundi(fist.y),3,3)
		box(S,roundi(fist.x)-2,roundi(fist.y)-2,4)
		return
	var length:=21 if short else 39
	if sin(angle)>0.01:
		length=mini(length,roundi((-fist.y-lift-3)/sin(angle)))
	blade(roundi(fist.x),roundi(fist.y),angle,length,short)

func soldier():
	legs(false)
	origin(lean,lift)
	p(INK,[-10,-63,-16,-60,-19,-46,-15,-40,-6,-42,0,-59])
	p(c[1],[-10,-61,-15,-59,-17,-47,-13,-42,-8,-43,-3,-57])
	box(c[2],-16,-55,6,7)
	box(c[3],-16,-55,6,1)
	box(INK,-17,-52,6,1)
	line(INK,-13,-51,-19,-71,2)
	line(c[2],-13,-51,-19,-70)
	box(VOID,-16,-60,7,8)
	box(c[0],-15,-59,5,5)
	box(FLARE,-12,-58,2)
	if _free_hands():
		# The same prop follows the pack while both hands are occupied.
		# Use the far side of the belt for the two smaller sprites.
		if slot==0:
			_gear_at(Vector2(-15,-51),1.97,slot)
			line(c[0],-20,-47,-14,-44,3)
			line(c[2],-20,-47,-14,-44)
		else:
			_gear_at(Vector2(-15,-38),1.85,slot)
			line(c[0],-19,-36,-13,-34,3)
			line(c[2],-19,-36,-13,-34)
	p(INK,[-11,-61,3,-65,10,-60,13,-48,9-lean,-42,12-lean,-35,-12-lean,-35,-10-lean,-44])
	p(c[1],[-9,-60,3,-63,9,-59,11,-48,7-lean,-42,10-lean,-36,-10-lean,-36,-8-lean,-44])
	p(c[2],[-6,-60,2,-62,7,-57,8,-50,4-lean,-42,-6-lean,-41])
	p(c[3],[-8,-59,-3,-61,0,-55,-3,-48,-6,-53])
	box(c[0],-1,-59,7,13)
	box(c[2],0,-57,4,3)
	box(c[3],0,-57,4,1)
	line(INK,-11-lean,-39,10-lean,-39,5)
	line(c[0],-10-lean,-39,10-lean,-39,3)
	box(c[3],-3-lean,-40,5,3)
	box(INK,-2-lean,-39,3)
	for i in 3:
		var k:=i*5-4-lean
		var y:=-49-i%2
		box(INK,k,y,6,10)
		box(c[2],k+1,y+1,4,8)
		box(c[0],k+1,y+3,4,2)
		box(c[3],k+1,y+1,4)
		box(c[1],k+2,y+5,2,4)
	box(INK,-14-lean,-44,9,11)
	box(c[1],-13-lean,-43,7,9)
	box(c[3],-12-lean,-43,5,1)
	box(c[0],-13-lean,-40,7,2)
	box(c[3],-10-lean,-40,1,2)
	if not striding and act!="vault":
		box(INK,-13,-35,9,9)
		box(c[1],-12,-34,6,7)
		box(c[2],-12,-34,5,2)
		box(c[0],-12,-32,5)
	HeroArt.armor_detail(self,false)
	Faces.collar(self,false)
	if not HeroArt.head(self,false): Faces.brad(self)
	origin(lean,lift)
	if _free_hands():
		_arm(false,false)
		_arm(true,false)
		_brad_shoulder()
		return
	var melee:=act=="melee" or slot==2
	var alt:=slot==1
	var a:=float(elevation)*AIM_STEP
	var kick:=0.0
	if act in ["attack","alt"]:
		kick=[1.0,0.65,0.28,0.0][mini(3,f)] if not alt else maxf(0.0,1.0-f/5.0)
		a-=kick*(0.17 if alt else 0.075)
	if act=="reload":
		a=-0.55*sin(PI*f/11.0)
	if act=="dodge": a=0.48
	if act in ["down","hurt"]: a=0.28
	var pivot:=Vector2(0,-50)
	if run: pivot.y+=sway-2
	if precision: pivot.y-=3
	if kneel and not peek and a>0.0: a=minf(a,0.56)
	if act=="reload": pivot+=Vector2(1,7)*sin(PI*f/11.0)
	pivot+=Vector2(absf(sin(a))*5,0)
	pivot-=Vector2.from_angle(a)*kick*3.5
	var hand:Vector2=(pivot+Vector2(18 if alt else 8,5).rotated(a)).round()
	var fore:Vector2=(pivot+Vector2(16 if alt else 25,4).rotated(a)).round()
	if melee and act=="melee":
		# The F gesture starts high, arcs through contact, then folds back.
		a=[-0.8,-1.08,-1.21,-0.98,-0.63,-0.19,0.23,0.76,0.96,0.70,0.41,0.26][f]
		hand=Vector2([4,5,8,12,16,20,21,19,16,12,9,7][f],[-45,-51,-58,-60,-58,-53,-45,-39,-36,-35,-37,-41][f])
		if kneel: hand.y-=6
		fore=Vector2(12-roundi(11*swing),-42-roundi(5*swing))
	elif melee:
		a=0.25+elevation*0.18
		hand=Vector2(10+(motion*0.4 if run else 0),-42+sway)
		fore=Vector2(8,-51-sway)
	elif act=="reload":
		var dock:Vector2=hand+Vector2(-1 if alt else 8,3).rotated(a)
		var pouch:=Vector2(-9-lean,-40)
		var travel:=[0.0,0.0,0.0,0.23,0.65,1.0,1.0,0.8,0.35,0.0,0.0,0.0]
		var reach:float=travel[f]
		fore=dock.lerp(pouch,reach)+Vector2(0,5)*sin(PI*reach)
		if f==0 or f==11: fore=(pivot+Vector2(16 if alt else 24,4).rotated(a)).round()
		fore=fore.round()
	if act=="switch":
		var amount:=smoothstep(0.0,5.0,float(mini(f,11-f)))
		var rest:=Vector2(-8,-36) if alt or melee else Vector2(2,-40)
		hand=hand.lerp(rest,amount).round()
		fore=fore.lerp(Vector2(8,-39),amount).round()
		a=lerpf(a,-0.8 if not (melee or alt) else 1.26,amount)
	var back_elbow:Vector2=(Vector2(7,-55).lerp(fore,0.53)+Vector2(-2,7)).round()
	rod(Vector2(7,-55),back_elbow,7,c[0],c[1],c[2])
	rod(back_elbow,fore,6,c[0],c[1],c[2])
	if act!="switch" or f not in [5,6]:
		_gear_at(hand,a,2 if melee else slot,act=="reload" and f>=3 and f<=8)
	orb(INK,roundi(fore.x),roundi(fore.y),4,3)
	box(c[1],roundi(fore.x)-3,roundi(fore.y)-2,6,3)
	box(c[2],roundi(fore.x)-3,roundi(fore.y)-2,4)
	var elbow:=Vector2(-6,-42)
	if alt or melee: elbow=Vector2(4,-49)
	if a!=0.0:
		elbow=(Vector2(-7,-56).lerp(hand,0.42)+Vector2(-4,7)).round()
	if melee:
		elbow=Vector2(-9+roundi(swing*13),roundi(hand.y*0.55-17.0))
	rod(Vector2(-7,-56),elbow,9,c[0],c[2],c[3])
	_brad_shoulder()
	rod(elbow,hand,6,c[0],c[1],c[3])
	orb(c[0],roundi(elbow.x),roundi(elbow.y),4,4)
	box(c[2],roundi(elbow.x)-2,roundi(elbow.y)-2,4,2)
	line(c[3],roundi(elbow.x)-3,roundi(elbow.y)-1,roundi(elbow.x),roundi(elbow.y)-3)
	box(c[1],roundi(elbow.x)-2,roundi(elbow.y)+1,4)
	var wrist:=hand.lerp(elbow,0.36)
	box(VOID,roundi(wrist.x)-2,roundi(wrist.y)-3,4,7)
	box(c[2],roundi(wrist.x)-1,roundi(wrist.y)-2,2,3)
	box(FLARE,roundi(wrist.x)-1,roundi(wrist.y)-2,2)
	orb(VOID,roundi(hand.x),roundi(hand.y),4,4)
	orb(c[0],roundi(hand.x),roundi(hand.y),3,3)
	box(c[2],roundi(hand.x)-1,roundi(hand.y)-2,4,1)
	box(c[1],roundi(hand.x),roundi(hand.y),3)
	if act=="reload": _pouch_hand(fore)

func _brad_shoulder():
	orb(INK,-7,-56,7,7)
	orb(c[2],-7,-56,6,6)
	p(c[3],[-13,-56,-11,-60,-7,-62,-3,-60,-7,-58,-6,-55])
	box(c[1],-13,-54,9,3)
	box(c[0],-11,-59,8,6)
	box(0xc26852,-10,-58,6,4)
	box(IVORY,-10,-57,6)
	box(IVORY,-10,-55,6)
	box(0x324367,-10,-58,3,2)

func _gear_at(hand:Vector2,angle:float,which:int,detached:=false) -> void:
	var grip:=Vector2i(dx+roundi(hand.x),dy+roundi(hand.y))
	HeldGear.stamp(img,grip,which,angle,left_row,detached)

func _glove(point:Vector2):
	var x:=roundi(point.x)
	var y:=roundi(point.y)
	orb(VOID,x,y,4,3)
	orb(0x312736,x,y,3,2)
	box(0x594b51,x-2,y-2,4)
	box(0x454054,x-2,y-1,5)
	box(0x312830,x+1,y-1,1,2)
	box(0x160f20,x+3,y-1,1,3)
	box(0x73636a,x-1,y-2,2)

func _field_gear(state:String, frame:int) -> void:
	var elbow:=HeroArt.bradley_base(self,state)
	var muzzle_up:=state=="jump"
	var angle:=-0.42 if muzzle_up else 0.0
	var wrist:=elbow+Vector2(14,-1)
	if state=="run":
		wrist+=Vector2(0,[0,-1,0,1][posmod(frame,12)/3])
	if state=="crouch": wrist.y-=2
	if slot==1: wrist+=Vector2(7,-1)
	if slot==2:
		wrist+=Vector2(2,1)
		angle=0.22
	var other:=wrist + Vector2(16,-1).rotated(angle)
	if slot==1: other=wrist+Vector2(-4,2)
	if slot==2: other=wrist+Vector2(1,-7)
	rod(elbow+Vector2(12,-3),other,6,c[0],c[2],c[3])
	_gear_at(wrist,angle,slot)
	_glove(other)
	# Let the forearm emerge from the original sleeve and meet the glove.
	var cuff:=Vector2(wrist.x-7,elbow.y)
	line(0x0b0716,roundi(cuff.x),roundi(cuff.y),roundi(wrist.x),roundi(wrist.y),8)
	line(0x211a2a,roundi(cuff.x),roundi(cuff.y),roundi(wrist.x),roundi(wrist.y),6)
	line(0x443842,roundi(cuff.x),roundi(cuff.y)-1,roundi(wrist.x),roundi(wrist.y)-1,3)
	orb(0x884638,roundi(elbow.x)+1,roundi(elbow.y)+1,4,2)
	line(0xd67b55,roundi(elbow.x),roundi(elbow.y),roundi(cuff.x)-2,roundi(cuff.y),5)
	line(0xffb57b,roundi(elbow.x),roundi(elbow.y)-1,roundi(cuff.x)-2,roundi(cuff.y)-1,4)
	line(0xffca91,roundi(elbow.x)-1,roundi(elbow.y)-2,roundi(cuff.x)-3,roundi(cuff.y)-2,2)
	box(0x160f20,roundi(cuff.x)-1,roundi(cuff.y)-3,2,6)
	box(0x594b51,roundi(cuff.x),roundi(cuff.y)-2,2,3)
	_glove(wrist)

func _pouch_hand(point:Vector2) -> void:
	if f<2 or f>=10: return
	var pouch_x:=-10-lean
	var x:=roundi(point.x)
	var y:=roundi(point.y)
	var carries:=f in [7,8] or (f in [3,4] and not reload_empty)
	if carries:
		# One carried inventory token. The old one is never brought to
		# the pouch when empty. The inserted token belongs to the new stack.
		var lean_x:=1 if f in [3,8] else -2
		var size:=5 if slot==0 else 4
		rod(point+Vector2(lean_x,-size),point+Vector2(-lean_x,size),4,VOID,0x394660,0x71839e)
		box(0xb0c4d0,x+lean_x-2,y-size,4)
		box(0x596881,x-lean_x-1,y+size,3)
	if f in [4,5,6,7]:
		box(INK,pouch_x-4,-40,10,7)
		box(c[1],pouch_x-3,-39,8,5)
		box(c[2],pouch_x-3,-39,8,2)
		box(c[3],pouch_x-2,-39,5)
		box(c[0],pouch_x,-37,2,3)
	_glove(point)

const BLOOD := 0x570e33
const RUBY := 0xad1d43
const RED := 0xe94a44
const PURPLE := 0x503477
const MAG := 0xb364df

func horn(x:int,y:int,side:int,h:int,col:int):
	var s:=side
	p(VOID,[x-4*s,y+1,x+2*s,y+3,x+7*s,y-4,x+9*s,y-h,x+4*s,y-7,x-1*s,y-5])
	p(col,[x-3*s,y,x+2*s,y+1,x+6*s,y-4,x+8*s,y-h+2,x+3*s,y-6,x,y-4])
	line(GL,x+3*s,y-5,x+8*s,y-h+2)
	line(GD,x+s,y-4,x+4*s,y-2)
	line(GD,x+3*s,y-6,x+6*s,y-5)

func bat():
	origin(lean,-22+lift+sway)
	var wing:=roundi(13*sin(phase))
	for s in [-1,1]:
		p(VOID,[3*s,2,7*s,-12,19*s,-16+wing,31*s,-14+wing,42*s,-6+wing,34*s,-5+wing,27*s,5+wing,21*s,wing,15*s,9+wing,10*s,5,4*s,11])
		p(BLOOD,[4*s,2,8*s,-11,19*s,-15+wing,30*s,-13+wing,38*s,-8+wing,31*s,-6+wing,27*s,2+wing,21*s,wing-2,15*s,6+wing,10*s,3,6*s,8])
		p(RUBY,[5*s,-1,10*s,-11,19*s,-14+wing,30*s,-12+wing,35*s,-9+wing,23*s,-6+wing,16*s,1+wing,11*s,wing])
		line(INK,19*s,-14+wing,15*s,6+wing,2)
		line(INK,19*s,-14+wing,27*s,3+wing,2)
		line(RED,19*s,-14+wing,28*s,-12+wing)
		line(MAG,6*s,-5,10*s,-11,2)
		line(MAG,10*s,-11,20*s,-16+wing)
		line(G,20*s,-16+wing,21*s,-19+wing,2)
		line(INK,5*s,6,4*s,13,3)
		line(S,4*s,12,1*s,15)
		horn(5*s,-5,s,14,MAG)
	orb(VOID,0,1,10,11)
	orb(PURPLE,0,0,9,9)
	orb(INK,1,2,8,8)
	orb(RUBY,2,-1,7,5)
	orb(RED,2,-1,6,4)
	orb(GL,2,-1,5,3)
	box(BLOOD,2,-4,2,7)
	box(IVORY,0,-3,2,2)
	for i in 3:
		line(W,4*i-3,5,4*i-2,8,2)
		box(S,4*i-2,9)
	if hit:
		orb(FIRE,5,6,4,4)
		orb(IVORY,6,5,2,2)

func imp():
	origin(0,0)
	var m:=roundi(motion*0.67)
	var x:=lean
	var y:=lift
	for i in [-1,1]:
		var h:=Vector2(i*5,-16+y)
		var up:=roundi(7*maxf(0.0,cos(phase)*i)) if run else 0
		var k:=Vector2(i*(3+m*0.52)+4,-10-up)
		var a:=Vector2(i*((3 if run else 8)+m),-3-up)
		rod(h,k,6,BLOOD,RUBY,RED)
		rod(k,a,4,INK,PURPLE,SH)
		box(INK,roundi(a.x)-3,-4-up,9,4)
		box(W,roundi(a.x)+4,-2-up,2)
	origin(0,y)
	line(INK,-3,-16,-20,-20,4)
	line(RUBY,-4,-16,-20,-20,2)
	line(INK,-20,-20,-24,-27+sway,3)
	line(RED,-20,-20,-24,-27+sway)
	p(FIRE,[-24,-26+sway,-29,-29+sway,-28,-36+sway,-21,-31+sway])
	p(GL,[-25,-29+sway,-27,-35+sway,-23,-30+sway])
	origin(x,y)
	p(VOID,[-11-x,-13,-9-x,-23,-13,-33,-1,-27,11,-27,8,-13])
	p(BLOOD,[-9-x,-14,-7-x,-23,-11,-30,-1,-25,10,-26,6,-14])
	p(RUBY,[-4-x,-16,-7,-25,6,-24,4,-15])
	line(RED,-4,-22,4,-19,2)
	rod(Vector2(5,-25),Vector2(16,-13),5,BLOOD,RUBY,RED)
	horn(11,-34,1,13,GD)
	orb(VOID,5,-31,12,10)
	orb(BLOOD,5,-31,11,9)
	p(RUBY,[-5,-31,-2,-38,10,-39,16,-34,13,-29,18,-26,8,-23,1,-26])
	p(RED,[-3,-35,0,-38,9,-38,15,-35,7,-35,1,-31])
	p(VOID,[3,-35,11,-32,17,-34,15,-29,6,-29])
	line(GL,6,-33,12,-31,2)
	box(IVORY,10,-32,3,2)
	line(VOID,8,-26,16,-27,3)
	box(IVORY,10,-27,2,3)
	box(W,14,-28,2,3)
	horn(-1,-34,-1,13,G)
	var hand:=Vector2(-6-m*0.6,-9)
	if hit: hand=Vector2(18,-17+swing*3)
	rod(Vector2(-5,-24),hand,6,BLOOD,RUBY,RED)
	orb(INK,-5,-24,6,5)
	orb(PURPLE,-5,-25,5,3)
	line(MAG,-8,-26,-3,-27)
	for i in 3:
		var ax:=roundi(hand.x)+i*2
		var ay:=roundi(hand.y)
		line(W,ax,ay,ax+4,ay+4)
		line(S,ax,ay+1,ax+4,ay+5)

func demon(kind:String,sector_index:int):
	var titan:=kind=="boss"
	var harbor:=titan and sector_index==0
	var breaker:=titan and sector_index==1
	var winged:=titan and not (harbor or breaker)
	var magic:=kind=="mage"
	var h:=85 if titan else 54
	var b:=20 if titan else 13
	var sy:=-h+lift
	var shade:=PURPLE if magic else BLOOD
	var rim:=MAG if magic else RED
	var jewel:=0x72efff if magic else F2
	var plate:=LEAD
	var edge:=SH
	if harbor:
		shade=0x0d4159
		rim=0x1bbec1
		jewel=FLARE
		plate=0x175465
		edge=0x478c98
	elif breaker:
		shade=0x6a3028
		rim=0xe79438
		jewel=GL
		plate=0x5b4851
		edge=0x93756c
	origin(lean,sy)
	var tx:=-b-13+sway
	var ty:=h-6-sway
	p(VOID,[-b,10,tx-5,ty,tx+9,ty-10,tx+10,ty,0,ty-10,b,ty-6,b-4,12])
	p(shade,[-b+1,11,tx-3,ty-3,tx+10,ty-13,tx+12,ty-3,0,ty-11,b-2,ty-9,b-6,12])
	p(INK,[-b+3,12,tx+5,ty-11,-b,ty-16,0,ty-12,b-5,ty-9,b-6,15])
	line(rim,-b,12,tx-4,ty-2,2)
	if winged:
		for s in [-1,1]:
			# Raised leading edge and scalloped inner membrane.
			p(VOID,[s*16,15,s*26,-17,s*48,-29+sway,s*66,-26+sway,s*52,-18+sway,s*61,-10+sway,s*45,-5+sway,s*36,20])
			p(BLOOD,[s*17,14,s*27,-16,s*48,-28+sway,s*62,-26+sway,s*50,-18+sway,s*58,-11+sway,s*44,-7+sway,s*35,16])
			p(RUBY,[s*21,2,s*28,-15,s*48,-27+sway,s*59,-26+sway,s*37,-14+sway])
			line(VOID,s*30,-16,s*50,-7+sway,3)
			line(RED,s*30,-17,s*48,-8+sway)
			line(RED,s*29,-17,s*47,-27+sway)
			line(F2,s*31,-17,s*39,-22+sway)
			line(GD,s*25,-9,s*29,-23,3)
			line(G,s*26,-10,s*30,-24)
			p(VOID,[s*12,24,s*32,-4,s*56,-12+sway,s*44,1+sway,s*51,10+sway,s*41,14+sway,s*38,32+sway,s*31,28,s*19,42])
			p(BLOOD,[s*15,24,s*32,-2,s*53,-10+sway,s*41,2+sway,s*48,9+sway,s*37,13+sway,s*36,28+sway,s*30,24,s*20,39])
			p(RUBY,[s*18,22,s*34,0,s*50,-8+sway,s*34,10+sway,s*31,20])
			line(VOID,s*33,1,s*39,29+sway,3)
			line(RED,s*33,0,s*41,11+sway,2)
			line(G,s*33,0,s*52,-10+sway)
			line(FIRE,s*21,28,s*26,14,2)
	elif harbor:
		for i in 11:
			var link_x:=-27-roundi(17*sin(i*PI/10.0))+sway
			var link_y:=10+5*i
			var width:=2+i%2*2
			orb(VOID,link_x,link_y,width,4)
			orb(edge,link_x,link_y,width-1,3)
			orb(INK,link_x,link_y,1,2)
			box(FLARE,link_x-width+1,link_y-1)
		for i in 3:
			var bubble_y:=-6-roundi(fmod(phase/TAU*21+7*i,21))
			var bubble_x:=-17-i*3+sway
			orb(rim,bubble_x,bubble_y,2,2)
			orb(shade,bubble_x,bubble_y,1,1)
			box(IVORY,bubble_x-1,bubble_y-1)
	elif breaker:
		stone_pauldron(22,1)
	if not magic:
		origin()
		for side in [1,-1]:
			var step:int=roundi((13 if titan else 9)*maxf(0.0,cos(phase)*side)) if run else 0
			var foot:=Vector2(side*((5 if run else b)+motion),-5-step)
			var knee:=Vector2(foot.x+3+step*0.7,-roundi(h*0.35)+lift-step*0.48)
			var hip:=Vector2(side*b*0.5,-h*0.52+lift)
			var width:=13 if titan else 8
			rod(hip,knee,width,INK,plate,edge if (harbor or breaker) else PURPLE)
			rod(knee,foot,width,VOID,BOOT,edge)
			var x:=roundi(knee.x)
			var y:=roundi(knee.y)
			orb(INK,x,y,width-1,width-3)
			orb(plate,x,y,width-3,width-4)
			line(rim,x-width+3,y-3,x+1,y+1,2)
			line(jewel if (harbor or breaker) else F2,x+1,y+1,x+width-3,y-3)
			if harbor:
				orb(GD,x,y,3,3)
				orb(G,x,y,2,2)
				box(GL,x-1,y-1,2)
			elif breaker:
				line(GD,x-7,y+2,x,y+5,2)
				line(G,x,y+5,x+7,y+2,2)
			x=roundi(foot.x)+3
			p(VOID,[x-width,-6-step,x+1,-8-step,x+width,-2-step,x+width,-step,x-width,-1-step])
			box(LEAD,x-width+1,-4-step,width,2)
			box(rim,x+width-5,-2-step,4)
			line(SH,x-width+1,-5-step,x,-6-step)
			line(LEAD,x-5,-9-step,x+3,-10-step,2)
	else:
		sy+=sway-3
		origin(lean,sy)
		p(INK,[-9,12,-12,27,-20,49,-6,44,-1,54,6,45,17,49,9,16])
		p(PURPLE,[-7,22,-12,35,-17,46,-7,41,-1,50,6,41,14,46,7,22])
		p(VOID,[-4,23,-7,41,0,46,5,37,6,23])
		line(MAG,6,27,0,46)
		line(FLARE,-5,29,-3,37)
		for i in 3:
			var z:=phase+i*TAU/3
			var sx:=roundi(19*cos(z))
			var wy:=48+roundi(4*sin(z))
			orb(MAG,sx,wy,1,2)
			box(FLARE,sx,wy-1,1,2)
	origin(lean,sy)
	var stomach:=roundi(h*0.5)
	p(VOID,[-b,6,-b+3,stomach,b-2,stomach,b,7,0,2])
	for i in 3:
		var yy:=stomach-4-i*(6 if titan else 4)
		p(plate,[-b+4,yy-5,3,yy-1,b-4,yy-5,b-4,yy,3,yy+4,-b+4,yy])
		line(shade,-b+4,yy,3,yy+4,2)
		line(rim,3,yy+4,b-4,yy)
	p(INK,[-b,6,0,2,b,6,b-1,15,5,stomach-4,-b,16])
	p(plate,[-b+2,7,0,3,b-2,6,b-2,14,5,stomach-7,-b+2,15])
	line(edge,-b+3,8,0,4,2)
	line(rim,-b+4,13,5,stomach-8,2)
	line(jewel,5,stomach-8,b-2,13,2)
	var heart:=16 if titan else 13
	orb(VOID,5,heart,6,7)
	orb(shade,5,heart,5,6)
	orb(rim,5,heart,4,5)
	orb(jewel,5,heart,2,4)
	box(IVORY,5,heart-3,1,5)
	if not (harbor or breaker):
		horn(-4,-4,-1,19 if titan else 16,GD if titan else SH)
		horn(10,-4,1,19 if titan else 16,GD if titan else SH)
	orb(VOID,3,0,12 if titan else 10,12 if titan else 10)
	orb(LEAD,3,0,10 if titan else 8,10 if titan else 8)
	if magic:
		p(PURPLE,[-11,8,-9,-7,2,-14,13,-8,16,10,4,3])
		p(VOID,[-6,8,-4,-4,3,-9,11,-4,12,6,3,10])
		line(MAG,2,-10,11,-5,2)
	else:
		p(INK,[-7,-6,-2,-11,1,-17,6,-11,10,-9,15,-3,8,-1,6,8,2,5,0,-1])
		p(SH,[-6,-5,0,-9,2,-13,6,-9,11,-6,5,-4,2,1])
		p(LEAD,[-6,-4,1,-8,4,-4,3,0])
		if winged:
			p(INK,[-6,-5,-6,-15,0,-10,4,-21,7,-10,13,-14,12,-7,4,-3])
			p(GD,[-4,-7,-5,-13,1,-8,4,-19,7,-8,12,-12,10,-7,4,-5])
			line(G,4,-18,5,-8)
			line(F2,-4,-11,1,-7)
			line(F2,7,-8,11,-11)
			star(4,-7,F2)
	line(VOID,-3,0,5,4,4)
	line(VOID,8,3,13,0,4)
	line(rim,-2,-1,5,2,3)
	line(rim,8,2,13,-1,3)
	line(jewel,-2,-1,5,2)
	line(jewel,8,2,13,-1)
	box(IVORY,3,1,2)
	for i in 3: box(VOID,3+3*i,5,2,4)
	if harbor: harbor_helm()
	elif breaker: breaker_helm()
	var u:=roundi(swing*8)
	var x:=b+6+u
	var y:=24+sway
	rod(Vector2(b-4,10),Vector2(x,y),9,INK,plate,edge)
	if harbor: sea_anchor(x,y)
	elif breaker: basalt_maul(x,y)
	elif magic:
		line(VOID,x+1,-5,x-4,52,5)
		line(0x80519d,x+1,-5,x-4,52,2)
		line(MAG,x+2,-5,x-3,52)
		orb(VOID,x+1,-4,9,10)
		orb(PURPLE,x+1,-4,7,8)
		orb(MAG,x+1,-4,5,6)
		orb(FLARE,x+1,-4,3,4)
		orb(IVORY,x+1,-4,1,2)
		if hit:
			for i in 6:
				var q:=Vector2.from_angle(phase+TAU*i/6.0)*13.0
				orb(FLARE,x+roundi(q.x),roundi(q.y)-4,1,2)
	else:
		var angle:=-1.04 if not hit else -0.47+swing*0.94
		var l:=49 if titan else 30
		var v:=Vector2.from_angle(angle)
		var tip:=Vector2(x,y)+v*l
		var end:=tip+v*4
		var top:=Vector2(x,y)+v*9
		rod(Vector2(x,y),top,3,BLOOD,RED,0)
		rod(top,tip,10 if titan else 7,VOID,LEAD,SH)
		line(rim,roundi(top.x),roundi(top.y),roundi(end.x),roundi(end.y),3)
		line(jewel,roundi(top.x),roundi(top.y),roundi(end.x),roundi(end.y))
		var a:=top+v.orthogonal()*9
		var z:=top-v.orthogonal()*9
		rod(a,z,3,shade,rim,G)
		if titan:
			for i in 3:
				var barb:=top+v*(7+i*9)+v.orthogonal()*4
				var point:=barb-v*4+v.orthogonal()*6
				rod(barb,point,2,BLOOD,rim,0)
	orb(VOID,x,y,6,6)
	orb(plate,x,y,4,4)
	line(rim,x-2,y-3,x+4,y-1,2)
	var arm:=Vector2(-b+4,12)
	var hand:=Vector2(-b+6,stomach+3+sway)
	if hit and magic: hand=Vector2(20,15)
	rod(arm,hand,12 if titan else 8,INK,plate,edge)
	var a:=roundi(arm.x)
	orb(VOID,a,12,b-2,10)
	orb(LEAD,a,11,b-4,8)
	line(SH,a-6,6,a+4,4,2)
	line(rim,a-8,12,a,17,2)
	line(jewel,a,17,a+7,13)
	if winged:
		line(SH,a-9,10,a-3,7,2)
		line(SH,a+3,8,a+9,10)
		star(a,10,F2)
	if harbor:
		harbor_pauldron()
	elif breaker:
		stone_pauldron(-22,-1)
	else:
		for i in 3:
			p(INK,[a-6+6*i,9,a-12+6*i,-3,a+6*i,7])
			line(rim,a-11+6*i,-2,a-6+6*i,5)
	x=roundi(hand.x)
	y=roundi(hand.y)
	orb(VOID,x,y,7,7)
	orb(plate,x,y,6,5)
	for i in 3:
		line(edge,x-4+i*4,y,x-2+i*4,y+5,3)
		line(jewel,x-2+i*4,y+5,x+i*4,y+8)

# The gatekeeper wears brass-rimmed salvage armor and a luminous diving bell.
func harbor_helm():
	orb(VOID,2,-18,7,7)
	orb(GD,2,-18,5,5)
	orb(INK,2,-18,3,3)
	line(GL,-2,-20,1,-22)
	p(INK,[-14,8,-15,-8,-8,-17,11,-17,18,-8,18,8,9,14,-6,13])
	p(0x215e71,[-12,7,-13,-7,-6,-15,10,-15,16,-7,16,7,9,12,-5,11])
	p(0x5ea9b1,[-12,-7,-6,-15,9,-15,13,-11,1,-12])
	line(FLARE,-9,-10,-4,-14)
	orb(VOID,5,-2,11,11)
	orb(GD,5,-2,10,10)
	orb(G,5,-2,9,9)
	orb(INK,5,-2,8,8)
	orb(0x0c7d93,6,-2,7,7)
	orb(0x23d9da,6,-2,6,5)
	orb(0xe3ffff,8,-3,3,3)
	line(INK,-1,1,11,1,2)
	for i in 3:
		box(INK,3+i*4,-9,1,14)
		box(GL,2+i*4,-12)
	box(0x153847,-15,-4,7,9)
	box(G,-13,-3,3,7)
	box(GL,-13,-4,3)
	line(0x18858e,-7,8,6,12,2)
	line(FLARE,6,12,13,9)

func harbor_pauldron():
	p(VOID,[-38,16,-33,1,-23,-5,-11,-3,-3,9,-8,22,-17,28,-32,24])
	p(0x123a52,[-36,15,-31,2,-23,-3,-12,-1,-5,9,-9,21,-17,26,-31,22])
	p(0x2f7f8b,[-35,14,-30,3,-23,-2,-12,0,-6,10,-16,22])
	p(0x72bfbe,[-32,6,-23,-2,-12,0,-10,3,-23,2])
	line(G,-35,15,-17,23,3)
	line(GL,-17,23,-7,14,2)
	orb(INK,-21,10,9,9)
	orb(0x145268,-21,10,8,8)
	orb(GL,-21,5,3,3)
	orb(INK,-21,5,1,1)
	line(GL,-21,7,-21,16,2)
	line(GL,-25,9,-17,9)
	for s in [-1,1]:
		line(G,-21,16,-21+5*s,13,2)
		line(GL,-21+5*s,13,-21+5*s,11,2)
	orb(VOID,-15,34,9,9)
	orb(0x1d6673,-15,33,7,7)
	line(G,-21,34,-16,38,2)
	line(GL,-16,38,-10,35,2)

func sea_anchor(x:int,y:int):
	x+=8+roundi(11*swing)
	y+=roundi(12*swing)
	rod(Vector2(x-8-roundi(11*swing),y-roundi(12*swing)),Vector2(x,y),4,INK,0x318c94,G)
	orb(VOID,x,y-35,7,7)
	orb(G,x,y-35,5,5)
	orb(INK,x,y-35,3,3)
	rod(Vector2(x,y-29),Vector2(x,y+20),6,0x133749,0x438ba1,FLARE)
	rod(Vector2(x-10,y-21),Vector2(x+10,y-21),4,GD,G,GL)
	for s in [-1,1]:
		rod(Vector2(x,y+22),Vector2(x+s*13,y+13),6,0x123745,0x488998,FLARE)
		p(VOID,[x+s*8,y+9,x+s*19,y+1,x+s*20,y+19,x+s*13,y+14])
		p(0x438ba1,[x+s*10,y+9,x+s*18,y+4,x+s*18,y+17,x+s*13,y+13])
		line(FLARE,x+s*10,y+9,x+s*18,y+4)
		line(G,x+s*15,y+9,x+s*17,y+6)
	orb(GD,x,y+19,4,4)
	orb(GL,x,y+19,2,2)

# The breaker carries its fortress silhouette in stepped masonry and bent horns.
func stone_pauldron(x:int,s:int):
	var o:=dx
	dx+=x
	p(VOID,[-20,16,-18,-2,-11,-8,9,-9,19,-1,22,14,10,25,-10,23])
	p(0x664746,[-18,14,-16,-1,-11,-6,9,-7,17,0,20,13,9,23,-10,21])
	for i in 3:
		var z:=-15+i*11
		var y:=-12 if i==1 else -9
		box(INK,z,y,10,17)
		box(0x987769,z+1,y+1,8,14)
		box(0x473543,z+1,y+8,8,7)
		box(0xf6c780,z+1,y+1,8,2)
		line(0x644c4b,z+6,y+4,z+3,y+8)
		line(GD,z+2,y+7,z+6,y+11)
	p(0x3e2d3d,[-17,7,16,6,20,14,9,21,-8,20,-17,14])
	line(0xa15c2e,-16,7,16,6,3)
	line(GL,-15,6,15,5)
	line(G,-16,14,0,21,3)
	line(G,0,21,17,13,3)
	line(GL,-15,13,0,20)
	p(GD,[-6,10,0,6,7,10,0,19])
	p(G,[-4,10,0,7,5,10,0,17])
	p(IVORY,[-3,10,0,8,3,10,0,13])
	line(G,15*s,1,20*s,-6,3)
	line(GL,16*s,0,21*s,-8)
	dx=o

func breaker_helm():
	for s in [-1,1]:
		p(INK,[3+s*7,0,3+s*20,-8,3+s*26,-24,3+s*14,-16,3+s*7,-14])
		p(GD,[3+s*8,-2,3+s*19,-9,3+s*24,-22,3+s*13,-14,3+s*7,-12])
		p(G,[3+s*9,-8,3+s*18,-11,3+s*24,-22,3+s*13,-14])
		line(GL,3+s*17,-15,3+s*24,-22,2)
		line(0x854122,3+s*12,-14,3+s*16,-9,2)
	p(VOID,[-10,-6,-6,-15,2,-19,12,-14,16,-5,11,11,5,15,-6,10])
	p(0x765846,[-9,-6,-5,-14,2,-17,11,-13,15,-5,10,9,5,13,-5,8])
	p(0xbd8650,[-8,-7,-5,-13,2,-17,4,-10,-2,-4])
	p(INK,[-7,-6,4,-1,15,-7,10,7,4,10,-4,6])
	line(G,-7,-6,4,-1,3)
	line(GL,4,-1,14,-6,3)
	line(FIRE,-3,-1,4,2,3)
	line(FIRE,8,2,13,-2,3)
	line(GL,-2,-1,4,2)
	line(GL,8,2,13,-2)
	box(GD,5,-3,3,12)
	box(G,5,-2,1,10)
	star(4,-7,GL)
	line(GD,-6,7,4,12,3)
	line(G,4,12,12,6,2)

func basalt_maul(x:int,y:int):
	var head:=Vector2(x+18+roundi(18*swing),y-33+roundi(44*swing))
	rod(Vector2(x,y),head,7,0x56313a,0x9e6345,G)
	var a:=roundi(head.x)
	var b:=roundi(head.y)
	box(VOID,a-13,b-16,27,32)
	box(0x594454,a-11,b-14,23,28)
	box(0x997663,a-10,b-13,19,6)
	box(0x352e40,a-10,b-3,22,15)
	box(0x704c41,a-9,b+2,19,9)
	for side in [-1,1]:
		var z:int=a+10*side
		box(INK,z-3,b-19,7,38)
		box(GD,z-2,b-17,5,34)
		box(G,z-1,b-17,3,31)
		box(GL,z-1,b-17,3,4)
		box(GL,z-1,b+9,3,3)
	line(GD,a-2,b-11,a+2,b-3,3)
	line(RED,a+2,b-3,a-4,b+4,3)
	line(G,a-4,b+4,a+1,b+12,2)
	line(GL,a+2,b-2,a-3,b+3)
	box(GL,a-6,b-13,13)
