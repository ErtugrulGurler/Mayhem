extends SceneTree
func _initialize() -> void:
	call_deferred("verify")
func verify() -> void:
	var lab = load("res://lab/lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	if not lab.face_ready:
		push_error("Face material not found")
		quit(1)
		return
	var material: StandardMaterial3D = lab.face.materials[0]
	var original: Texture2D = material.albedo_texture
	lab.select_action("face_blink")
	if material.albedo_texture == original:
		quit(2)
		return
	lab.select_action("face_happy")
	if material.albedo_texture != lab.face.variants["happy"]:
		quit(3)
		return
	lab.select_action("face_neutral")
	if material.albedo_texture != original:
		quit(4)
		return
	lab.select_action("face_auto")
	lab.face.tick(10.0)
	if lab.face.active != "blink":
		quit(5)
		return
	lab.face.tick(0.2)
	if lab.face.active != "neutral":
		quit(6)
		return
	print("PIP_FACE_SMOKE_OK")
	quit(0)
