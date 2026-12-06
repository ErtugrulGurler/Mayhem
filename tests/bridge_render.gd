extends SceneTree
# BRG-004: real Compatibility renderer, not headless.
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(960, 640)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#b6d8df")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#fff1db")
	env.environment.ambient_light_energy = 0.65
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var model := (load("res://assets_3d/environment/greenworks_bridge_v3.glb") as PackedScene).instantiate() as Node3D
	world.add_child(model)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#8bc36f")
	ground.material_override = mat
	ground.position.y = -1.1
	world.add_child(ground)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 19.0
	world.add_child(camera)
	camera.current = true
	var output := OS.get_environment("BRIDGE_RENDER_DIR")
	if output.is_empty():
		push_error("BRIDGE_RENDER_DIR missing")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	var views := [Vector3(10, 10, 13), Vector3(-15, 5, 4), Vector3(0, 18, 0.1)]
	for i in range(views.size()):
		camera.position = views[i]
		camera.look_at(Vector3.ZERO)
		for frame in range(4):
			await process_frame
			await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img == null or img.is_empty():
			push_error("Empty render")
			quit(2)
			return
		var colors := {}
		for y in range(0, img.get_height(), 8):
			for x in range(0, img.get_width(), 8):
				colors[img.get_pixel(x, y).to_html()] = true
		if colors.size() < 32 or img.save_png(output.path_join("bridge_%d.png" % i)) != OK:
			push_error("Invalid render or PNG write failure")
			quit(3)
			return
	print("BRIDGE_RENDER_OK")
	quit(0)
