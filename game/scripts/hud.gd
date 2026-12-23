extends RefCounted
## Overlay coordinates are logical 640 x 360. The camera zoom is applied only to
## world anchors, never to Korean lettering, progress marks or contextual prompts.
const Keys:=preload("res://scripts/keys.gd")
const Icons:=preload("res://scripts/art_icons.gd")
const NAVY:=Color("091323")
const WHITE:=Color("fff5df")
const CYAN:=Color("68f5ed")
const GOLD:=Color("ffcf71")
const RED:=Color("ff6b59")
const MUTE:=Color("899cb0")
const NAMES:=["브래들리","히카리"]
var anchors:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var seen:={}
var last_active:=-1
var last_order:=-1
var hint_until:=-1.0
var hint_key:=0
var hint_icon:=""
var hint_label:=""

func _plate_position(b,h:Dictionary)->Vector2:
	var height:=94.0 if h.id==1 else 90.0
	if h.hp<=0: height=51.0
	elif h.vault>0: height-=4
	elif h.crouch or h.rescue: height-=7 if h.peek else 18
	elif h.dash>0: height-=9
	var point:Vector2=b.world_to_screen(Vector2(h.x,h.y+h.get("depth",0.0)-height))
	return Vector2(clampf(roundf(point.x),36,604),clampf(roundf(point.y)-19.0,78,295))

func overhead(b,_view:Vector2)->void:
	var active:Dictionary=b.actors[b.active]
	var ally:Dictionary=b.actors[1-b.active]
	var a:=_plate_position(b,active)
	var p:=_plate_position(b,ally)
	if absf(a.x-p.x)<68 and absf(a.y-p.y)<21:
		# Prefer side by side labels when both have lines in the same exchange.
		if active.get("speaking",false) or ally.get("speaking",false) or a.y<103:
			if p.x>=a.x and a.x<=529: p.x=a.x+71
			elif a.x>=108: p.x=a.x-71
			else: p.x=a.x+71
		else:
			p.y=a.y-22
	anchors[active.id]=a
	anchors[ally.id]=p
	if b._visible(ally.x):
		_nameplate(b,ally,p,false)
	else:
		var left:bool=ally.x<b.view.x
		var tip:String="<  "+NAMES[ally.id] if left else NAMES[ally.id]+"  >"
		b._caption(5 if left else 559,210,tip,RED if ally.hp<=0 else GOLD,11,76)
		b._bar(16 if left else 570,214,54,3,float(ally.hp)/ally.maxhp,GOLD)
	_nameplate(b,active,a,true)

func _nameplate(b,h:Dictionary,pos:Vector2,lead:bool)->void:
	var x:=roundi(pos.x)
	var y:=roundi(pos.y)
	var ratio:=clampf(float(h.hp)/maxf(h.maxhp,1),0,1)
	var tint:=CYAN if lead else GOLD
	var ink:=RED if ratio<=0.25 else tint
	if h.hp<=0: tint=RED
	b._caption(x-26,y+10,NAMES[h.id],WHITE if h.hp>0 else RED,10,52)
	if h.hp<=0:
		Icons.draw(b,"heal",x-29,y+6,RED)
	elif lead:
		for i in 4:
			b._rect(x-32+i,y+3+i,9-i*2,3,NAVY)
		for i in 3:
			b._rect(x-31+i,y+4+i,7-i*2,1,tint)
	else:
		var symbol:="defend" if h.get("defend",0.0)>0 else "hold" if h.anchor>=0 else "follow"
		Icons.draw(b,symbol,x-28,y+6,tint)
	b._rect(x-27,y+12,54,5,Color(NAVY,0.85))
	b._rect(x-26,y+13,roundi(52*ratio),3,ink)
	b._rect(x-26,y+13,roundi(52*ratio),1,ink.lerp(Color.WHITE,0.48))
	for j in [-13,0,13]: b._rect(x+j,y+13,1,3,Color(NAVY,0.74))
	if h.get("defend",0.0)>0:
		b._rect(x-26,y+18,roundi(52*h.defend/6.0),1,GOLD)
	if lead and h.hp>0 and b.field.is_vehicle(h.cover):
		var side:bool=b.field.along(h.cover,h.x)
		var label:String="측면" if side else b.field.end_label(h.cover,h.x)
		b._caption(x-45,y-4,label+" 엄폐",CYAN,10,90)

func _rounds(b,h:Dictionary)->void:
	var slot:int=h.stance
	var count:int=h.ammo[slot]
	var capacity:int=h.capacity[slot]
	var tint:=RED if count<=capacity*0.2 else GOLD
	var total:int=h.mags[slot].size()
	var x:=513
	var y:=335
	if h.reload_time>0:
		b._caption(x,y,"장전 중",WHITE,11,110)
		b._bar(x,y+5,110,3,1.0-h.reload_time/maxf(h.reload_total,0.01),CYAN)
	else:
		b._caption(x,y,"%02d / %02d"%[count,capacity],tint,15,66)
		Icons.draw(b,"ammo",x+78,y-5,CYAN)
		b._caption(x+85,y,"×%d"%total,WHITE,11,29)
		b._bar(x+3,y+5,109,3,float(count)/capacity,tint)
		if slot==1:
			b._caption(x-21,y-20,"P226    좌클릭 단발",WHITE,11,140)
		elif h.inspect>0:
			b._caption(x-6,y-20,"MK18    "+("연속" if h.mode==0 else "단발"),WHITE,11,122)

