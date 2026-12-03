"""First reversible facial-expression experiment using the real Meshy UV atlas.
No geometry, rig, or baseline texture is overwritten. Projection landmarks are
calibrated on the original source GLB (+Z front, 640px orthographic image).
"""
import json, struct, hashlib, io
from pathlib import Path
import numpy as np
import cv2
from PIL import Image
from numba import njit

ROOT=Path("assets_3d/meshy_pip")
SRC=ROOT/"Meshy_AI_Pip_the_Adventurer_20261202_texture.glb"
RIG=ROOT/"rig_v1/pip_rig.glb"
OUT=ROOT/"face_v1"
OUT.mkdir(parents=True,exist_ok=True)
assert hashlib.sha256(SRC.read_bytes()).hexdigest()=="a6f547ed410c6df7e3c7a1ef87bb8185cedde338b9bf525237f384f944015510"

def load_glb(path):
    raw=path.read_bytes()
    magic,ver,size=struct.unpack_from("<4sII",raw)
    assert magic==b"glTF" and ver==2 and size==len(raw)
    n,kind=struct.unpack_from("<II",raw,12)
    assert kind==0x4e4f534a
    doc=json.loads(raw[20:20+n])
    binary=raw[28+n:]
    return doc,binary

def array(doc,buf,i):
    a=doc["accessors"][i]; view=doc["bufferViews"][a["bufferView"]]
    dtype=np.dtype({5123:"<u2",5125:"<u4",5126:"<f4"}[a["componentType"]])
    k={"SCALAR":1,"VEC2":2,"VEC3":3}[a["type"]]
    offset=view.get("byteOffset",0)+a.get("byteOffset",0)
    return np.ndarray((a["count"],k),dtype=dtype,buffer=buf,offset=offset,
                      strides=(view.get("byteStride",k*dtype.itemsize),dtype.itemsize)).copy()

