extends Node3D
## MAP-01: deterministic, hand-authored geography with reusable procedural art.
const KIT = preload("res://world/valley_kit.gd")
const BRIDGE_MODEL = preload("res://assets_3d/environment/greenworks_bridge_v3.glb")
const BRIDGE_HALF_LENGTH := 7.5
const BRIDGE_CLEAR_HALF_WIDTH := 1.35
const SIZE := 128.0
const CHUNK := 16
const SEED := 41827
const CORES := [Vector2(58,66),Vector2(44,48),Vector2(71,90)]
const BRIDGES := [Vector2(86,53),Vector2(91,93)]
const RIVER := [Vector2(89,0),Vector2(87,12),Vector2(81,22),Vector2(84,31),Vector2(93,42),Vector2(86,53),Vector2(79,65),Vector2(80,77),Vector2(86,85),Vector2(91,93),Vector2(91,102),Vector2(86,115),Vector2(90,128)]
const ROUTES := [[Vector2(2,60),Vector2(21,59),Vector2(44,48),Vector2(58,66),Vector2(73,60),Vector2(86,53),Vector2(102,47),Vector2(114,32)], [Vector2(42,127),Vector2(42,104),Vector2(58,66),Vector2(71,90),Vector2(91,93),Vector2(110,93),Vector2(127,93)], [Vector2(44,48),Vector2(45,34),Vector2(49,18)], [Vector2(58,66),Vector2(66,28),Vector2(64,17)], [Vector2(71,90),Vector2(61,108)]]
const LOGS := [Vector2(23,100),Vector2(38,110),Vector2(13,88)]
const STONE := [Vector2(19,12),Vector2(37,10),Vector2(53,19)]
const ORE := [Vector2(111,23),Vector2(119,33),Vector2(107,36)]
var kit = KIT.new()
var rng := RandomNumberGenerator.new()
var batches: Dictionary = {}
var obstacles: Array[Vector3] = []
var terrain_material: StandardMaterial3D
var core: Node3D
var core_index := 0
var ready_map := false
var tree_count := 0
var resource_count := 0
var nature_counts: Dictionary = {}

func _ready() -> void:
	rng.seed = SEED
	terrain_material = StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0
	terrain_material.albedo_texture = ground_texture()
	terrain_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for z in range(8):
		for x in range(8):
			make_chunk(x,z)
	make_water()
	for b in BRIDGES: make_bridge(b)
	make_vegetation()
	make_resources()
	make_landmarks()
	flush_batches()
	set_core(0)
	ready_map = true

func ground_texture() -> ImageTexture:
	# Original seamless, low-contrast ground texture; RGB modulation retains zone colors.
	var image := Image.create(96,96,false,Image.FORMAT_RGB8)
	for y in range(96):
		for x in range(96):
			var a := float(x)*TAU/96.0
			var b := float(y)*TAU/96.0
			var fleck := float((x*73+y*151+x*y*17)%101)/100.0
			var value := clampf(0.90+0.045*sin(a*7.0+b*3.0)+0.035*cos(b*11.0-a*4.0)+0.045*fleck,0.78,1.0)
			image.set_pixel(x,y,Color(value,value,value))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func river_x(z: float) -> float:
	for i in range(RIVER.size()-1):
		var a: Vector2 = RIVER[i]
		var b: Vector2 = RIVER[i+1]
		if z <= b.y:
			var t := clampf((z-a.y)/(b.y-a.y),0.0,1.0)
			return lerpf(a.x,b.x,smoothstep(0.0,1.0,t))
	return 90.0

func river_distance(p: Vector2) -> float:
	return absf(p.x-river_x(p.y))

func bridge_at(p: Vector2) -> bool:
	for b in BRIDGES:
		if absf(p.y-b.y)<=BRIDGE_CLEAR_HALF_WIDTH and absf(p.x-b.x)<=BRIDGE_HALF_LENGTH: return true
	return false

