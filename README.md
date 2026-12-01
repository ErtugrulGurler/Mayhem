# MAYHEM 3D — character lab
Clean replacement of the old 2D runtime. This is a 3D technical foundation, not the completed game.
## Android
Open project.godot from this repository in Godot 4 Android. Run the main scene. Landscape, Compatibility renderer, no external assets or paid animation service required. On-screen directional buttons move; top buttons preview motion; Hammer/Carry/Reset/Rotate Camera are separate. Desktop also accepts WASD/arrows.
## Architecture
- characters/pip_model.gd: editable procedural rigid-part human-like proxy (coat, hair, goggles, scarf, backpack); exported dimensions and colors.
- characters/cartoon_motion.gd: separate procedural motion, no redraws; fixed named pivot interface. This is not yet a deformable Skeleton3D/retargetable humanoid rig. 
- lab/: 3D visual test area, orthographic camera, touch controls.
- reference/characters/: original character PNGs copied by Git blob SHA, excluded from engine import using .gdignore. The connector could not decode PNG bytes, so visual comparison and final color/design fidelity are NOT verified. No approved LUMI 3D model yet.
- docs/MAYHEM_DESIGN.md and docs/MAYHEM_ROADMAP.md: retained historical design inputs; prior 2D implementation/test status does not apply to 3D.
## Acceptance
Run `godot --headless --path . --editor --import` then `godot --headless --path . --script res://tests/smoke_3d.gd`.
No engine execution, real device test or visual acceptance was available at authoring. Old 2D tests are invalid as evidence for this foundation.
The user requested complete 2D replacement; all former executable 2D code is removed from the new tree and remains only in Git history. The old PNGs and historical design documents are retained. Gameplay, multiplayer, save, production, build and combat systems will need implementation and new verification in 3D. No 104-requirement compliance claim.
