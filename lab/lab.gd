extends Node3D
const PIP = preload("res://characters/pip_model.tscn")
const MOTION = preload("res://characters/cartoon_motion.gd")
const JOYSTICK = preload("res://lab/move_joystick.gd")
const VALLEY = preload("res://world/greenworks_valley.tscn")
const MAP_VIEW = preload("res://world/valley_minimap.gd")
var valley: Node3D
var minimap: Control
# glTF COLOR_0 is linear; Godot 4.3 Compatibility expects sRGB output.
# Convert once per vertex, then use inexpensive diffuse lighting.
const PIP_COLOR_SHADER = """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
void vertex() {
    if (OUTPUT_IS_SRGB) {
        vec3 c = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
        COLOR.rgb = mix(1.055 * pow(c, vec3(1.0 / 2.4)) - vec3(0.055),
                        c * 12.92, lessThanEqual(c, vec3(0.0031308)));
    }
}
void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 1.0;
    METALLIC = 0.0;
}
"""
var pip_color_material: ShaderMaterial
var joystick: Control
var character: Node3D
var motion = MOTION.new()
var camera: Camera3D
var label: Label
var selected := "idle"
var angle := 0.0
const ZOOM_MIN := 1.35
const ZOOM_MAX := 24.0
const ZOOM_GAME := 3.5
const ZOOM_FRONT := 1.65
var orbit := 0.0
var orbit_target := 0.0
var pitch_offset := 0.0
var zoom_target := 9.0
var camera_pitch := deg_to_rad(38.5)
var camera_top: Control
var camera_right: Control
var carry_prop: Node3D
var rig_skeleton: Skeleton3D
var hand_l := -1
var hand_r := -1
var right_mouse := false
var raw_model: Node3D
var show_raw := true
var front_view := false
var raw_heading := 0.0
var raw_height := 1.2
var raw_candidate := "TripoSR 128"
var touches := {}

var imported_model: Node3D
var imported_player: AnimationPlayer
var meshy_rig := false
var last_clip := ""
const WALK_SPEED := 1.35
const RUN_SPEED := 2.60
const WALK_TEMPO := 1.85
const RUN_TEMPO := 2.0
var gait_rate := 1.0
var mino_gait_clips: Dictionary = {}

