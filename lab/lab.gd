extends Node3D
const PIP = preload("res://characters/pip_model.tscn")
const MOTION = preload("res://characters/cartoon_motion.gd")
var character: Node3D
var motion = MOTION.new()
var camera: Camera3D
var label: Label
var held := {"left":false,"right":false,"up":false,"down":false}
var selected := "idle"
var angle := 0.0
var orbit := 0.0
var speed := 2.8

func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#30434a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f3eee0")
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-32,0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)
	ground(Vector3(0,-0.15,0),Vector3(20,0.28,20),Color("#648b63"))
	for i in range(-4,5):
		ground(Vector3(i*1.7,0.005,0),Vector3(0.025,0.015,16),Color("#789b76"))
		ground(Vector3(0,0.005,i*1.7),Vector3(16,0.015,0.025),Color("#789b76"))
	character = PIP.instantiate()
	add_child(character)
	motion.bind(character)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5.5
	add_child(camera)
	camera.current = true
	update_camera(1.0)
	make_ui()

func ground(at: Vector3, dimensions: Vector3, tint: Color) -> void:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	n.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	n.material_override = m
	add_child(n)
	n.position = at

func make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := VBoxContainer.new()
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 8
	top.offset_right = -12
	label = Label.new()
	label.text = "MAYHEM 3D | PIP - animation lab"
	top.add_child(label)
	var bar := HBoxContainer.new()
	top.add_child(bar)
	for pair in [["Idle","idle"],["Walk","walk"],["Run","run"],["Hit!","hit"],["Panic","panic"],["Fall","fall"],["Dance","dance"]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(0,44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_action.bind(pair[1]))
		bar.add_child(b)
	var move := GridContainer.new()
	move.columns = 3
	root.add_child(move)
	move.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	move.offset_left = 14
	move.offset_right = 200
	move.offset_top = -174
	move.offset_bottom = -10
	for d in ["","up","","left","down","right"]:
		if d == "":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(56,56)
			move.add_child(gap)
			continue
		var b := Button.new()
		b.text = {"up":"↑","down":"↓","left":"←","right":"→"}[d]
		b.custom_minimum_size = Vector2(56,56)
		b.button_down.connect(set_held.bind(d,true))
		b.button_up.connect(set_held.bind(d,false))
		move.add_child(b)
	var right := VBoxContainer.new()
	root.add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	right.offset_left = -152
	right.offset_right = -12
	right.offset_top = -200
	right.offset_bottom = -12
	for name_action in [["Hammer","attack"],["Carry pose","carry"],["Reset","idle"],["Rotate camera","camera"]]:
		var b := Button.new()
		b.text = name_action[0]
		b.custom_minimum_size = Vector2(140,42)
		b.pressed.connect(select_action.bind(name_action[1]))
		right.add_child(b)

func set_held(key: String, value: bool) -> void:
	held[key] = value

func select_action(action: String) -> void:
	if action == "camera":
		orbit += PI/2.0
		return
	selected = action
	if action == "idle":
		character.position = Vector3.ZERO
		character.rotation.y = 0.0
		angle = 0.0
	character.tool_mesh.visible = action == "attack"
	motion.play(action)

func update_camera(dt: float) -> void:
	var target := character.position + Vector3(0,0.95,0)
	var offset := Vector3(0,4.2,5.8).rotated(Vector3.UP,orbit)
	camera.position = camera.position.lerp(target+offset,1.0-exp(-9.0*dt))
	if camera.position.distance_to(target)>0.01: camera.look_at(target)

func _process(dt: float) -> void:
	var x := float(held.right or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(held.left or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var z := float(held.down or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(held.up or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var direction := Vector3(x,0,z).rotated(Vector3.UP,orbit)
	if direction.length_squared()>0.01:
		direction = direction.normalized()
		var action := "carry" if selected == "carry" else ("run" if selected == "run" else "walk")
		character.position += direction*speed*dt*(1.7 if action=="run" else 1.0)
		character.position.x = clampf(character.position.x,-7.0,7.0)
		character.position.z = clampf(character.position.z,-7.0,7.0)
		angle = atan2(direction.x,direction.z)
		motion.play(action)
	elif selected in ["idle","walk","run","carry","dance","panic","fall"] and motion.mode != selected:
		motion.play(selected)
	if selected in ["attack","hit"] and motion.mode == "idle":
		selected = "idle"
		character.tool_mesh.hide()
	character.rotation.y = lerp_angle(character.rotation.y,angle,1.0-exp(-16.0*dt))
	motion.update(dt)
	update_camera(dt)
	label.text = "MAYHEM 3D | PIP | %s | 3D prototype"%motion.mode
