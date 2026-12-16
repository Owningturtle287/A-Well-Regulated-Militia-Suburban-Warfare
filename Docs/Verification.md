# Preview verification

## Simulation

Godot 4.7.2 stable, ed1daf0bf. A local test run used a fixed 60 Hz physics step and a seeded AI stand-in for the human. Objectives included first contact, score and time limits, duplicate eliminations, assists, respawn protection, class persistence, pause and rematches. Three sessions finished without a test failure. Results can vary with platform and scheduling.

| Session | Lake | Grove | First contact | Duration | Deaths within 3 s of spawn |
| --- | ---: | ---: | ---: | ---: | ---: |
| Runner | 38 | 40 | 5.50 s | 116.43 s | 2 |
| Anchor | 33 | 40 | 5.45 s | 102.53 s | 5 |
| Custom | 40 | 30 | 5.47 s | 104.17 s | 2 |

All 56 integration checks passed at 30, 60 and 120 simulated render frames per second. Walking from rest covered 4.317 m in the first second at all three rates. The suite covers an unchanged sun across the lobby and match, removal of legacy lighting preferences, shared indirect illumination, model zoom and reset, music and rain startup, keyboard and pointer navigation, movement, aim, fire modes, reloading, tactical and field abilities, pause and resume, both stair directions, building exits, VSync preferences, display rollback, controller input, binding navigation, v0.2 key migration and preference recovery.

All 27 movement checks passed. They cover Free Roam, jump timing, headroom, slide control, foot contacts, body visibility, interpolation, camera settings, reset and re-entry into a regular match. A separate process loaded the saved test preferences and confirmed Reduced Motion, tilt, sprint FOV and body visibility.

The 43 feedback checks cover delayed impacts, slowing and drop, thin cover, time and distance limits, the HUD marker, damage reactions, health recovery, motion options, ammo conservation, animation events, spatial playback, effect limits and cleanup. The reload tests compare the partial and empty takes, the visible slide travel on both rigs, right-hand tracking, a short reserve, repeat activation and mid-gesture cancellation. At 120 samples per second the biggest wrist or sleeve change between adjacent samples was 8.89° in the short take and 10.90° in the long take. The test rejects a step above 19°.

A separate 44.1 kHz stereo mix capture placed one source on each side, then moved one farther away. During the first loud 100 ms of each sound the near side led by approximately 6 dB and the distant sample was about 18 dB quieter. This measures the software mix. Speakers, headphones and Windows audio processing can change the result.

The character checks cover all eight outfits, 20 skeleton joints, normalized joint rotations across eight movement previews, blinks, collapse, respawn reset, ground contact, the first-person sleeve, viewing controls and returning to the lobby. Audio checks verify the bundled music and ambience start. Volume, speaker balance and controller feel need testing on a physical PC.

## Windows and rendering

The Windows workflow imports the project, runs the input, movement and feedback suites, exports the Windows executable, creates and hashes the ZIP, extracts it to a path with spaces, runs three matches and renders the review scenes with the ANGLE backend. The job log identifies the device and the result for each archive. Test modes use a separate settings file.

Local v0.6.6 visual checks used Mesa llvmpipe OpenGL 4.5 with the Medium preset at 864 × 486 and 960 × 540. Review frames include both sides of the magazine exchange and three points in the empty take. The active adapter was reported correctly. The software device cannot change monitor synchronization. VSync uses the native display API and may be overridden by drivers. The 1080p 60 FPS target on a Ryzen 5 5600 and RTX 3060 remains unverified. No measurements of real GPU frame times, hybrid laptop selection or thermals are available.

## Limits

The reload uses procedural posing. At extreme FOV values a hand can intersect the prop. Distance is sampled when a sound starts and walls use a single obstruction test. Shots use simplified flight in game units. The rendered title artwork has more detail than gameplay. The map is still stylized. Indirect light comes from the static scene and simplified foliage and vehicles. Moving characters sample that lighting without updating the bake. The 40 cm probe spacing can let some light bleed through thin walls. The contact pass uses visible depth and may show slight grain along edges. Reflections use a reduced-resolution camera on High and Epic. Small objects can shimmer, and reflections near the edges of puddles can break up as the camera moves. The eight competitors share one human base mesh. Facial proportions, clothing, accessories and skin shading vary by member. The rig uses procedural animation, two-bone limb solvers and world-space foot contacts. Preview cycles run in place. Fast direction changes and uneven terrain can still cause sliding and clipping, especially at boots, fabric seams and hands. There is no motion capture, scanned geometry, recorded dialogue or physical firearm simulation. Navigation uses a ground-level grid. CPUs may bunch up at gates and may miss the upstairs room. Some early deaths still occur. This is the Godot desktop branch. The Unreal project is maintained separately.