func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#b8d7d3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f9f6ff")
	env.ambient_light_energy = 0.30
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-32,0)
	sun.light_color = Color("#fff5e6")
	sun.light_energy = 0.32
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25,145,0)
	fill.light_color = Color("#e5efff")
	fill.light_energy = 0.10
	fill.shadow_enabled = false
	add_child(fill)
	valley = VALLEY.instantiate()
	add_child(valley)
	character = PIP.instantiate()
	add_child(character)
	motion.bind(character)
	character.position = valley.spawn_position()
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
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	camera_top = top
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 8
	top.offset_right = -12
	label = Label.new()
	label.text = "MAYHEM 3D | MINO"
	top.add_child(label)
	var bar := HBoxContainer.new()
	top.add_child(bar)
	for pair in [["Walk","walk"],["Run","run"],["New site","new_site"]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(0,44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_action.bind(pair[1]))
		bar.add_child(b)
	minimap = MAP_VIEW.new()
	minimap.set("valley",valley)
	root.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -146
	minimap.offset_right = -12
	minimap.offset_top = 73
	minimap.offset_bottom = 207
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick = JOYSTICK.new()
	root.add_child(joystick)
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 14
	joystick.offset_right = 190
	joystick.offset_top = -188
	joystick.offset_bottom = -12
	var right := VBoxContainer.new()
	root.add_child(right)
	camera_right = right
	right.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	right.offset_left = -152
	right.offset_right = -12
	right.offset_top = -190
	right.offset_bottom = -12
	for name_action in [["Model switch","model"],["Home","idle"],["Zoom +","zoom_in"],["Zoom -","zoom_out"]]:
		var b := Button.new()
		b.text = name_action[0]
		b.custom_minimum_size = Vector2(140,42)
		b.pressed.connect(select_action.bind(name_action[1]))
		right.add_child(b)

func select_action(action: String) -> void:
	if action == "model":
		show_raw = not show_raw
		apply_model_visibility()
		return
	if action == "view":
		zoom_target = ZOOM_GAME if zoom_target <= 2.1 else ZOOM_FRONT
		pitch_offset = 0.0
		return
	if action == "rotate_model":
		raw_heading += PI/4.0
		return
	if action == "zoom_in" or action == "zoom_out":
		zoom_target = clampf(zoom_target * (0.78 if action == "zoom_in" else 1.28), ZOOM_MIN, ZOOM_MAX)
		return
	if action == "new_site":
		valley.set_core((valley.core_index+1)%3)
		action = "idle"
	if action in ["carry","panic"]: return
	selected = action
	if action == "idle":
		raw_heading = 0.0
		character.position = valley.spawn_position()
		character.rotation.y = 0.0
		angle = 0.0
	character.tool_mesh.visible = action == "attack"
	motion.play("idle" if action in ["walk","run"] else action)

func pitch_for_zoom(size: float) -> float:
	# Close: near eye-level. Normal game: 38.5 deg. Far: higher tactical view.
	var near_blend := smoothstep(1.65, ZOOM_GAME, size)
	var far_blend := smoothstep(ZOOM_GAME, ZOOM_MAX, size)
	var base := lerpf(5.0, 38.5, near_blend) + 26.5 * far_blend
	return deg_to_rad(clampf(base + pitch_offset * near_blend, 3.0, 80.0))

func update_camera(dt: float) -> void:
	var blend := 1.0-exp(-12.0*dt)
	var target := character.position + Vector3(0,0.65 if (show_raw and is_instance_valid(raw_model)) or meshy_rig else 0.95,0)
	camera.size = lerpf(camera.size, zoom_target, blend)
	orbit = lerp_angle(orbit, orbit_target, blend)
	camera_pitch = lerpf(camera_pitch, pitch_for_zoom(camera.size), blend)
	front_view = camera.size <= 2.1
	var radius := 14.0 + camera.size * 0.6
	var offset := Vector3(sin(orbit)*cos(camera_pitch), sin(camera_pitch), cos(orbit)*cos(camera_pitch))*radius
	# Smooth angle and zoom, keep target locked so orbit does not cut through the model.
	camera.position = target + offset
	camera.look_at(target)

func _process(dt: float) -> void:
	var x := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var z := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var stick := Vector2(x,z).limit_length(1.0)
	if is_instance_valid(joystick):
		stick = (stick + Vector2(joystick.get("value"))).limit_length(1.0)
	var direction := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,orbit)
	if direction.length_squared()>0.01:
		var action := "run" if selected == "run" else "walk"
		var pace := RUN_SPEED if action=="run" else WALK_SPEED
		var before := character.position
		character.position = valley.travel(before,direction*pace*dt)
		var moved := Vector2(character.position.x-before.x,character.position.z-before.z).length()
		gait_rate = clampf(moved/maxf(pace*dt,0.00001),0.0,1.0)
		angle = atan2(direction.x,direction.z)
		raw_heading = 0.0
		motion.play(action if gait_rate>0.01 else "idle")
	else:
		gait_rate = 1.0
		motion.play("idle")
	if selected in ["attack","hit","jump"] and motion.mode == "idle":
		selected = "idle"
		character.tool_mesh.hide()
	character.rotation.y = lerp_angle(character.rotation.y,angle,1.0-exp(-16.0*dt))
	motion.update(dt)
	update_imported_animation()
	if is_instance_valid(raw_model):
		raw_model.position = character.position
		raw_model.rotation.y = character.rotation.y + (raw_heading if direction.length_squared() <= 0.01 else 0.0)
	update_camera(dt)
	label.text = "MINO | GREENWORKS VALLEY | %s | C%d | %s" % [valley.zone(character.position),valley.core_index+1,"Run" if selected=="run" else "Walk"]
	if is_instance_valid(minimap):
		minimap.set("player_position",Vector2(character.position.x,character.position.z))
		minimap.queue_redraw()

