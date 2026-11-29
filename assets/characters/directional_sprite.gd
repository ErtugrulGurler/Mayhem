extends AnimatedSprite2D
const DIRECTIONS := [&"east",&"southeast",&"south",&"southwest",&"west",&"northwest",&"north",&"northeast"]
const SKINS := [preload("res://assets/characters/pip/sprites/idle.tres"),preload("res://assets/characters/lumi/sprites/idle.tres")]
var sector := 2
var character_index := 0

func _ready() -> void:
	centered = false
	offset = Vector2(-256,-496)
	scale = Vector2.ONE * 0.155
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	select_character(character_index)

func select_character(index: int) -> void:
	if index < 0 or index >= SKINS.size(): return
	character_index = index
	sprite_frames = SKINS[index]
	animation = DIRECTIONS[sector]

func face(direction: Vector2) -> void:
	if direction.is_zero_approx(): return
	var angle := direction.angle()
	if absf(angle_difference(sector*PI/4,angle)) > deg_to_rad(27):
		sector = posmod(roundi(angle/(PI/4)),8)
		animation = DIRECTIONS[sector]
