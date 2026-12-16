extends RefCounted
# Lines follow the live portrait anchor. Story events never stop the simulation.
var pending:Array=[]
var who:=-1
var line:=""
var glyphs:=0
var tick:=0.0
var hold:=0.0
var blip:=0.0
var page:=0
var pages:Array=[]
var log_lines:Array=[]

func reset()->void:
	pending.clear()
	who=-1
	line=""
	glyphs=0
	page=0
	tick=0
	blip=0
	hold=0
	log_lines=[]

func enqueue(id:int,s:String)->void:
	pending.append([id,s])

func script(lines:Array)->void:
	for a in lines: enqueue(a[0],a[1])

func active()->bool:
	return who>=0 or not pending.is_empty()

func next()->void:
	if glyphs<line.length():
		glyphs=line.length()
		hold=1.8
	else:
		who=-1
		hold=0

func update(g,dt:float)->void:
	if who<0 and not pending.is_empty():
		var entry=pending.pop_front()
		who=entry[0]
		line=entry[1]
		glyphs=0
		tick=0
		hold=1.55+minf(1.1,line.length()*.033)
		log_lines.append(entry)
		if log_lines.size()>90: log_lines.pop_front()
		if not g.p.run.is_empty(): g.p.run.logs=log_lines
	if who>=0:
		blip-=dt
		if glyphs<line.length():
			tick-=dt
			while tick<=0 and glyphs<line.length():
				var ch=line[glyphs]
				glyphs+=1
				tick+=1.0/g.p.text_speed
				if ch in [".","!","?",",","…"]: tick+=.13
				elif ch!=" " and blip<=0:
					g.snd.say(who,ch.unicode_at(0)+glyphs)
					blip=.061
		else:
			hold-=dt
			if hold<=0: who=-1
	if is_instance_valid(g.fight):
		for h in g.fight.actors:
			h.speaking=h.id==who and glyphs<line.length()
			h.victory=g.settled and g.result.get("won",false)
	if who>=0 or hold<=0: g.queue_redraw()

func _outline(g,x:float,y:float,s:String,c:Color,w:float)->void:
	for d in [Vector2(0,-2),Vector2(0,2),Vector2(-2,0),Vector2(2,0),Vector2(-2,2),Vector2(2,2),Vector2(-2,-2),Vector2(2,-2)]:
		g._txt(x+d.x,y+d.y,s,18,Color("020812"),false,w,1)
	g._txt(x,y,s,18,c,false,w,1)

func draw(g)->void:
	if who<0 or not glyphs: return
	var at:Vector2
	if g.screen=="lobby":
		at=Vector2((g.location if g.lead==who else g.ally_x)*2,371)
	elif is_instance_valid(g.fight):
		at=g.fight.hud.anchors[who]*2
		if at.is_zero_approx(): return
		at.y-=8
	else: return
	var split=line.length()
	if split>21:
		split=19
		for i in range(20,9,-1):
			if line[i]==" ":
				split=i
				break
	var a=line.left(glyphs)
	var w=390
	var x=clampf(at.x-w/2.0,10,750-w if g.screen=="bag" else 1270-w)
	var y=clampf(at.y-(64 if split<line.length() else 41),76,517)
	if g.screen=="cards" and y<244: return
	if g.screen=="lobby": y=351 if split>=line.length() else 209
	var c=Color("fff4ce") if who else Color("dcffff")
	_outline(g,x,y,a.left(split),c,w)
	if glyphs>split: _outline(g,x,y+23,a.substr(split).strip_edges(),c,w)
	if absf(x+w/2.0-at.x)>80:
		g.draw_dashed_line(Vector2(x+w*.5,y+28),at,c,1,5)

func history(g)->void:
	g._frame("무전 기록","COMMS    /    "+g.AREAS[g.sector-1])
	var count=log_lines.size()
	var offset=maxi(0,count-8*(page+1))
	if not count: g._txt(109,222,"아직 기록된 대사가 없습니다.",20,g.SOFT)
	for i in range(offset,count-page*8):
		var entry=log_lines[i]
		var y=192+(i-offset)*46
		g._rect(108,y,1064,39,g.DARK)
		g._txt(126,y+9,g.NAMES[entry[0]],18,g.GOLD if entry[0] else g.CYAN,true,173)
		g._txt(318,y+9,entry[1],18,g.WHITE,false,835)
	if offset>0: g._btn(107,599,173,45,"이전 기록","log/1",0,18)
	if page>0: g._btn(302,599,173,45,"최근 기록","log/-1",0,18)
	g._btn(960,599,213,45,"ESC   돌아가기","back",0,18)
