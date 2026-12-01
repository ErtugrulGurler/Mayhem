extends Control
## Touch-index-owned analog movement; other fingers remain available for UI/zoom.
var value: Vector2 = Vector2.ZERO
var touch_id: int = -1
var mouse_active: bool = false
const DEAD_ZONE := 0.12

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_id == -1 and not mouse_active and get_global_rect().has_point(event.position):
			touch_id = event.index
			update_stick(event.position)
			get_viewport().set_input_as_handled()
		elif event.index == touch_id and not event.pressed:
			clear_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == touch_id:
		update_stick(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device != -1 and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and touch_id == -1 and get_global_rect().has_point(event.position):
			mouse_active = true
			update_stick(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and mouse_active:
			clear_stick()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and mouse_active:
		update_stick(event.position)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_stick()

func update_stick(point: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * point
	var radius := minf(size.x, size.y) * 0.40
	var offset := ((local - size * 0.5) / maxf(radius, 1.0)).limit_length(1.0)
	var strength := offset.length()
	value = Vector2.ZERO if strength <= DEAD_ZONE else offset.normalized() * ((strength - DEAD_ZONE) / (1.0 - DEAD_ZONE))
	queue_redraw()

func clear_stick() -> void:
	touch_id = -1
	mouse_active = false
	value = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.40
	draw_circle(center, radius, Color(0.10, 0.15, 0.13, 0.42))
	draw_arc(center, radius, 0, TAU, 64, Color(0.92, 0.96, 0.90, 0.65), 2.0, true)
	for i in range(8):
		var direction := Vector2.from_angle(float(i) * TAU / 8.0)
		draw_line(center + direction * radius * 0.82, center + direction * radius * 0.94, Color(1,1,1,0.5), 2.0, true)
	draw_circle(center + value * radius * 0.72, radius * 0.32, Color(0.83,0.90,0.80,0.90))
