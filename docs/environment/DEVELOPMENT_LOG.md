# Greenworks development log

## 2026-12-05 — manual retry of automation
- Parent: 9a5de90b0a06ae53944bbc21c27cae72362f794e; last CI 47188487529 successful. Initial automation's HTTP 400 was bypassed by reading HEAD, URL-encoded contents/world and direct fetch_file by commit SHA. Missing log returned expected 404; created here.
- MAP-004 partial: replace both primitive bridges with reusable original GLB V3. Longitudinal X, Y up, pivot center at terrain datum, 15 x 3.7 deck, 0.16 center height, linear 1.5-unit approach ramps. 1.35-unit half-width movement corridor; side rails obstruct movement. Beveled honey timber, symmetrical below-deck braces, rope sag, stone side abutments, copper bands and red pennants. No entry barriers. 11,222 triangles / 9 PBR materials / 408,456 bytes; UV coordinates and geometric grain accents, no image textures. Generated with deterministic Node source, no external 3D service.
- Tests: both directions, three lateral offsets, rail obstruction, bank alignment and GLB instance checks in existing smoke test. CI pending; no visual or Android acceptance. Analytic collision only, not physics bodies. PIP files unchanged. Duplicate coincident lower cross-tie geometry is a minor mesh cleanup candidate; no deck intersection intended. Next: verify CI and render inspection, clean mesh as necessary, then first wood processing facility and physical harvest vertical slice.
- Requirement matrix initialized from design table (104 IDs); old 2D acceptance explicitly excluded.

## 2026-12-05 — bridge texture and geometry repair
- Parent 55a2c37049179e96fe7e9e0891297f66e5eaff44; CI 47492549866 completed successfully (Godot import/traversal). MAP-004 remains PARTIAL.
- BRG-001: embedded nine original 64x64 procedural PNG albedo textures (wood grain, rope, stone, copper, cloth, moss); UVs updated; 10898 triangles, 510520 bytes. BRG-002: removed three duplicate cross-ties; corrected rod winding. Generator and binary committed together. BRG-003: CI adds PNG inflate, material/UV, size/triangle budget and deterministic regeneration checks. Pending CI.
- BRG-004 OPEN: actual render inspection, shadow and visual acceptance; BRG-005 OPEN: Android FPS/device play. Analytic movement unchanged. No PIP changes. Next: check CI and render before opening facility scope.

## 2026-12-05 — texture CI repair
- Parent 43bdf0d8c9ffe52fa78677f80ffca367f4441d87; CI 47528017720 failed at texture variation assertion; PIP checksums passed, Godot step skipped. Root cause: cloth pattern used only three tonal levels. Added woven low-frequency variation and deterministic noise; test now excludes PNG row filter bytes and reports material name, retaining >8 actual pixel levels. Regenerated GLB (510520 bytes). BRG-003 pending new CI; BRG-004/005 remain open. No PIP changes.

## 2026-12-06 — BRG-004 render evidence automation
- Parent 1a8580eb6b6ffb1eb607f88b4709d20e1ff6ddb2; CI 47545009614 passed texture, reproducibility, PIP checksums and traversal. BRG-003 verified.
- Added real Godot Compatibility render test using Xvfb/software OpenGL, three orthographic angles, shadow-enabled lighting, PNG output and nonblank color check; CI uploads images and logs. Isolated model on ground plane, not full valley. No subjective visual acceptance claimed. New CI pending; BRG-004 remains OPEN until images inspected; BRG-005 remains OPEN for Android device. MAP-004 PARTIAL. PIP untouched.

## 2026-12-06 — BRG-004 visual review and contextual evidence
- Parent b1a08d32b77801a29aaa053314eb0d08f47b949f; CI 47625654277 passed all steps including PIP checksums, texture reproducibility, traversal and actual OpenGL capture. Artifact 15977616455 downloaded; inspected bridge_0 and bridge_1: open entrances, ropes, flags and cast shadows visible, but lighting washes out wood grain and isolated plane obscures lower supports. No final visual acceptance.
- Reduced test lighting intensity, tightened framing, added low-angle structural view and two actual valley bridge captures using existing world script. No runtime lighting or PIP changes. BRG-004 remains OPEN pending new images and review; BRG-005 device acceptance remains OPEN. MAP-004 PARTIAL; build/line constraints not implemented. New CI pending.

## 2026-12-31 — Mino / nature kit preview
- Parent 1b0b3fc1a8408d36b68d5cefc8a9410b8663adc9; last CI 49069683481 passed. User verified bridge in Android screenshot. Replaced placeholder vegetation with eight original GLBs: oak, pine, birch, flower cluster, grass, reeds, mushrooms, mossy stones. Each includes UV, a 128x128 embedded procedural atlas, normals and vertex colors, shared one-material mesh and deterministic generator. Seeded placement, protected approaches, low rolling terrain and generated ground texture. Trees use existing analytic trunk clearance; small scatter is decorative. No PIP model, rig file or camera changes.
- Display name Mino. Runtime-only gait clip copies widen leg swings, walk/run speeds 1.35/2.60 units/s, playback 1.85/2.0 at full motion (previous 1/2 and 3.06/2.90). Exact foot locking and phone cadence need user verification; movement is not claimed visually accepted. MAP-004/005/006 remain partial/open. CI pending; tests for asset regeneration, embedded textures, scatter and gait configuration added. No final device FPS claim.
