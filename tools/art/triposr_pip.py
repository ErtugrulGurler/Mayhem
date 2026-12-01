"""PIP image-to-3D on a CPU-only project CI runner; no inference API."""
import argparse, hashlib, json, os, sys, time, types
from pathlib import Path
import numpy as np
from PIL import Image
import torch
from skimage.measure import marching_cubes as skimage_mc

parser = argparse.ArgumentParser()
parser.add_argument("--upstream", required=True, type=Path)
parser.add_argument("--input", type=Path, default=Path("reference/characters/pip/trellis_input_v2.webp"))
parser.add_argument("--resolution", type=int, choices=[96,128,192,256], default=128)
parser.add_argument("--out", type=Path, default=Path("assets_3d/triposr_pip"))
parser.add_argument("--color-gamma", type=float, default=1.0)
args = parser.parse_args()
if not 0.25 <= args.color_gamma <= 2.0:
    raise ValueError("color gamma out of range")
args.out.mkdir(parents=True, exist_ok=True)
start=time.monotonic()
torch.set_num_threads(min(4, os.cpu_count() or 1))
torch.set_num_interop_threads(1)
torch.manual_seed(42)

# TripoSR's helper expects torchmcubes coordinates in reverse array-axis order.
# Use a CPU wheel (scikit-image) rather than compiling torchmcubes/CUDA.
def marching_cubes(volume, threshold):
    vertices, faces, _, _ = skimage_mc(volume.detach().cpu().numpy(), level=float(threshold), gradient_direction="descent", allow_degenerate=False)
    return torch.from_numpy(vertices[:, ::-1].copy()), torch.from_numpy(faces.copy()).long()
mc = types.ModuleType("torchmcubes")
mc.marching_cubes = marching_cubes
sys.modules["torchmcubes"] = mc
sys.path.insert(0, str(args.upstream.resolve()))
from tsr.system import TSR
from tsr.utils import remove_background, resize_foreground
import trimesh

print("Prepare reference", flush=True)
source = Image.open(args.input).convert("RGBA")
if source.getextrema()[3][0] == 255:
    import rembg
    source = remove_background(source, rembg.new_session("u2net"))
source=resize_foreground(source, 0.85)
a=np.asarray(source).astype(np.float32)/255
rgb=a[:,:,:3]*a[:,:,3:4]+0.5*(1-a[:,:,3:4])
image=Image.fromarray(np.uint8(np.clip(rgb,0,1)*255))
image.save(args.out/"input.png")
print("Load MIT TripoSR checkpoint onto CPU", flush=True)
model=TSR.from_pretrained("stabilityai/TripoSR",config_name="config.yaml",weight_name="model.ckpt")
model.eval().to("cpu")
model.renderer.set_chunk_size(4096)
print("Run CPU inference",flush=True)
with torch.inference_mode():
    scene=model([image],device="cpu")
    print("Extract vertex-colored mesh",args.resolution,flush=True)
    mesh=model.extract_mesh(scene,True,resolution=args.resolution)[0]
if len(mesh.faces)==0 or not np.isfinite(mesh.vertices).all():
    raise RuntimeError("Invalid empty or nonfinite mesh")
# TripoSR uses X back, Y right, Z up. Convert to glTF Y-up with front +Z.
matrix=np.array([[0,-1,0,0],[0,0,1,0],[-1,0,0,0],[0,0,0,1]],dtype=float)
mesh.apply_transform(matrix)
mesh.fix_normals()
# Preserve original vertex colors for reproducibility; the 128 candidate is untouched.
raw_colors = mesh.visual.vertex_colors.copy()
if args.color_gamma != 1.0:
    corrected = raw_colors.copy()
    corrected[:, :3] = np.rint(np.power(raw_colors[:, :3].astype(np.float32)/255.0, args.color_gamma)*255).astype(np.uint8)
    mesh.visual.vertex_colors = corrected
    np.save(args.out/"original_vertex_colors.npy", raw_colors)
target=args.out/"pip_raw.glb"
target.write_bytes(trimesh.exchange.gltf.export_glb(mesh, include_normals=True))
loaded=trimesh.load(target,force="scene")
if not loaded.geometry or not target.read_bytes().startswith(b"glTF"):
    raise RuntimeError("GLB validation failed")
report={"provider":"TripoSR","upstream_commit":"107cefdc244c39106fa830359024f6a2f1c78871","device":"cpu","source":str(args.input),"source_sha256":hashlib.sha256(args.input.read_bytes()).hexdigest(),"marching_cubes_resolution":args.resolution,"vertices":int(len(mesh.vertices)),"triangles":int(len(mesh.faces)),"vertex_colors":True,"color_gamma":args.color_gamma,"export_normals":True,"bytes":target.stat().st_size,"seconds":round(time.monotonic()-start,1),"bounds":mesh.bounds.tolist(),"status":"raw mesh; not approved or rigged"}
(args.out/"report.json").write_text(json.dumps(report,indent=2))
print("TRIPOSR_GLB_VALIDATED",json.dumps(report),flush=True)
