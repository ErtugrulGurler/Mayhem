"""Build a mobile PIP candidate from the approved raw 256 mesh."""
import bpy, bmesh, math, json, struct
from pathlib import Path
from mathutils.kdtree import KDTree
from mathutils import Vector
SOURCE = Path("assets_3d/triposr_pip_256/pip_raw.glb")
OUT = Path("assets_3d/pip_mobile")
OUT.mkdir(parents=True, exist_ok=True)
TARGET = 20000
SHEAR = 0.12  # +Z glTF forward, -Y Blender forward; keep soles horizontal.
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(SOURCE.resolve()))
objects=[o for o in bpy.context.scene.objects if o.type=="MESH"]
assert len(objects)==1, f"Expected one raw mesh, got {len(objects)}"
obj=objects[0]
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
bpy.context.view_layer.objects.active=obj
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
mesh=obj.data
mesh.calc_loop_triangles()
before=len(mesh.loop_triangles)
assert before>0
attr=mesh.color_attributes.active_color or next(iter(mesh.color_attributes),None)
assert attr is not None, "Imported vertex colors missing"
colors=[None]*len(mesh.vertices)
if attr.domain=="POINT":
    colors=[tuple(d.color) for d in attr.data]
elif attr.domain=="CORNER":
    for loop in mesh.loops:
        colors[loop.vertex_index]=tuple(attr.data[loop.index].color)
else:
    raise RuntimeError("Unsupported color domain "+attr.domain)
assert all(c is not None for c in colors)
zmin=min(v.co.z for v in mesh.vertices)
zmax=max(v.co.z for v in mesh.vertices)
height=zmax-zmin
# Ramp above sole region; an affine forward shear corrects rearward lean without tilting soles.
for v in mesh.vertices:
    v.co.y -= SHEAR*max(0.0,v.co.z-zmin-height*0.08)
mesh.update()
kd=KDTree(len(mesh.vertices))
for v in mesh.vertices:
    kd.insert(v.co,v.index)
kd.balance()
mod=obj.modifiers.new("Mobile decimation","DECIMATE")
mod.decimate_type="COLLAPSE"
mod.ratio=min(1.0,TARGET/before)
bpy.ops.object.modifier_apply(modifier=mod.name)
mesh=obj.data
# Repair invalid and degenerate faces before color reprojection and export.
bm=bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.dissolve_degenerate(bm, dist=1e-7, edges=list(bm.edges))
loose=[v for v in bm.verts if not v.link_faces]
if loose: bmesh.ops.delete(bm, geom=loose, context='VERTS')
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
bm.to_mesh(mesh)
bm.free()
mesh.validate(verbose=True, clean_customdata=False)
mesh.update()
# Explicitly reproject source colors after decimation; keep them independent of modifier behavior.
for old in list(mesh.color_attributes):
    mesh.color_attributes.remove(old)
attr=mesh.color_attributes.new(name="PIPColor",type="FLOAT_COLOR",domain="POINT")
for v in mesh.vertices:
    nearest=kd.find_n(v.co,3)
    if nearest[0][2]<1e-8:
        col=colors[nearest[0][1]]
    else:
        w=[1.0/max(n[2],1e-6)**2 for n in nearest]
        col=tuple(sum(wi*colors[n[1]][j] for wi,n in zip(w,nearest))/sum(w) for j in range(4))
    attr.data[v.index].color=col
mesh.color_attributes.active_color=attr
for poly in mesh.polygons:
    poly.use_smooth=True
mesh.update()
mesh.calc_loop_triangles()
after=len(mesh.loop_triangles)
assert 0<after<=TARGET+100, (before,after)
mat=bpy.data.materials.new("PIP Mobile Colors")
mat.use_nodes=True
nodes=mat.node_tree.nodes
bsdf=nodes.get("Principled BSDF")
vc=nodes.new("ShaderNodeVertexColor")
vc.layer_name=attr.name
mat.node_tree.links.new(vc.outputs["Color"],bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value=1.0
obj.data.materials.clear()
obj.data.materials.append(mat)
for p in mesh.polygons: p.material_index=0
# Ground and center the mesh using its new bounds. Preserve orientation.
mins=[min(v.co[i] for v in mesh.vertices) for i in range(3)]
maxs=[max(v.co[i] for v in mesh.vertices) for i in range(3)]
offset=Vector((-(mins[0]+maxs[0])/2,-(mins[1]+maxs[1])/2,-mins[2]))
for v in mesh.vertices: v.co+=offset
mesh.update()
obj.name="PIP_Mobile"
target=OUT/"pip_mobile.glb"
bpy.ops.export_scene.gltf(filepath=str(target.resolve()),export_format="GLB",use_selection=True,export_yup=True)
with target.open("rb") as f:
    magic,ver,size=struct.unpack("<4sII",f.read(12))
    n,kind=struct.unpack("<II",f.read(8))
    gltf=json.loads(f.read(n))
assert magic==b"glTF" and ver==2 and size==target.stat().st_size
primitives=[p for m in gltf["meshes"] for p in m["primitives"]]
assert primitives and all("COLOR_0" in p["attributes"] and "NORMAL" in p["attributes"] for p in primitives),"Missing exported colors/normals"
count=sum(gltf["accessors"][p["indices"]]["count"]//3 for p in primitives)
assert 0<count<=TARGET+100, (count,after)
assert 0<=after-count<=max(10,int(after*0.001)), (count,after)
for p in primitives:
    assert p.get("mode",4)==4
    indices=gltf["accessors"][p["indices"]]
    pos=gltf["accessors"][p["attributes"]["POSITION"]]
    assert indices["count"]%3==0 and indices.get("max",[pos["count"]-1])[0]<pos["count"]
    assert gltf["accessors"][p["attributes"]["COLOR_0"]]["count"]==pos["count"]
    assert gltf["accessors"][p["attributes"]["NORMAL"]]["count"]==pos["count"]
report={"source":str(SOURCE),"before_triangles":before,"after_triangles":count,"pre_export_triangles":after,"export_removed_triangles":after-count,"reduction_percent":round(100*(1-count/before),2),"forward_shear":SHEAR,"approx_angle_degrees":round(math.degrees(math.atan(SHEAR)),2),"vertices":len(mesh.vertices),"bytes":size,"vertex_colors":True,"normals":True,"status":"static candidate; visual lean and mobile performance not yet verified"}
(OUT/"report.json").write_text(json.dumps(report,indent=2))
print("PIP_MOBILE_VALIDATED",json.dumps(report),flush=True)
