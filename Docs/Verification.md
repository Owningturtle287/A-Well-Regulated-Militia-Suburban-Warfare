# Preview verification

## Local tests

The engine build is Godot 4.7.2.stable.official.ed1daf0bf. This is a native Windows x64 release export. The Linux host ran the exported PCK with the same version of Godot. The desktop workflow runs a separate native Windows export. Consult its job log for that specific ZIP.

The test harness uses a dedicated preferences file. It checks startup and roster size, the two presets, Custom on disk, entry and return paths, inactive intro, one-time skip, pause, deferred class application, friendly fire, assists, duplicate hits, respawn cooldowns, Veil, Echo, score limit, single result transition, rematch cleanup and timeout draw. It substitutes AI for the player's inputs in the long simulation.

The first three regular-difficulty sessions of the Linux pack test had the following results. These are simulations, not human play sessions. Physics, scheduling and platform differences can change the exact scores.

| Session | Lake | Grove | First contact | Duration | Deaths within 3 s of spawn |
| --- | ---: | ---: | ---: | ---: | ---: |
| Runner | 35 | 40 | 5.50 s | 109.62 s | 3 |
| Anchor | 40 | 34 | 5.45 s | 105.15 s | 3 |
| Custom | 40 | 33 | 5.33 s | 105.30 s | 6 |

Earlier first contact was 3.5–3.6 s. Starts moved about 10 m farther from center and AI now walks for the first 1.25 seconds. The 2-second respawn remains. The spawn selector now penalizes nearby enemies out to 14 m. Early deaths still occur. Navigation uses a ground-level grid so the upstairs room is primarily for the human. CPUs may briefly congest at gates.

The input suite uses simulated events and a fixed 60 Hz physics step. All 23 checks passed at 30, 60 and 120 simulated render frames per second. Walking from rest covered 4.367 m in the first second at each rate. Tests include sprint, slide, jump, aim, continuous fire, interrupted and complete reloads, Echo, Rally, pause, resume, entry to the kitchen, both directions on the stairs, Blue House rear exit, menu selections, VSync persistence, display rollback and invalid preference recovery. An initial stair ramp prevented ascent. A first correction prevented descent. The final collision surface was shortened and aligned with the landing.

## Rendering and performance

Reviewed at 1280 × 720 High and 1720 × 720 Low, including small and large menus. The Linux graphics device was Mesa llvmpipe LLVM 19.1.7, Mesa 25.0.7, OpenGL 4.5. It identified itself correctly. The software driver reported no support for changing VSync. The UI calls the native display API, and a driver can override the request. The initial local pack initialized in approximately 1.2 s headless. The first three-match headless test took 16.7 s of wall time. These times do not measure real-time frame rates.

The untested performance target is 60 FPS, 16.67 ms per frame, 1920 × 1080 native High, on a Ryzen 5 5600, GeForce RTX 3060 12 GB and 16 GB system RAM under Windows 11. No reference PC was connected. Average FPS, 1% lows, GPU frame time, memory peaks, actual monitor synchronization, driver selection on hybrid laptops and thermals remain unverified. There is no frame generation. Recheck with the FPS limit and VSync off, 100% render scale and seven active CPUs. Capture a cold run, a warm run and a crowded street. Repeat at 75% scale and report separately.

## Windows packaging check

The hosted Windows Server 2022 job at commit d839073 launched the extracted x64 executable with its PCK in a path containing spaces. All three automated matches completed at the 40-point limit. Scores were 40–39, 27–40 and 40–31. A separate rendered pass through ANGLE on Microsoft Basic Render Driver (Direct3D 11) saved 13 review frames at 1024 × 720. The audio driver was disabled for those captures. Earlier CI attempts found no native Windows OpenGL window on that runner. The successful workflow used the ANGLE backend built into Godot. Review led to shortening the driver string in Settings to show the adapter name separately. See the workflow log for the current build's results.

## Open checks

Physical Windows PC play with speakers or headphones, gamepad hotplug, sustained rematches, real hardware scaling, full motion review and subjective difficulty tuning remain. The staged exercise has simplified joint animation and materials, captions without recorded voices, a compact synthetic score and approximate graphics effects. It is a work in progress. There is no UE project, Unreal rendering feature set or production certification.
