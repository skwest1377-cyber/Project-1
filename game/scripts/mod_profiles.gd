extends RefCounted
## Profile layers authored in sprite coordinates. The cell centre never moves.
const BLACK:=0x0c101e
const DARK:=0x151a2b
const DEEP:=0x21283d
const STEEL:=0x313952
const LIT:=0x4a5771
const EDGE:=0x6d7c96
const GLINT:=0xa4b5c8
static var layers:={}

static func _r(im:Image,x:int,y:int,w:int,h:int,tone:int):
	im.fill_rect(Rect2i(x,y,w,h),Color.hex((tone<<8)|255))

static func piece(drum:bool,size:int)->Image:
	var key:=size+int(drum)*3
	if layers.has(key): return layers[key]
	var profile:=_drum(size) if drum else _can(size)
	layers[key]=profile
	return profile

static func mount(im:Image,drum:bool,size:int)->void:
	var pos:Vector2i=[Vector2i(33,18),Vector2i(77,41),Vector2i(205,109)][size] if drum else [Vector2i(43,11),Vector2i(114,20),Vector2i(305,52)][size]
	var part:=piece(drum,size)
	im.blend_rect(part,Rect2i(Vector2i.ZERO,part.get_size()),pos)

static func _drum(size:int)->Image:
	# Narrow feeder over a crosswise housing with a flat ribbed side, no endcap.
	var width:int=[7,16,42][size]
	var height:int=[9,22,58][size]
	var im:=Image.create_empty(width,height,false,Image.FORMAT_RGBA8)
	if size==0:
		_r(im,1,0,5,8,BLACK)
		_r(im,2,0,3,1,STEEL)
		_r(im,0,2,7,6,BLACK)
		_r(im,1,8,5,1,BLACK)
		_r(im,1,2,5,5,STEEL)
		_r(im,1,3,5,1,LIT)
		_r(im,1,5,5,2,DEEP)
		for i in [2,4]: _r(im,i,4,1,3,DARK)
		_r(im,1,7,5,1,LIT)
		return im
	var k:=1 if size==1 else 2
	var start:=4 if size==1 else 12
	var w:=width
	var end:=height
	_r(im,2*k,0,w-4*k,start+2*k,BLACK)
	_r(im,3*k,0,w-6*k,start,STEEL)
	_r(im,4*k,0,w-9*k,start-k,DEEP)
	_r(im,w-5*k,0,k,start,LIT)
	_r(im,2*k,start-2*k,w-4*k,k,DARK)
	var ribs:=[4,7,10] if size==1 else [9,16,23,30]
	for y in range(start,end):
		var edge:=mini(y-start,end-1-y)
		var cut:=2*k if edge<k else (k if edge<2*k else 0)
		_r(im,cut,y,w-cut*2,1,BLACK)
		if edge>=k: _r(im,cut+k,y,w-(cut+k)*2,1,DEEP if y<end-3*k else DARK)
		if edge>=2*k:
			_r(im,cut+k,y,w-2*(cut+k),1,STEEL if y<start+5*k else DEEP)
			_r(im,k,y,2*k,1,DARK)
			_r(im,w-3*k,y,2*k,1,LIT if y<start+6*k else STEEL)
	_r(im,k,start+3*k,w-2*k,k,LIT)
	_r(im,3*k,start+k,w-6*k,k,EDGE)
	_r(im,3*k,start+2*k,4*k,k,LIT)
	_r(im,k,start+4*k,w-2*k,k,BLACK)
	_r(im,2*k,start+5*k,w-4*k,k,LIT)
	for x in ribs:
		var len0:=end-start-10*k
		_r(im,x,start+7*k,2*k,len0,DARK)
		_r(im,x,start+7*k,k,len0,STEEL)
		_r(im,x,start+7*k,k,2*k,LIT)
		_r(im,x+k,start+7*k,k,1,BLACK)
	_r(im,2*k,end-4*k,w-4*k,k,DARK)
	_r(im,k,end-3*k,w-2*k,k,LIT)
	_r(im,2*k,end-2*k,w-4*k,k,DEEP)
	if size==2:
		for x in [5,34]:
			_r(im,x,start+12,3,3,DARK)
			_r(im,x,start+12,2,1,EDGE)
		_r(im,8,start+2,9,1,GLINT)
		_r(im,w-4,start+6,1,11,EDGE)
		_r(im,5,end-6,11,1,EDGE)
	return im

static func _can(size:int)->Image:
	var w:int=[15,46,122][size]
	var h:int=[5,13,34][size]
	var im:=Image.create_empty(w,h,false,Image.FORMAT_RGBA8)
	var k:=1 if size<2 else 3
	var collar:int=[2,5,13][size]
	var front:=w-k
	_r(im,0,k,w,h-2*k,BLACK)
	_r(im,collar,0,w-collar-k,h,BLACK)
	_r(im,0,k,collar,h-2*k,DEEP)
	_r(im,0,k,collar,1,LIT)
	_r(im,collar+k,k,w-collar-3*k,h-2*k,DARK)
	_r(im,collar+k,k,w-collar-3*k,maxi(1,h/2-k),STEEL)
	_r(im,collar+k,k,w-collar-3*k,k,LIT)
	if size==0:
		_r(im,3,1,9,1,EDGE)
		_r(im,4,1,1,3,BLACK)
		_r(im,12,1,1,3,DEEP)
		return im
	_r(im,collar+k,2*k,w-collar-3*k,k,EDGE)
	_r(im,collar+k,h-2*k,w-collar-3*k,k,DEEP)
	_r(im,collar+4*k,2*k,w/4,1,GLINT)
	for x in [collar+2*k,collar+5*k,front-4*k,front-2*k]:
		_r(im,x,k,k,h-2*k,BLACK)
		_r(im,x+k,k,k,h-2*k,DEEP)
		_r(im,x+k,2*k,k,k,LIT)
	for i in 4:
		var x:=collar+(7+2*i)*k
		_r(im,x,2*k,k,h-4*k,DEEP)
		_r(im,x,3*k,k,1,LIT)
	if size==2:
		_r(im,64,14,31,6,DEEP)
		for x in [67,71,77,81,86,90]: _r(im,x,15,2,3,LIT)
		_r(im,0,10,collar,2,BLACK)
		_r(im,front-7,5,2,8,EDGE)
	return im
