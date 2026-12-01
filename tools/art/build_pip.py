"""PIP v1, original stylized mesh and reusable armature. Blender background script."""
import bpy, math, os, json
from mathutils import Vector
from pathlib import Path
from math import sin, cos, pi
OUT = Path(os.environ.get("PIP_OUTPUT","assets_3d/pip")).resolve()
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
def mat(name, hexcode, metallic=0, rough=.55):
    m=bpy.data.materials.new(name); m.use_nodes=True
    c=tuple(int(hexcode[i:i+2],16)/255 for i in (0,2,4))
    c=tuple(v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4 for v in c)
    p=m.node_tree.nodes.get("Principled BSDF"); p.inputs["Base Color"].default_value=(*c,1)
    p.inputs["Metallic"].default_value=metallic; p.inputs["Roughness"].default_value=rough
    m.diffuse_color=(*c,1)
    return m
M={k:mat(k,v,*r) for k,v,r in [
 ("skin","F9BD98",[]),("hair","FFE0BE",[]),("hairshade","D6A9A2",[]),("leather","663C33",[]),
 ("coat","B77C50",[]),("pants","4B3336",[]),("red","D43630",[]),("redshade","9D252A",[]),
 ("gold","FFBC53",[.55,.33]),("glass","6599AA",[.15,.2]),("shine","A0E0D4",[]),
 ("eye","241D26",[]),("cheek","E99A83",[]),("lamp","FFE391",[])]}
# Blender Z-up, character faces -Y. 1.20 m nominal (hair/goggles above head).
bones={
 "Root":((0,0,0),(0,0,.13),None),
 "Hips":((0,0,.29),(0,0,.41),"Root"),
 "Spine":((0,0,.41),(0,0,.54),"Hips"),
 "Chest":((0,0,.54),(0,0,.63),"Spine"),
 "Neck":((0,0,.63),(0,0,.68),"Chest"),
 "Head":((0,0,.68),(0,0,1.13),"Neck"),
 "Scarf":((.10,.03,.61),(.13,.17,.48),"Chest"),
 "Backpack":((0,.12,.46),(0,.12,.60),"Chest"),
 "Lantern":((-.16,.17,.39),(-.16,.17,.28),"Backpack")}
for s,x in [("Left",1),("Right",-1)]:
    bones.update({s+"Shoulder":((0,0,.57),(x*.16,0,.55),"Chest"),
      s+"UpperArm":((x*.16,0,.55),(x*.23,0,.43),s+"Shoulder"),
      s+"LowerArm":((x*.23,0,.43),(x*.26,0,.32),s+"UpperArm"),
      s+"Hand":((x*.26,0,.32),(x*.27,-.015,.27),s+"LowerArm"),
      s+"UpperLeg":((x*.085,0,.29),(x*.09,0,.17),"Hips"),
      s+"LowerLeg":((x*.09,0,.17),(x*.09,0,.055),s+"UpperLeg"),
      s+"Foot":((x*.09,0,.055),(x*.09,-.10,.045),s+"LowerLeg")})
arm=bpy.data.armatures.new("MayhemHumanoid"); rig=bpy.data.objects.new("PIP_Rig",arm)
bpy.context.collection.objects.link(rig); bpy.context.view_layer.objects.active=rig; rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for name,(h,t,parent) in bones.items():
    b=arm.edit_bones.new(name); b.head=h; b.tail=t
    if parent: b.parent=arm.edit_bones[parent]
    if name=="Root": b.use_deform=False
bpy.ops.object.mode_set(mode="OBJECT"); rig.select_set(False)
parts=[]
def bind(o,name,bone,material):
    o.name=name
    bpy.context.view_layer.objects.active=o
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(M[material])
    for p in o.data.polygons: p.use_smooth=True
    if bone:
        g=o.vertex_groups.new(name=bone); g.add(range(len(o.data.vertices)),1.0,"REPLACE")
        mod=o.modifiers.new("HumanoidSkin","ARMATURE"); mod.object=rig
        o.parent=rig; parts.append(o)
    o.select_set(False); return o
def ell(name,loc,scale,bone,material,rot=None,segments=16,rings=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=rings,radius=1,location=loc)
    o=bpy.context.object; o.scale=scale
    if rot: o.rotation_euler=rot
    return bind(o,name,bone,material)
