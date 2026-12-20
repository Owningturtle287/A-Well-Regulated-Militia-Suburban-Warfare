# Mercer Bend • Civilian rig review

Godot desktop 0.15.0 · [feature/mercer-polish](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/tree/feature/mercer-polish) · GL Compatibility

[Open the relaxed roster](Civilian/After/Roster0.jpg) · [Inspect the grip](Civilian/After/Inspect.jpg) · [Watch the reload at ¼ speed](Civilian/After/Reload.mp4) · [Check logs](Civilian/Checks/)

The default look pairs an ivory shirt with rolled sleeves, dark washed jeans, a leather belt and brown boots. A brown strap holds the ivory watch on the anatomical left. The three supplied images guided the wardrobe, material response and hand positions. The artwork, surrounding neighborhood and depicted weapons in those images were excluded from the assets. Mercer Bend still uses its existing prop, sights, map and action timings.

The starting point was the active Godot line at `4172c3dabfe5083e793b45ef1a3ae16a75635dd2` (0.14.0). The integrated revision was `9581920`. Fingertip volume and elbow clearance were refined in [9ab7832](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/commit/9ab783224d1320bab0f0c83e2846c13fe86b4baf). The separate Unreal project on main is unchanged.

## Matched game captures

| State | 0.14.0 | 0.15.0 |
| --- | --- | --- |
| Roster, same carry pose | ![Original carry](Civilian/Before/Carry.jpg) | ![Civilian carry](Civilian/After/Carry.jpg) |
| Idle outside | ![Original idle](Civilian/Before/Sun0.jpg) | ![Civilian idle](Civilian/After/Sun0.jpg) |
| Inspect | ![Original inspection](Civilian/Before/Inspect.jpg) | ![Civilian inspection](Civilian/After/Inspect.jpg) |
| Aimed | ![Original sight](Civilian/Before/Sights.jpg) | ![Civilian sight](Civilian/After/Sights.jpg) |
| Reload, tick 93 | ![Original exchange](Civilian/Before/Sun93.jpg) | ![Civilian exchange](Civilian/After/Sun93.jpg) |
| Indoor shade | ![Original shade](Civilian/Before/Shade0.jpg) | ![Civilian shade](Civilian/After/Shade0.jpg) |
| Magazine approach | [Original movie](Civilian/Before/Reload.mp4) | [Civilian movie](Civilian/After/Reload.mp4) |

The [before](Civilian/Before/) and [after](Civilian/After/) folders also contain the portrait, default roster, reload ticks 24, 80 and 150, and indoor tick 89. The default roster intentionally changed to a relaxed pose. Use Carry for the comparable full-body pose. [Showroom](Civilian/Showroom.jpg) and [Mercer Bend](Civilian/Street.jpg) show IDs 0 through 7 in row order. Only the roster sheets are cropped to fit a grid.

The same review harness ran against both revisions. Stills are direct 1280 × 720 JPEG captures, Medium, 2× MSAA, 100% 3D resolution, HUD hidden. The fixed 60 Hz clock drives the normal camera and presentation. Yaw is 0.16 rad, pitch zero. Outdoor spawn is (−2, 0.05, 9) and indoor is (3, 0.05, −14). The horizontal field is 90° with vertical FOV 58.7155° at rest and 45.7981° aimed. Lens lift is 0.98656 outside and 1.28068 in shade. Studio uses 38° and lift 1.0. The extra street lineup uses 36°. No blur or altered scene lighting was added.

Both movies cover ticks 68–115 of the empty reload. Each has 48 consecutive frames from the final game camera, 840 × 480, Low, 100%, 59.4743° vertical. Encoding the 60 Hz frames at 15 fps gives 3.2 seconds of playback without synthesized frames. Use 4× playback for real time or step through one frame at a time.

## Where each pose comes from

