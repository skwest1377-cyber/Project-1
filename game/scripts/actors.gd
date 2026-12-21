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
var img:Image
var emitter:=Vector2.INF
var nozzle:=Vector2.INF
var dx := 0
var dy := 0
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
var charge:=0
var diving:=false
const HeroArt=preload("res://scripts/hero_art.gd")
const Bravo=preload("res://scripts/art_bravo.gd")
const EMOTES:=["idle","focus","attack","hit","lowHP","talk","victory","down"]
const VAULT_DURATION:=0.42
const AIM_STEP:=PI/36.0
const SELF_ACTIONS:=["vault","reload","pickup","revive","swap","switch","land","inspect"]

## Only discrete pose values belong in the frame cache, never a cursor or a timer.
static func _pose(kind:String,action:String,t:float,h:Dictionary)->Dictionary:
	var state:=action
	var frame:=-1
	var aim:Vector2=h.get("aim",Vector2.RIGHT)
	var visual:float=h.get("visual_aim",atan2(aim.y,absf(aim.x)))
	var angle:=clampi(int(h.get("pose_pitch",roundi(visual/AIM_STEP))),-18,18)
	# World travel is independent of the weapon's facing. Only eight relative
	# directions (plus planted) enter the sprite cache, never raw velocities.
	var travel:=Vector2(float(h.get("vx",0.0))*signf(h.get("face",1)),float(h.get("vdepth",0.0))/.78)
	var gait:=Vector2i.ZERO
	if travel.length()>5.0:
		gait=Vector2i(Vector2.from_angle(snappedf(travel.angle(),PI*.25)).round())
	if h.get("gait_key",-1)>=0: gait=Vector2i(Vector2.from_angle(h.gait_key*PI*.25).round())
	var in_air:=0
	var width:=76
	var chain:int=h.get("combo",0)
	var gear:int=h.get("slot",(0 if kind=="brad" else 3)+(1 if action=="alt" else 0))
	var reload_from_empty := false
	var low:bool=h.get("crouch",false)
	var active_hit:=action in ["attack","alt","melee"]
	var bore_angle:=angle
	if kind=="brad" and gear<2 and active_hit:
		bore_angle=clampi(roundi(atan2(aim.y,absf(aim.x))/AIM_STEP),-18,18)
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
		elif h.get("inspect",0.0)>0 and h.get("checking",true) and action=="idle" and not h.get("precision",false):
			state="inspect"
			frame=clampi(roundi(11*(1.0-float(h.inspect)/2.0)),0,11)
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
			state="crouchwalk" if maxf(absf(h.get("vx",0.0)),absf(h.get("vdepth",0.0)))>5.0 or action in ["crouchwalk","run"] else "crouch"
	if state in SELF_ACTIONS or state=="down": angle=0
	if action in ["crouch","crouchwalk","peek"]: low=true
	var peek_default:=1.0 if low and (h.get("peek",false) or action=="peek") else 0.0
	var rise:=roundi(6.0*clampf(h.get("visual_peek",peek_default),0,1)) if low else 0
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
	var mods:=HeroArt.Held.Mods.loadout(gear,h,frame if state=="reload" else -1) if kind=="brad" and gear<2 else []
	return {"state":state,"mods":mods,"cloth":h.get("cloth",0),"gait":gait,"f":frame,"aim":angle,"bore":bore_angle,"air":in_air,"reach":width,
		"low":low,"lift":clampi(roundi(h.get("sight_lift",float(h.get("precision",false)))*4.),0,4) if kind=="brad" and gear<2 else 0,"rise":rise,"peek":low and (h.get("peek",false) or action=="peek"),
		"slot":gear,"empty":reload_from_empty,"combo":chain if kind=="hikari" and active_hit else 0,
		"parry":show_counter,"precision":h.get("precision",false),"emotion":mood,
		"talking":bool(h.get("speaking",false)) or mood=="talk",
		"blink":state=="idle" and HeroArt.blinking(kind,t)}

