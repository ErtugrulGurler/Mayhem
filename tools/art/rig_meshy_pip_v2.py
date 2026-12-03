"""PIP v1: separate deformable rig candidate. Approved static GLB stays immutable."""
import bpy, math, json, struct, hashlib, statistics
from pathlib import Path
from mathutils import Vector, Quaternion
from math import sin, cos, pi
SRC=Path("assets_3d/meshy_pip/optimized/pip_mobile.glb")
OUT=Path("assets_3d/meshy_pip/rig_v2")
OUT.mkdir(parents=True,exist_ok=True)
SHA="e5cfb50ac7dc341ac35230f38aeff416c768a53e448d6863e51b1ed2b89e97a3"
assert hashlib.sha256(SRC.read_bytes()).hexdigest()==SHA
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(SRC.resolve()))
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
assert len(meshes)==1
obj=meshes[0]
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True); bpy.context.view_layer.objects.active=obj
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
mesh=obj.data
mesh.calc_loop_triangles()
assert len(mesh.loop_triangles)==20000 and mesh.uv_layers
coords=[v.co.copy() for v in mesh.vertices]
lo=min(v.z for v in coords); hi=max(v.z for v in coords); H=hi-lo
assert H>0
cx=(min(v.x for v in coords)+max(v.x for v in coords))/2
cy=statistics.median(v.y for v in coords if .23<(v.z-lo)/H<.44)
def point(x,y,z):return Vector((cx+x*H,cy+y*H,lo+z*H))
# Normalized anatomical landmarks estimated from the approved front silhouette.
# +X is character-left; model facing and materials are preserved.
bones={}
def add(n,a,b,parent=None,deform=True): bones[n]=(a,b,parent,deform)
add("Root",(0,0,.23),(0,0,.32),None,False)
add("Hips",(0,0,.23),(0,0,.30),"Root")
add("Spine",(0,0,.30),(0,0,.37),"Hips")
add("Chest",(0,0,.37),(0,0,.435),"Spine")
add("Neck",(0,0,.435),(0,0,.48),"Chest")
add("Head",(0,0,.48),(0,0,.82),"Neck")
# Conservative hair-only upper crown deformation; face stays on Head.
add("HairTop",(0,0,.79),(0,0,.98),"Head")
add("HairLeft",(.13,0,.76),(.25,0,.87),"Head")
add("HairRight",(-.13,0,.76),(-.25,0,.87),"Head")
for side,s in [("Left",1),("Right",-1)]:
    def p(x,y,z):return (s*x,y,z)
    add(side+"UpperArm",p(.115,0,.385),p(.175,0,.31),"Chest")
    add(side+"LowerArm",p(.175,0,.31),p(.185,0,.255),side+"UpperArm")
    add(side+"Hand",p(.185,0,.255),p(.19,0,.205),side+"LowerArm")
    add(side+"UpperLeg",p(.093,0,.235),p(.098,0,.135),"Hips")
    add(side+"LowerLeg",p(.098,0,.135),p(.103,0,.065),side+"UpperLeg")
    add(side+"Foot",p(.103,0,.065),p(.103,-.05,.025),side+"LowerLeg")
arm=bpy.data.armatures.new("PIP_Skeleton")
rig=bpy.data.objects.new("PIP_Rig",arm)
bpy.context.collection.objects.link(rig)
obj.select_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode="EDIT")
for n,(a,b,parent,deform) in bones.items():
    bone=arm.edit_bones.new(n);bone.head=point(*a);bone.tail=point(*b);bone.use_deform=deform
    if parent:bone.parent=arm.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
# Region-aware smooth weights: rigid head, blended neck/limbs, avoid cross-body bleed.
def smooth(a,b,v):
    t=max(0.,min(1.,(v-a)/(b-a)))
    return t*t*(3-2*t)
def mix(a,b,t):
    out={k:v*(1-t) for k,v in a.items()}
    for k,v in b.items():out[k]=out.get(k,0)+v*t
    return out
def chain(names,z,breaks,band):
    a={names[0]:1.}
    for i,cut in enumerate(breaks):
        a=mix(a,{names[i+1]:1.},smooth(cut-band,cut+band,z))
    return a