func bridge_rail_at(p: Vector2) -> bool:
	for b in BRIDGES:
		var dz := absf(p.y-b.y)
		if absf(p.x-b.x)<=6.85 and dz>BRIDGE_CLEAR_HALF_WIDTH and dz<=2.12:
			return true
	return false

func shelf(p: Vector2, center: Vector2, half: Vector2, edge: float) -> float:
	var q := (p-center).abs()-half
	return 1.0-smoothstep(-edge,edge,maxf(q.x,q.y))

func land_height(p: Vector2) -> float:
	var h := 2.0*shelf(p,Vector2(34,15),Vector2(35,15),1.5)
	h += 2.0*shelf(p,Vector2(26,5),Vector2(24,6),1.3)
	h += 2.0*shelf(p,Vector2(115,17),Vector2(13,24),1.5)
	# Two broad, graded ramps cut through the north shelf edge.
	var r1 := 1.0-smoothstep(2.0,4.0,absf(p.x-45.0))
	var r2 := 1.0-smoothstep(2.0,4.0,absf(p.x-66.0))
	if p.y>16.0 and p.y<42.0:
		var ramp := 2.0*(1.0-smoothstep(24.0,39.0,p.y))
		h = lerpf(h,ramp,maxf(r1,r2))
	if p.x>100.0 and p.y>26.0:
		h = minf(h,2.0*(1.0-smoothstep(31.0,47.0,p.y)))
	# Rounded shoulders framing the western pass.
	h += 1.7*shelf(p,Vector2(9,46),Vector2(12,6),2.5)
	h += 1.5*shelf(p,Vector2(9,75),Vector2(12,6),2.5)
	# Rolling meadows, kept away from bridge approaches and northern ramps.
	var mask := smoothstep(42.0,50.0,p.y)*smoothstep(8.0,13.0,river_distance(p))
	var hills := 0.38*sin(p.x*0.15+sin(p.y*0.09))+0.24*cos(p.y*0.19-p.x*0.06)+0.22*sin((p.x+p.y)*0.10)
	return h+hills*mask

func terrain_height(p: Vector2) -> float:
	var d := river_distance(p)
	var h := land_height(p)
	return lerpf(-1.05,h,smoothstep(3.2,5.5,d))

func surface_height(p: Vector2) -> float:
	if bridge_at(p):
		for b in BRIDGES:
			if absf(p.y-b.y)<=BRIDGE_CLEAR_HALF_WIDTH and absf(p.x-b.x)<=BRIDGE_HALF_LENGTH:
				var deck := 0.16*clampf((BRIDGE_HALF_LENGTH-absf(p.x-b.x))/1.5,0.0,1.0)
				return maxf(terrain_height(p),deck)
	return terrain_height(p)

func path_distance(p: Vector2) -> float:
	var best := 1000.0
	for route in ROUTES:
		for i in range(route.size()-1):
			var a: Vector2 = route[i]
			var b: Vector2 = route[i+1]
			var d := b-a
			var t := clampf((p-a).dot(d)/maxf(d.length_squared(),0.001),0.0,1.0)
			best = minf(best,p.distance_to(a+d*t))
	return best

func terrain_color(p: Vector2, h: float) -> Color:
	var wave := 0.5+0.5*sin(p.x*0.24+sin(p.y*0.18)*2.0)
	var c := Color("#81b96a").lerp(Color("#99c17b"),wave*0.55)
	if p.x<50.0 and p.y>83.0: c = c.lerp(Color("#527f53"),0.45)
	if h>0.15:
		var steep := absf(land_height(p+Vector2(0.5,0))-land_height(p-Vector2(0.5,0)))+absf(land_height(p+Vector2(0,0.5))-land_height(p-Vector2(0,0.5)))
		c = c.lerp(Color("#c1ae8b"),clampf(steep*1.1,0.0,0.96))
	if river_distance(p)<5.8: c = Color("#d7bd8b").lerp(c,smoothstep(4.0,5.8,river_distance(p)))
	var road := 1.0-smoothstep(0.85,1.9,path_distance(p))
	if river_distance(p)>5.0: c = c.lerp(Color("#c59a64"),road*0.88)
	return c

