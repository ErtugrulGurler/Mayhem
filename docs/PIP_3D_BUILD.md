# PIP rig v1 — experimental art branch
Source: user-provided PIP sheet (cream hair, black oval eyes, brass goggles, red scarf, leather coat, pack, lantern); super-chibi proportions, front faces +Z in Godot.
Build: blender --background --factory-startup --python-exit-code 1 --python tools/art/build_pip.py
Outputs: assets_3d/pip/pip.blend, pip.glb, 3 PNG previews and build_report.json.
Current limitations: individual rigid meshes use one-bone weights; proper soft deformation, final retarget pose, facial blend shapes, sockets and visual acceptance remain. Animations are initial authored procedural clips, not final studio-quality. If no GLB exists the lab uses the prior proxy. The imported model does not yet render the proxy's hammer. Camera is fixed 55 degrees with buttons and scene-area pinch zoom. Godot Android acceptance pending.
Original 2D reference remains in reference/characters. No paid asset dependency. Do not treat old 2D verification as new acceptance.