groups={n:obj.vertex_groups.new(name=n) for n,(_,_,_,d) in bones.items() if d}
for v in mesh.vertices:
    x=(v.co.x-cx)/H; z=(v.co.z-lo)/H; ax=abs(x)
    side="Left" if x>=0 else "Right"
    torso=chain(["Hips","Spine","Chest","Neck","Head"],z,[.30,.37,.442,.48],.026)
    leg=chain([side+"Foot",side+"LowerLeg",side+"UpperLeg"],z,[.065,.135],.022)
    # Arms close to the body in the source A-like pose. Taper the separation at shoulder.
    threshold=.115+max(0.,.33-z)*.12
    arm_factor=smooth(threshold,threshold+.026,ax)*smooth(.16,.20,z)*(1-smooth(.40,.46,z))
    arm_w=chain([side+"Hand",side+"LowerArm",side+"UpperArm"],z,[.255,.31],.027)
    # Keep the hand rigid and reduce torso/leg influence on the outer wrist.
    arm_factor=max(arm_factor,smooth(.15,.18,ax)*smooth(.17,.20,z)*(1-smooth(.25,.29,z)))
    body=mix(leg,torso,smooth(.205,.265,z))
    weights=mix(body,arm_w,arm_factor)
    weights=mix(weights,{"Head":1.},smooth(.46,.51,z))
    hair_factor=.65*smooth(.73,.86,z)
    hair_side=smooth(.09,.20,ax)
    hair={"HairTop":1-hair_side,"Hair"+side:hair_side}
    weights=mix(weights,hair,hair_factor)
    weights=sorted(((n,w) for n,w in weights.items() if w>1e-5),key=lambda p:-p[1])[:4]
    total=sum(w for n,w in weights)
    assert total>0
    for n,w in weights:groups[n].add([v.index],w/total,"REPLACE")
assert all(abs(sum(g.weight for g in v.groups)-1)<1e-5 and 1<=len(v.groups)<=4 for v in mesh.vertices)
mod=obj.modifiers.new("PIP_Skin","ARMATURE");mod.object=rig;mod.use_deform_preserve_volume=False
obj.parent=rig
obj.name="PIP_v1_Skinned"
scene=bpy.context.scene;scene.render.fps=30
def sample(mode,t):
    q=2*pi*t;sw=sin(q);c=cos(q)
    rotations={n:[0.,0.,0.] for n in bones};loc=Vector((0,0,0))
    r=rotations
    if mode in ("walk","run","carry"):
        power={"walk":.48,"run":.74,"carry":.28}[mode]
        r["LeftUpperLeg"][0]=power*sw;r["RightUpperLeg"][0]=-power*sw
        r["LeftLowerLeg"][0]=.42*power*max(0,-c);r["RightLowerLeg"][0]=.42*power*max(0,c)
        r["LeftUpperArm"][0]=-power*sw*.40;r["RightUpperArm"][0]=power*sw*.40
        r["LeftLowerArm"][0]=-.10-.12*max(0.,sw);r["RightLowerArm"][0]=-.10-.12*max(0.,-sw)
        r["Chest"][0]=.05 if mode!="run" else .11
        r["Head"][1]=.04*sw
        loc.z=H*(.013 if mode!="run" else .027)*abs(c)
        if mode=="carry":
            for s in ("Left","Right"):r[s+"UpperArm"][0]=-.65;r[s+"LowerArm"][0]=-.55
    elif mode=="idle":
        r["Chest"][0]=.025*sw;r["Head"][1]=.04*sin(q-.4);loc.z=H*.006*(1-c)
    elif mode=="idle_look":
        v=sin(pi*t)**2;r["Head"][2]=.25*sin(q)*v;r["Head"][1]=.12*v;r["Chest"][2]=.06*sin(q)*v
    elif mode=="idle_yawn":
        v=sin(pi*t)**2;r["Head"][0]=-.14*v;r["Chest"][0]=-.08*v
        r["LeftUpperArm"][1]=-.18*v;r["RightUpperArm"][1]=.18*v;loc.z=H*.012*v
    elif mode=="idle_wave":
        v=sin(pi*t)**2;r["RightUpperArm"][0]=-.55*v;r["RightUpperArm"][1]=.24*v
        r["RightLowerArm"][0]=(-.23+.10*sin(q*3))*v;r["Head"][1]=.12*v
    elif mode=="attack":
        v=sin(pi*t)
        r["RightUpperArm"][0]=-1.35*v;r["RightLowerArm"][0]=-.40*v;r["Chest"][2]=-.22*sin(q);r["Head"][1]=.08*v
    elif mode=="hit":
        r["Chest"][0]=-.22*sin(pi*t);r["Head"][1]=.16*sin(q*2)*(1-t)
    elif mode=="panic":
        r["Chest"][1]=.09*sin(q*4);r["Head"][1]=.12*sin(q*3)
        r["LeftUpperArm"][1]=-.40;r["RightUpperArm"][1]=.40
        r["LeftUpperArm"][0]=-.75;r["RightUpperArm"][0]=-.75
        loc.z=H*.018*abs(sin(q*4))
    elif mode=="dance":
        r["Chest"][1]=.16*sw;r["Head"][1]=-.12*sw
        r["LeftUpperArm"][1]=-.23-.09*sw;r["RightUpperArm"][1]=.23-.09*sw
        r["LeftUpperArm"][0]=-.22+.16*c;r["RightUpperArm"][0]=-.22-.16*c
        r["LeftLowerArm"][0]=-.12;r["RightLowerArm"][0]=-.12
        r["LeftUpperLeg"][0]=.20*sw;r["RightUpperLeg"][0]=-.20*sw
        loc.z=H*.035*abs(sw)
    elif mode=="fall":
        v=t*t*(3-2*t);r["Root"][0]=-1.30*v;loc.z=H*.06*v
        r["LeftUpperArm"][1]=-.40*v;r["RightUpperArm"][1]=.40*v
    elif mode=="jump":
        v=sin(pi*t);loc.z=H*.22*v
        for s in ("Left","Right"):
            r[s+"UpperLeg"][0]=-.26*v;r[s+"LowerLeg"][0]=.50*v;r[s+"UpperArm"][0]=-.55*v
    # Phase-lagged secondary crown motion. Small amplitudes intentionally preserve silhouette.
    gain={"walk":.045,"run":.085,"dance":.065,"jump":.075,"hit":.06,"idle_look":.045,"idle_wave":.035,"idle_yawn":.025}.get(mode,.012)
    envelope=1. if mode in ("walk","run","dance","idle") else sin(pi*t)**2
    for i,n in enumerate(("HairTop","HairLeft","HairRight")):
        r[n][0]=gain*envelope*sin(q-.55-i*.28)
        r[n][1]=gain*.6*envelope*sin(q-.9+i*.35)
    return rotations,loc