| Path | Runtime ownership and data |
| --- | --- |
| Local player and respawn | Main equips Rig under the camera, dresses it with the saved outfit and band, and resets FirstPerson state. FirstPerson.setup also creates a shadow-only world body for the hit rig. Cast.legs adds the visible lower body only. Camera equipment is on layer 4 and foreground arm meshes do not cast shadows. |
| Bots, distant actors and fallen actors | Competitor creates Rig.person for the assigned actor ID. Cast builds the body. The two separate Street meshes follow the displayed prop and solved elbows. FieldItems.drop reuses the same dress path. The world rig remains the source of the existing joint-based hit regions. |
| Roster and career | Main uses a live actor and Rig.change_actor. Facial proportions, beard, iris, hair, dye and denim differ by ID. The Classes turntable shows the selected prop by itself. The title illustration remains a menu asset. |
| First-person killcam | Replay hides live meshes, uses stage doubles for visible actors, skips the camera owner's body, and samples the killer's recorded pose, finish, tone and action phase. A trade or missing pose hides the foreground rig. Other actors use the world pose reconstruction. Secondary actor tool interactions have less detail than the killer's view. |
| Legacy data | Cast reads only Face, Iris, Brow, Cargo and Boots from the old packed source. It reshapes the trousers and face and uses the new Oxford set. Earlier armor, headsets, gloves, sweater, hair, wrist caps and View buffers have no live mesh slot. Palms and ContactPoses are offline authoring inputs. |

Outfit IDs 0–4 now mean Ivory Oxford, Blue Oxford, Olive canvas, Night watch and Sienna. Slot 1 was Field gloves. Wrist slot 0 was Graphite and now selects brown leather. The remaining four wrist slots keep their order. Unlock thresholds, selections, save version and class data stay intact.

## Bind map and contact ownership

Godot coordinates are right-handed in metres. Positive Y is up, camera forward is −Z and left is the actor's negative X at bind. [Bind.csv](Civilian/Bind.csv) gives all 20 body joint indices, parents and global and parent-relative offsets. Rotations are identity and scale is one at bind. Inverse binds translate by the negative global position. Trace reads the original body joints. The additional finger and sleeve skeletons are presentation only.

```mermaid
flowchart TD
  A[Final wrist socket] --> P[Palm]
  P --> D[Five chains of three joints]
  P --> C[Carpal and Wrist]
  C --> F[Distal and Forearm]
  F --> T[TwistDistal and TwistProximal]
  A --> S[Clavicle and UpperArm]
  S --> E[Elbow and Forearm]
  E --> R[Twist and rolled cuff]
  A --> W[Left forearm socket]
  W --> B[Strap and watch case]
```

The diagram groups consecutive bones. The digit skeleton and sleeve skeleton are siblings at the solved wrist. Each uses its own .L or .R suffix. X is reflected in the source geometry with corrected winding. Runtime limb bases have positive determinants.

| Bind group | Names, offsets and limits |
| --- | --- |
| Camera presentation | Divide prop translation by 0.235 and orthonormalize the basis for IK. The wrist mesh pivot is (−0.095, −0.081, −0.218) relative to its parent. Subtract its rotated offset from the goal before placing the parent. World hands use the world prop's fixed 0.83 scale. |
| Digits 0–15 | Palm at zero, then Index, Middle, Ring, Little, Thumb with suffixes 0, 1, 2. Finger pivots in mm use X/Y pairs (76,15), (101,36), (96,59). Thumb uses (27,12), (49,32), (69,48). X is positive on the left and negative on the right. Z offsets are −28, −6, 15, 38, −46. The thumb uses an oblique axis for opposition. |
| Digits 16–21 | Carpal, Wrist, Distal, Forearm, TwistDistal, TwistProximal pivot at the wrist. Swing progresses through 16%, 43%, 76% and 100%. The two twist joints counter-rotate by 29% then another 43%. The transported reference frame bounds twist to 74°. |
| Sleeve 0–4 | Clavicle, UpperArm, Elbow, Forearm, Twist. Bind offsets from wrist along normalized (−0.7, −0.59, 1) are 631, 631, 289, 289 and 185 mm. Segment lengths are 342 and 289 mm. Reach advances the shoulder up to 67 mm. Elbow clearance eases out when a different item takes ownership. |
| Left accessory | Sleeve-independent stable forearm frame. The band spans 66–98 mm from the carpus. Case center is at 82 mm and 43.4 mm radial height. The strap has its own profile, stitching and shader. The rigid case, dial and crystal have separate surfaces. |