def box(name,loc,scale,bone,material,bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.object; o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    mod=o.modifiers.new("RoundedEdges","BEVEL");mod.width=bevel;mod.segments=2
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return bind(o,name,bone,material)
def link(name,a,b,r,bone,material):
    a,b=Vector(a),Vector(b); delta=b-a
    o=ell(name,(a+b)/2,(r,r,delta.length/2+r*.55),bone,material,segments=12,rings=6)
    o.rotation_mode="QUATERNION";o.rotation_quaternion=delta.to_track_quat("Z","Y");return o
def ring(name,loc,r,t,bone,material):
    bpy.ops.mesh.primitive_torus_add(major_segments=24,minor_segments=8,location=loc,rotation=(pi/2,0,0),major_radius=r,minor_radius=t)
    return bind(bpy.context.object,name,bone,material)
# Rounded coat silhouette; head is approx half total height.
ell("Coat", (0,0,.465),(.175,.115,.175),"Chest","leather")
ell("CoatFront", (0,-.085,.465),(.15,.055,.15),"Chest","coat")
box("Belt",(0,-.014,.342),(.29,.22,.064),"Hips","leather",.019)
box("Buckle",(0,-.135,.345),(.085,.033,.059),"Hips","gold",.012)
box("BuckleInset",(0,-.154,.345),(.043,.01,.028),"Hips","leather",.006)
ell("Face",(0,-.012,.865),(.27,.222,.245),"Head","skin",segments=32,rings=16)
ell("HairCap",(0,.044,.944),(.283,.24,.23),"Head","hair",segments=24,rings=12)
# Swept cream locks with irregular silhouette, not a helmet.
for i,(x,y,z,ang) in enumerate([(-.205,-.105,.985,-.55),(-.13,-.168,1.045,-.40),(-.045,-.19,1.06,-.25),(.05,-.181,1.05,.38),(.14,-.148,1.01,.67),(.225,-.065,.94,.52)]):
    ell("Fringe_%02d"%i,(x,y,z),(.10,.105,.19),"Head","hair",(0,ang,0),16,10)
for i in range(7):
    a=pi*i/6
    ell("BackLock_%02d"%i,(.21*cos(a),.14+.08*sin(a),.83),(.105,.115,.14),"Head","hair",(0,.28*cos(a),0),12,8)
for side in [-1,1]:
    ell("Ear_%d"%side,(side*.25,-.025,.83),(.064,.065,.086),"Head","skin")
    ell("Eye_%d"%side,(side*.092,-.215,.86),(.037,.022,.069),"Head","eye")
    ell("Cheek_%d"%side,(side*.16,-.197,.802),(.047,.012,.022),"Head","cheek")
    ell("GoggleMount_%d"%side,(side*.125,-.128,1.078),(.115,.055,.11),"Head","leather")
    ring("BrassRim_%d"%side,(side*.125,-.182,1.078),.083,.019,"Head","gold")
    ell("Lens_%d"%side,(side*.125,-.181,1.078),(.074,.03,.074),"Head","glass")
    ell("LensGlint_%d"%side,(side*.125-.023,-.209,1.105),(.024,.006,.011),"Head","shine")
ell("Nose",(0,-.221,.805),(.028,.027,.023),"Head","skin")
ell("Mouth",(0,-.212,.758),(.034,.012,.010),"Head","eye")
ell("GoggleStrap",(0,.01,1.055),(.275,.225,.047),"Head","leather")
# Scarf, separate animated tail; face and goggles stay on head.
ell("ScarfCollar",(0,0,.627),(.185,.136,.056),"Chest","red")
ell("ScarfFold",(.02,-.093,.612),(.16,.063,.035),"Chest","redshade",(0,-.18,0))
ell("ScarfKnot",(.14,.035,.61),(.062,.057,.05),"Chest","red")
link("ScarfTail",(.13,.06,.61),(.17,.20,.46),.047,"Scarf","red")
# Arms/legs have small overlapping rounded sections; joints can be adjusted independently.
for side,x in [("Left",1),("Right",-1)]:
    for k,a,b,r,material in [
      ("UpperArm",(x*.16,0,.55),(x*.23,0,.43),.067,"coat"),
      ("LowerArm",(x*.23,0,.43),(x*.26,0,.32),.056,"leather"),
      ("UpperLeg",(x*.085,0,.29),(x*.09,0,.17),.076,"pants"),
      ("LowerLeg",(x*.09,0,.17),(x*.09,0,.055),.067,"leather")]:
        link(side+k+"Mesh",a,b,r,side+k,material)
    ell(side+"HandMesh",(x*.26,-.012,.305),(.061,.058,.067),side+"Hand","skin")
    box(side+"Boot",(x*.09,-.038,.055),(.15,.22,.105),side+"Foot","leather",.03)
    box(side+"Sole",(x*.09,-.038,.017),(.155,.224,.033),side+"Foot","pants",.014)
    ell(side+"BootCuff",(x*.09,0,.12),(.073,.072,.029),side+"LowerLeg","coat")
# Modular backpack / lantern geometry.
box("Pack",(0,.148,.465),(.27,.17,.30),"Backpack","leather",.047)
box("PackFlap",(0,.234,.54),(.25,.045,.14),"Backpack","coat",.025)
box("PackLatch",(0,.262,.49),(.043,.022,.051),"Backpack","gold",.009)
link("Bedroll",(-.155,.165,.61),(.155,.165,.61),.062,"Backpack","coat")
for x in [-.105,.105]:
    link("PackStrap_%s"%x,(x,-.11,.55),(x,-.116,.36),.022,"Chest","leather")
ell("LanternGlass",(-.185,.17,.31),(.052,.051,.071),"Lantern","lamp")
for z in [.245,.376]:
    ell("LanternCap_%s"%z,(-.185,.17,z),(.065,.064,.027),"Lantern","gold")
for i in range(4):
    a=i*pi/2
    link("LanternBar%d"%i,(-.185+.05*cos(a),.17+.05*sin(a),.255),(-.185+.05*cos(a),.17+.05*sin(a),.365),.009,"Lantern","leather")
# In-place animation clips; explicit names and no mesh redraw. Rest pose is relaxed A-like, not final retarget profile.
scene=bpy.context.scene;scene.render.fps=30
def pose(mode,t):
    q=2*pi*t; sw=sin(q); c=cos(q)
    p={name:[0,0,0] for name in bones}; loc=Vector((0,0,0))
    if mode in ("walk","run","carry","dance"):
        power=.55 if mode=="walk" else (.9 if mode=="run" else .36)
        p["LeftUpperLeg"][0]=power*sw;p["RightUpperLeg"][0]=-power*sw
        p["LeftLowerLeg"][0]=max(0,-c)*power*.8;p["RightLowerLeg"][0]=max(0,c)*power*.8
        p["LeftUpperArm"][0]=-power*sw*.8;p["RightUpperArm"][0]=power*sw*.8
        p["Spine"][0]=-.12 if mode=="run" else -.05
        loc.z=.035*abs(c)
        if mode=="carry":
            p["LeftUpperArm"][0]=p["RightUpperArm"][0]=-1.0
            p["LeftLowerArm"][0]=p["RightLowerArm"][0]=-.65
            p["Head"][2]=.08*sw
        if mode=="dance":
            p["Chest"][2]=.28*sw;p["LeftUpperArm"][2]=.6+.4*sw;p["RightUpperArm"][2]=-.6+.4*sw
            loc.z=.085*abs(sw)
    elif mode=="panic":
        p["Chest"][2]=.11*sin(q*5);p["LeftUpperArm"][0]=p["RightUpperArm"][0]=-1.35
        p["Head"][2]=.12*sin(q*4);loc.z=.02*abs(sin(q*5))
    elif mode=="attack":
        v=sin(pi*t);p["RightUpperArm"][0]=-2.1*v;p["Chest"][1]=-.5*v;p["Head"][0]=.13*v
    elif mode=="hit":
        p["Chest"][0]=-.38*sin(pi*t);p["Head"][2]=.19*sin(q*2)*(1-t)
    elif mode=="fall":
        v=t*t*(3-2*t);p["Root"][0]=-1.48*v;loc.z=.1*v;p["LeftUpperArm"][2]=.5*v;p["RightUpperArm"][2]=-.5*v
    else:
        p["Chest"][0]=.022*sw;p["Head"][2]=.023*sin(q-.5)
    p["Scarf"][0]=.12*sin(q-.6);p["Lantern"][0]=.14*sin(q-1)
    return p,loc
rig.animation_data_create()
for mode,frames in [("idle",61),("walk",25),("run",19),("carry",31),("attack",21),("hit",17),("panic",31),("fall",31),("dance",37)]:
    action=bpy.data.actions.new(mode);rig.animation_data.action=action
    for frame in range(1,frames+1,2):
        p,loc=pose(mode,(frame-1)/(frames-1))
        for name,r in p.items():
            b=rig.pose.bones[name];b.rotation_mode="XYZ";b.rotation_euler=r
            b.keyframe_insert(data_path="rotation_euler",frame=frame,group=name)
        b=rig.pose.bones["Root"];b.location=b.bone.matrix_local.to_3x3().inverted()@loc
        b.keyframe_insert(data_path="location",frame=frame,group="Root")
    rig.animation_data.action=None
    track=rig.animation_data.nla_tracks.new();track.name=mode
    strip=track.strips.new(mode,1,action);strip.name=mode;track.mute=True
for b in rig.pose.bones: b.rotation_euler=(0,0,0);b.location=(0,0,0)
scene.frame_set(1)
# Save source before render fixtures; only rig and model are exported.
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"pip.blend"))
bpy.ops.object.select_all(action="DESELECT");rig.select_set(True)
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=rig
for track in rig.animation_data.nla_tracks: track.mute=False
kwargs=dict(filepath=str(OUT/"pip.glb"),export_format="GLB",use_selection=True,export_animations=True)
props=bpy.ops.export_scene.gltf.get_rna_type().properties.keys()
if "export_animation_mode" in props:kwargs["export_animation_mode"]="NLA_TRACKS"
elif "export_nla_strips" in props:kwargs["export_nla_strips"]=True
bpy.ops.export_scene.gltf(**kwargs)
for track in rig.animation_data.nla_tracks:track.mute=True
for b in rig.pose.bones:b.rotation_euler=(0,0,0);b.location=(0,0,0)
scene.frame_set(1)
# Structural export check, not visual/Android acceptance.
import struct
with open(OUT/"pip.glb","rb") as f:
    magic,version,total=struct.unpack("<4sII",f.read(12));n,kind=struct.unpack("<II",f.read(8));doc=json.loads(f.read(n))
