# Preview verification

## Simulation

Godot 4.7.2 stable, ed1daf0bf. A local test run used a fixed 60 Hz physics step and a seeded AI stand-in for the human. Objectives included first contact, score and time limits, duplicate eliminations, assists, respawn protection, class persistence, pause and rematches. Three sessions finished without a test failure. Results can vary with platform and scheduling.

| Session | Lake | Grove | First contact | Duration | Deaths within 3 s of spawn |
| --- | ---: | ---: | ---: | ---: | ---: |
| Runner | 38 | 40 | 5.50 s | 107.63 s | 4 |
| Anchor | 39 | 40 | 5.45 s | 110.37 s | 4 |
| Custom | 40 | 34 | 5.47 s | 98.18 s | 3 |

All 56 integration checks passed at 30, 60 and 120 simulated render frames per second. Walking from rest covered 4.317 m in the first second at all three rates. The suite covers an unchanged sun across the lobby and match, removal of legacy lighting preferences, shared indirect illumination, model zoom and reset, music and rain startup, keyboard and pointer navigation, movement, aim, fire modes, reloading, tactical and field abilities, pause and resume, both stair directions, building exits, VSync preferences, display rollback, controller input, binding navigation, v0.2 key migration and preference recovery.

All 27 movement checks passed. They cover Free Roam, jump timing, headroom, slide control, foot contacts, body visibility, interpolation, camera settings, reset and re-entry into a regular match. A separate process loaded the saved test preferences and confirmed Reduced Motion, tilt, sprint FOV and body visibility.

The character checks cover all eight outfits, 20 skeleton joints, normalized joint rotations across eight movement previews, blinks, collapse, respawn reset, ground contact, the first-person sleeve, viewing controls and returning to the lobby. Audio checks verify the bundled music and ambience start. Volume, speaker balance and controller feel need testing on a physical PC.

## Windows and rendering

The Windows workflow imports the project, runs input tests, exports the Windows executable, creates and hashes the ZIP, extracts it to a path with spaces, runs three matches and renders the review scenes with the ANGLE backend. The job log identifies the device and the result for each archive. Test modes use a separate settings file.

Local v0.6.0 visual checks used Mesa llvmpipe OpenGL 4.5 at 960 × 540 for motion review and 1280 × 720 Medium for first-person scenes. Menu checks included 1024 × 720 and 1720 × 720. The active adapter was reported correctly. The software device cannot change monitor synchronization. VSync uses the native display API and may be overridden by drivers. The 1080p 60 FPS target on a Ryzen 5 5600 and RTX 3060 remains unverified. No measurements of real GPU frame times, hybrid laptop selection or thermals are available.

## Limits

The rendered title artwork has more detail than gameplay. The map is still stylized. Indirect light comes from the static scene and simplified foliage and vehicles. Moving characters sample that lighting without updating the bake. The 40 cm probe spacing can let some light bleed through thin walls. The contact pass uses visible depth and may show slight grain along edges. Reflections use a reduced-resolution camera on High and Epic. Small objects can shimmer, and reflections near the edges of puddles can break up as the camera moves. The eight competitors share one human base mesh. Facial proportions, clothing, accessories and skin shading vary by member. The rig uses procedural animation, two-bone limb solvers and world-space foot contacts. Preview cycles run in place. Fast direction changes and uneven terrain can still cause sliding and clipping, especially at boots, fabric seams and hands. There is no motion capture, scanned geometry, recorded dialogue or physical firearm simulation. Navigation uses a ground-level grid. CPUs may bunch up at gates and may miss the upstairs room. Some early deaths still occur. This is the Godot desktop branch. The Unreal project is maintained separately.
