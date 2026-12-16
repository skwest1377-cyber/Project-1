extends RefCounted
## Encounter and objective definitions, indexed by campaign sector.
const LENGTH:=6000.0
const EXTRACTIONS:=[2100.0,4200.0]
const CARDS:=[680,1580,2640,3630,4730]
const FUNDS:=[1160,2380,3390,4500,5230]
const OBJECTIVES:=[
	[],
	[["seal",1520,8,"서쪽 봉인진"],["seal",3850,8,"동쪽 봉인진"]],
	[["rift",5660,3,"심연의 균열"]],
	[["rescue",920,2,"항구 생존자"],["rescue",2610,2,"숲의 생존자"],["rescue",4560,2,"피난민"]],
	[["mirror",1040,1,"첫 환영"],["mirror",2980,1,"두 번째 환영"],["mirror",4750,1,"최후의 환영"]],
	[["seal",1270,6,"협곡 서쪽"],["seal",2750,6,"협곡 심부"],["seal",4500,6,"협곡 동쪽"]],
	[["data",960,2,"관측 자료"],["data",3030,3,"연구 기록"],["data",4980,3,"데이터 코어"]],
	[["search",1150,2,"야영지 흔적"],["search",2480,2,"버려진 가방"],["rescue",4450,3,"실종 대원"]],
	[["claim",1590,5,"서문 탈환"],["claim",3360,5,"시청 탈환"],["claim",4840,5,"광장 탈환"]],
	[["rescue",840,2,"선착장 구조"],["rescue",2500,2,"교량 구조"],["rescue",3550,2,"피난처 구조"],["rescue",4750,2,"외곽 구조"]],
	[["search",880,2,"오래된 우물"],["search",3050,3,"불탄 집"],["search",4720,3,"마을의 기억"]],
	[["claim",1220,6,"해안 초소"],["mirror",3080,1,"해안 환영"],["claim",4730,6,"등대 탈환"]],
	[["escort",2410,18,"대피 차량 호위"]],
	[["mirror",1400,1,"심연의 쐐기"],["seal",3560,6,"균열 제단"],["rift",5660,5,"최후의 균열"]]
]
const PACKS:=[
	["III","IIB","KII","BIBI","IBMI"],["IBKB","KIMI","MBIB","KIK","IIKI"],
	["KMI","KIBB","BMIK","KMBI","KKI"],["IIBI","IIKB","BIBB","KIBI","MII"],
	["MBI","BIMI","MIM","IBMB","KMB"],["KIIK","KBI","KBMI","IKI","KKI"],
	["BMBI","IBMM","MBB","KMI","KIIB"],["IBBI","BIBI","KMB","BIBK","IKBI"],
	["KKIB","KIIK","KIM","BKM","KKB"],["IIBI","KIBB","KIBM","IMIB","IMBI"],
	["MIMB","MBK","KKM","IIBB","BKIM"],["BIBK","BKIM","MKBI","IBMM","KKI"],
	["IBBK","IKIM","KKI","BIMB","KMI"],["IKMB","MBIB","KKMI","BKIM","IBKK"]
]
# Boss identities use their own rhythm. 0 pillar, 1 wave, 2 rush,
# 3 three pillars, 4 fan, 5 two rings, 6 crossing tides, 7 pursuit.
const PATTERNS:=[
	[0,1,0,2],[1,2,1,5],[3,1,2,4],[2,0,4,2],[4,5,3,4],[5,1,6,0],[4,2,6,4],
	[7,0,2,7],[2,5,3,2],[1,6,0,4],[7,4,3,5],[6,1,5,6],[2,7,1,3],[4,6,3,2,7,5]
]
const PATTERN_HINTS:=[
	"심연의 불길  ·  범위 이탈","지면 파동  ·  점프","돌진  ·  회피","삼중 균열  ·  범위 이탈",
	"부채꼴 마력  ·  회피","이중 불길  ·  중앙 유지","교차 파동  ·  점프","추적 표식  ·  이동"
]
const FIELD_LINES:=[
	[],
	["서쪽 봉인이 돌아왔어요. 동쪽으로 가요!", "두 신호 모두 안정적이야. 망루로 가자."],
	[],
	["피난민 세 명 확보. 숲 쪽은 어때?", "여기도 무사해요. 아직 손을 흔드는 분이 있어요!", "마지막 일행이 버스에 탔어."],
	["거울이 깨지자 길이 보이네요.", "아직도 같은 간판이 두 개야.", "이제 그림자가 하나뿐이에요!"],
	["서쪽 바위틈을 막았어요.", "메아리가 한 번 줄었어.", "협곡 아래로 빛이 돌아왔어요."],
	["관측 자료 이상 무. 기록실은 어디지?", "저 탑 아래에서 같은 문양을 봤어요.", "자료 전송 완료. 수신 확인 바란다."],
	["야영지에서 자국이 동쪽으로 이어져요.", "이름표 찾았어. 멀리 못 갔을 거야.", "찾았어요! 숨을 쉬고 있어요."],
	["서문을 확보했다. 시민들을 들여보내.", "시청에 깃발이 올라가요!", "광장에 다시 불이 들어왔어."],
	["선착장에 배가 닿았어요!", "다리 위에 남은 사람은 없어.", "피난처 명부에 네 분이 빠져 있어요.", "네 사람 모두 찾았어. 출발해."],
	["어릴 때 여기에서 물장난을 하곤 했지.", "저기, 사진 한 장은 멀쩡해요.", "내 동생이야. 챙겨 줘서 고마워."],
	["초소를 되찾았다. 등대는 아직 어둡군.", "물결 사이의 환영이 사라졌어요!", "등대 점등 확인. 항로가 열렸어."],
	["대피 차량이 안전 구역에 들어갔어."],
	["쐐기가 부서졌어요. 제단으로 가죠!", "제단 신호가 꺼졌다. 이제 저놈뿐이야."]
]

