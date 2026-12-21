extends RefCounted
const Sim=preload("res://scripts/training.gd")
const Room=preload("res://scripts/range_room.gd")
const TITLES:=["뿔 임프","밤날개","갑옷 악마","심연술사","혼합 편성"]
const ENEMIES:=["imp","bat","knight","mage"]
const NOTES:=["측면 도약과 할퀴기","공중 선회와 급강하","내려찍기와 정면 베기","마법진과 마력탄","네 종류의 악마를 번갈아 투입"]
var room
var mode:=1
var roster:=4
var quantity:=2
var lead:=0
var best:={}
var summary:={}
var training:=false
# An isolated session. Inventory edits never touch the campaign or its current expedition.
var kit:Dictionary={}

func enter(m)->void:
	m._end_combat()
	m._env(-1)
	m.snd.set_scene()
	m.at_base=false
	m.hub.cancel_walk()
	lead=m.lead
	room=Room.new()
	room.font=m.HEAD
	room.scale=Vector2(2,2)
	room.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	room.z_index=-3
	m.add_child(room)
	setup(m)

func setup(m)->void:
	m._end_combat()
	room.camera_view(0.,0.,800.)
	training=false
	kit={}
	m.snd.set_scene()
	m._show("drill")

func launch(m,selection:int)->void:
	m._end_combat()
	mode=selection
	kit=m.p.duplicate(true)
	kit.tips=false
	kit.run=m.Run.create(1,0 if mode==0 else lead,4075)
	m.fight=Sim.new()
	m.fight.scale=Vector2(2.,2.)
	m.fight.z_index=-2
	m.add_child(m.fight)
	m.fight.sound.connect(m.snd.cue)
	m.fight.camera_view.connect(room.camera_view)
	m.fight.finished.connect(finish.bind(m))
	m.fight.open(m.Run.config(kit),m.FACE,mode,roster,quantity)
	training=true
	m.settled=false
	m._show("play")

func exit_range(m)->void:
	training=false
	kit={}
	if is_instance_valid(room):
		room.visible=false
		room.queue_free()
	room=null
	m._lobby(6)

func finish(won:bool,_kills:int,_time:float,m)->void:
	if not training or not is_instance_valid(m.fight): return
	m.fight.process_mode=Node.PROCESS_MODE_DISABLED
	m.snd.cue("reload_cancel")
	var b=m.fight
	summary={"caption":b.completed,"kills":b.kills,"time":minf(60,b.seconds) if mode==2 else b.seconds,
		"accuracy":b.accuracy(),"damage":b.own_damage,"taken":b.drill_damage,"parry":b.stats.parries}
	if mode==2 and won:
		var k:=Vector2i(roster,quantity)
		best[k]=maxi(b.kills,best.get(k,0))
	m._show("drill_result")

func act(m,id:String)->void:
	match id:
		"tutorial": launch(m,0)
		"free": launch(m,1)
		"trial": launch(m,2)
		"restart": launch(m,mode)
		"exit": exit_range(m)
		"setup": setup(m)
		"back": m._resume()
		"left": roster=posmod(roster-1,TITLES.size())
		"right": roster=posmod(roster+1,TITLES.size())
		"size": quantity=1+quantity%3
		"lead": lead=1-lead
		"finish":
			m.fight.completed="훈련 종료"
			finish(false,m.fight.kills,m.fight.seconds,m)

