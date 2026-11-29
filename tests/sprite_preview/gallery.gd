extends Node2D
## F6 displays the same SpriteFrames used in the meadow.
func _ready() -> void:
	for row in 2:
		for col in 8:
			var avatar := preload("res://assets/characters/directional_sprite.gd").new()
			add_child(avatar)
			avatar.select_character(row)
			avatar.face(Vector2.RIGHT.rotated(col*TAU/8))
			avatar.scale = Vector2.ONE*0.32
			avatar.position = Vector2(60+120*col,215+240*row)
			var label := Label.new()
			label.text = ("%s · %s" % ["Pip" if row==0 else "Lumi", ["E","SE","S","SW","W","NW","N","NE"][col]])
			label.position = avatar.position+Vector2(-48,4)
			label.size.x = 96
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			add_child(label)