assert magic==b"glTF" and version==2 and doc.get("skins") and doc.get("animations")
names=[a.get("name","") for a in doc["animations"]]
required={"idle","walk","run","carry","attack","hit","panic","fall","dance"}
assert required.issubset(set(names)), names
report={"mesh_parts":len(parts),"bones":len(bones),"triangles":sum(len(o.data.loop_triangles) for o in parts),"animations":names,"rig":"rigid one-bone weights, not deformable skin approval"}
(OUT/"build_report.json").write_text(json.dumps(report,indent=2))
# Render original design preview, 3 angles. No paid renderer.
scene.render.engine="CYCLES"
# Ubuntu's Blender package may be compiled without OpenImageDenoiser.
scene.cycles.device="CPU"
scene.cycles.use_denoising=False
if hasattr(scene.cycles,"use_preview_denoising"):
    scene.cycles.use_preview_denoising=False
for layer in scene.view_layers:
    if hasattr(layer.cycles,"use_denoising"):
        layer.cycles.use_denoising=False
scene.cycles.samples=32
scene.render.resolution_x=640
scene.render.resolution_y=640
scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG"
print("PIP_GLB_VALIDATED",report,flush=True)
scene.world.color=(.23,.23,.23)
def aim(obj,point):obj.rotation_euler=(Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()
for name,pos,energy,size in [("Key",(2,-3,4),280,3),("Fill",(-2,-1,2),120,2),("Rim",(1,3,3),220,2)]:
    bpy.ops.object.light_add(type="AREA",location=pos);o=bpy.context.object;o.name=name;o.data.energy=energy;o.data.shape="DISK";o.data.size=size;aim(o,(0,0,.65))
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type="ORTHO";cam.data.ortho_scale=1.55;scene.camera=cam
for name,loc in [("front",(0,-4,1.2)),("three_quarter",(2,-3,1.65)),("game_camera",(0,-2.8,4.65))]:
    cam.location=loc;aim(cam,(0,0,.64));scene.render.filepath=str(OUT/(name+".png"));bpy.ops.render.render(write_still=True)
print("PIP_BUILD_OK",report)
