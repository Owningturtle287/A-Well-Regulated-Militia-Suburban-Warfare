# Mercer Bend 0.14.0 • Gameplay polish

Godot 4.7.2 desktop, Compatibility renderer. Based on Godot branch feature/mercer-bot-tuning at df5d3780257d2900f83c48405d3583c5d47b7996. The Unreal project on main is unchanged.

## Playing

- Aim through a reload to keep the sight zoom. Release aim to widen the view. Firing with rounds left interrupts an incomplete reload. The reserve transfers once, at completion. Sprint reload and the hidden ADS dot remain.
- Tap C to crouch. Tap again to stand with room overhead. Double-tap within 250 ms for prone or press while sprinting to slide. The controls page allows 150–400 ms and hold mode. Older saves retain bindings and start with the new toggle default.
- Double-tap jump while approaching a clear opening or obstacle. A house pane breaks on its third impact, a vehicle pane on its second. Bullets continue through glass. The window frame remains solid.
- G swipes or thrusts when committed at forward sprint speed above 3.65 game units/s. The action lasts 0.78 s. Swipe contact runs from 0.245 to 0.449 s, thrust from 0.217 to 0.430 s. Only the first eligible, visible opponent can be credited.
- Press your jump binding or controller A to skip the first-person killcam. The 2 s respawn clock continues. After 0.5 s of post-roll, playback fits up to 5.5 s into the remaining time, about 3.75× for a full clip. Short clips can finish early. The red tick marks the elimination.

## Implementation and defaults

The view samples gameplay aim separately from camera springs. A front-sight constraint acts before recoil, with the reach solver respecting sight lock. Locomotion uses travelled speed and stride. Idle uses a continuous breathing phase. The maximum accumulated vertical gameplay offset stays at 0.042 radians. Bot sight intent starts after 0.13 s above 0.34 confidence beyond 3.8 units, with lower thresholds of 0.21 and 2.4 once acquired. Direct vision no longer grants permission to shoot through cover.

Each flight publishes a contact before continuation. A shape-aware mark tests eight edge directions, follows the struck body and expires after 10 s unless evicted under load. Water ripples last 0.84 s. The geometry pass includes roof slopes, trim, furniture, fences and car panels. Triggers are excluded. Unknown solids use a logged fallback. Per-pane damage drives shader cracks, debris, audio and traversal invalidation. The mesh and collision retire together.

Window, car, pool and low obstacle moves take 0.72, 0.69, 0.63 and 0.54 s. The capsule sweeps through rise, reach and settle. The hand target follows the probed lip inside a limited camera-relative reach. The existing fitted palm topology now has independent joint chains, blended grasp shapes, twist skinning and a separate watch mount. Shared 2048² sRGB and linear maps use tiled procedural detail. The default sleeve is rolled linen. Skin, leather, cloth and metal use different roughness responses under the existing HDR sky and ACES tone mapping.

The 390-tick ring runs at 60 Hz and stores all eight actors, first-person poses, shot, contact and death events, plus smoke. The replay uses visual copies, interpolated camera transforms, recorded weapon poses and reconstructed character animation. It mutes live field cues during playback. The live match advances once as usual. Rendering does not run a second combat or bot simulation.

## Reproduction and evidence

[Changed files](Polish/Files.txt) • [Checks and tuning measurements](Polish/Checks.txt) • [Matched traces](Polish/Comparison.txt)

Run Godot from the project root with `--headless --fixed-fps 60 --script Build/PolishTests.gd`. For screenshots, set SW_CAPTURE_DIR to an existing absolute directory, remove --headless and use OpenGL 3. The same command with Build/PolishReview.gd captures the sight and pool comparisons. Copy only that harness into the baseline checkout to repeat the old run. Build/FeedbackMix.gd uses real time with the Dummy driver and no fixed frame rate.

| Check | Result |
| --- | --- |
| ADS | Frame sampling at 30, 60 and 120 Hz with fixed 60 Hz simulation. Projected front marker displacement below 0.01 px at 1080p equivalent. Rear separation below 0.61 px. Tested idle, strafe, stop, held aim, release and both sides of ammo commit. |
| Recoil | 18 shots, stationary ADS. Peak prop movement 0.007507, angular kick 0.037649 rad, camera 0.011604 rad and 10 recovery ticks. |
| Pools | Both directions at both pools. Matched eye heights of 0.95 and 1.59. Four blocked observation probes issued fire requests before, zero after. Independent swept flights and sight tests agreed on all 32 actor and height combinations. The visible rail and solid rim still block low trajectories. |
| Windows | 194 two-way opening rays, intact and blocked rejects, independent damage, three hits, retained sill, two-way capsule transit at the sampled broken window, reset and two oblique car tests passed. |
| Rig and melee | 17,800 pose samples passed. The additional 72° and 110° runs at three display rates detected no forearm reversal over 90° between samples. At 15 Hz the moving-target, miss and obstruction runs registered one, zero and zero kills for each melee profile under repeated input. |
| Audio and effects | Automatic fire plus ordinary, head and final feedback peaked at −1 dBFS on Master. Near and distant masonry RMS measured −23.55 and −51.19 dBFS outside, −23.30 and −42.52 dBFS inside. The outside far path included occlusion. Stress counts reached 64 cards on Low, 20 positional voices and 96 fragments. Higher quality card limits are 96, 128 and 180. |
| Replay | Full clip ticks 120–450 with death at 420. Short history and remapped skip passed. All returned on the same 121st 60 Hz countdown update with unchanged scores, ammo and drop counts in the isolated test. |
| Regression | Three seeded matches reached the score limit. Input, feedback, gameplay, agent, motion, career, rifle, district, smoke and view checks passed. |

## Screenshots

- [Before and after](Polish/BeforeAfter.jpg) compares 0.13.0 on the left with 0.14.0 on the right, using the same poses and settings.
- [Pool traces](Polish/Pool.jpg) show level rays in cyan and lower probes in amber.
- [Arm sequence](Polish/Arms.jpg) pairs sun and interior frames. The overlays mark the elbow-to-wrist segment and wrist seam error.
- [Glass and replay](Polish/GlassReplay.jpg) shows the pane sequence, passage and recorded perspective.
- [Melee](Polish/Melee.jpg) pairs contact and miss for swipe and thrust.

## Limits

These measurements use Linux headless simulation and Mesa software OpenGL compatibility captures. The numbers describe projected anchors, sampled joints, mixer buffers and resource counts. They do not certify every finger intersection, every opening or moving obstacle, perceived loudness, or hardware frame time. The replay reconstructs secondary actors and transient effects, so their poses and particles can differ from live frames. No manual Windows playthrough or listening session was conducted. The Windows workflow separately tests the exported executable and packaged ANGLE renderer before uploading the release ZIP.