The shipped state machine is script-driven. There is no AnimationTree in this path. At the simulation tick, FirstPerson records movement, aim, bob, kick, reload, traversal and action samples. At render time it interpolates translation and shortest-arc rotation, then adds the presentation offsets and resolves the final prop. Exchange uses the authored support, magazine, grip and moving control anchors in StudioL/R. A bit mask reserves arms for ledge or tool ownership. A reserved arm skips the normal solve. Ledge targets are transformed from world through the camera to prop space. Action uses the sampled tool frame for both the prop and hand, while simulation keeps its original palm trajectory and event markers.

ViewChain solves each unscaled two-bone arm against its pole. Anatomy distributes the wrist rotations, applies grip-specific phalanx curls and drives sleeve weights. The normalized Transfer and Release shapes, continuous carpal loops, elbow fold displacement and independent watch complete the pose. The torso and legs use the existing gait phase, pelvis compensation, world sole locks, stance windows and movement controller. This preserves the original hit and movement timing.

## Assets and import settings

The [asset register](Assets.md) identifies the CC0 source packs and project-created material. Build/Civilian.py generates the shirt, placket, collar, buttons, belt and hardware, boot laces and swept hair. Build/CivilianHands.py works from the native adult palm topology and pose fits. It rebuilds the wrist, joins 53 rings of 40 vertices, assigns geodesic finger weights, restores volume beneath the nails and fits the resting pads. The world version clusters nearby points while separating opposing normals. The checked-in source includes the generators, charts, poses, bind data and runtime assets. There is no required generation step for the editor or player.

| Mesh | Vertices | Triangles | Distance policy |
| --- | ---: | ---: | --- |
| Studio skin, each side | 9,236 | 17,504 | No distance LOD in first person or killer camera |
| Street left | 3,156 | 6,758 | Fixed world resolution |
| Street right | 3,175 | 6,926 | Fixed world resolution |
| Oxford shirt surface | 4,073 | 7,584 | 1,968 triangles at the coarser index level |
| Hair | 5,345 | 8,536 | 6,424 at the coarser level |
| Face | 17,968 | 35,056 | 8,764 at the coarser level |
| Trousers | 3,405 | 6,272 | 392 at the coarser level |

The wardrobe and body use ArrayMesh LOD dictionaries keyed at 0.022 where an alternate index array exists. Godot chooses the projected changeover. Sleeves have 72 angular subdivisions at the camera. The watch case uses 96 at the camera and 24 in the world. Binary geometry uses little-endian, zlib-compressed arrays with a size prefix, four influences per vertex and normalized relative pose weights. The largest imported hand weight-sum error was 0.0000153. There are no negative weights or out-of-range indices in the four checked meshes.

The six original 2048² adult maps provide sRGB head and hand color. The trousers use the original 2048² color source and boots use 1024². Build/SkinField.py supersamples a periodic 72 mm relief patch at 1024² and resolves it to 512². Dermis.png contains linear +Y-up slope RG, pigment/follicles B and roughness A. Keep normal-map detection and Y inversion off, VRAM compression on, mipmaps enabled and anisotropic sampling. Wrist reconstructs directions from surface derivatives. The second chart carries axial distance and angle across the cuff. Oxford weave and stitches fade with pixel footprint. Skin and cloth use the existing local lighting field and Compatibility shaders. The watch uses a separate metallic case, generated dial and transparent crystal.

These are fitted mesh derivatives, generated relief and scripted corrective deformations. There is no new hand-sculpted high-poly master, cage-baked full figure, 4K scan, motion-capture library or complete replacement of the third-person locomotion clips. The inherited face, hair silhouette and especially tight fingers can still look angular. Inspect the inner wrist during the exchange, the throw and the lighter grip before art sign-off.

## Tests and measurements

