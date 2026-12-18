# Preview verification

## Carbine checks in 0.9.1

The 34 rifle checks cover the BX-25, both finishes, the handle silhouette and travel, preview controls, reload cancellation and shot animation. They also cover ejection from the player and bot rigs, movement during a burst, empty triggers, pause, bounce, expiry, reuse and reset. The 43 feedback checks include right-hand contact and wrist continuity during an empty reload. Build/Package.ps1 runs both suites before export.

Build/PortReview.gd shows the Classes model from the right and slows one cycle to show the handle and case. The five-second shot uses the same mesh, travel curve and case motion as the game. Capture at a fixed 30 fps with the Godot 4.7.2 Compatibility renderer. A fixed frame rate in a recorded movie does not measure live desktop performance.

## Simulation

Godot 4.7.2 stable, ed1daf0bf. A local test run used a fixed 60 Hz physics step and a seeded AI stand-in for the human. Objectives included first contact, score and time limits, duplicate eliminations, assists, respawn protection, class persistence, pause and rematches. Three sessions finished without a test failure. Results can vary with platform and scheduling.

| Session | Lake | Grove | First contact | Duration | Deaths within 3 s of spawn |
| --- | ---: | ---: | ---: | ---: | ---: |
| Runner | 40 | 36 | 5.50 s | 96.12 s | 3 |
| Anchor | 40 | 36 | 5.45 s | 98.07 s | 4 |
| Custom | 40 | 34 | 5.47 s | 109.23 s | 5 |

The 56 input checks exercise mouse, keyboard and controller paths, configuration recovery, rebinding, shot timing and lobby transitions at 60 Hz. The movement suite covers 27 conditions including jumping, sprinting, headroom, slide control, interpolation and re-entry into team play.

The 43 feedback checks cover flight, cover, reload timing, sight motion, hit feedback, distance filters and cancellation. The 21 career checks include a multi-rank victory, repeated finish, abandoned match, profile reload, no Free Roam awards, selector travel, every voice clip, cue priority, pause and repeat suppression. Tests use a separate profile.

The character checks cover all eight outfits, 20 skeleton joints, normalized joint rotations across eight movement previews, blinks, collapse, respawn reset, ground contact, the first-person sleeve, viewing controls and returning to the lobby. Audio checks verify the bundled music and ambience start. Volume, speaker balance and controller feel need testing on a physical PC.

## Windows and rendering

The Windows workflow imports the project, runs the input, movement, feedback, career and rifle suites, exports the Windows executable, creates and hashes the ZIP, extracts it to a path with spaces, runs three matches and renders the review scenes with the ANGLE backend. The job log identifies the device and the result for each archive. Test modes use a separate settings file.

Local v0.8.0 visual checks used Mesa llvmpipe OpenGL 4.5 with the Medium preset at 960 × 540. Review frames include both sides of the magazine exchange and three points in the empty take. The active adapter was reported correctly. The software device cannot change monitor synchronization. VSync uses the native display API and may be overridden by drivers. The 1080p 60 FPS target on a Ryzen 5 5600 and RTX 3060 remains unverified. No measurements of real GPU frame times, hybrid laptop selection or thermals are available.

## Limits

The reload uses procedural posing. At extreme FOV values a hand can intersect the prop. Distance is sampled when a sound starts and walls use a single obstruction test. Shots use simplified flight in game units. The rendered title artwork has more detail than gameplay. The map is still stylized. Indirect light comes from the static scene and simplified foliage and vehicles. Moving characters sample that lighting without updating the bake. The 40 cm probe spacing can let some light bleed through thin walls. The contact pass uses visible depth and may show slight grain along edges. Reflections use a reduced-resolution camera on High and Epic. Small objects can shimmer, and reflections near the edges of puddles can break up as the camera moves. The eight competitors share one human base mesh. Facial proportions, clothing, accessories and skin shading vary by member. The rig uses procedural animation, two-bone limb solvers and world-space foot contacts. Preview cycles run in place. Fast direction changes and uneven terrain can still cause sliding and clipping, especially at boots, fabric seams and hands. There is no motion capture, scanned geometry, recorded dialogue or physical firearm simulation. Navigation uses a ground-level grid. CPUs may bunch up at gates and may miss the upstairs room. Some early deaths still occur. This is the Godot desktop branch. The Unreal project is maintained separately.

The Windows executable is unsigned. Software rendering does not establish frame rate or driver behavior on a physical GPU. Progress is local to the Windows user profile. All automatic fire, flight, recoil and range values are for a fictional match. No physical accuracy claim is made.