func _hint(b,key:int,icon:String,label:String,time:float=1.85)->void:
	hint_key=key
	hint_icon=icon
	hint_label=label
	hint_until=b.seconds+time

func _context(b,h:Dictionary,ally:Dictionary)->void:
	var order:=2 if ally.get("defend",0.0)>0 else 1 if ally.anchor>=0 else 0
	var key:="vault" if h.crouch and b.field.can_vault(h.get("cover",-1)) else ""
	if hint_icon=="vault" and key=="": hint_until=-1.0
	if h.id==0 and h.stance<2 and h.ammo[h.stance]==0 and h.reload_time<=0:
		key="reload"
	if h.id==1 and h.riposte>0: key="riposte"
	if b.at_extraction() and not b.requested: key="extract"
	if ally.hp<=0 and b.revives>0 and absf(ally.x-h.x)<=51 and absf(h.depth-ally.depth)<=27: key="revive"
	if last_active>=0 and last_active!=b.active:
		_hint(b,KEY_TAB,"swap",NAMES[b.active]+" 교대",1.15)
	elif last_order>=0 and last_order!=order and ally.hp>0:
		_hint(b,[KEY_Q,KEY_E,KEY_T][order],["follow","hold","defend"][order],["합류","위치 사수","지점 방어 6초"][order],1.45)
	if key!="" and float(seen.get(key,-100.0))+4.0<b.seconds:
		seen[key]=b.seconds
		match key:
			"revive": _hint(b,KEY_X,"heal","소생 2초")
			"extract": _hint(b,KEY_X,"extract","철수 요청")
			"reload":
				if not h.mags[h.stance].is_empty(): _hint(b,KEY_R,"reload","장전")
				else: _hint(b,KEY_1+(1-h.stance),"swap","장비 교체")
			"vault": _hint(b,KEY_SPACE,"vault","장애물 넘기")
			"riposte": _hint(b,0,"lmb","반격",0.65)
	last_active=b.active
	last_order=order

func _draw_hint(b,h:Dictionary)->void:
	if b.seconds>hint_until:
		if b.field.is_vehicle(h.cover) and not b.field.along(h.cover,h.x):
			b._caption(15,339,Keys.label(b.profile,KEY_W)+" / "+Keys.label(b.profile,KEY_S)+"  차량 우회",GOLD,12,170,HORIZONTAL_ALIGNMENT_LEFT)
		elif not h.crouch and h.y>=b.GROUND and h.hp>0 and h.dash<=0 and b.field.beside(h.x,h.depth)>=0:
			b._caption(15,339,Keys.label(b.profile,KEY_CTRL)+"  측면 엄폐",GOLD,12,146,HORIZONTAL_ALIGNMENT_LEFT)
		return
	var remaining:=clampf((hint_until-b.seconds)*5.0,0,1)
	var tint:=Color(CYAN,remaining)
	var legend:=Keys.label(b.profile,hint_key) if hint_key else ""
	var width:=ceili(b.ui.get_string_size(legend,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x/2)+7 if hint_key else 0
	var y:=335+roundi((1.0-remaining)*4)
	if hint_key:
		b.draw_rect(Rect2(14,y-8,width,15),Color(NAVY,0.84*remaining),false,3)
		b.draw_rect(Rect2(14,y-8,width,15),tint,false,1)
		b._caption(14,y+3,legend,CYAN,10,width)
	Icons.draw(b,hint_icon,24+width,y,GOLD)
	b._caption(35+width,y+4,hint_label,WHITE,11,151,HORIZONTAL_ALIGNMENT_LEFT)

func tray(b)->void:
	if b.ui_open or b.delay>0: return
	var active:Dictionary=b.actors[b.active]
	if active.hp<=0: return
	if active.switch_time>0:
		var names:=["MK18","P226","MK3"] if active.id==0 else ["롱소드","브로드 단검"]
		b._caption(509,334,names[active.switch_to]+"  전환",WHITE,11,115)
		b._bar(513,340,110,3,1-active.switch_time/active.switch_total,CYAN)
	elif active.id==0 and active.stance<2: _rounds(b,active)
	elif active.inspect>0:
		b._caption(509,339,"MK3" if active.id==0 else ["롱소드","브로드 단검"][active.stance],GOLD,12,115)
	if not b.autoplay and b.profile.get("tips",true):
		_context(b,active,b.actors[1-b.active])
		_draw_hint(b,active)
	else:
		hint_until=-1.0
		last_active=-1
		last_order=-1