static func comm(s:int,index:int)->Array:
	if index>=FIELD_LINES[s-1].size(): return []
	var lead:=1 if s in [2,5,6,8,10,14] else 0
	return [(lead+index)%2,FIELD_LINES[s-1][index]]

static func objectives(s:int) -> Array:
	var list:=[]
	for row in OBJECTIVES[s-1]:
		list.append({"kind":row[0],"x":float(row[1]),"total":float(row[2]),"label":row[3],"progress":0.0,"done":false,"summoned":false})
	return list

static func timeline(s:int, key:int) -> Array:
	var gen:=RandomNumberGenerator.new()
	gen.seed=hash([s,key,107])
	var source:Array=PACKS[s-1]
	var stages:=[]
	for i in 26:
		var pack:String=source[gen.randi_range(0,source.size()-1)]
		if i==0: pack="III" if s==1 else source[0]
		if i%6==5: pack+="K"
		var side:=1 if i<3 or gen.randf()<0.72 else -1
		stages.append({"at":0.0 if i==0 else (i*203.0+gen.randf_range(-38.0,35.0)),"pack":pack,"side":side})
	return stages

static func pattern(s:int,phase:int,seq:int)->int:
	if phase==3: return [6,3,7,4,1,5,2][seq%7]
	var line:Array=PATTERNS[s-1]
	if phase==2 and seq%3==2: return [2,3,6,5,7,3,5,4,1,6,7,4,0,7][s-1]
	return int(line[seq%line.size()])

static func stations(sector:int)->Array:
	var sites:=EXTRACTIONS.duplicate()
	for objective in OBJECTIVES[sector-1]:
		sites.append(objective[1])
	var points:=[]
	for wanted in CARDS:
		var x:=float(wanted)
		for site in sites:
			if absf(x-site)<153.0: x=site+(153.0 if x>=site else -153.0)
		points.append(x)
	# Keep the escort lane clear while the evacuation vehicle is moving.
	if sector==13:
		points[2]=2255.0
		points[3]=3890.0
	return points
