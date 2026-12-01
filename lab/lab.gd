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
var zoom_target := 3.5
var raw_model: Node3D
var show_raw := true
var front_view := false
var raw_heading := 0.0
var raw_height := 1.2
var raw_candidate := "TripoSR 128"
var touches := {}
var pinch_distance := 0.0
var imported_model: Node3D
var imported_player: AnimationPlayer
var last_clip := ""
var speed := 2.8

func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#30434a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f3eee0")
	env.ambient_light_energy = 0.52
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-32,0)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	add_child(sun)
	ground(Vector3(0,-0.15,0),Vector3(20,0.28,20),Color("#708470"))
	for i in range(-4,5):
		ground(Vector3(i*1.7,0.005,0),Vector3(0.025,0.015,16),Color("#7c907c"))
		ground(Vector3(0,0.005,i*1.7),Vector3(16,0.015,0.025),Color("#789b76"))
	character = PIP.instantiate()
	add_child(character)
	motion.bind(character)
	load_generated_model()
	load_raw_model()
	apply_model_visibility()
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom_target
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
	right.offset_top = -350
	right.offset_bottom = -12
	for name_action in [["Model switch","model"],["Front / Game","view"],["Rotate model","rotate_model"],["Hammer","attack"],["Reset","idle"],["Zoom +","zoom_in"],["Zoom -","zoom_out"]]:
		var b := Button.new()
		b.text = name_action[0]
		b.custom_minimum_size = Vector2(140,42)
		b.pressed.connect(select_action.bind(name_action[1]))
		right.add_child(b)

func set_held(key: String, value: bool) -> void:
	held[key] = value

func select_action(action: String) -> void:
	if action == "model":
		show_raw = not show_raw
		apply_model_visibility()
		return
	if action == "view":
		front_view = not front_view
		zoom_target = 1.8 if front_view else 3.5
		return
	if action == "rotate_model":
		raw_heading += PI/4.0
		return
	if action == "zoom_in" or action == "zoom_out":
		zoom_target = clampf(zoom_target + (-1.0 if action == "zoom_in" else 1.0), 1.4, 10.0)
		return
	selected = action
	if action == "idle":
		character.position = Vector3.ZERO
		character.rotation.y = 0.0
		angle = 0.0
	character.tool_mesh.visible = action == "attack"
	motion.play(action)

func update_camera(dt: float) -> void:
	var target := character.position + Vector3(0,0.65 if show_raw and is_instance_valid(raw_model) else 0.95,0)
	var offset := Vector3(0,0.35,7.0) if front_view else Vector3(0,5.4,6.8)
	camera.size = lerpf(camera.size,zoom_target,1.0-exp(-10.0*dt))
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
	update_imported_animation()
	if is_instance_valid(raw_model):
		raw_model.position = character.position
		raw_model.rotation.y = character.rotation.y + raw_heading
	update_camera(dt)
	var model_label := (raw_candidate + " (static)") if show_raw and is_instance_valid(raw_model) else ("Rig v1" if imported_model else "Proxy")
	label.text = "MAYHEM 3D | PIP | %s | %s" % [model_label, "Front" if front_view else "Game"]

func load_generated_model() -> void:
	var path := "res://assets_3d/pip/pip.glb"
	if not ResourceLoader.exists(path): return
	var scene = load(path)
	if not scene is PackedScene: return
	imported_model = scene.instantiate()
	add_child(imported_model)
	var players := imported_model.find_children("*","AnimationPlayer",true,false)
	if players.size() > 0:
		imported_player = players[0] as AnimationPlayer
	character.hide()
	update_imported_animation()