def albedo(doc,buf,prim):
    material=doc["materials"][prim["material"]]
    tid=material["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image=doc["images"][doc["textures"][tid]["source"]]
    view=doc["bufferViews"][image["bufferView"]]
    off=view.get("byteOffset",0)
    return np.array(Image.open(io.BytesIO(buf[off:off+view["byteLength"]])).convert("RGB"))

d,bin=load_glb(SRC); p=d["meshes"][0]["primitives"][0]
v=array(d,bin,p["attributes"]["POSITION"])
uv=array(d,bin,p["attributes"]["TEXCOORD_0"])
f=array(d,bin,p["indices"]).reshape(-1,3)
tex=albedo(d,bin,p)
rd,rb=load_glb(RIG)
rp=next(p for m in rd["meshes"] for p in m["primitives"] if "JOINTS_0" in p["attributes"])
rt=albedo(rd,rb,rp)
assert rt.shape==tex.shape, "Rig atlas dimensions changed"
err=float(np.abs(rt.astype(np.float32)-tex.astype(np.float32)).mean())
assert err<5.0, f"Rig texture layout differs; do not apply experimental UV patch ({err})"

@njit
def raster(v,uv,f,tex):
    rgb=np.full((640,640,3),60,np.uint8)
    depth=np.full((640,640),-1e9)
    for tri in f:
        a,b,c=tri
        x0=320+v[a,0]*300;y0=320-v[a,1]*300
        x1=320+v[b,0]*300;y1=320-v[b,1]*300
        x2=320+v[c,0]*300;y2=320-v[c,1]*300
        den=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
        if abs(den)<1e-9:continue
        for y in range(max(0,int(min(y0,y1,y2))),min(640,int(max(y0,y1,y2))+2)):
            for x in range(max(0,int(min(x0,x1,x2))),min(640,int(max(x0,x1,x2))+2)):
                w=((y1-y2)*(x-x2)+(x2-x1)*(y-y2))/den
                t=((y2-y0)*(x-x2)+(x0-x2)*(y-y2))/den;r=1-w-t
                if min(w,t,r)<0:continue
                z=w*v[a,2]+t*v[b,2]+r*v[c,2]
                if z<=depth[y,x]:continue
                depth[y,x]=z
                u=w*uv[a,0]+t*uv[b,0]+r*uv[c,0];q=w*uv[a,1]+t*uv[b,1]+r*uv[c,1]
                rgb[y,x]=tex[min(tex.shape[0]-1,max(0,int(q*tex.shape[0]))),min(tex.shape[1]-1,max(0,int(u*tex.shape[1])))]
    return rgb,depth

@njit
def project(v,uv,f,tex,edited,mask,depth):
    result=tex.copy();changed=np.zeros(tex.shape[:2],np.uint8)
    h,w=tex.shape[:2]
    for tri in f:
        a,b,c=tri
        X0=320+v[a,0]*300;Y0=320-v[a,1]*300
        X1=320+v[b,0]*300;Y1=320-v[b,1]*300
        X2=320+v[c,0]*300;Y2=320-v[c,1]*300
        if max(X0,X1,X2)<235 or min(X0,X1,X2)>405 or max(Y0,Y1,Y2)<235 or min(Y0,Y1,Y2)>315:continue
        x0=uv[a,0]*w;y0=uv[a,1]*h;x1=uv[b,0]*w;y1=uv[b,1]*h;x2=uv[c,0]*w;y2=uv[c,1]*h
        den=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
        if abs(den)<1e-9:continue
        for y in range(max(0,int(min(y0,y1,y2))),min(h,int(max(y0,y1,y2))+2)):
            for x in range(max(0,int(min(x0,x1,x2))),min(w,int(max(x0,x1,x2))+2)):
                s=((y1-y2)*(x+.5-x2)+(x2-x1)*(y+.5-y2))/den
                t=((y2-y0)*(x+.5-x2)+(x0-x2)*(y+.5-y2))/den;r=1-s-t
                if min(s,t,r)<-0.015:continue
                px=int(round(s*X0+t*X1+r*X2));py=int(round(s*Y0+t*Y1+r*Y2))
                if px<0 or py<0 or px>=640 or py>=640 or mask[py,px]==0:continue
                z=s*v[a,2]+t*v[b,2]+r*v[c,2]
                if abs(depth[py,px]-z)>.018:continue
                result[y,x]=edited[py,px];changed[y,x]=255
    return result,changed

front,depth=raster(v,uv,f,rt)
Image.fromarray(front).save(OUT/"neutral_preview.png")
mask=np.zeros((640,640),np.uint8)
polys=[[(242,266),(247,254),(260,244),(275,242),(289,249),(298,262),(302,279),(299,294),(290,305),(276,309),(261,304),(248,292),(242,280)],[(338,278),(342,262),(352,250),(366,242),(381,245),(392,255),(397,269),(397,284),(389,299),(378,307),(362,309),(350,303),(340,291)]]
for poly in polys:cv2.fillPoly(mask,[np.array(poly,np.int32)],255)
mask=cv2.GaussianBlur(mask,(5,5),.85)
alpha=mask.astype(np.float32)/255.
skin=np.array([255,204,149],np.float32)
base=(front*(1-alpha[...,None])+skin*alpha[...,None]).astype(np.uint8)
counts={}
for mode in ("blink","happy"):
    edit=base.copy()
    for cx in (272,368):
        x=np.linspace(-22,22,40)
        y=6*(x/22)**2-3 if mode=="happy" else -4*(x/22)**2+2
        cv2.polylines(edit,[np.stack([cx+x,280+y],1).astype(np.int32)],False,(72,34,20),4,cv2.LINE_AA)
    atlas,changed=project(v,uv,f,rt,edit,mask,depth)
    # Extend one pixel across UV triangle seams; no unrelated atlas region edited.
    dilated=cv2.dilate(changed,np.ones((3,3),np.uint8))
    edge=(dilated>0)&(changed==0)
    if edge.any():
        _,labels=cv2.distanceTransformWithLabels(255-changed,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
        lookup=np.zeros((int(labels.max())+1,3),np.uint8);lookup[labels[changed>0]]=atlas[changed>0]
        atlas[edge]=lookup[labels[edge]]
    count=int(np.any(atlas!=rt,axis=2).sum())
    assert 1000<count<tex.shape[0]*tex.shape[1]*.04,count
    counts[mode]=count
    Image.fromarray(atlas).save(OUT/(mode+".png"),optimize=True)
    preview,_=raster(v,uv,f,atlas)
    Image.fromarray(preview).save(OUT/(mode+"_preview.png"))
(OUT/"report.json").write_text(json.dumps({"method":"front projection to original UV atlas","rig_atlas_mean_difference":err,"edited_texels":counts,"variants":["blink","happy"],"geometry_changed":False,"status":"experimental; visual acceptance pending, no independent eye geometry"},indent=2))
print("PIP_FACE_ATLAS_OK",counts,flush=True)