static func draw(canvas:CanvasItem,kind:String,pos:Vector2,facing:int,action:String,t:float,palette:int=0,scale_factor:float=1.0,run_time:float=-1.0,pose:Dictionary={}) -> Array:
	var params:Dictionary={}
	if kind in ["brad","hikari"]:
		params=_pose(kind,action,t,pose)
		if kind=="brad": params.left_row=facing<0
		action=params.state
	else:
		if kind=="boss" and palette>=3:
			palette=3+clampi(pose.get("boss_skin",palette-3),0,10)
		if pose.get("wind",0.0)>0:
			params.charge=clampi(1+floori(5*(1.-pose.wind/maxf(.01,pose.get("wind_total",1.0)))),1,5)
		if pose.get("flight","")=="dive": params.diving=true
	var rate := 10
	var count := 12
	match action:
		"run": rate=20
		"crouchwalk": rate=15
		"idle": rate=5 if kind in ["brad","hikari"] else 10
		"attack","melee","alt": rate=28
		"jump","guard","hurt","dodge": rate=14
		"down": count=1
	var frame := int(maxf(t,0.0)*rate)%count
	if action in ["attack","alt","melee"]:
		var duration:=0.35
		match kind:
			"brad": duration=0.12 if action=="attack" else (0.16 if action=="alt" else 0.30)
			"hikari": duration=0.46 if action=="alt" else 0.32
			"mage","boss": duration=0.46
			"bat","imp": duration=0.25
		frame=clampi(int(t*12.0/duration),0,11)
		if kind=="brad" and action=="attack" and params.slot==0: frame=mini(3,frame/3)
	if params.get("f",-1)>=0: frame=params.f
	# A planted crouch boot travels 5 pixels per cell (regular steps ~8).
	var pace:=32 if params.get("low",false) else 20
	var stride:=int(run_time*pace)%12 if run_time>=0.0 else -1
	if action in ["run","crouchwalk"] and pose.has("walk_cycle"):
		frame=posmod(floori(pose.walk_cycle*pace),12)
		stride=frame
	if action in SELF_ACTIONS or params.get("air",0)>0: stride=-1
	if action in ["reload","switch","guard"] and maxf(absf(pose.get("vx",0.0)),absf(pose.get("vdepth",0.0)))>15 and not params.get("air",0):
		stride=posmod(floori(pose.get("walk_cycle",run_time if run_time>=0.0 else t)*pace),12)
	if kind not in ["brad","hikari","boss"]: palette=0
	var key := "%s_%s_%d_%d_%d_%s"%[kind,action,palette,frame,stride,params]
	if not frames.has(key):
		var painter:=new()
		var image:Image = painter.paint(kind,action,frame,palette,stride,params)
		var used:=image.get_used_rect()
		frames[key] = [ImageTexture.create_from_image(image.get_region(used)),Vector2(used.position-BASE),painter.emitter,painter.nozzle]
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
	return frames[key]

func paint(kind:String,action:String,frame:int,palette:int,stride:int=-1,params:Dictionary={})->Image:
	img=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	if kind in ["brad","hikari"]:
		HeroArt.new().paint(self,kind,action,frame,clampi(palette,0,2),stride,params)
		return img
	f=frame
	act=action
	run=act=="run" or act=="crouchwalk"
	hit=act in ["attack","alt","melee"]
	phase=TAU*f/12.0
	motion=roundi(sin(phase)*14) if run else 0
	sway=roundi(2*sin(phase))
	lift=roundi(2*cos(phase*2)) if run else roundi(sin(phase))
	lean=5 if run else 0
	if hit:
		swing=sin(PI*pow(f/11.0,0.68))
		lean=roundi(swing*6)-1
		lift=roundi(swing*3)
	match act:
		"jump": lean=4; lift=1
		"hurt","down": lean=-6; lift=4
		"dodge": lean=12; lift=2
		"guard": lean=1; lift=5
	charge=int(params.get("charge",0))
	diving=params.get("diving",false)
	if charge:
		lean=-charge
		lift=charge if kind in ["imp","knight"] else -charge
		swing=-charge*.10
	match kind:
		"bat": bat()
		"imp": imp()
		_:
			if kind=="boss" and palette>=3: Bravo.new().paint(self,palette-3)
			else: demon(kind,palette)
	return img

func origin(x:int=0,y:int=0):
	dx=BASE.x+x
	dy=BASE.y+y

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
	var wing:=(-14 if diving else roundi(13*sin(phase))-charge)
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
	elif charge: hand+=Vector2(-charge*2,-charge*3)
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
		var angle:=-1.04-charge*.145 if not hit else -0.47+swing*0.94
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

