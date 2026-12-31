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
	if lab.mino_gait_clips.size()!=2 or lab.WALK_SPEED<=1.0 or lab.RUN_SPEED<=2.0 or lab.WALK_TEMPO>=3.06 or lab.RUN_TEMPO>=2.90:
		push_error("Mino gait configuration incomplete")
		quit(11)
		return
	for kind in ["oak","pine","birch","flowers","grass","reeds","mushrooms","boulders"]:
		if int(w.nature_counts.get(kind,0))<1:
			push_error("Missing nature variant: "+kind)
			quit(12)
			return
	if w.terrain_material.albedo_texture==null:
		push_error("Ground texture missing")
		quit(13)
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
		var bridge: Node3D = w.get_node_or_null("Bridge_%d/BridgeV3"%int(p.y))
		if bridge==null or bridge.find_children("*","MeshInstance3D",true,false).is_empty():
			push_error("Bridge GLB missing")
			quit(7)
			return
		for side in [-1.0,1.0]:
			for offset in [-1.2,0.0,1.2]:
				var start_p := p+Vector2(-side*7.5,offset)
				var a := Vector3(start_p.x,w.surface_height(start_p),start_p.y)
				var end: Vector3 = w.travel(a,Vector3(side*15.0,0,0))
				if side*(end.x-p.x)<7.0:
					push_error("Bridge entry/exit not traversable")
					quit(4)
					return
			if w.walkable(p+Vector2(0,side*1.76)):
				push_error("Bridge rail not blocked")
				quit(8)
				return
			var entry := p+Vector2(side*7.5,0)
			if absf(w.surface_height(entry)-w.terrain_height(entry))>0.01:
				push_error("Bridge entrance does not meet bank")
				quit(9)
				return
		if absf(w.surface_height(p)-0.16)>0.01:
			push_error("Bridge center height mismatch")
			quit(10)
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
