extends RefCounted
## UI glyphs use 24-unit artwork. Shape edges are smoothed independently of
## the game sprites, which retain nearest-neighbour filtering.
var ink:Color
var paper:Color
var m:CanvasItem

func _polygon(coords:Array, cut:=false) -> void:
	var points:=PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.push_back(Vector2(coords[i],coords[i+1]))
	var shade:=paper if cut else ink
	m.draw_colored_polygon(points,shade)
	points.append(points[0])
	m.draw_polyline(points,shade,0.35,true)

func _line(coords:Array,width:=2.0,cut:=false) -> void:
	var points:=PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.push_back(Vector2(coords[i],coords[i+1]))
	m.draw_polyline(points,paper if cut else ink,width,true)

func _box(x:float,y:float,w:float,h:float,cut:=false) -> void:
	m.draw_rect(Rect2(x,y,w,h),paper if cut else ink)

func _disk(x:float,y:float,r:float,cut:=false) -> void:
	m.draw_circle(Vector2(x,y),r,paper if cut else ink,true,-1,true)

func at(canvas:CanvasItem,id:String,center:Vector2,size:float,fg:Color,bg:Color) -> void:
	m=canvas
	ink=fg
	paper=bg
	m.draw_set_transform(center-Vector2.ONE*(size*0.5),0.0,Vector2.ONE*(size/24.0))
	match id:
		"continue","resume":
			_polygon([4,1,22,12,4,23])
		"new":
			_polygon([9,1,15,1,15,9,23,9,23,15,15,15,15,23,9,23,9,15,1,15,1,9,9,9])
		"settings":
			var shape:=PackedVector2Array()
			for i in 8:
				for corner in [Vector2(-0.5,9),Vector2(-0.31,9.3),Vector2(-0.205,11.8),Vector2(0.205,11.8),Vector2(0.31,9.3)]:
					shape.append(Vector2(12,12)+Vector2.from_angle((i+corner.x)*PI/4.0)*corner.y)
			m.draw_colored_polygon(shape,ink)
			shape.append(shape[0])
			m.draw_polyline(shape,ink,0.35,true)
			_disk(12,12,5.2,true)
		"library":
			_polygon([7,5,22,1,22,16,20,16,20,6,9,9,9,19,7,19])
			_disk(5.1,19,4)
			_disk(18.1,16,4)
		"guide":
			_polygon([1,5,9,5,11,7,11,22,9,20,1,20])
			_polygon([23,5,15,5,13,7,13,22,15,20,23,20])
			for y in [9,12,15]: _box(3,y,5.5,1,true)
			_box(17,9,2,6,true)
			_box(17,16,2,2,true)
		"records":
			_polygon([5,2,19,2,19,8,17,12,14,14,14,18,19,20,19,22,5,22,5,20,10,18,10,14,7,12,5,8])
			_line([5,5,1,5,1,8,4,12,8,12],1.8)
			_line([19,5,23,5,23,8,20,12,16,12],1.8)
			_polygon([12,4,13,6.2,15.5,6.6,13.7,8.3,14.2,11,12,9.7,9.8,11,10.3,8.3,8.5,6.6,11,6.2],true)
		"exit":
			_polygon([1,1,12,3.8,12,10.7,18,10.7,14,6.7,16,4.7,23.3,12,16,19.3,14,17.3,18,13.3,12,13.3,12,20.2,1,23])
		"back","title":
			_polygon([0,11,12,1,24,11,22,13,20,11.5,20,22,14.5,22,14.5,15,9.5,15,9.5,22,4,22,4,11.5,2,13])
		"run/bag":
			_line([9,6,9,2,15,2,15,6])
			_polygon([3,8,6,5,18,5,21,8,21,22,3,22])
			_box(5,12,14,1.5,true)
			_box(15,13,1.5,2,true)
			_box(6.5,7,3,2,true)
			_box(14.5,7,3,2,true)
		"history":
			_polygon([1,3,23,3,23,18,11,18,5,23,5,18,1,18])
			for i in 5:
				var h:int=[4,9,13,5,7][i]
				_box(5+i*3,10.5-h*0.5,1.6,h,true)
		"suspend":
			_polygon([2,2,18,2,22,6,22,22,2,22])
			_box(6,2,10,6,true)
			_box(12,3,2,4)
			_disk(12,15,4.3,true)
		"run/stop/retry":
			m.draw_arc(Vector2(12,12),8.5,-PI*0.43,PI*1.18,48,ink,3.5,true)
			_polygon([0.7,1,10,1,10,10.3])
		"run/stop/base":
			_box(3,2,2.5,21)
			_polygon([5,3,10,2,16,4,22,3,22,15,16,16,10,14,5,15])
	m.draw_set_transform(Vector2.ZERO)
	m=null