| Coverage | Test and result |
| --- | --- |
| Idle, aiming, inspection, gait, pitch, kick, slide and landing | ViewTests samples 17,800 display poses. PolishTests compares stationary and walking aim at 30/60/120 fps with the same commit tick. TuningBench and MotionTests cover recoil, plants, camera reset and stance. |
| Empty and partial reloads | Five outfits, five wrist finishes, 60 Hz ticks and fractional sampling. Full sweeps use band 0. Other bands sample the opening eight ticks per reload. Cancellation begins at 0.211, 0.7, 1.2, 1.85, 2.51 and 2.68 seconds. |
| Sprint to aim, aim to reload, cancel to slide, prone and moving finish change | CivilianTests drives the real camera with controlled inputs. The moving swap rebuilds the existing finish and resets the rig. There is no additional gameplay weapon switch. |
| Ledge to idle, repeated knife, ignition, hold and throw | 12,420 display frames across six FOV/aspect combinations, 30/60/120 fps and nonuniform 0.31–2.19 tick intervals. All seven grip owners ran. [Action frames](Civilian/Actions.jpg) show a synthetic ledge target, knife, ignition, lighter withdrawal, hold and throw in row order. The target tests the pose without adding a ledge to the world. |
| Spawn, death, killcam, replay skip, respawn, bots, districts and saves | The existing input, career, agent, feedback, gameplay, rifle, traversal and polish tests ran. Local text logs retain the two impact-surface warnings from feedback and gameplay fixtures. |
| Lighting and variants | Controlled roster and one street lineup for all eight actor IDs. Default hero also sampled outside and in the interior. Very dark and overexposed conditions and handheld graphics drivers remain unverified. |

[Per-arm CSV, gzip](Civilian/Frames.csv.gz) contains the 35,600 ViewTests samples. Side 0 is left. The projected elbow pole dot minima were 0.729 and 0.805. Absolute twist peaked at 72.91° left and 73.88° right. Stable grips were checked against 5 mm and 5°. The values measure transform agreement at the authored wrist socket. They cannot establish whether every fingertip touches a triangle.

| Planted sample | Count | Position p95 / peak, mm | Angle p95 / peak, degrees |
| --- | ---: | ---: | ---: |
| Left | 12,890 | 0.0000154 / 0.0000671 | 0 / 0.05596 |
| Right | 14,610 | 0 / 0.0000075 | 0 / 0 |
| Combined | 27,500 | 0.0000149 / 0.0000671 | 0 / 0.05596 |

Blank error columns identify planned transitions. The left changes grip over 0.048–0.339 and 1.756–2.032 s, the right over 2.076–2.356 and 2.539–2.818 s. The solver's cancellation return, free-hand interval and intermediate shape weights also exclude a hand from the planted set. Once a hand is planted on a moving insert or control, the comparison follows that part.

[ContactAudit](Civilian/Checks/ContactAudit.txt) samples the actual three authored shapes and long-edge midpoints before the final digit rotations. Seven local envelopes include the moving insert. Candidate overlaps near the rounded wood and curved magazine are refined with triangle queries. Ring probes stand in for the shaft, band and cuff. An early cancelled reload showed 4.3 mm overlap. The revised resting pads and index bend produced zero samples below −2 mm on either side. The nearest signed readings were −0.58 and −0.96 mm. The closest cuff proxy was 4.38 mm away. This is a sampled approximation, with light pad contact permitted. It does not bound all skinned vertices or all secondary items.

[CivilianTests](Civilian/Checks/CivilianTests.txt) also evaluates CPU-skinned rings every fifth sample. The outer roll cleared the sampled skin by at least 2.15 mm, the case by 2.80 mm. The underturn deliberately sits inside the last skin loops. The strap compresses the skin by up to 0.60 mm and seats 0.60 mm into the case base. The largest sampled strap gap was 0.067 mm. Axial case drift stayed below 0.001 mm. A 123.64° pole jump found during lighter withdrawal was fixed by fading the long-prop clearance rule. The final peak across the controlled sweep was 28.06°. Maximum measured tool bend was 64.97°.

## Performance

Godot 4.8 stable 6b1d9928d, Linux Mesa 25.0.7 llvmpipe, OpenGL 4.5 Compatibility. The same 1920 × 1080, 100% scale, eight-actor match at seed 120 was sampled on each revision. VSync and the frame cap were disabled. Medium uses 2× MSAA, High 4×. Three warm-up ticks precede twelve measurements per preset.

| Build and preset | Simulation ms | View draw ms | Whole frame including readback ms | Reported textures MiB |
| --- | ---: | ---: | ---: | ---: |
| 0.14 Medium | 4.012 | 0.420 | 5235.2 | 402.1 |
| 0.15 Medium | 5.304 | 0.302 | 4383.8 | 314.5 |
| 0.14 High | 3.160 | 0.382 | 4629.4 | 433.7 |
| 0.15 High | 4.360 | 0.289 | 4188.3 | 346.1 |