rig.animation_data_create()
clips={"idle":61,"idle_look":73,"idle_yawn":73,"idle_wave":61,"walk":23,"run":17,"carry":31,"attack":21,"hit":17,"panic":31,"fall":31,"dance":37,"jump":25}
axes=(Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)))
for mode,frames in clips.items():
    act=bpy.data.actions.new(mode);rig.animation_data.action=act
    for frame in range(1,frames+1,2):
        rotations,loc=sample(mode,(frame-1)/(frames-1))
        for n,angles in rotations.items():
            b=rig.pose.bones[n];b.rotation_mode="QUATERNION"
            inv=b.bone.matrix_local.to_quaternion().inverted()
            quat=Quaternion()
            for axis,angle in zip(axes,angles):quat=quat@Quaternion(inv@axis,angle)
            b.rotation_quaternion=quat;b.keyframe_insert(data_path="rotation_quaternion",frame=frame,group=n)
        b=rig.pose.bones["Root"];b.location=b.bone.matrix_local.to_3x3().inverted()@loc
        b.keyframe_insert(data_path="location",frame=frame,group="Root")
    for fc in act.fcurves:
        for kp in fc.keyframe_points:kp.interpolation="LINEAR"
    rig.animation_data.action=None
    track=rig.animation_data.nla_tracks.new();track.name=mode;track.strips.new(mode,1,act);track.mute=True
for b in rig.pose.bones:b.rotation_quaternion=Quaternion();b.location=(0,0,0)
scene.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True);obj.select_set(True);bpy.context.view_layer.objects.active=rig
for tr in rig.animation_data.nla_tracks:tr.mute=False
target=OUT/"pip_rig.glb"
props=bpy.ops.export_scene.gltf.get_rna_type().properties.keys()
kwargs=dict(filepath=str(target.resolve()),export_format="GLB",use_selection=True,export_animations=True)
if "export_animation_mode" in props:kwargs["export_animation_mode"]="NLA_TRACKS"
else:kwargs["export_nla_strips"]=True
bpy.ops.export_scene.gltf(**kwargs)
with target.open("rb") as f:
    magic,ver,size=struct.unpack("<4sII",f.read(12));n,kind=struct.unpack("<II",f.read(8));doc=json.loads(f.read(n))
assert magic==b"glTF" and ver==2 and size==target.stat().st_size
assert doc.get("skins") and len(doc["skins"][0]["joints"])>=20
names=[a["name"] for a in doc.get("animations",[])]
assert set(clips).issubset(names),names
prims=[p for m in doc["meshes"] for p in m["primitives"]]
assert all({"JOINTS_0","WEIGHTS_0","TEXCOORD_0","NORMAL"}.issubset(p["attributes"]) for p in prims)
for p in prims:
    m=doc["materials"][p["material"]]
    assert "baseColorTexture" in m["pbrMetallicRoughness"] and "metallicRoughnessTexture" in m["pbrMetallicRoughness"] and "normalTexture" in m
tri=sum(doc["accessors"][p["indices"]]["count"]//3 for p in prims)
assert tri==20000,tri
report={"source_sha256":SHA,"triangles":tri,"bones":len(bones),"animations":names,"textures":len(doc.get("images",[])),"weights":"normalized, max 4 influences","status":"rig v2 candidate; conservative arm weights, hair and idle clips; visual quality requires device review"}
(OUT/"report.json").write_text(json.dumps(report,indent=2))
print("PIP_RIG_VALIDATED",json.dumps(report),flush=True)
