extends SceneTree
var failures := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var preview := preload("res://tests/pip/front/preview.tscn").instantiate()
	root.add_child(preview)
	var rig = preview.get_node("Pip")
	var head: Bone2D = rig.head
	var skeleton: Skeleton2D = rig.get_node("Skeleton")
	check(skeleton.get_bone_count()==18,"Anatomical joints and secondary controls")
	check(head.get_node("mouth_smile").visible,"Starts with slight smile")
	for expression in rig.EXPRESSIONS:
		rig.set_expression(expression)
		for other in rig.EXPRESSIONS:
			check(is_equal_approx(head.get_node("mouth_"+other).modulate.a,float(other==expression)),"Mouth selection")
	rig.set_expression("happy",0.05)
	await create_timer(0.12).timeout
	check(is_equal_approx(head.get_node("mouth_happy").modulate.a,1),"Expression transition finishes")
	var eye: Sprite2D = head.get_node("eye_l")
	var opposite: Sprite2D = head.get_node("eye_r")
	var rest := opposite.global_transform
	eye.scale.y *= 0.3
	check(opposite.global_transform.is_equal_approx(rest),"Independent eyes")
	var brow: Sprite2D = head.get_node("brow_r")
	brow.position.y -= 3
	check(opposite.global_transform.is_equal_approx(rest),"Independent brow")
	head.get_node("Hair").rotation = 0.1
	check(opposite.global_transform.is_equal_approx(rest),"Independent hair pivot")
	var scarf: Polygon2D = rig.get_node("scarf")
	check(scarf.get_bone_count()==2 and scarf.get_bone_weights(1)[4]>0,"Weighted scarf root and tip")
	var axe := preload("res://assets/equipment/axe.svg")
	for side in ["l","r"]:
		rig.equip(axe,side=="l")
		var wrist: Bone2D = rig.get_node("Skeleton/Body/Shoulder%s/Elbow%s/Wrist%s"%[side,side,side])
		check(wrist.get_node("grip_"+side).visible and not wrist.get_node("hand_"+side).visible,"Grip replaces palm")
		check(rig.equipment.get_parent()==wrist.get_node("Socket"),"Equipment attached to active wrist")
		var before: Vector2 = rig.equipment.global_position
		wrist.rotation += 0.25
		check(not rig.equipment.global_position.is_equal_approx(before),"Held tool follows the wrist")
		check(rig.find_children("Socket","Marker2D",true,false).size()==2,"Only two hand sockets")
	rig.equip(null)
	check(rig.equipment==null,"Unequip clears held item")
	print("FRONT: %d checks, %d failures"%[checks,failures])
	quit(int(failures>0))
