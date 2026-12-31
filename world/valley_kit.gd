extends RefCounted
## Shared primitive meshes/materials; no external art assets or per-instance mesh allocation.
var meshes: Dictionary = {}
var materials: Dictionary = {}
const NATURE := ["oak","pine","birch","flowers","grass","reeds","mushrooms","boulders"]

func material(hex: String) -> StandardMaterial3D:
	if not materials.has(hex):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 1.0
		materials[hex] = m
	return materials[hex] as StandardMaterial3D

func mesh(kind: String) -> Mesh:
	if meshes.has(kind): return meshes[kind] as Mesh
	var result: Mesh
	if kind in NATURE:
		var scene := load("res://assets_3d/environment/nature/"+kind+".glb") as PackedScene
		if scene!=null:
			var root := scene.instantiate()
			if root is MeshInstance3D:
				result = (root as MeshInstance3D).mesh
			else:
				var found := root.find_children("*","MeshInstance3D",true,false)
				if not found.is_empty(): result = (found[0] as MeshInstance3D).mesh
			root.free()
		if result!=null:
			meshes[kind] = result
			return result
		push_error("Missing nature mesh: "+kind)
	match kind:
		"box":
			var b := BoxMesh.new()
			b.size = Vector3.ONE
			result = b
		"trunk":
			var c := CylinderMesh.new()
			c.top_radius = 0.37
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 9
			c.rings = 1
			result = c
		"cone":
			var c := CylinderMesh.new()
			c.top_radius = 0.08
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 10
			c.rings = 1
			result = c
		"rock":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 7
			s.rings = 3
			result = s
		_:
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 12
			s.rings = 5
			result = s
	meshes[kind] = result
	return result

func transform_at(p: Vector3, dimensions: Vector3, yaw: float = 0.0, roll: float = 0.0) -> Transform3D:
	var b := Basis(Vector3.UP,yaw)*Basis(Vector3.FORWARD,roll)*Basis.from_scale(dimensions)
	return Transform3D(b,p)

func instance(parent: Node3D, kind: String, tint: String, p: Vector3, dimensions: Vector3, yaw: float = 0.0, roll: float = 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh(kind)
	n.material_override = material(tint)
	n.transform = transform_at(p,dimensions,yaw,roll)
	parent.add_child(n)
	return n
