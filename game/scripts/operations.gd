extends RefCounted
const A=preload("res://scripts/atlas.gd")
const WORLD=preload("res://scripts/ocean.gd")
const USA=preload("res://scripts/usa.gd")
var globe:Texture2D
var america:Texture2D
var op:=0

func _texture(rows:Array)->Texture2D:
	var w=rows[0].length()
	var h=rows.size()
	var img=Image.create(w,h,false,Image.FORMAT_RGBA8)
	var colors=[Color("0b2238"),Color("215069"),Color("23485d"),Color("264c63"),Color("29556b"),Color("286478"),Color("398d86")]
	for y in h:
		for x in w:
			var idx=rows[y].unicode_at(x)-48
			var shore=false
			if idx!=0 and x>0 and x<w-1 and y>0 and y<h-1:
				shore=rows[y][x-1]!=rows[y][x] or rows[y-1][x]!=rows[y][x] or rows[y][x+1]=="0" or rows[y+1][x]=="0"
			var c:Color=colors[idx]
			if shore: c=Color("83f2cf") if idx==6 else Color("427e90")
			if (x%24==0 or y%24==0): c=c.lightened(.045)
			if idx>0 and not shore and (x*57+y*11+x*y)%13<4: c=c.darkened(.09)
			if idx==0 and not (x%24 or y%24): c=Color("3d6c81")
			img.set_pixel(x,y,c)
	return ImageTexture.create_from_image(img)

func _heading(g,tag:String,title:String)->void:
	g._rect(0,0,1280,720,g.INK)
	g._rect(53,39,5,66,g.GOLD)
	g._txt(80,33,tag,16,g.CYAN)
	g._txt(78,63,title,39,g.WHITE,true)
	g._txt(690,69,"완료한 섹터   %02d / 14"%g.p.cleared,20,g.GOLD,true,311,2)
	g._btn(1048,52,172,47,"ESC   "+("기지" if g.screen=="world" else "세계 지도"),"back",0,17)

func world(g)->void:
	_heading(g,"PACIFIC RIFT     /     UNITED COMMAND","오퍼레이션 선택")
	if not globe: globe=_texture(WORLD.ROWS)
	g.draw_texture_rect(globe,Rect2(64,131,1152,430),false)
	g.draw_rect(Rect2(64,131,1152,430),g.BORDER,false,2)
	var a=Vector2(762,331)
	var b=Vector2(899,254)
	g.draw_dashed_line(a,b,g.GOLD if g.p.cleared>=3 else g.SOFT,2,7)
	for i in 2:
		var v=a if i==0 else b
		var c=g.GOLD if i==op else g.CYAN
		if i==1 and g.p.cleared<3: c=g.SOFT
		var x=v.x-210 if i==0 else v.x+45
		var y=v.y+54 if i==0 else v.y-91
		g.draw_line(v,Vector2(x+(167 if i==0 else 0),y+24),c,2)
		g.draw_arc(v,12+3*sin(g.time*3),0,TAU,32,c,2)
		g.draw_circle(v,6,c)
		g._hit(Rect2(v.x-42,v.y-39,84,78),"op/"+str(i),false)
		g._btn(x,y,167,49,["A   /   ALPHA","B   /   BRAVO"][i],"op/"+str(i),1 if i==op else 0,21)
	g._txt(426,303,"N O R T H    P A C I F I C",14,g.SOFT)
	g._txt(73,143,"90° N",13,g.SOFT)
	g._txt(84,512,"CHARLIE     /     차기 작전 대기 중",17,g.SOFT)
	for i in 2:
		var x=64+i*585
		var c=g.GOLD if op==i else g.BORDER
		var active=g._hit(Rect2(x,580,566,98),"op/"+str(i))
		g._slab(Rect2(x,580,566,98),g.LITE if active else g.DARK,g.CYAN if active else c)
		g._txt(x+25,598,["ALPHA   /   왕국 해방","BRAVO   /   미국 본토 탈환"][i],24,g.WHITE,true)
		g._txt(x+26,638,"북태평양   ·   %d / 3"%mini(3,g.p.cleared) if i==0 else ("미국   ·   %d / 11"%maxi(0,g.p.cleared-3) if g.p.cleared>=3 else "잠금   ·   알파 완료 필요"),17,g.CYAN if i==0 or g.p.cleared>=3 else g.SOFT)
		g._txt(x+511,612,">",27,g.GOLD,true)
	g._txt(67,691,"← →   작전 변경     /     ENTER   지도 열기",14,g.SOFT)

func select(g,i:int)->void:
	if i==1 and g.p.cleared<3:
		g._message("알파의 세 섹터를 완료하면 브라보가 열립니다.")
		return
	op=i
	if i==0: g.sector=clampi(g.p.mark,1,3)
	else: g.sector=clampi(g.p.mark,4,14)
	g._show("map")

# A dedicated border pass compares unique FIPS codes before assigning colors.
# The equal-color test in the old terrain renderer erased real state lines.
func _states_texture() -> Texture2D:
	var cells=USA.states()
	var w:int=USA.WIDTH
	var h:int=USA.HEIGHT
	var img=Image.create(w,h,false,Image.FORMAT_RGBA8)
	var terrain:=[Color("1d404f"),Color("244a58"),Color("284e60"),Color("224956")]
	var ocean:=Color("0a1e31")
	var coast:=Color("7bbbb9")
	var border:=Color("5e8e97")
	for y in h:
		for x in w:
			var n:=y*w+x
			var id:int=cells[n]
			var c:Color=ocean
			if id>0:
				c=terrain[id%terrain.size()]
				if cells[n-1]==0 or cells[n-w]==0 or cells[n+w]==0 or cells[n+1]==0:
					c=coast
				elif cells[n-1]!=id or cells[n-w]!=id:
					c=border
				elif (x*57+y*11+x*y)%13<4:
					c=c.darkened(0.073)
			elif (x%32==0 or y%32==0):
				c=Color("113049")
			if x%32==0 and y%32==0: c=c.lightened(0.16)
			img.set_pixel(x,y,c)
	return ImageTexture.create_from_image(img)

