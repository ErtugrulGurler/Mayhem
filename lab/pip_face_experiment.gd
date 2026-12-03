extends RefCounted
## Experiment: replace only the base color map on a local material copy.
var materials: Array[StandardMaterial3D] = []
var originals: Array[Texture2D] = []
var variants: Dictionary = {}
var active := "neutral"
var auto_enabled := false
var elapsed := 0.0
var rng := RandomNumberGenerator.new()

func bind(model: Node3D) -> bool:
	for key in ["blink","happy"]:
		var path := "res://assets_3d/meshy_pip/face_v1/%s.png" % key
		if not ResourceLoader.exists(path): return false
		variants[key] = load(path) as Texture2D
		if variants[key] == null: return false
	for node in model.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null: continue
		for i in range(mesh.mesh.get_surface_count()):
			var original := mesh.get_active_material(i) as StandardMaterial3D
			if original == null or original.albedo_texture == null: continue
			var copy := original.duplicate() as StandardMaterial3D
			mesh.set_surface_override_material(i,copy)
			materials.append(copy)
			originals.append(original.albedo_texture)
	rng.randomize()
	return not materials.is_empty()

func set_face(key: String) -> void:
	if key != "neutral" and not variants.has(key): return
	active = key
	for i in range(materials.size()):
		materials[i].albedo_texture = originals[i] if key == "neutral" else variants[key]

func set_auto(enabled: bool) -> void:
	auto_enabled = enabled
	elapsed = rng.randf_range(2.5,4.5)
	set_face("neutral")

func tick(dt: float) -> void:
	if not auto_enabled or materials.is_empty(): return
	elapsed -= dt
	if elapsed > 0: return
	if active == "blink":
		set_face("neutral")
		elapsed = rng.randf_range(2.5,5.5)
	else:
		set_face("blink")
		elapsed = 0.13
