extends Node2D
## Static front-view study. Each control is relative to its anatomical parent.
const EXPRESSIONS := ["smile","neutral","happy","grin","sad","surprise"]
@onready var head: Bone2D = $Skeleton/Body/Head
var equipment: Sprite2D

func set_expression(expression: String, blend_seconds := 0.0) -> void:
	if expression not in EXPRESSIONS: return
	if expression_tween: expression_tween.kill()
	expression_tween = create_tween().set_parallel()
	for label in EXPRESSIONS:
		var mouth := head.get_node("mouth_"+label) as Sprite2D
		if not mouth.visible: mouth.modulate.a = 0
		mouth.visible = true
		var weight := float(label==expression)
		if blend_seconds>0:
			expression_tween.tween_property(mouth,"modulate:a",weight,blend_seconds)
		else:
			mouth.modulate.a = weight
	if blend_seconds<=0: expression_tween.kill()

var expression_tween: Tween

func equip(texture: Texture2D, left_hand := false) -> void:
	if equipment:
		equipment.get_parent().remove_child(equipment)
		equipment.queue_free()
		equipment = null
	for side in ["l","r"]:
		var wrist := get_node("Skeleton/Body/Shoulder%s/Elbow%s/Wrist%s"%[side,side,side])
		var held: bool = texture != null and ((side=="l")==left_hand)
		wrist.get_node("hand_"+side).visible = not held
		wrist.get_node("grip_"+side).visible = held
		if held:
			equipment = Sprite2D.new()
			equipment.texture = texture
			equipment.centered = false
			equipment.offset = Vector2(-8,-20)
			equipment.scale = Vector2(1.3 if left_hand else -1.3,1.3)
			wrist.get_node("Socket").add_child(equipment)