func update_imported_animation() -> void:
	if not is_instance_valid(imported_model): return
	imported_model.position = character.position
	imported_model.rotation.y = character.rotation.y
	if not is_instance_valid(imported_player): return
	var wanted: String = motion.mode
	if wanted == last_clip: return
	for key in imported_player.get_animation_list():
		var leaf := String(key).get_slice("/",String(key).get_slice_count("/")-1).to_lower()
		if leaf == wanted:
			var clip := imported_player.get_animation(key)
			clip.loop_mode = Animation.LOOP_LINEAR if wanted in ["idle","walk","run","carry","dance","panic"] else Animation.LOOP_NONE
			imported_player.play(key,0.14)
			last_clip = wanted
			return

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var rect := get_viewport().get_visible_rect()
			var p: Vector2 = event.position
			# Only central scene touches count; leave buttons alone.
			if p.x > rect.size.x*0.22 and p.x < rect.size.x*0.78 and p.y > rect.size.y*0.18:
				touches[event.index] = p
		else:
			touches.erase(event.index)
		pinch_distance = 0.0
	elif event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = event.position
		if touches.size() == 2:
			var points := touches.values()
			var distance: float = points[0].distance_to(points[1])
			if pinch_distance > 5.0:
				zoom_target = clampf(zoom_target * pinch_distance / maxf(distance,5.0),3.0,10.0)
			pinch_distance = distance

func load_raw_model() -> void:
	var path := "res://assets_3d/triposr_pip_256/pip_raw.glb"
	if ResourceLoader.exists(path):
		raw_candidate = "TripoSR 256"
	else:
		path = "res://assets_3d/triposr_pip/pip_raw.glb"
		raw_candidate = "TripoSR 128"
	if not ResourceLoader.exists(path):
		push_warning("TripoSR GLB not imported")
		return
	var scene := load(path) as PackedScene
	if scene == null: return
	raw_model = Node3D.new()
	raw_model.name = "TripoSRPreview"
	add_child(raw_model)
	var mesh_root := scene.instantiate() as Node3D
	if mesh_root == null:
		raw_model.queue_free()
		raw_model = null
		return
	raw_model.add_child(mesh_root)
	var bounds := AABB()
	var found := false
	for node in mesh_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null: continue
		apply_triposr_vertex_material(mesh_node)
		var local_transform := raw_model.global_transform.affine_inverse() * mesh_node.global_transform
		var local_bounds: AABB = local_transform * mesh_node.get_aabb()
		bounds = bounds.merge(local_bounds) if found else local_bounds
		found = true
	if mesh_root is MeshInstance3D:
		var root_mesh := mesh_root as MeshInstance3D
		if root_mesh.mesh != null:
			apply_triposr_vertex_material(root_mesh)
			var local_bounds: AABB = root_mesh.transform * root_mesh.get_aabb()
			bounds = bounds.merge(local_bounds) if found else local_bounds
			found = true
	if found and bounds.size.y > 0.001:
		var factor := raw_height / bounds.size.y
		var base_center := bounds.position + Vector3(bounds.size.x*0.5,0,bounds.size.z*0.5)
		var old_transform := mesh_root.transform
		mesh_root.transform = Transform3D(Basis.from_scale(Vector3.ONE*factor),-base_center*factor) * old_transform
	else:
		push_warning("TripoSR model bounds unavailable")

func apply_triposr_vertex_material(node: MeshInstance3D) -> void:
	for surface in range(node.mesh.get_surface_count()):
		var arrays := node.mesh.surface_get_arrays(surface)
		if arrays[Mesh.ARRAY_COLOR] == null or arrays[Mesh.ARRAY_COLOR].size() == 0:
			push_warning("TripoSR surface has no imported vertex colors")
			continue
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.WHITE
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 1.0
		material.metallic = 0.0
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		node.set_surface_override_material(surface, material)

func apply_model_visibility() -> void:
	var raw_active := show_raw and is_instance_valid(raw_model)
	if is_instance_valid(raw_model):
		raw_model.visible = raw_active
	if is_instance_valid(imported_model):
		imported_model.visible = not raw_active
	character.visible = not raw_active and not is_instance_valid(imported_model)
