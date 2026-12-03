# PIP v2 — isolated combined experiment
- Parent: fdbcc26 (successful first stride calibration; measured walk 0.3264, run 0.6893 units/s).
- Approved source GLB, optimized GLB, rig_v1, face_v1, camera and stable branches are immutable in this iteration.
- New rig_v2 candidate: conservative shoulder/wrist weights, reduced run/dance arm angles, three crown hair bones, phase-lagged hair tracks, idle_look, idle_yawn, idle_wave. Hair weights use upper-crown height and side heuristics; visual test required.
- New face_v2: blink, happy, surprised, curious, yawn; UV edits and two shared localized normal-map candidates. Neutral restores original maps. No independent facial mesh or true facial rig. Full atlas textures increase memory; assess Android.
- Stride calibration uses foot joint excursion and target pace (walk 1.0, run 2.0 units/s), capped at 2.6x clip tempo; actual displacement controls playback. Not foot-contact IK; exact visual foot slip remains unverified.
- Idle variants interrupt on movement; automatic faces follow context. Carry remains disabled. Stable widget unchanged.
- CI builds and publishes only to art/pip-face-v1 after smoke tests. Device acceptance pending; test diagonal movement, foot contact, run/dance arms, all faces from front and oblique views, and hair silhouette.