func make_chunk(cx: int,cz: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var origin := Vector2(cx*CHUNK,cz*CHUNK)
	for z in range(CHUNK+1):
		for x in range(CHUNK+1):
			var p := origin+Vector2(x,z)
			var h := terrain_height(p)
			var normal := Vector3(terrain_height(p-Vector2(0.25,0))-terrain_height(p+Vector2(0.25,0)),0.5,terrain_height(p-Vector2(0,0.25))-terrain_height(p+Vector2(0,0.25))).normalized()
			st.set_normal(normal)
			st.set_color(terrain_color(p,h))
			st.set_uv(p/3.0)
			st.add_vertex(Vector3(x,h,z))
	for z in range(CHUNK):
		for x in range(CHUNK):
			var i := z*(CHUNK+1)+x
			for index in [i,i+1,i+CHUNK+1,i+1,i+CHUNK+2,i+CHUNK+1]:
				st.add_index(index)
	var n := MeshInstance3D.new()
	n.name = "Terrain_%02d_%02d"%[cx,cz]
	n.mesh = st.commit()
	n.material_override = terrain_material
	n.position = Vector3(origin.x,0,origin.y)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func make_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(129):
		var x := river_x(float(z))
		for side in [-1,1]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2((float(side)+1.0)*0.5,float(z)/8.0))
			st.add_vertex(Vector3(x+side*4.2,-0.48,z))
	for z in range(128):
		var i := z*2
		for index in [i,i+1,i+2,i+1,i+3,i+2]: st.add_index(index)
	var water := MeshInstance3D.new()
	water.name = "River"
	water.mesh = st.commit()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
	float ripple = sin(UV.y*17.0 + sin(UV.x*9.0)*0.8 - TIME*1.5)*0.5+0.5;
	float edge = smoothstep(0.35,0.49,abs(UV.x-0.5));
	ALBEDO = mix(vec3(0.20,0.49,0.52),vec3(0.39,0.69,0.66),0.23*ripple+0.5*edge);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	water.material_override = m
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func make_bridge(b: Vector2) -> void:
	var parent := Node3D.new()
	parent.name = "Bridge_%d"%int(b.y)
	add_child(parent)
	parent.position = Vector3(b.x,0,b.y)
	var model := BRIDGE_MODEL.instantiate() as Node3D
	model.name = "BridgeV3"
	parent.add_child(model)

func batch(kind: String,tint: String,p: Vector3,dim: Vector3,yaw: float=0.0,roll: float=0.0) -> void:
	var key := "%d,%d|%s|%s"%[floori(p.x/16.0),floori(p.z/16.0),kind,tint]
	if not batches.has(key): batches[key] = []
	batches[key].append(kit.transform_at(p,dim,yaw,roll))

