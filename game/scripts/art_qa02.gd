extends SceneTree
const Actors=preload("res://scripts/actors.gd")
var frame_count:=0
var clips:={}
const Profile=preload("res://scripts/profile.gd")
const Face=preload("res://fonts/GothicA1-SemiBold.ttf")
const K=preload("res://scripts/keys.gd")
class Example extends "res://scripts/battle.gd":
	var errors:={}
	var drawn:=0
	var names_drawn:=0
	var hints_drawn:=0
	func _caption(x:float,y:float,s:String,tint:Color,size:int,width:int,alignment:=HORIZONTAL_ALIGNMENT_CENTER)->void:
		if s in ["히카리","브래들리"]: names_drawn+=1
		if y>=320 and x<300:
			hints_drawn+=1
			if not profile.tips: errors["disabled hint"]=s
		if draw_scale==1 and (x<0 or x+width>640 or y>360):
			errors[s]=[x,y,width]
		super._caption(x,y,s,tint,size,width,alignment)
	func _text(x:float,y:float,s:String,c:=IVORY,sz:=11,width:=-1,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
		var measure:=ui.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz*2).x*0.5
		if (width>0 and width+0.1<measure) or x+measure>639:
			errors[s]=[x,y,measure,width]
		super._text(x,y,s,c,sz,width,align)
	func _draw():
		super._draw()
		var dist:Vector2=(hud.anchors[0]-hud.anchors[1]).abs()
		if dist.x<68 and dist.y<21: errors["overlapping labels"]=dist
		drawn+=1
func probe():
	var p:=Profile.new().initial()
	p.run={"sector":1,"seed":7,"room":0,"route":"normal","snapshot":{},"lead":0}
	var b:=Example.new()
	root.add_child(b)
	b.start(1,p,Face)
	b.set_process(false)
	b.delay=0.0
	var steps:=0
	for i in 15:
		b.active=i%2
		b.seconds=float(i)
		b.profile.tips=i<5 or i>=10
		if i>=3:
			b.actors[1].x=b.actors[0].x+float(i-5)
			b.actors[0].speaking=i%2==0
		for h in b.actors:
			h.crouch=bool(i%3==0)
			h.aim=Vector2.from_angle((i%7-3)*PI/9)
			h.anim="attack" if i%3==0 else "run"
			h.t=0.12
			h.inspect=i%3
			h.hp=190
		if i>=4: K.bind_key(b.profile,K.CODES[i],KEY_SHIFT if i%2==0 else KEY_SPACE)
		b.queue_redraw()
		await process_frame
	steps=b.drawn
	if b.names_drawn!=steps*2 or b.hints_drawn==0: b.errors["missing labels"]=true
	print("Drawn ",steps," names ",b.names_drawn," hints ",b.hints_drawn," layout ",b.errors)
	var status:=0 if b.errors.is_empty() else 1
	b.free()
	quit(status)

func _initialize():
	var args:=OS.get_cmdline_user_args()
	var n:=8
	var rows:=4
	var vault:="vault" in args
	var stance:="stance" in args
	var hud:="hud" in args
	if hud:
		call_deferred("probe")
		return
	var deep:="deep" in args
	var test:=Image.create(n*122,rows*115,false,Image.FORMAT_RGBA8)
	test.fill(Color.hex(0x526a79ff))
	var start:=Time.get_ticks_usec()
	for row in rows:
		var hero:="hikari" if row>=2 else "brad"
		for col in n:
			var i:=col+(row%2)*8
			var s:={"slot":0 if row==0 else 1 if row==1 else 3 if row==2 else 4,"aim":Vector2.from_angle((col-3)*PI/9.0),"sockets":[[1,5,10],[2,7,11],[],[12,16],[15,19]]}
			var action:="idle"
			if vault:
				s["vault"]=0.42*(1.0-i/15.0)
				action="vault"
			if stance:
				action=["crouch","peek","crouchwalk","reload","revive","pickup","swap","jump","attack","attack","attack","guard","land","run","dodge","melee"][i]
				s["aim"]=Vector2.RIGHT
				s["combo"]=maxi(1,col+1)
				s["parry"]=0.4 if i==11 else 0.0
				if row>=2: s["slot"]=3
			var pose:=Actors._pose(hero,action,0.34,s)
			if not vault: pose.f=4
			var pic:=Actors.new().paint(hero,pose.state,pose.f,0,-1,pose)
			var x:=col*122+54
			var y:=row*115+109
			test.fill_rect(Rect2i(x-54,y,122,2),Color.hex(0x15233aff))
			if vault:
				var u:=float(i)/15.0
				var top:=y-40+roundi(96*u*(1.0-u))
				var edge:=x+roundi(76*(1.0-u))-57
				test.fill_rect(Rect2i(edge,top,40,y-top+1),Color.hex(0x2b4662ff))
				test.fill_rect(Rect2i(edge,top,40,2),Color.hex(0x9ccecbff))
			test.blend_rect(pic,Rect2i(38,15,122,115),Vector2i(col*122,row*115))
			if deep:
				for a in ["crouch","peek","crouchwalk","reload","revive","pickup","swap","jump","attack","alt","guard","land","run","dodge","melee","vault"]:
					for f in (16 if a=="vault" else 12):
						var q:=Actors._pose(hero,a,f/24.0,s)
						var rendered:=Actors.new().paint(hero,q.state,f,0,-1,q)
						var rect:=rendered.get_used_rect()
						if rect.size.x==0 or rect.position.x==0 or rect.position.y==0 or rect.end.x>=196 or rect.end.y>=132: clips[hero+a]=rect
						frame_count+=1
	test.resize(test.get_width()*2,test.get_height()*2,Image.INTERPOLATE_NEAREST)
	print("Checked ",frame_count," frames / ",(Time.get_ticks_usec()-start)/1000,"ms / clipping ",clips)
	print("PNGDATA"+Marshalls.raw_to_base64(test.save_png_to_buffer()))
	quit()
