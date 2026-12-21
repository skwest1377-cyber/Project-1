extends RefCounted
## Serial numbers belong to this expedition. A reload reserves a serial
## without mutating either inventory until the animation has finished.
const Gear = preload("res://scripts/equipment.gd")
const Run = preload("res://scripts/expedition.gd")

static func issue(h:Dictionary, slot:int, amount:int)->void:
	h.mag_serial+=1
	h.mags[slot].append({"id":h.mag_serial, "capacity":amount, "remaining":amount,"slot":slot})

static func setup(h:Dictionary,p:Dictionary)->void:
	h.mag_serial=2
	h.loaded_id=[1,2]
	h.capacity=[Gear.capacity(p,0),Gear.capacity(p,1)]
	h.ammo=h.capacity.duplicate()
	h.next_mag=[-1,-1]
	h.mags=[[],[]]
	h.reserved_id=-1
	h.issue_size=h.capacity.duplicate()
	for slot in 2:
		for i in [5,4][slot]: issue(h,slot,h.capacity[slot])

static func sync(h:Dictionary,p:Dictionary)->void:
	if not p.has("sockets"): return
	for slot in 2:
		p.sockets[slot][1]=Gear.mag_id(slot,h.capacity[slot])

static func resupply(b,index:int)->void:
	var h:Dictionary=b.actors[0]
	var run:Dictionary=b.profile.run
	var extra:int=Run.station_item(run,index)
	var found:=Gear.mag_size(extra)
	for slot in 2:
		var n:int=maxi(1,roundi(b._stat(h,"reserve",[5,2][slot],slot)))
		for i in n:
			var amount:int=h.issue_size[slot]
			if i==0:
				if found and Gear.mag_id(slot,found)==extra:
					amount=found
				else:
					# Field magazines are consumable. Only recovered designs unlock base kits.
					amount=([22,30,40,30,50] if slot==0 else [12,15,12,15,15])[(b.run_seed+index)%5]
			issue(h,slot,amount)
	h.pickup=0.4

static func candidate(h:Dictionary,slot:int,manual:bool)->int:
	var best:int=0 if manual and h.ammo[slot]<h.capacity[slot] else h.ammo[slot]
	var serial:=-1
	for mag in h.mags[slot]:
		if mag.remaining<=0 or mag.slot!=slot or mag.id==h.loaded_id[slot]: continue
		if manual and mag.id==h.next_mag[slot]: return int(mag.id)
		if mag.remaining>best:
			best=mag.remaining
			serial=mag.id
	return serial

static func commit(h:Dictionary,p:Dictionary)->bool:
	var slot:int=h.reload_slot
	var index:=-1
	if slot not in [0,1] or h.reserved_id<0: return false
	for i in h.mags[slot].size():
		var item:Dictionary=h.mags[slot][i]
		if item.id==h.reserved_id and item.id!=h.loaded_id[slot] and item.slot==slot and item.remaining>0 and item.remaining<=item.capacity:
			index=i
			break
	h.reserved_id=-1
	if index<0: return false
	var mag:Dictionary=h.mags[slot].pop_at(index)
	if h.ammo[slot]>0:
		h.mags[slot].append({"id":h.loaded_id[slot],"capacity":h.capacity[slot],"remaining":h.ammo[slot],"slot":slot})
	if h.next_mag[slot]==mag.id: h.next_mag[slot]=-1
	h.loaded_id[slot]=mag.id
	h.ammo[slot]=mag.remaining
	h.capacity[slot]=mag.capacity
	sync(h,p)
	return true
