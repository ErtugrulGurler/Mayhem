extends RefCounted
## Reversible expression textures; original material maps are restored exactly.
var materials: Array[StandardMaterial3D] = []
var originals: Array[Texture2D] = []
var original_normals: Array[Texture2D] = []
var variants: Dictionary = {}
var normals: Dictionary = {}
var active := "neutral"
var auto_enabled := false
var elapsed := 0.0
var rng := RandomNumberGenerator.new()
var last_context := ""
var blinking := false

func bind(model: Node3D) -> bool:
	var folder := "res://assets_3d/meshy_pip/face_v2/"
	if not ResourceLoader.exists(folder+"surprised.png"): folder = "res://assets_3d/meshy_pip/face_v1/"
	for key in ["blink","happy","surprised","curious","yawn"]:
		var path: String = folder+String(key)+".png"
		if ResourceLoader.exists(path): variants[key] = load(path) as Texture2D
	if not variants.has("blink") or not variants.has("happy"): return false
	for key in ["closed","open"]:
		var path: String = folder+"normal_"+String(key)+".png"
		if ResourceLoader.exists(path): normals[key] = load(path) as Texture2D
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
			original_normals.append(original.normal_texture)
	rng.randomize()
	return not materials.is_empty()

func set_face(key: String) -> void:
	if key != "neutral" and not variants.has(key): return
	active = key
	for i in range(materials.size()):
		materials[i].albedo_texture = originals[i] if key == "neutral" else variants[key]
		var group := "closed" if key in ["blink","happy","yawn"] else "open"
		materials[i].normal_texture = original_normals[i] if key == "neutral" or not normals.has(group) else normals[group]

func set_auto(enabled: bool) -> void:
	auto_enabled = enabled
	elapsed = rng.randf_range(2.5,4.5)
	last_context = ""
	blinking = false
	set_face("neutral")

func context_face(context: String) -> String:
	match context:
		"idle_yawn": return "yawn"
		"idle_look": return "curious"
		"idle_wave","dance": return "happy"
		"hit","jump","fall": return "surprised"
		_: return "neutral"

func tick(dt: float, context: String = "idle") -> void:
	if not auto_enabled or materials.is_empty(): return
	var desired := context_face(context)
	if not variants.has(desired): desired = "neutral"
	if context != last_context:
		last_context = context
		blinking = false
		set_face(desired)
		elapsed = rng.randf_range(2.0,4.0)
	if context in ["idle_yawn","idle_look","idle_wave","dance","hit","jump","fall"]: return
	elapsed -= dt
	if elapsed > 0.0: return
	if blinking:
		blinking = false
		set_face(desired)
		elapsed = rng.randf_range(2.0,4.5)
	else:
		blinking = true
		set_face("blink")
		elapsed = .13
