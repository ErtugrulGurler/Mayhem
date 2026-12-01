extends Node3D
## Editable rigid-part 3D prototype. No sprites, external rigging or paid assets.
## The original PNGs are archived in reference/; visual match is not yet approved.
@export_range(0.7, 1.3, 0.05) var head_size: float = 1.0
@export_range(0.8, 1.2, 0.05) var body_width: float = 1.0
@export var coat_color := Color("#d4a05c")
@export var hair_color := Color("#51302a")
@export var scarf_color := Color("#d04d4c")
@export var skin_color := Color("#f5cda4")
@export var boot_color := Color("#38384a")
var body: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var hip_l: Node3D
var hip_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var hand_socket: Node3D
var pack: Node3D
var scarf: Node3D
var eye_l: MeshInstance3D
var eye_r: MeshInstance3D
var mouth: MeshInstance3D
var tool_mesh: Node3D

func pivot(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = label
	parent.add_child(n)
	n.position = at
	return n

func part(parent: Node3D, label: String, size: Vector3, at: Vector3, tint: Color, box_shape: bool = false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	if box_shape:
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		n.mesh = b
	else:
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 16
		s.rings = 8
		n.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.76
	n.material_override = mat
	parent.add_child(n)
	n.position = at
	n.scale = size
	return n

func _ready() -> void:
	body = pivot(self, "BodyPivot", Vector3(0,0.69,0))
	part(body,"Coat",Vector3(0.60*body_width,0.67,0.46),Vector3(0,0.28,0),coat_color)
	part(body,"Belt",Vector3(0.60*body_width,0.12,0.46),Vector3(0,0.08,0),boot_color)
	head = pivot(body,"HeadPivot",Vector3(0,0.77,0))
	head.scale = Vector3.ONE * head_size
	part(head,"Face",Vector3(0.88,0.80,0.77),Vector3(0,0.28,0),skin_color)
	part(head,"Hair",Vector3(0.91,0.48,0.78),Vector3(0,0.51,-0.05),hair_color)
	for i in range(5):
		part(head,"HairTuft%d"%i,Vector3(0.23,0.31,0.23),Vector3(-0.30+i*0.15,0.70+0.03*(i%2),0.04),hair_color)
	var white := Color("#fffaeb")
	var dark := Color("#282737")
	for side in [-1,1]:
		part(head,"GoggleFrame%d"%side,Vector3(0.28,0.23,0.10),Vector3(side*0.20,0.49,0.34),boot_color)
		part(head,"GoggleLens%d"%side,Vector3(0.22,0.17,0.09),Vector3(side*0.20,0.49,0.39),Color("#75c8d4"))
		part(head,"EyeWhite%d"%side,Vector3(0.19,0.22,0.075),Vector3(side*0.18,0.28,0.34),white)
		# Forward is +Z. Face is real geometry, not a sprite.
		var pupil := part(head,"Pupil%d"%side,Vector3(0.10,0.13,0.06),Vector3(side*0.18,0.28,0.39),dark)
		if side == -1: eye_l = pupil
		else: eye_r = pupil
	mouth = part(head,"Mouth",Vector3(0.20,0.06,0.07),Vector3(0,0.10,0.36),dark)
	part(body,"Collar",Vector3(0.58,0.16,0.50),Vector3(0,0.65,0),scarf_color)
	scarf = pivot(body,"ScarfPivot",Vector3(0.13,0.62,-0.20))
	part(scarf,"ScarfTail",Vector3(0.14,0.43,0.09),Vector3(0,-0.19,-0.07),scarf_color)
	pack = pivot(body,"PackPivot",Vector3(0,0.39,-0.28))
	part(pack,"Backpack",Vector3(0.47,0.52,0.30),Vector3.ZERO,Color("#69533b"))
	for side in [-1,1]:
		var shoulder := pivot(body,"Shoulder%d"%side,Vector3(side*0.34*body_width,0.53,0))
		part(shoulder,"Sleeve",Vector3(0.23,0.34,0.23),Vector3(0,-0.14,0),coat_color)
		var elbow := pivot(shoulder,"Elbow",Vector3(0,-0.28,0))
		part(elbow,"Forearm",Vector3(0.19,0.30,0.20),Vector3(0,-0.13,0),coat_color)
		part(elbow,"Hand",Vector3(0.22,0.20,0.22),Vector3(0,-0.29,0),skin_color)
		var hip := pivot(body,"Hip%d"%side,Vector3(side*0.15,0,0))
		part(hip,"Thigh",Vector3(0.24,0.32,0.24),Vector3(0,-0.12,0),boot_color)
		var knee := pivot(hip,"Knee",Vector3(0,-0.27,0))
		part(knee,"Shin",Vector3(0.21,0.30,0.21),Vector3(0,-0.12,0),boot_color)
		part(knee,"Boot",Vector3(0.26,0.16,0.39),Vector3(0,-0.30,0.08),boot_color)
		if side == -1:
			arm_l = shoulder
			elbow_l = elbow
			hip_l = hip
			knee_l = knee
		else:
			arm_r = shoulder
			elbow_r = elbow
			hip_r = hip
			knee_r = knee
			hand_socket = pivot(elbow,"EquipmentSocket",Vector3(0,-0.30,0.11))
	tool_mesh = pivot(hand_socket,"Hammer",Vector3.ZERO)
	part(tool_mesh,"Handle",Vector3(0.09,0.48,0.09),Vector3(0,0.09,0),Color("#805d3e"),true)
	part(tool_mesh,"HammerHead",Vector3(0.36,0.19,0.20),Vector3(0,0.30,0),Color("#617787"),true)
	tool_mesh.hide()
