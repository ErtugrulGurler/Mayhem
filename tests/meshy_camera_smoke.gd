extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func check(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func verify() -> void:
	var lab = load("res://lab/lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	if not check(lab.meshy_rig and lab.hand_l >= 0 and lab.hand_r >= 0,"Missing rig hands"): return
	lab.zoom_target = lab.ZOOM_MIN
	lab.pitch_offset = 0.0
	lab.update_camera(1.0)
	if not check(lab.camera.size < 1.5 and rad_to_deg(lab.camera_pitch) < 8.0,"Close angle incorrect"): return
	lab.zoom_target = lab.ZOOM_MAX
	lab.update_camera(1.0)
	if not check(lab.camera.size > 23.0 and rad_to_deg(lab.camera_pitch) > 60.0,"Far angle incorrect"): return
	var initial: float = lab.orbit_target
	lab.orbit_drag(Vector2(200,0))
	lab.update_camera(1.0)
	if not check(absf(angle_difference(initial,lab.orbit)) > 0.1,"Orbit did not change"): return
	lab.select_action("carry")
	lab.update_imported_animation()
	lab.imported_player.advance(0.25)
	lab.update_carry_prop()
	if not check(lab.carry_prop.visible and lab.last_clip == "carry","Carry not active"): return
	lab.select_action("idle")
	lab.update_carry_prop()
	if not check(not lab.carry_prop.visible,"Carry did not clear"): return
	print("PIP_CAMERA_CARRY_SMOKE_OK")
	quit(0)
