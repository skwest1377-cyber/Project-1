extends RefCounted
## Preview the live renderer. This state never modifies the active player's gear.
const POSES=["idle","run","jump","crouch","crouchwalk","peek","vault","attack","alt","melee","guard","dodge","hurt","down","revive","reload","switch"]
const LABELS=["대기","달리기","점프","웅크리기","낮은 이동","엄폐","넘기","주 장비 공격","보조 공격","근접 공격","방어","회피","피격","쓰러짐","소생","장전","장비 전환"]
const AXES:=[Vector2i(1,0),Vector2i(1,1),Vector2i(0,1),Vector2i(-1,1),Vector2i(-1,0),Vector2i(-1,-1),Vector2i(0,-1),Vector2i(1,-1)]
const TRAVEL:=["오른쪽","오른쪽 아래","아래","왼쪽 아래","왼쪽","왼쪽 위","위","오른쪽 위"]
var travel:=0
var index:=0
var angle:=0
var facing:=1
var cloth=preload("res://scripts/garment_motion.gd").new()

func tick(m,dt:float)->void:
	var action:String=POSES[index]
	var low:=action=="crouchwalk"
	var t:float=m.age*(.4 if low else 1.)
	var speed:=64.4 if low else (161.0 if action=="run" else 0.0)
	var phase:float=fposmod(m.age,1.6)/1.6
	var vy:=lerpf(-382,382,phase) if action=="jump" else ((phase-.5)*390. if action=="vault" else 0.)
	cloth.step(dt,vy,speed,t,low,action not in ["jump","vault"])


func reset():
	travel=0
	index=0
	angle=0
	facing=1

func valid(i:int,hero:int)->bool:
	return i!=9 and i!=15 if hero==1 else i!=10

func act(m,id):
	var delta=id.get_slice("/",2).to_int()
	match id.get_slice("/",1):
		"angle": angle=clampi(angle+delta,-90,90)
		"pose":
			index=posmod(index+delta,POSES.size())
			while not valid(index,m.pick): index=posmod(index+delta,POSES.size())
			m.age=0
		"face": facing=-facing
		"travel":
			if POSES[index] not in ["run","crouchwalk"]: index=1
			travel=posmod(travel+delta,AXES.size())

func draw(m):
	if not valid(index,m.pick): index=0
	var action=POSES[index]
	var phase=fposmod(m.age,1.6)/1.6
	var angle_rad=deg_to_rad(angle)
	var t=m.age
	var y=510.0
	var slot=(3 if m.pick else 0)+int(action=="alt")
	var pose={"cloth":cloth.pixel if m.pick==1 else 0,"slot":slot,"sockets":m.p.sockets,"aim":Vector2(facing*cos(angle_rad),sin(angle_rad)),"visual_aim":angle_rad}
	match action:
		"run","crouchwalk":
			pose.face=facing
			pose.vx=AXES[travel].x*161.0
			pose.vdepth=AXES[travel].y*125.58
			pose.walk_cycle=t*(.4 if action=="crouchwalk" else 1.)
		"peek":
			pose.crouch=true
			pose.peek=phase>.26 and phase<.77
			pose.visual_peek=smoothstep(.24,.35,phase)*(1.-smoothstep(.77,.9,phase))
		"jump":
			pose.vy=lerpf(-382,382,phase)
			y-=27*sin(phase*PI)
		"melee":
			pose.slot=2
			t=fposmod(t,.56)
		"attack","alt": t=fposmod(t,.55)
		"vault": pose.vault=(1.0-phase)*m.Actors.VAULT_DURATION
		"switch":
			pose.stance=int(phase>=.5)
			pose.switch_to=1-pose.stance
			pose.switch_time=(1.0-fposmod(phase*2,1.0))*.5
			pose.switch_total=.5
		"reload":
			pose.reload_time=1.6-phase*1.6
			pose.reload_total=1.6
		"revive": pose.rescue=true
		"dodge","hurt": t=fposmod(t,.47)
	m.Actors.draw(m,["brad","hikari"][m.pick],Vector2(329,y),facing,action,t,m.p.colors[m.pick],2.4,-1.0,pose)
	m._btn(632,188,38,44,"<","model/travel/-1",0,18)
	m._txt(672,199,"이동   "+TRAVEL[travel],18,m.CYAN,false,167,1)
	m._btn(840,188,38,44,">","model/travel/1",0,18)
	m._txt(902,199,"방향 선택 시 걸음 미리보기",15,m.SOFT,false,260)
	m._btn(120,518,35,37,"<","model/pose/-1",0,16)
	m._txt(155,527,LABELS[index],17,m.WHITE,false,114,1)
	m._btn(269,518,35,37,">","model/pose/1",0,16)
	m._btn(313,518,35,37,"−","model/angle/10",0,16)
	m._txt(349,527,"%d°"%[-angle],17,m.CYAN,false,61,1)
	m._btn(410,518,35,37,"+","model/angle/-10",0,16)
	m._btn(455,518,90,37,"좌우 반전","model/face/0",3,15)

