extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var lab = load("res://lab/lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	if not lab.face_ready or not lab.candidate_v2:
		push_error("Missing experimental rig or face materials")
		quit(1)
		return
	var material: StandardMaterial3D = lab.face.materials[0]
	var original: Texture2D = lab.face.originals[0]
	var normal: Texture2D = lab.face.original_normals[0]
	for key in ["blink","happy","surprised","curious","yawn"]:
		lab.select_action("face_"+key)
		if not lab.face.variants.has(key) or material.albedo_texture != lab.face.variants[key] or material.albedo_texture == original:
			push_error("Missing face "+key)
			quit(2)
			return
	lab.select_action("face_neutral")
	if material.albedo_texture != original or material.normal_texture != normal:
		quit(3)
		return
	lab.select_action("face_auto")
	lab.face.tick(10.0,"idle")
	if lab.face.active != "blink":
		quit(4)
		return
	lab.face.tick(.2,"idle")
	if lab.face.active != "neutral":
		quit(5)
		return
	for pair in [["idle_yawn","yawn"],["idle_look","curious"],["idle_wave","happy"],["hit","surprised"]]:
		lab.face.tick(.1,pair[0])
		if lab.face.active != pair[1]:
			quit(6)
			return
	for bone in ["HairTop","HairLeft","HairRight"]:
		if lab.rig_skeleton.find_bone(bone)<0:
			quit(7)
			return
	var names: Array[String] = []
	for key in lab.imported_player.get_animation_list():
		names.append(String(key).get_slice("/",String(key).get_slice_count("/")-1).to_lower())
	for clip in ["idle","walk","run","dance","idle_yawn","idle_look","idle_wave"]:
		if clip not in names:
			quit(8)
			return
	lab.select_action("carry")
	if lab.selected=="carry" or lab.get_node_or_null("CarryTestCrate")!=null:
		quit(9)
		return
	for key in ["walk","run"]:
		var pace: float = float(lab.gait_speeds[key])*float(lab.gait_tempo[key])
		if not is_finite(pace) or pace <= (0.326 if key=="walk" else 0.689):
			push_error("Pace regression: "+key)
			quit(10)
			return
	lab.select_action("walk")
	if lab.motion.mode!="idle":
		quit(11)
		return
	lab.idle_wait = 0.0
	lab.update_idle_variant(.1)
	if lab.idle_variant.is_empty():
		quit(12)
		return
	lab.motion.play("walk")
	lab.update_idle_variant(.1)
	if not lab.idle_variant.is_empty():
		quit(13)
		return
	print("PIP_FACE_SMOKE_OK")
	quit(0)