func load_generated_model() -> void:
	var path := "res://assets_3d/meshy_pip/rig_v1/pip_rig.glb"
	meshy_rig = ResourceLoader.exists(path)
	if not meshy_rig:
		path = "res://assets_3d/pip/pip.glb"
	if not ResourceLoader.exists(path): return
	var scene = load(path)
	if not scene is PackedScene: return
	imported_model = Node3D.new()
	add_child(imported_model)
	var visual := scene.instantiate() as Node3D
	imported_model.add_child(visual)
	if meshy_rig:
		var bounds := AABB()
		var found := false
		for n in visual.find_children("*", "MeshInstance3D", true, false):
			var m := n as MeshInstance3D
			var b: AABB = imported_model.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			bounds = bounds.merge(b) if found else b
			found = true
		if found and bounds.size.y > 0.001:
			var factor := raw_height / bounds.size.y
			var center := bounds.position + Vector3(bounds.size.x*0.5,0,bounds.size.z*0.5)
			visual.transform = Transform3D(Basis.from_scale(Vector3.ONE*factor),-center*factor) * visual.transform
		show_raw = false
	var skeletons := imported_model.find_children("*","Skeleton3D",true,false)
	if meshy_rig and not skeletons.is_empty():
		rig_skeleton = skeletons[0] as Skeleton3D
		hand_l = rig_skeleton.find_bone("LeftHand")
		hand_r = rig_skeleton.find_bone("RightHand")
	var players := imported_model.find_children("*","AnimationPlayer",true,false)
	if players.size() > 0:
		imported_player = players[0] as AnimationPlayer
		if meshy_rig: prepare_mino_gait()
	character.hide()
	update_imported_animation()

# Runtime-only copies; the approved static GLB, rig and original clips remain immutable.
# Increase hip excursion around the neutral pose, not mesh or bone lengths.
func prepare_mino_gait() -> void:
	var originals: Dictionary = {}
	for key in imported_player.get_animation_list():
		var leaf := String(key).get_slice("/",String(key).get_slice_count("/")-1).to_lower()
		if leaf in ["idle","walk","run"]: originals[leaf] = imported_player.get_animation(key)
	if not originals.has("idle"): return
	var neutral_clip: Animation = originals["idle"]
	var library := AnimationLibrary.new()
	for action in ["walk","run"]:
		if not originals.has(action): continue
		var clip: Animation = originals[action].duplicate(true)
		for track in range(clip.get_track_count()):
			if clip.track_get_type(track)!=Animation.TYPE_ROTATION_3D: continue
			var path := clip.track_get_path(track)
			var bone := String(path).to_lower()
			var upper := bone.contains("upperleg")
			if not upper and not bone.contains("lowerleg"): continue
			var neutral_track := neutral_clip.find_track(path,Animation.TYPE_ROTATION_3D)
			if neutral_track<0: continue
			var neutral: Quaternion = neutral_clip.rotation_track_interpolate(neutral_track,0.0)
			var gain := (2.0 if action=="walk" else 1.65) if upper else 1.25
			for key in range(clip.track_get_key_count(track)):
				var pose: Quaternion = clip.track_get_key_value(track,key)
				var offset := (neutral.inverse()*pose).normalized()
				if offset.w<0.0: offset = -offset
				var radians := offset.get_angle()
				if radians>0.0001:
					clip.track_set_key_value(track,key,(neutral*Quaternion(offset.get_axis(),minf(radians*gain,1.25))).normalized())
		library.add_animation(action,clip)
		mino_gait_clips[action] = "mino_gait/"+action
	imported_player.add_animation_library("mino_gait",library)

func update_imported_animation() -> void:
	if not is_instance_valid(imported_model): return
	imported_model.position = character.position
	imported_model.rotation.y = character.rotation.y + (raw_heading if meshy_rig else 0.0)
	if not is_instance_valid(imported_player): return
	var wanted: String = motion.mode
	# Slower cadence with wider steps; rate follows actual traveled distance.
	imported_player.speed_scale = gait_rate*(WALK_TEMPO if wanted=="walk" else RUN_TEMPO) if wanted in ["walk","run"] else 1.0
	if wanted == last_clip: return
	if mino_gait_clips.has(wanted):
		var runtime_key: String = mino_gait_clips[wanted]
		imported_player.get_animation(runtime_key).loop_mode = Animation.LOOP_LINEAR
		imported_player.play(runtime_key,0.14)
		last_clip = wanted
		return
	for key in imported_player.get_animation_list():
		var leaf := String(key).get_slice("/",String(key).get_slice_count("/")-1).to_lower()
		if leaf == wanted:
			var clip := imported_player.get_animation(key)
			clip.loop_mode = Animation.LOOP_LINEAR if wanted in ["idle","walk","run","dance"] else Animation.LOOP_NONE
			imported_player.play(key,0.14)
			last_clip = wanted
			return

func camera_touch_allowed(p: Vector2) -> bool:
	if is_instance_valid(camera_top) and camera_top.get_global_rect().has_point(p): return false
	if is_instance_valid(camera_right) and camera_right.get_global_rect().has_point(p): return false
	if is_instance_valid(joystick) and joystick.get_global_rect().has_point(p): return false
	return true

