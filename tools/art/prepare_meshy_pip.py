"""Optimize the Meshy PIP candidate without replacing its UV/PBR materials."""
import bpy, json, struct, hashlib
from pathlib import Path
from mathutils import Vector
source = Path("assets_3d/meshy_pip/Meshy_AI_Pip_the_Adventurer_20261202_texture.glb")
out = Path("assets_3d/meshy_pip/optimized")
out.mkdir(parents=True, exist_ok=True)
target = out / "pip_mobile.glb"
def read_glb(path):
    with path.open("rb") as f:
        magic, version, size = struct.unpack("<4sII", f.read(12))
        length, kind = struct.unpack("<II", f.read(8))
        assert magic == b"glTF" and version == 2 and size == path.stat().st_size and kind == 0x4E4F534A
        return json.loads(f.read(length))
def check(path):
    doc = read_glb(path)
    primitives = [p for m in doc["meshes"] for p in m["primitives"]]
    assert primitives and doc.get("images"), "Missing textures"
    for p in primitives:
        assert p.get("mode", 4) == 4 and "TEXCOORD_0" in p["attributes"] and "NORMAL" in p["attributes"]
        mat = doc["materials"][p["material"]]
        pbr = mat["pbrMetallicRoughness"]
        assert "baseColorTexture" in pbr and "metallicRoughnessTexture" in pbr and "normalTexture" in mat, "Missing PBR maps"
    return sum(doc["accessors"][p["indices"]]["count"] // 3 for p in primitives), len(doc["images"])
before, source_images = check(source)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
assert len(meshes) == 1, "Expected one Meshy mesh"
obj = meshes[0]
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
assert obj.data.uv_layers and obj.data.materials
mod = obj.modifiers.new("Mobile decimation", "DECIMATE")
mod.decimate_type = "COLLAPSE"
mod.ratio = min(1.0, 20000 / before)
bpy.ops.object.modifier_apply(modifier=mod.name)
assert obj.data.uv_layers, "UV layers lost"
for p in obj.data.polygons:
    p.use_smooth = True
mesh = obj.data
mins = [min(v.co[i] for v in mesh.vertices) for i in range(3)]
maxs = [max(v.co[i] for v in mesh.vertices) for i in range(3)]
offset = Vector((-(mins[0]+maxs[0])/2, -(mins[1]+maxs[1])/2, -mins[2]))
for v in mesh.vertices:
    v.co += offset
mesh.update()
bpy.ops.export_scene.gltf(filepath=str(target.resolve()), export_format="GLB", use_selection=True, export_yup=True)
after, images = check(target)
assert 0 < after <= 20100, after
report = {"source": str(source), "source_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
          "before_triangles": before, "after_triangles": after, "images_before": source_images,
          "images_after": images, "uv_and_pbr_present": True, "bytes": target.stat().st_size,
          "status": "static candidate; visual quality, facing and mobile performance pending approval"}
(out / "report.json").write_text(json.dumps(report, indent=2))
print(json.dumps(report), flush=True)