These are medians. [Baseline](Civilian/Checks/ProfileBefore.txt) and [updated](Civilian/Checks/ProfileAfter.txt) rows end with simulation µs, presentation µs, full synchronized frame µs, texture bytes and drawn primitives. Software rendering and readback share CPU time with other checks. Texture allocation dropped by 87.6 MiB at both presets. Simulation took longer in both short samples. The data cannot establish a hardware frame rate or speedup. View draw includes arm solving and submission. Physical VRAM residency, GPU duration, isolated skinning cost, in-motion LOD popping, compression seams on native drivers and the target hardware frame budget still need a native GPU run.

A second, headless match measured 900 ticks after 120 warm-up ticks using the same seed, scripted simulation and view presentation. [Before](Civilian/Checks/CPUBefore.txt) and [after](Civilian/Checks/CPUAfter.txt) show combined p50/p95 of 2.840/5.140 ms and 3.379/6.003 ms. The view portion alone changed from 0.199/0.497 ms to 0.201/0.514 ms. The extra CPU time is concentrated in simulation, which includes driving world bodies. These numbers omit the renderer and any work outside the two timed calls.

## Reproduce the checks

Run from the Godot project root after import. Use the pinned 4.7.2 editor for Windows packaging. Local checks used the available 4.8 editor in a separate import cache. The optional analysis and generation scripts depend on Python, NumPy, SciPy, Pillow and VTK. Existing binary assets are ready for play.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script Build/ViewTests.gd -- "$PWD/poses.jsonl"
python Build/ContactAudit.py poses.jsonl
godot --headless --fixed-fps 60 --script Build/CivilianTests.gd
godot --headless --fixed-fps 60 --script Build/CivilianCPU.gd
mkdir -p review
export SW_CAPTURE_DIR="$PWD/review"
SW_ROSTER=1 godot --fixed-fps 60 --script Build/CivilianReview.gd
SW_CLIP=1 godot --fixed-fps 60 --script Build/CivilianReview.gd
godot --fixed-fps 60 --script Build/CivilianTools.gd
SW_BENCH=1 godot --fixed-fps 60 --script Build/CivilianReview.gd
ffmpeg -framerate 15 -i review/Take%03d.jpg -an -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart review/Reload.mp4
```

For 0.14.0, copy CivilianReview.gd and CivilianCPU.gd into that checkout and omit SW_ROSTER for matched stills. The raw JSONL contains the prop-space transforms used by the offline audit. The compressed CSV keeps per-frame measurements and omits those matrices. The offline probe log checks the right arm first. The source script's default order is left first. To regenerate the new assets from the included inputs, run Build/CivilianHands.py, Build/Civilian.py and Build/SkinField.py from the root, then reimport and rerun all checks.

## Windows verification

[Windows desktop run 50639732110](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/actions/runs/50639732110) passed on windows-2022 at runtime commit 9ab7832. [Selected job output](Civilian/Checks/Windows.txt) includes the pinned Godot 4.7.2 stable ed1daf0bf build, all eleven source suites, 17,800 view samples, the release ZIP checksum and the clean-install trial result. The extracted executable completed the headless trials with zero errors and produced 46 review PNGs using ANGLE on the Microsoft Basic Render Driver. [Eight packaged frames](Civilian/Windows.jpg) include the roster, portrait, street, inspection, sights, reach, return and observer. These are automated Windows checks. A manual Windows playthrough and physical GPU review are outstanding.

The player ZIP from that run was downloaded unchanged. Its archive integrity check and SHA-256 comparison passed. Extract the whole SuburbanWarfare directory, keep the executable and PCK together, and launch SuburbanWarfare.exe. The source archive additionally includes these review documents, measurements and optional test scenes under Docs and Build. Those evidence files were assembled after the Windows export. They do not alter its runtime.

```text
aa68a14cb5fa54ff4b9a8eaa46ca953715497fa1dd557e107ae7dbfb10432248  SuburbanWarfare-Win64-v0.15.0.zip
```
