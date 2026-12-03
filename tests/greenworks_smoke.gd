extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var lab = load("res://lab/lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	var w = lab.valley
	if not w.ready_map or w.tree_count<20 or w.resource_count!=9:
		push_error("Valley environment incomplete")
		quit(1)
		return
	if not lab.meshy_rig or not is_instance_valid(lab.raw_model):
		push_error("Approved PIP / rig missing")
		quit(2)
		return
	for i in range(3):
		w.set_core(i)
		var pos: Vector3 = w.spawn_position()
		if not w.walkable(Vector2(pos.x,pos.z)):
			push_error("Invalid core spawn")
			quit(3)
			return
	for b in w.BRIDGES:
		var p: Vector2 = b
		var a := Vector3(p.x-7.5,0.16,p.y)
		var end: Vector3 = w.travel(a,Vector3(15.0,0,0))
		if end.x<p.x+7.0:
			push_error("Bridge not traversable")
			quit(4)
			return
	var rx: float = w.river_x(70.0)
	if w.walkable(Vector2(rx,70)) or w.walkable(Vector2(-1,50)):
		push_error("River or boundary not blocked")
		quit(5)
		return
	var start := Vector3(45,w.surface_height(Vector2(45,39)),39)
	var finish: Vector3 = w.travel(start,Vector3(0,0,-20))
	if finish.z>22.0 or finish.y<1.7:
		push_error("North ramp not traversable")
		quit(6)
		return
	print("VALLEY_SMOKE_OK trees=",w.tree_count," resources=",w.resource_count)
	quit(0)
