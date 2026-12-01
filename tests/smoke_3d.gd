extends SceneTree
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var lab = load("res://lab/lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	if not is_instance_valid(lab.character) or not is_instance_valid(lab.character.hand_socket):
		push_error("Model or socket missing")
		quit(1)
		return
	for action in lab.motion.ACTIONS:
		lab.select_action(action)
		for i in range(10):
			lab.motion.update(0.016)
		if not is_instance_valid(lab.character.body):
			quit(1)
			return
	print("MAYHEM 3D smoke completed")
	quit(0)
