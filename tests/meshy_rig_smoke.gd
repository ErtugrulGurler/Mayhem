extends SceneTree
func _initialize() -> void:
	call_deferred("verify")
func verify() -> void:
	var packed := load("res://assets_3d/meshy_pip/rig_v1/pip_rig.glb") as PackedScene
	if packed == null:
		quit(1)
		return
	var model := packed.instantiate()
	root.add_child(model)
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if skeletons.size() != 1 or players.is_empty():
		quit(2)
		return
	var sk := skeletons[0] as Skeleton3D
	var player := players[0] as AnimationPlayer
	if sk.get_bone_count() < 17:
		quit(3)
		return
	for clip in ["idle","walk","run","carry","attack","hit","panic","fall","dance","jump"]:
		if not player.has_animation(clip):
			push_error("Missing clip: "+clip)
			quit(4)
			return
		player.play(clip)
		player.advance(0.15)
	print("PIP_RIG_SMOKE_OK")
	quit(0)
