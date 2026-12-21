extends RefCounted
## All ground volumes are described by centre and half extents on the
## walking plane (X, depth). Screen Y adds altitude only when rendering.
const BACK:=-60.0
const FRONT:=46.0
const MID:=(BACK+FRONT)*.5
const IMPACT:=Vector2(34,22)
const RUNE:=Vector2(43,25)
const DIVE:=Vector2(27,22)
const STOMP:=Vector2(72,37)

static func inside(h:Dictionary,c:Vector2,half:Vector2)->bool:
	return ((Vector2(h.x,h.depth)-c)/half).length_squared()<=1.00001

static func marks(e:Dictionary)->Array:
	var lock:=Vector2(e.target,e.lock_z)
	var pos:=Vector2(e.x,e.depth)
	var kind:String=e.get("move_type","")
	match e.kind:
		"bat": return [[lock,DIVE]]
		"mage": return [[lock,RUNE]] if kind=="sigil" else []
		"knight","imp":
			if kind=="leap": return [[lock,IMPACT]]
			if kind=="slam": return [[pos+Vector2(20*e.face,0),STOMP]]
			var reach:=85.0 if e.kind=="knight" else 60.0
			return [[pos+Vector2((reach-14)*.5*e.face,0),Vector2((reach+14)*.5,24)]]
		"boss":
			match int(e.pattern):
				0: return [[lock,Vector2(66,26)]]
				3: return [[lock-Vector2(145,0),Vector2(41,26)],[lock,Vector2(41,26)],[lock+Vector2(145,0),Vector2(41,26)]]
				5: return [[lock-Vector2(94,0),Vector2(49,26)],[lock+Vector2(94,0),Vector2(49,26)]]
				7: return [[lock,Vector2(54,26)]]
	return []

# Choose a lane on approach. Attack targets stop shifting once they are marked.
static func lane(e:Dictionary,h:Dictionary,clock:float,dx:float,gap:float)->float:
	var sign_z:=1.0 if int(e.id)%2 else -1.0
	var angle:float=clock*1.65+e.id*1.83
	var d:=absf(dx)
	var z:float=h.depth
	match e.kind:
		"mage":
			z=MID+sin(angle*.77)*43.0
			if d<118.0: z+=sign_z*12
		"imp":
			var curve:=smoothstep(gap-4.0,142,d)
			z+=curve*(sign_z*36.0+sin(angle*1.45)*13.0)
			if e.cd>.4 and d<gap+34: z+=28.0*sign_z
		"knight":
			z+=smoothstep(gap,205.0,d)*(sign_z*22.0+sin(angle*.45)*7.0)
		"boss":
			z+=sin(angle*.6)*27.0*smoothstep(64,215,d)
	return clampf(z,BACK,FRONT)

static func lock_on(e:Dictionary,h:Dictionary,leap:bool)->void:
	e.target=h.x
	e.lock_z=h.depth
	var step:=int(e.seq)
	match e.kind:
		"imp":
			e.move_type="leap" if leap else "rake"
			if leap:
				e.wind=.56
				e.target+=clampf(h.vx*.115,-14,14)
				e.lock_z+=clampf(h.vdepth*.12,-12,12)
		"mage":
			e.move_type="sigil" if (step+int(e.id))%2 else "bolt"
			if e.move_type=="sigil":
				e.wind=1.02
				e.target+=clampf(h.vx*.21,-26,26)
				e.lock_z+=clampf(h.vdepth*.19,-19,19)
		"knight":
			e.move_type="slam" if step%2==0 else "cleave"
			if e.move_type=="slam": e.wind=.91
		"bat": e.move_type="dive"
	e.lock_z=clampf(e.lock_z,BACK,FRONT)
	e.wind_total=e.wind
	e.seq=step+1

static func progress(e:Dictionary,default_time:float)->float:
	return clampf(1.0-e.wind/maxf(.01,e.get("wind_total",default_time)),0,1)

