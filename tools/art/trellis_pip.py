"""Call the official TRELLIS.2 Space using one Gradio session."""
import os, json, shutil, struct, sys
from pathlib import Path
from gradio_client import Client, handle_file
from PIL import Image
import tempfile

source = Path(sys.argv[1] if len(sys.argv)>1 else "reference/characters/pip/trellis_input_v2.webp")
out = Path("assets_3d/trellis_pip")
out.mkdir(parents=True, exist_ok=True)
if not source.is_file():
    raise FileNotFoundError(source)
token = os.environ.get("HF_TOKEN") or None
print("Mode:", "authenticated" if token else "anonymous free quota", flush=True)
# Never log the token, never retry quota errors or switch to a paid API.
client = Client("microsoft/TRELLIS.2", token=token)
api = client.view_api(return_format="dict")
endpoints = api.get("named_endpoints", {})
required = {"/preprocess_image","/image_to_3d","/extract_glb"}
if not required.issubset(endpoints):
    raise RuntimeError("Official API changed. Available: "+str(list(endpoints)))
print("Preprocess", source, flush=True)
with tempfile.TemporaryDirectory() as tmp:
    input_png = Path(tmp) / "pip_input.png"
    Image.open(source).convert("RGBA").save(input_png)
    image = client.predict(handle_file(str(input_png)), api_name="/preprocess_image")
if isinstance(image,(list,tuple)): image=image[0]
if isinstance(image,dict): image=image.get("path") or image.get("url")
if not isinstance(image,str): raise RuntimeError("Unexpected image result")
print("Generate mesh, resolution 1024",flush=True)
# Defaults from official app.py, with 1024 resolution for V2.
client.predict(handle_file(image),42,"1024",7.5,.7,12,5.0,7.5,.5,12,3.0,1.0,0.0,12,3.0,api_name="/image_to_3d")
print("Extract GLB in same session",flush=True)
result=client.predict(100000,1024,api_name="/extract_glb")
def paths(x):
    if isinstance(x,str): yield x
    elif isinstance(x,dict):
        for v in x.values(): yield from paths(v)
    elif isinstance(x,(list,tuple)):
        for v in x: yield from paths(v)
glb=next((Path(p) for p in paths(result) if p.lower().endswith(".glb") and Path(p).is_file()),None)
if glb is None: raise RuntimeError("No downloaded GLB in API response")
target=out/"pip_raw.glb";shutil.copyfile(glb,target)
with target.open("rb") as f:
    magic,ver,size=struct.unpack("<4sII",f.read(12))
    n,kind=struct.unpack("<II",f.read(8));data=json.loads(f.read(n))
assert magic==b"glTF" and ver==2 and size==target.stat().st_size and data.get("meshes"), "Invalid GLB"
report={"provider":"microsoft/TRELLIS.2","source":str(source),"resolution":1024,"seed":42,"bytes":size,"meshes":len(data["meshes"]),"skins":len(data.get("skins",[])),"animations":len(data.get("animations",[])),"status":"raw mesh; not approved or rigged"}
(out/"report.json").write_text(json.dumps(report,indent=2))
print("TRELLIS_GL_VALIDATED",report,flush=True)
