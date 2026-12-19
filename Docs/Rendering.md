# Mercer Bend rendering and first-person motion

**Windows x64 preview 0.11.0** · Godot 4.7.2 stable ed1daf0bf · [Game revision](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/commit/625cf00a361e1317a9bae2e4f1da04a063c52a3a)

Extract the entire archive, then open SuburbanWarfare.exe. Select **Play → Free Roam** to walk into 1476 from the street. Follow the kitchen light to the back door. Compare the workshop ceiling and bench at 1477, then turn toward the low sun on Mercer. Use **I** to inspect the prop. Choose **Play → Start Match** for the four-on-four game. Controls and settings are in PLAY.txt.

This branch starts from feature/mercer-bend-2 at b645df14e09a4855fad278b967eedc6c99bb757b. It keeps the 180 × 120 m [layout](Mercer-Bend.svg), input, progression, accessibility options, team rules, prop timings, third-person contacts and save format. The Unreal project on main is separate. No release tag or merge is part of this preview.

## Visual comparison

The left half is 0.10.0 and the right half is the revision. The matched world stills use 1280 × 720, Low, 59° vertical field of view and the same eye and target from Build/WalkAudit.gd and Build/Views.json. The study hides the HUD to compare surfaces. The normal gameplay movie retains it.

![Mercer Drive before and after](Rendering/Sun.jpg)

| Location | What to inspect |
| --- | --- |
| [1476 frontage](Rendering/Street.jpg) and [side yard](Rendering/Shade.jpg) | Lap joints and damp lower boards. Check the shadow under the eaves and grass along the wall. |
| [Kitchen](Rendering/Kitchen.jpg) and [doorway motion](Rendering/entry.mp4) | Ceiling falloff around the pendant, worktop edge, pulls and plaster around the opening. |
| [Workshop](Rendering/Workshop.jpg) | Twin tube housing, powder coating and a narrower pool of light on the tool wall. |
| [Library exterior](Rendering/Library-Court.jpg) and [stacks](Rendering/Library.jpg) | Glazing, shelf edges and book details in the cooler room light. |
| [Linden](Rendering/Linden.jpg), [Wren](Rendering/Wren.jpg), [low sun pan](Rendering/pan.mp4) | Separation of dark damp road, pooling, sky glints, tree edges and lane paint. |
| [District sheet](Rendering/District.jpg) and [view log](Rendering/full.txt) | 1472 and its upper floor, 1473, 1476 and its upper floor, 1477, 1480 and the library. Lower rows show the perimeter, rear route, a pool, mailbox, checker and stair collision. |
| [Medium and High](Rendering/Presets.jpg) | Left and right respectively. Street, kitchen and south junction, reduced for the contact sheet. |

The visual walk uses scripted Free Roam eye points across the district. It samples the houses, upper floors, library, street ends, parked vehicles, frontages and props. It cannot demonstrate every continuously reachable camera angle. The production capsule and navigation suite covers travel separately.

## Renderer and controls

All presets use GL Compatibility, one ACES environment, the same offline diffuse field and 47 surveyed practical light sources. The tone exposure is 0.905. The separate display gain adapts to a local probe target between 0.985 and 1.32. Reduced Motion fixes it at 1.08 and stops Veil motion. Reduce Flashes attenuates optical scatter. Actor visibility still uses the same timed Veil core. Its advected material and outer wisps are visual only.

| Preset | Directional shadow map / splits / range | MSAA | Road reflection | Additional screen effects |
| --- | --- | --- | --- | --- |
| Low | 2048 / 2 / 36 m | Off | Sky estimate | Grade and highlight scatter |
| Medium | 4096 / 4 / 56 m | 2× | Sky estimate | As Low, more decoration |
| High | 4096 / 4 / 78 m | 4× | Visible road only, 31%, up to 576 px wide | 12 contact taps, 8 shaft samples |
| Epic | 4096 / 4 / 98 m | 8× | Visible road only, 45%, up to 896 px wide | 16 contact taps, 14 shaft samples |