func flush_batches() -> void:
	for key in batches:
		var parts: PackedStringArray = String(key).split("|")
		var transforms: Array = batches[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kit.mesh(parts[1])
		mm.instance_count = transforms.size()
		for i in range(transforms.size()): mm.set_instance_transform(i,transforms[i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		if not parts[2].is_empty(): n.material_override = kit.material(parts[2])
		# Repeated foliage and rocks use painted shading; avoid hundreds of dynamic shadow casters.
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if parts[1] in ["oak","pine","birch"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func clear_of_features(p: Vector2,gap: float) -> bool:
	if river_distance(p)<6.6 or path_distance(p)<gap: return false
	for c in CORES:
		if p.distance_to(c)<9.0: return false
	for group in [LOGS,STONE,ORE]:
		for r in group:
			if p.distance_to(r)<3.0: return false
	for o in obstacles:
		if p.distance_to(Vector2(o.x,o.y))<o.z+gap: return false
	return true

func scatter_nature(kind: String,p: Vector2,s: float) -> void:
	var v := Vector3(p.x,terrain_height(p),p.y)
	batch(kind,"",v,Vector3.ONE*s,rng.randf_range(0.0,TAU))
	nature_counts[kind] = int(nature_counts.get(kind,0))+1

func make_vegetation() -> void:
	var clusters := [Vector2(13,89),Vector2(24,88),Vector2(36,96),Vector2(12,108),Vector2(29,115),Vector2(44,117),Vector2(9,18),Vector2(22,38),Vector2(111,56),Vector2(118,69),Vector2(115,111),Vector2(105,117),Vector2(62,116),Vector2(67,15),Vector2(99,9)]
	var trees := ["oak","pine","birch"]
	for center in clusters:
		for attempt in range(15):
			var p: Vector2 = center+Vector2(rng.randf_range(-6,6),rng.randf_range(-6,6))
			if p.x<2 or p.x>126 or p.y<2 or p.y>126 or not clear_of_features(p,1.85): continue
			if p.y>16.0 and p.y<42.0 and minf(absf(p.x-45.0),absf(p.x-66.0))<3.5: continue
			var s := rng.randf_range(0.78,1.18)
			var kind: String = trees[(attempt+rng.randi_range(0,2))%trees.size()]
			scatter_nature(kind,p,s)
			obstacles.append(Vector3(p.x,p.y,0.43*s))
			tree_count += 1
	# Ground decoration is small and does not obstruct travel.
	for i in range(690):
		var p := Vector2(rng.randf_range(2,126),rng.randf_range(2,126))
		if not clear_of_features(p,0.8): continue
		var kind := "grass"
		if i%7==0: kind = "flowers"
		elif i%11==0: kind = "mushrooms"
		elif i%9==0: kind = "boulders"
		scatter_nature(kind,p,rng.randf_range(0.70,1.18))
	# Dress the three spawn meadows without blocking the walking corridor.
	for c in CORES:
		for i in range(24):
			var a := float(i)*TAU/24.0
			var p: Vector2 = c+Vector2(cos(a),sin(a))*rng.randf_range(3.1,7.8)
			if path_distance(p)<1.0 or river_distance(p)<6.8: continue
			scatter_nature("flowers" if i%4==0 else "grass",p,rng.randf_range(0.85,1.15))
	# Reeds follow the shoreline; bridge mouths stay clear.
	for z in range(4,125,3):
		for side in [-1.0,1.0]:
			var p := Vector2(river_x(float(z))+side*rng.randf_range(5.1,5.8),float(z)+rng.randf_range(-0.6,0.6))
			var near_bridge := false
			for b in BRIDGES:
				if p.distance_to(b)<10.0: near_bridge = true
			if not near_bridge and path_distance(p)>1.4:
				scatter_nature("reeds",p,rng.randf_range(0.75,1.25))

func make_resources() -> void:
	for p in LOGS:
		var v := Vector3(p.x,terrain_height(p),p.y)
		for i in range(3):
			batch("trunk","#95613f",v+Vector3(float(i)*0.38-0.38,0.23,0),Vector3(0.46,1.65,0.46),PI/2.0,PI/2.0)
			batch("trunk","#e3bb7c",v+Vector3(float(i)*0.38-0.38,0.23,0.83),Vector3(0.36,0.04,0.36),PI/2.0,PI/2.0)
		obstacles.append(Vector3(p.x,p.y,0.85))
		resource_count += 1
	for p in STONE:
		var v := Vector3(p.x,terrain_height(p),p.y)
		batch("rock","#aaa08a",v+Vector3(0,0.6,0),Vector3(1.8,1.25,1.5),0.4)
		batch("rock","#d3c4a5",v+Vector3(0.75,0.39,0.4),Vector3(1.1,0.8,1.05),1.2)
		obstacles.append(Vector3(p.x,p.y,0.85))
		resource_count += 1
	for p in ORE:
		var v := Vector3(p.x,terrain_height(p),p.y)
		batch("rock","#627477",v+Vector3(0,0.62,0),Vector3(1.7,1.35,1.5),0.8)
		for i in range(4):
			var a := float(i)*TAU/4.0
			batch("rock","#b98e65",v+Vector3(cos(a)*0.53,0.72,sin(a)*0.53),Vector3(0.48,0.4,0.38),a)
		obstacles.append(Vector3(p.x,p.y,0.85))
		resource_count += 1

func make_landmarks() -> void:
	# Distant sculpted rock silhouettes, outside the walkable map.
	for i in range(11):
		var x := float(i)*12.0+4.0
		batch("rock","#a49e86",Vector3(x,2.0,-3.5),Vector3(12.5,9.0+float(i%3)*2.2,10.0),float(i)*0.4)
		batch("round","#7daa69",Vector3(x,4.1,-4.0),Vector3(9.0,3.0,7.5))
	for i in range(5):
		batch("rock","#bbb092",Vector3(-4.0,1.3,12.0+float(i)*25.0),Vector3(7.0,5.5,12.0),0.2*float(i))

func set_core(index: int) -> void:
	core_index = clampi(index,0,CORES.size()-1)
	if is_instance_valid(core): core.queue_free()
	core = Node3D.new()
	core.name = "CoreTarget"
	add_child(core)
	var p: Vector2 = CORES[core_index]
	core.position = Vector3(p.x,surface_height(p),p.y)
	# Temporary, non-producing stone-and-wood landmark, not a free workshop.
	kit.instance(core,"trunk","#d9c69e",Vector3(0,0.13,0),Vector3(2.7,0.26,2.7))
	kit.instance(core,"rock","#aaa18a",Vector3(0,0.55,0),Vector3(1.7,0.95,1.5))
	kit.instance(core,"trunk","#8d6144",Vector3(0,1.0,0),Vector3(0.18,1.35,0.18))
	kit.instance(core,"box","#d36e54",Vector3(0.38,1.46,0),Vector3(0.78,0.55,0.07))

func spawn_position() -> Vector3:
	var p: Vector2 = CORES[core_index]+Vector2(0,2.1)
	return Vector3(p.x,surface_height(p),p.y)

func walkable(p: Vector2) -> bool:
	if p.x<0.5 or p.y<0.5 or p.x>127.5 or p.y>127.5: return false
	if bridge_rail_at(p): return false
	if bridge_at(p): return true
	if river_distance(p)<5.0: return false
	var c: Vector2 = CORES[core_index]
	if p.distance_to(c)<1.1: return false
	for o in obstacles:
		if p.distance_squared_to(Vector2(o.x,o.y))<pow(o.z+0.28,2): return false
	return true

func can_step(a: Vector2,b: Vector2) -> bool:
	if not walkable(b): return false
	if bridge_at(a) or bridge_at(b): return absf(surface_height(a)-surface_height(b))<0.55
	var d := a.distance_to(b)
	if d<0.0001: return true
	return absf(surface_height(a)-surface_height(b))/d<=0.85

func travel(from: Vector3,delta: Vector3) -> Vector3:
	var p := Vector2(from.x,from.z)
	var move := Vector2(delta.x,delta.z)
	var steps := maxi(1,ceili(move.length()/0.15))
	var step := move/float(steps)
	for i in range(steps):
		var q := p+step
		if can_step(p,q): p=q
		else:
			q=p+Vector2(step.x,0)
			if can_step(p,q): p=q
			q=p+Vector2(0,step.y)
			if can_step(p,q): p=q
	return Vector3(p.x,surface_height(p),p.y)

func zone(p: Vector3) -> String:
	if p.x<50 and p.z>83: return "Mosswood"
	if p.z<32 and p.x<72: return "Stone Terraces"
	if p.x>100 and p.z<46: return "Ore Shelf"
	if p.x>100: return "East Meadow"
	if p.x<30: return "West Saddle"
	if absf(p.x-river_x(p.z))<9.0: return "Riverbank"
	return "Central Meadow"
