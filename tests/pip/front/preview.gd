extends Node2D
func _ready() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(16,20)
	add_child(column)
	for item in [["Hafif gülümseme","smile"],["Nötr","neutral"],["Mutlu","happy"]]:
		button(column,item[0],$Pip.set_expression.bind(item[1],0.16))
	button(column,"Sol el · balta",$Pip.equip.bind(preload("res://assets/equipment/axe.svg"),true))
	button(column,"Sağ el · balta",$Pip.equip.bind(preload("res://assets/equipment/axe.svg"),false))
	button(column,"Eli boşalt",$Pip.equip.bind(null))

func button(parent: Control, title: String, action: Callable) -> void:
	var control := Button.new()
	control.text = title
	control.custom_minimum_size = Vector2(150,48)
	control.pressed.connect(action)
	parent.add_child(control)