func draw(m)->void:
	if m.screen!="drill":
		_review(m)
		return
	m._fade(0,0,1280,157,.94,0,false)
	m._txt(57,32,"U.S. ARMY     /     JOINT TRAINING CENTER",17,m.CYAN,true)
	m._txt(55,61,"모의 전투 훈련실",40,m.WHITE,true)
	m._txt(944,47,"RANGE   07",34,m.GOLD,true,280,2)
	m._txt(925,93,"연합 작전기지   •   실내 훈련동",16,m.SOFT,false,298,2)
	m._slab(Rect2(56,156,460,392),Color("091727f5"),m.BORDER,13)
	m._rect(56,156,6,59,m.CYAN)
	m._txt(83,177,"훈련 편성",23,m.WHITE,true)
	m._txt(324,180,"SIM   /   %02d"%(roster+1),17,m.SOFT,true,158,2)
	m._rect(85,223,399,1,m.BORDER)
	m._txt(87,247,"대상 악마",16,m.SOFT)
	m._txt(87,273,TITLES[roster],28,m.GOLD,true,258)
	m._txt(87,309,NOTES[roster],16,m.WHITE,false,390)
	m._btn(56,595,230,63,"기본 튜토리얼","sim/tutorial",3,22)
	m._btn(299,595,281,63,"자유 훈련 시작","sim/free",0,22)
	m._btn(593,595,244,63,"60초 도전","sim/trial",0,22)
	m._btn(1009,595,215,63,"기지로   ESC","sim/exit",0,20)
	m._btn(371,256,49,45,"<","sim/left",0,19)
	m._btn(433,256,49,45,">","sim/right",0,19)
	m._txt(87,369,"동시 투입",17,m.SOFT)
	m._btn(230,355,252,50,"%d기     /     변경"%quantity,"sim/size",0,19)
	m._txt(87,429,"선발 대원",17,m.SOFT)
	m._btn(230,417,252,50,("히카리" if lead else "브래들리")+"     /     교대","sim/lead",0,19)
	m._txt(87,494,"도전 최고 기록    %d기"%best.get(Vector2i(roster,quantity),0),17,m.CYAN)
	m._txt(363,496,"이번 실행",14,m.SOFT,false,116,2)
	var foes:Array=[roster] if roster<4 else [0,1,2,3]
	for i in foes.size():
		var x:float=894+(i-(foes.size()-1)*.5)*154
		var y:=509 if i%2==0 else 489
		var k:int=foes[i]
		var size:=1.72 if roster==4 else 2.55
		m.draw_set_transform(Vector2(x,y),0,Vector2(1,.25))
		m.draw_circle(Vector2.ZERO,69,Color("0d1e32bf"))
		m.draw_arc(Vector2.ZERO,69,0,TAU,34,m.CYAN,3)
		m.draw_arc(Vector2.ZERO,60,m.age,m.age+PI,25,m.WHITE,2)
		m.draw_set_transform(Vector2.ZERO)
		m.Actors.draw(m,ENEMIES[k],Vector2(x,y-(47 if k==1 else 0)),-1,"idle",m.age+i*.24,0,size)
	m._txt(615,532,"자유 훈련은 자동 회복  ·  60초 도전은 분대 전멸 시 종료",18,m.WHITE,true,616,1)
	m._txt(59,678,m._key(KEY_I)+"   훈련 가방     /     "+m._key(KEY_G)+"   예비 탄창 소진 시 보급     ·     훈련 중 변경한 장비는 기지에 반영되지 않습니다.",16,m.SOFT,false,1150)

func _review(m)->void:
	var paused:bool=m.screen=="drill_pause"
	var b=m.fight
	m._rect(0,0,1280,720,Color("020810a8"))
	m._slab(Rect2(251,134,778,452),Color("081624f8"),m.BORDER,18)
	m._rect(251,134,6,100,m.CYAN)
	m._txt(293,165,"RANGE   07     /     "+Sim.MODES[mode],18,m.CYAN,true)
	m._txt(291,194,"훈련 일시정지" if paused else summary.caption,35,m.WHITE,true)
	m._rect(294,260,688,1,m.BORDER)
	var values:=[str(b.kills)+"기",str(b.own_damage),b.accuracy(),str(b.drill_damage)]
	for i in 4:
		m._txt(292+i*173,285,["분대 처치","개인 피해량","사격 명중률","받은 피해"][i],17,m.SOFT)
		m._txt(292+i*173,316,values[i],30,m.GOLD if i==0 else m.WHITE,true)
	var msg:="경과 시간   %.1f초      /      분대 방어 성공   %d회"%[b.seconds if paused else summary.time,b.stats.parries]
	if mode==0: msg+="      /      실습   %d / 7"%(b.lesson+1)
	m._txt(293,380,msg,17,m.CYAN)
	if paused:
		m._btn(292,434,165,55,"훈련 계속","sim/back",1,19)
		m._btn(466,434,165,55,"다시 시작","sim/restart",0,19)
		m._btn(640,434,165,55,"결과 보기","sim/finish",0,19)
		m._btn(814,434,168,55,"기지 복귀","sim/exit",0,19)
		m._btn(292,504,339,46,"훈련 가방    "+m._key(KEY_I)+"   /   실시간","run/bag",0,17)
		m._btn(640,504,342,46,"훈련 편성 변경","sim/setup",3,17)
	else:
		m._btn(292,442,220,58,"다시 시작","sim/restart",1,20)
		m._btn(525,442,220,58,"훈련 편성","sim/setup",3,20)
		m._btn(758,442,224,58,"기지 복귀","sim/exit",0,20)
		m._txt(294,524,"장비와 탄창은 입장 전 상태로 유지됩니다.",16,m.SOFT)