const MAP_ORIGIN:=Vector2(49,130)
const PIN_OFFSETS:=[Vector2(-26,19),Vector2(-9,-32),Vector2(29,11),
	Vector2(-22,-14),Vector2.ZERO,Vector2(9,-20),Vector2(19,6),
	Vector2(-8,5),Vector2(29,-14),Vector2(62,27),Vector2(41,-14)]
const REGION_TEXT:=[
	["WA",64,45],["OR",69,102],["CA",65,201],["ID",147,112],
	["MT",213,60],["WY",240,121],["UT",187,175],["CO",266,183],
	["NM",260,261],["TX",314,315],["OK",386,246],["NE",349,144],
	["SD",342,94],["ND",342,43],["MN",420,68],["IA",428,135],
	["MO",451,195],["AR",437,257],["LA",441,318],["MS",478,285],
	["WI",479,91],["MI",545,107],["IN",522,172],["OH",564,165],
	["TN",515,242],["AL",514,296],["FL",575,352],["SC",590,271],
	["NC",615,245],["VA",620,218],["PA",639,147],["NY",661,114],["ME",735,78],
	["NV",137,153],["AZ",197,280],["KS",399,185],["IL",484,167],
	["KY",515,210],["GA",565,305]
]

static func location(i:int) -> Vector2:
	var pair=A.LOCATIONS[i]
	# Use the cell containing the coordinates. At Chicago the shoreline
	# straddles the pixel center, so anchor to its adjacent land pixel.
	var pixel:=Vector2((pair[0]+126)*USA.WIDTH/61.0,(50-pair[1])*USA.HEIGHT/26.0).floor()
	if i==5: pixel.x-=1
	return MAP_ORIGIN+pixel

func us(g)->void:
	_heading(g,"BRAVO     /     NORTH AMERICA","미국 본토 탈환")
	if not america: america=_states_texture()
	g.draw_texture(america,MAP_ORIGIN)
	g.draw_rect(Rect2(MAP_ORIGIN,Vector2(USA.WIDTH,USA.HEIGHT)),g.BORDER,false,2)
	for region in REGION_TEXT:
		g._txt(MAP_ORIGIN.x+region[1]-12,MAP_ORIGIN.y+region[2]-7,region[0],11,Color("92b7bb"),false,24,1)
	g._txt(78,480,"P A C I F I C",13,Color("52788e"))
	g._txt(732,427,"A T L A N T I C",12,Color("52788e"))
	g._txt(68,537,"U.S. CENSUS    /    2025",12,g.SOFT)
	var points:=[]
	for i in 11:
		var loc:=location(i)
		var point:Vector2=loc+PIN_OFFSETS[i]
		points.append(point)
		if i>0:
			g.draw_dashed_line(points[i-1],point,Color("071b2b"),3,6)
			g.draw_dashed_line(points[i-1],point,g.CYAN if i+3<=g.p.cleared else Color("678aa1"),1.5,6)
	for i in 11:
		var s:=i+4
		var sel:bool=s==g.sector
		var locked:bool=s>g.p.cleared+1
		var pt:Vector2=points[i]
		var loc:=location(i)
		var hot=g._hit(Rect2(pt-Vector2(19,19),Vector2(38,38)),"area/"+str(s),false)
		var c:Color=g.GOLD if sel or hot else (g.CYAN if not locked else g.SOFT)
		if loc.distance_to(pt)>17:
			g.draw_line(loc,pt,g.INK,3)
			g.draw_line(loc,pt,c,1)
			g.draw_circle(loc,4,g.INK)
			g.draw_circle(loc,2.5,c)
		if sel: g.draw_arc(pt,23+sin(g.time*4)*3,0,TAU,35,c,2)
		g.draw_circle(pt,17,c if sel else g.INK)
		g.draw_arc(pt,16,0,TAU,34,c,2)
		g._txt(pt.x-15,pt.y-8,"%02d"%(i+1),17,g.INK if sel else c,true,30,1)
		var y=129+41*i
		var hover=g._hit(Rect2(873,y,356,37),"area/"+str(s))
		g._rect(873,y,356,36,g.LITE if sel or hover else g.DARK)
		if sel: g._rect(873,y,4,36,c)
		g._txt(889,y+9,A.code(s),16,c,true)
		g._txt(952,y+8,A.AREAS[s-1],18,g.SOFT if locked else g.WHITE,true,182)
		g._txt(1141,y+9,"잠금" if locked else ("완료" if s<=g.p.cleared else "출격"),15,c,false,72,2)
	var idx=g.sector-1
	g._rect(49,596,1180,2,g.BORDER)
	g._txt(52,616,A.STATES[idx]+"   /   "+A.AREAS[idx],25,g.GOLD,true,455)
	g._txt(518,620,A.BOSSES[idx],18,g.RED,true,298)
	g._txt(53,658,A.GOALS[idx],18,g.WHITE,false,802)
	g._btn(877,619,350,61,"목적지 지정" if g.map_mode else "출격 준비    >","select",1,23)