func orbit_drag(delta: Vector2) -> void:
	var viewport_width := maxf(1.0, get_viewport().get_visible_rect().size.x)
	orbit_target = wrapf(orbit_target - delta.x / viewport_width * TAU * 1.35, -PI, PI)
	pitch_offset = clampf(pitch_offset + delta.y * 0.12, -32.0, 35.0)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if touches.size() < 2 and camera_touch_allowed(event.position):
				touches[event.index] = event.position
				get_viewport().set_input_as_handled()
		elif touches.has(event.index):
			touches.erase(event.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and touches.has(event.index):
		var old: Vector2 = touches[event.index]
		if touches.size() == 2:
			var other := Vector2.ZERO
			for id in touches:
				if id != event.index: other = touches[id]
			var old_dist := old.distance_to(other)
			var new_dist: float = event.position.distance_to(other)
			if old_dist > 8.0 and new_dist > 8.0:
				zoom_target = clampf(zoom_target * old_dist / new_dist, ZOOM_MIN, ZOOM_MAX)
		else:
			orbit_drag(event.position-old)
		touches[event.index] = event.position
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device != -1:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			right_mouse = event.pressed and camera_touch_allowed(event.position)
		elif event.pressed and camera_touch_allowed(event.position):
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_target = clampf(zoom_target*0.85,ZOOM_MIN,ZOOM_MAX)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_target = clampf(zoom_target/0.85,ZOOM_MIN,ZOOM_MAX)
	elif event is InputEventMouseMotion and right_mouse:
		orbit_drag(event.relative)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		touches.clear()
		right_mouse = false

func load_raw_model() -> void:
	var path := "res://assets_3d/meshy_pip/optimized/pip_mobile.glb"
	if ResourceLoader.exists(path):
		raw_candidate = "Meshy Mino Mobile"
	elif ResourceLoader.exists("res://assets_3d/meshy_pip/Meshy_AI_Pip_the_Adventurer_20261202_texture.glb"):
		path = "res://assets_3d/meshy_pip/Meshy_AI_Pip_the_Adventurer_20261202_texture.glb"
		raw_candidate = "Meshy Mino Raw"
	elif ResourceLoader.exists("res://assets_3d/pip_mobile/pip_mobile.glb"):
		path = "res://assets_3d/pip_mobile/pip_mobile.glb"
		raw_candidate = "PIP Mobile v3"
	elif ResourceLoader.exists("res://assets_3d/triposr_pip_256/pip_raw.glb"):
		path = "res://assets_3d/triposr_pip_256/pip_raw.glb"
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
	raw_model.name = "MinoPreview"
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
		if not raw_candidate.begins_with("Meshy"):
			apply_triposr_vertex_material(mesh_node)
		var local_transform := raw_model.global_transform.affine_inverse() * mesh_node.global_transform
		var local_bounds: AABB = local_transform * mesh_node.get_aabb()
		bounds = bounds.merge(local_bounds) if found else local_bounds
		found = true
	if mesh_root is MeshInstance3D:
		var root_mesh := mesh_root as MeshInstance3D
		if root_mesh.mesh != null:
			if not raw_candidate.begins_with("Meshy"):
				apply_triposr_vertex_material(root_mesh)
			var local_bounds: AABB = root_mesh.transform * root_mesh.get_aabb()
			bounds = bounds.merge(local_bounds) if found else local_bounds
			found = true
	if found and bounds.size.y > 0.001:
		var factor := raw_height / bounds.size.y
		var base_center := Vector3(0,bounds.position.y,0) if raw_candidate == "PIP Mobile v3" else bounds.position + Vector3(bounds.size.x*0.5,0,bounds.size.z*0.5)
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
		if pip_color_material == null:
			var shader := Shader.new()
			shader.code = PIP_COLOR_SHADER
			pip_color_material = ShaderMaterial.new()
			pip_color_material.shader = shader
		node.set_surface_override_material(surface, pip_color_material)

func apply_model_visibility() -> void:
	var raw_active := show_raw and is_instance_valid(raw_model)
	if is_instance_valid(raw_model):
		raw_model.visible = raw_active
	if is_instance_valid(imported_model):
		imported_model.visible = not raw_active
	character.visible = not raw_active and not is_instance_valid(imported_model)
