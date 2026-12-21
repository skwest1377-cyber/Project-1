extends RefCounted
## v4 catalog. IDs are local to the game and never interpreted as v3 modules.
## Slot order: Bradley 0,1,2 / Hikari 3,4. Only the first two have sockets.
const GROUPS := ["조준경","탄창","개머리판","총구","레이저"]
const GROUP_LAYOUT := [[0,1,2,3,4],[0,1,3,4],[],[],[]]
const OPTIONS := [
	[[0,1,2],[3,4,5,6],[7,8,9],[-1,10,11,12],[-1,13]],
	[[14,15],[16,17],[-1,18,20],[-1,21]],[],[],[]]
const HERO_ITEMS := [[0,1,2],[3,4]]
const STARTER := [0,3,7,14,16]
const RARE := [2,6,9,13,21]
const PRICE := 100
# Keep v4 ID 19 vacant so that other parts never move on disk.
const RETIRED := 19
const CATALOG := [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,20,21]
const HINTS := {
	0:"기계식   ·   가늠쇠 양옆으로 표적을 맞춥니다.",
	1:"레드 도트   ·   넓은 시야로 이동하며 붉은 점을 맞춥니다.",
	2:"ACOG   ·   집중 조준 배율 1.00~1.35배  ·  그래픽 설정에서 조절",
	6:"드럼 탄창   ·   재장전 없이 50발을 사용할 수 있습니다.",
	7:"크레인   ·   기본 반동과 기동성을 유지합니다.",
	8:"CTR   ·   가볍게 이동하고 빠르게 조준을 회복합니다.",
	9:"B5 TAN   ·   연속 사격 시 총구 들림을 줄입니다.",
	10:"소음기   ·   소리가 작아지고 섬광 대신 옅은 연기가 납니다.",
	11:"소염기   ·   총성을 유지하며 총구 불꽃을 줄입니다.",
	12:"컴펜세이터   ·   총구 들림과 화면 흔들림을 줄입니다.",
	13:"AN/PEQ-15   ·   붉은 빔이 첫 장애물이나 적에 닿습니다.",
	14:"기계식   ·   우클릭으로 조준하고 좌클릭 한 번에 한 발 발사합니다.",
	15:"홀로그래픽   ·   원형 조준선 안의 점으로 조준합니다.",
	18:"소음기   ·   소리가 작아지고 섬광 대신 옅은 연기가 납니다.",
	20:"컴펜세이터   ·   총구 들림과 화면 흔들림을 줄입니다.",
	21:"레이저   ·   붉은 빔이 첫 장애물이나 적에 닿습니다."
}
const POWER := [11.0,33.0,55.0,36.0,36.0]
const DELAY := [0.125,0.41,0.53,0.39,0.46]
const CAPACITY := [22,12]
const MAG_SIZES := {3:22,4:30,5:40,6:50,16:12,17:15}
const NAMES := [
	"기계식","레드 도트","ACOG",
	"22발 탄창","30발 탄창","40발 탄창","50발 드럼 탄창",
	"크레인 스톡","맥풀 CTR","B5 Systems TAN",
	"소음기","소염기","컴펜세이터","AN/PEQ-15 ATPIAL",
	"기계식","홀로그래픽","12발 탄창","15발 탄창",
	"소음기","","컴펜세이터","레이저 표적 지시기"]
const LABEL := {
	"rise":"총구 들림", "settle":"조준 복귀 속도", "focus":"집중 이동", "lead":"카메라 선행 거리", "shake":"화면 흔들림",
	"move":"이동 속도", "dodge":"회피 재사용 속도", "link":"동료 생존 시 피해",
	"heal":"회복량", "reserve":"보급량", "stagger":"악마 경직 시간"}
# Fantasy bonuses on in-game variables only. Perks apply after socket totals.
const EFFECTS := [
	{}, {"focus":15, "lead":-5}, {"lead":20, "focus":-15},
	{}, {"move":-2}, {"move":-4, "dodge":-3}, {"move":-6, "dodge":-5},
	{}, {"move":6, "heal":-5, "settle":15}, {"link":9, "dodge":-4, "rise":-12},
	{"heal":12, "link":-5}, {"dodge":8, "stagger":-5}, {"shake":-20, "move":-3, "rise":-18},
	{"stagger":16, "heal":-4},
	{}, {"focus":10, "dodge":-5}, {}, {"move":-2},
	{"heal":10, "link":-3}, {}, {"shake":-15, "move":-2, "rise":-16},
	{"reserve":25, "heal":-5}]
	
static func title(id:int) -> String:
	return NAMES[id] if id in CATALOG else "미장착"

static func weapon(id:int) -> int:
	return 0 if id<14 else 1

static func socket_of(id:int) -> int:
	if id not in CATALOG: return -1
	var slot:=weapon(id)
	for i in OPTIONS[slot].size():
		if id in OPTIONS[slot][i]: return i
	return -1

static func short_title(id:int) -> String:
	if id<0: return title(id)
	return ("MK18  " if weapon(id)==0 else "P226  ")+title(id)

static func rare(id:int) -> bool:
	return id in RARE

static func signed(value:int) -> String:
	return ("+" if value>0 else "") + str(value) + "%"

static func description(id:int) -> String:
	if id<0 or id>=EFFECTS.size(): return "기본 성능"
	var pieces:=PackedStringArray()
	for key in EFFECTS[id]:
		pieces.append(LABEL[key]+" "+signed(EFFECTS[id][key]))
	return "   /   ".join(pieces) if pieces.size()>0 else "기본 성능"

static func defaults() -> Array:
	return [[0,3,7,-1,-1],[14,16,-1,-1],[],[],[]]

static func mods(p:Dictionary,slot:int) -> Array:
	if slot<0 or slot>=GROUP_LAYOUT.size(): return []
	var slots=p.get("sockets",[])
	if slots is Array and slot<slots.size() and slots[slot] is Array and slots[slot].size()==GROUP_LAYOUT[slot].size():
		return slots[slot]
	return defaults()[slot]

static func fits(slot:int,socket:int,id:int) -> bool:
	return slot>=0 and slot<OPTIONS.size() and socket>=0 and socket<OPTIONS[slot].size() and id in OPTIONS[slot][socket]

static func mag_size(id:int) -> int:
	return MAG_SIZES.get(id,0)

static func mag_id(slot:int,amount:int) -> int:
	if slot not in [0,1]: return -1
	for id in OPTIONS[slot][1]:
		if mag_size(id)==amount: return id
	return -1

static func capacity(p:Dictionary,slot:int) -> int:
	if slot not in [0,1]: return 0
	var n:=mag_size(mods(p,slot)[1])
	return n if n>0 else CAPACITY[slot]

static func muzzle(p:Dictionary,slot:int)->int:
	return mods(p,slot)[3 if slot==0 else 2] if slot in [0,1] else -1

static func total(items:Array,key:String) -> int:
	var amount:=0
	for id in items:
		if id>=0 and id<EFFECTS.size(): amount+=int(EFFECTS[id].get(key,0))
	return amount

static func stat(p:Dictionary,slot:int,key:String,base:float) -> float:
	var gear:=total(mods(p,slot),key)
	var temporary:=float(p.get("bonus",{}).get(key,0))
	return base*(1.0+0.01*gear)*(1.0+0.01*temporary)
