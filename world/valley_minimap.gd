extends Control
var valley: Node3D
var player_position := Vector2.ZERO

func _draw() -> void:
	if not is_instance_valid(valley): return
	var factor := minf(size.x,size.y)/128.0
	draw_rect(Rect2(Vector2.ZERO,size),Color("#e7e2c8"))
	var pad := Vector2(2,2)
	factor = (minf(size.x,size.y)-4.0)/128.0
	draw_rect(Rect2(pad,Vector2(128,128)*factor),Color("#82b66c"))
	draw_rect(Rect2(pad,Vector2(70,30)*factor),Color("#c6b99b"))
	draw_rect(Rect2(pad+Vector2(102,0)*factor,Vector2(26,43)*factor),Color("#a69f89"))
	draw_rect(Rect2(pad+Vector2(4,83)*factor,Vector2(44,42)*factor),Color("#55885b"))
	var points := PackedVector2Array()
	for z in range(129):
		points.append(pad+Vector2(valley.river_x(float(z)),z)*factor)
	draw_polyline(points,Color("#5bbbc3"),8.4*factor,true)
	for b in valley.BRIDGES:
		draw_rect(Rect2(pad+(Vector2(b)-Vector2(7.5,1.9))*factor,Vector2(15,3.8)*factor),Color("#b18757"))
	for i in range(valley.CORES.size()):
		var p: Vector2 = valley.CORES[i]
		draw_circle(pad+p*factor,3.8 if i==valley.core_index else 2.2,Color("#b15d49") if i==valley.core_index else Color("#eee5b6"))
	draw_circle(pad+player_position*factor,3.2,Color("#263f41"))
	draw_circle(pad+player_position*factor,2.0,Color.WHITE)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#394d42"),false,2.0)