The sun and sky share a direction. Direct light comes from cascades and bounded downward spotlights with distance fades. Static indirect uses the original 20 cm voxelization, 38 secondary directions and 144 final directions per probe, up from 112. Lamp visibility and four nearby sun visibility samples temper sharp boundaries. The 3840 × 1280 atlas still packs 32 slices at 40 cm spacing. Occupancy flags stop the denoiser at occluding edges, and the shader compares two positions on the visible side of a surface. Increasing resolution alone would still let a filter cross a partition. The calibrated sky floor is removed from the diffuse term. Contact masks stay separate. Transparent glass, foliage, small trim and moving bodies have limited or approximate bake coverage.

The road estimates low spots from rut, crown and drainage position. Roughness and Fresnel weighting vary through the puddle margin. Only a visible, unobstructed patch enables the second camera. It renders layer 1, excluding the road and ground on 2, the prop and arms on 4 and the lens on 8. The sky estimate remains available near texture borders. The planter and vehicle reflections in the normal High route are useful checks for off-camera content. Mirror culling is approximate at steep angles.

No hardware RT or Forward+ path is enabled. The available software drivers cannot establish Vulkan hardware support, a working accelerator integration, temporal quality or parity at the frame budget. SDFGI, VoxelGI, SSR, temporal AA, hardware reflections and a second diffuse solution were left out. See the [renderer matrix](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) and [Godot 4.7 environment documentation](https://docs.godotengine.org/en/4.7/tutorials/3d/environment_and_post_processing.html).

## Material and exposure review

The [asset register](Assets.md) records the MakeHuman and Poly Haven sources and existing owner-supplied artwork. R and G carry signed OpenGL normal data encoded around 0.5, B is a constant and A carries roughness. The masters are PNGs derived directly from the supplier's 2K JPEG channels. This avoids another JPEG encode. Base colors use sRGB sampling. Data textures are linear with mipmaps and anisotropic filtering. The shader projects gradient axes onto each face and corrects for roof slope. Wet glass, paint, timber, cloth, skin, asphalt, pool water and exposed metal have distinct responses.

[Import readback](Rendering/masks.txt) checked all 11 packed maps. Nine read back as BC3/DXT5. Oak and Bark read back as uncompressed RGBA8. Bark is 1024², all others 2048², with 10 or 11 mip levels below the base. The mip 3 sample checks show separate roughness variation. The [density estimates](District.md) range from 483 px/m on asphalt through 999 px/m on plaster to 1463 px/m on grain. No 4K upscaling. The older character clothing maps outside this pass still use their original JPEGs.

[Neutral patches](Rendering/Charts.jpg) use #777777 and #ebebeb with diffuse roughness 1. Rows show street, shade, kitchen and workshop. The chart faces the camera and can itself be in shadow. [Display measurements](Rendering/levels.txt) use Rec.709 weights on 8-bit display codes, followed by the percentage at or above 250 and the two mean patch RGBs where present. Samples cover a central 60 × 60 px square in each patch. These are relative checks on the rendered image, with no absolute luminance calibration.

| View | Previous p5 / p50 / p95 | Current p5 / p50 / p95 | Current gain |
| --- | --- | --- | --- |
| Street | 28 / 106 / 212 | 16 / 77 / 210 | 0.985 |
| Shade | 33 / 72 / 111 | 15 / 60 / 93 | 1.016 |
| Kitchen | 18 / 118 / 214 | 16 / 87 / 160 | 1.296 |
| Workshop | 28 / 100 / 192 | 18 / 73 / 111 | 1.301 |
| Low sun | 31 / 122 / 215 | 23 / 93 / 212 | 0.985 |

The [kitchen pass sheet](Rendering/Passes.jpg) shows fixed unity gain, adapted gain, grade and final scatter, then world normals, roughness, probe contribution and checker. The grade uses a single fixed color balance. Kitchen median went from 64 at unity to 86 with gain and 87 with grade. The last scatter step had little effect on this view. Shadow contrast is stronger, especially below the library shelves. The low-sun pan has a smaller specular streak. These are visual judgments. Check the dark floor detail on the actual display.

## Animation and contact verification

In the original build the interpolated prop and independent hand and cuff offsets could be overwritten by the presentation pass. Compare the left wrist between inspection and the return. [Original pose records](Rendering/old.csv) and [revised records](Rendering/new.csv) include outfit, band, FOV, aspect, normalized phase, interpolation fraction, wrist position, reference reach, axis and determinant. Reference reach measures the distance from the same arbitrary point in the two builds. The actual moving shoulder is checked separately.

- [Contact comparison](Rendering/Contacts.jpg) shows idle, inspection, empty release, transfer, partial and right-hand reach.
- [Framing comparison](Rendering/Framing.jpg) shows 70°, 115°, close aim, down and up.
- [Movement comparison](Rendering/Movement.jpg) shows sprint, crouch, slide, landing, turn and interrupted return.
- [Normal framing at 30 samples per second](Rendering/motion.mp4) shows the empty sequence. [Close views](Rendering/Detail.jpg) use the same geometry from two independent view angles at idle and 0.418, 1.55 and 2.435 s. They retain normal depth tests.

FirstPerson.draw_view interpolates the camera and prop before Exchange resolves transfer state, local contacts, curved approach and cancellation. ViewChain solves two fixed-length links per side in camera-relative metres. It can advance the shoulder and reframe the prop as it approaches the reach limit. A stable elbow pole and a constrained circle of possible elbow positions keep the forearm clear. Wrist orientation follows the socket. Swing, axial twist distributed across two forearm zones and a corrective wrist cap drive the skin and sleeve in Wrist.gdshader. The lens near plane is 0.012 m. Uniform 0.235 presentation scale is removed for reach and contact calculations. The rig shares scene depth with the world and uses the camera-side light field for the wrist and hand.

The four prop-local frames are left support, left transfer, right support and right reach, in that order. Their rotations are proper bases. Right-hand mirroring is baked into the topology and index winding. Build/Contacts.py builds weighted thumb and finger curls plus the free-hand shape from the project hand mesh. The runtime uses two normalized blend shapes per side. This is an explicit procedural chain with baked finger poses. Independent physics simulation of each finger, a full body rebuild and a new third-person rig are outside this pass.

[View log](Rendering/view.txt) · [Fitted-surface log](Rendering/contacts.txt)

| Peak in the sample sweep | Left | Right | Review limit |
| --- | ---: | ---: | ---: |
| Locked socket error, mm | 0.0001 | 0.0000 | 2 |
| Orientation error, degrees | 0.056 | 0.000 | 0.15 |
| Wrist bend, degrees | 59.34 | 59.17 | 68 |
| Absolute forearm twist, degrees | 72.91 | 73.88 | 75 |
| Rotation step, degrees | 9.41 | 6.99 | 12 |
| Cuff rotation step, degrees | 8.05 | 6.76 | 12 |
| Wrist and cuff origin discrepancy, mm | 0.0001 | 0.0001 | 0.2 |
| Maximum inward surface sample, mm | 1.98 | 1.39 | 2 |
| Smallest sleeve ring clearance, mm | 3.19 | 6.12 | Review at −2 |

ViewTests instantiates the playable scene, samples both sides after draw_view, and emits the transforms and weights for independent surface checks. There were 17,800 displayed poses per hand, including 7,120 gloved poses. Settings include 70°, 90°, 115°, 16:9 and 21:9. The two sequences use render fractions 0, 0.25, 0.5, 0.75 and 1. Every outfit and band pair covers the opening eight ticks. The full sequences, moving stress path and six interruptions run with band 0 on all five outfits. Bands reuse geometry. This is sampled coverage across settings, with no claim that every possible combination or transition was exhausted.

A regular pose ID is outfit/band/duration/tick/fraction. A cut ID uses outfit/interruption time/tick/fraction. Movement uses outfit/tick/fraction. The largest left overlap occurred at cut/1/0.211/15/0.25 and the right at cut/1/2.51/0/0.25. An early extended pose put a long sleeve through the rear silhouette. Capping the distance increase at narrow FOV, then fitting the left palm to the curved insert and following the arc through hand-off cleared the sustained outliers. The closest left sleeve ring was at 1/0/3.16/157/1.0.

The 2 mm threshold is in unscaled scene units. It accommodates surface approximation, intentional pad compression and a 1.1 mm glove shell. The offline audit reproduces blend weights, checks hand vertices and selected edge midpoints against seven envelopes, then resolves difficult curved regions against the displayed meshes. A separate nearest-sample check found distances of 0.610, 0.345, 0.453 and 1.852 mm at the four authored poses. No sampled hand or cuff exceeded 2 mm inward in the final run. Sleeve rings approximate cloth volume, seam numbers measure transform alignment, and the wrist angles are relative to the authored neutral pose. This is not a guarantee for every triangle, pixel, hand size or frame.

## Performance and remaining checks

The native 1920 × 1080 comparison uses the unthrottled Street → Kitchen → South route. Two warmup frames precede four timed frames per location and quality. Wall times are frame-post-draw intervals, linearly interpolated p95, n = 12 per row. The virtual CPU reported AMD EPYC 9V74. The render driver was Linux Mesa 25.0.7 llvmpipe LLVM 19.1.7, OpenGL 4.5 Compatibility. Both memory columns are engine-reported peaks in MiB, with textures included in video memory. [Earlier run](Rendering/previous.txt) · [Upgrade run](Rendering/perf.txt)

| Pass | Preset | Median ms | p95 ms | Draw calls median / peak | Textures | Video |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 0.10.0 | Medium | 4412.6 | 5088.8 | 669 / 745 | 342.2 | 432.9 |
| 0.10.0 | High | 4696.9 | 6012.7 | 1435 / 1617 | 375.5 | 466.1 |
| 0.11.0 | Medium | 1630.1 | 1746.2 | 673 / 731 | 374.2 | 471.5 |
| 0.11.0 | High | 1654.4 | 2161.6 | 1365.5 / 1567 | 407.3 | 504.5 |

The upgraded route used about 32 MiB more texture memory. The runs were taken at different software-renderer loads. Timing differences cannot establish a speedup. This route preceded final shadow-floor, sleeve and Veil polish. Free Roam hides the arms for profile captures. The movie clock has no bearing on interactive performance. The initial scene-ready time in the upgrade profile was 5766 ms. This includes startup and is not a cold shader benchmark.

| Priority | Reproduction and remaining work |
| --- | --- |
| High | Run a cold traversal and repeated warm route on the Ryzen 5 5600 / RTX 3060 desktop target. Split CPU and GPU median and p95, log driver, actual VRAM, shader hitches and effect costs. A stable 16.7 ms remains unverified. |
| Medium | Pan into low sun along Mercer and across Wren. Check grazing road bands, reflection activation near the curb, fine leaves, wires and shadow splits on hardware. Low can show aliasing, and a planar view can omit off-camera content. |
| Medium | Compare the dark aisle of the library, grass behind 1476 and the workshop window on a calibrated display. Small trim and thin walls can still leak due to finite probe spacing. The artwork retains some stylized geometry and repetition. |
| Medium | Inspect the long sleeve at 70° and cancel during transfer on an ultrawide monitor. Check folds and watch fit at real refresh rates. Shoulder, cloth and fingertip clearances are sampled approximations. |
| Low | Veil keeps a hard gameplay occluder under its shaded surface, with a narrow blended fringe. The silhouette can remain round. |

## Reproduce and roll back

All runtime inputs are checked in. Open project.godot with the pinned 4.7.2 editor. On Windows run these commands from this branch in PowerShell 7. The installer checks the editor and export templates. The packaging job imports assets, runs tests, exports x64, expands the ZIP in a fresh directory and runs trials plus the graphical review.

```powershell
$Engine = Join-Path $env:TEMP 'mercer-4.7.2'
./Build/Install.ps1 -EngineRoot $Engine
./Build/Package.ps1 -EngineRoot $Engine -Configuration release -RenderTest
```

For optional development checks, use Godot 4.7.2 on PATH and Python 3 with NumPy, SciPy and VTK. The GL readback and camera studies require a display. Use the following commands in a POSIX shell. Keep temporary data outside the project.

```sh
OUT="$(mktemp -d)"
mkdir "$OUT/views" "$OUT/study"
godot --headless --import
godot --headless --fixed-fps 60 --script Build/ViewTests.gd -- "$OUT/poses.jsonl"
python3 Build/ContactAudit.py "$OUT/poses.jsonl"
godot --audio-driver Dummy --script Build/SurfaceAudit.gd
MOTION=1 godot --audio-driver Dummy --script Build/Study.gd -- "$OUT/study"
DIAGNOSTICS=1 VIEWS_ONLY=1 godot --audio-driver Dummy --script Build/WalkAudit.gd -- "$OUT/views" "$PWD/Build/Views.json"
godot --disable-vsync --audio-driver Dummy --script Build/WalkAudit.gd -- "$OUT/views"
godot --fixed-fps 24 --write-movie "$OUT/round.avi" --script Build/Veteran.gd
ffmpeg -i "$OUT/round.avi" -t 30 -c:v libx264 -pix_fmt yuv420p -crf 16 -c:a aac -movflags +faststart "$OUT/round.mp4"
```

The last command pair captures the opening of an ordinary Veteran match at Low using scripted inputs for the human slot. The controller uses live opponent positions and visibility to aim, move and reload. Seven game-controlled players, match simulation, damage, respawn, scoring, game audio and HUD run normally. The capture controller and the audit scripts are excluded from the Windows player export.

To regenerate authoring data only, run python3 Build/Contacts.py after changing the hand poses. For surfaces, use Build/SurfaceSource.py then run python3 Build/Materials.py Surfaces with Pillow. For district changes, run python3 Build/Neighborhood.py full and then GODOT=godot sh Build/Bake.sh with a C++17 OpenMP compiler, NumPy and Pillow. Reimport before exporting.

For driver trouble, run SuburbanWarfare.exe --rendering-driver opengl3_angle. Set Low to avoid the mirror pass, use Reduced Motion for fixed gain, and reduce 3D resolution for additional headroom. Settings remain in %APPDATA%\SuburbanWarfare\choices-v2.cfg. Back up that file before changing versions. To return to 0.10.0, open the previous installation in a separate directory, or export b645df14e09a4855fad278b967eedc6c99bb757b from another checkout. Keep each build's executable and PCK together.

## Test record

[Regression results](Rendering/suites.txt) · [Gameplay smoke](Rendering/smoke.txt) · [Three seeded matches](Rendering/trials.txt) · [Windows build](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/actions/runs/50478176600)

The gameplay checks cover controls and settings migration, Free Roam, motion, feedback, career, class preview, map traversal and the match loop. The first Windows run exposed stale exposure limits on Preview and Sunbreak. The capture check now verifies the defined endpoints, a finite reading, the expected camera target and the gain actually delivered to the shader. A separate visual check caught an active probe override left over after a diagnostic capture. Study now resets it before the normal views.

**Windows result** — [Selected console output](Rendering/windows.txt) and [Windows review frames](Rendering/Windows.jpg). The hosted Windows Server 2022 job exported the unsigned x64 player, expanded it into a fresh directory, completed three seeded rounds, and launched the graphical player with ANGLE on the Microsoft Basic Render Driver, Direct3D 11. All 43 requested frames were produced. Input integration, 27 movement, 47 feedback, 21 career, 34 preview, 17,800 pose samples and 1,232 traversal checks passed. No discrete Windows GPU was available.

The supplied archive uses the Windows workflow's executable and PCK byte-for-byte. Its Docs folder and PLAY.txt include the subsequent evidence and instructions. The workflow SHA-256 in the console output identifies the original workflow ZIP. The expanded review package has its own checksum.

**Veteran capture** — [Match timeline](Rendering/veteran.txt). Seed 120, four per side, seven bots. At 30 seconds the score was Lake 16, Grove 9. The scripted player had 10 eliminations and two deaths. This is the opening segment of the match. The supplied H.264/AAC clip is 720 frames at 24 fps, 1280 × 720, captured using Godot's movie clock on Linux Compatibility. It includes game audio.
