# Mercer Bend 2.0 verification

[Current rendering and animation checks for 0.11.0](Rendering.md) cover the new build. The map report below describes the 0.10.0 layout milestone.

The implementation starts at 548fc01916b8d9d1f05a1d6529601ffeed375c88 on build/mercer-bend. The Unreal project is separate. [Map and inventory](District.md) · [Overhead](Mercer-Bend.svg) · [Review gallery](Comparison.md) · [Earlier build](Verification-0.9.1.md).

## What ran

Godot 4.7.2 stable ed1daf0bf, Compatibility, 60 Hz physics. The original build was loaded before changing the map. The sequence was full blockout, furnished 1476 and street, full furnishing and collision, separate navigation layers, rebake, regression and export. The graybox passed 581 checks after correcting two interior test turns, a fence across the west walk and shallow rear gates. The full pass detected a car in the Wren test line, a planter at a gate and a bin too close to a pool approach. Those placements were corrected. The image pass then found an ordering error in the pool dress pass and a sign crossing a library jamb. The corrected pool has a rail, liner and water. The sign sits on the solid wall between the entrance and window. The overlay and checker frames are available separately from the normal views.

| Check | Evidence and result |
| --- | --- |
| Area and count | Two measured fence rectangles give 2.00× the ground area. There are 24 distinct addresses, five open houses and one open library. Two houses connect to upper floors. |
| Old 01/02 and 05/06 roof conflicts | The old lot list is retired. The compiler rejects overlapping conservative overhang envelopes or lots outside the fence. Each new lot passed. |
| Rear doorway and all opening clearances | 40 marked connections, including eight gates. Standing and crouching in both directions at centre and two offsets give 480 motor traversals. The opening checks also cover independent render-only room props. |
| Interiors and glass | Wall cuts, plaster and exterior skin are separate. The upper glass in the inner partition has a true aperture and the old end overlays have been removed. All 109 physical panes appeared in the capsule overlap checks, including upper floors. |
| Furniture | A compiler pass checked 4,557 room parts against openings and structural finishes. It allows shallow mounting contact under 4 cm at wall surfaces. It does not prove every decorative pair is disjoint. |
| Pool shape | Both pools passed 16 radial contacts each and four diagonal corner passes each. See the [debug shape](District/Checks/Pool-Collision.jpg). |
| Streets and fences | Both junctions have separate returns. Raised edges stop at the mouths. The signed end bars leave room on foot. Both east and west links and both greenways passed the route test. |
| Props | The physical overlap pass identifies the exact shape in the engine. It checked glazing, rails, closed homes, porch supports, plinths, room objects, mail, bins, poles, cones, benches, plant beds, street posts, medians, fences, pools, vehicles, trees and the basketball post. This is a contact sample for each included collider. It cannot cover every possible impact direction. |
| Navigation | Every address was approached with the real controller from its front walk to the rear setback. Both flights passed repeated floor-to-floor paths with a fresh path query during traversal. Gates were crossed six successive times apiece. Closed centres are solid on the grid. Live opponent avoidance can still change a route. |
| Movement | Build/DistrictTests.gd returned 1,232 checks passed with zero failures. Seated props and rails deliberately block the capsule. The production controller dimensions and movement code are unchanged. |
| Existing suites | 56 input checks, 27 motion, 43 feedback, 21 career and 34 rifle checks passed. Input tests now read the new 1476 stair anchors and check the new atlas dimensions. Free Roam and the match/menu smoke sequence passed. |
| Windows export | The Windows Desktop release export produced a PE32+ x86-64 executable and adjacent PCK. Both are required. Three matches ran from the exported PCK using the matching Linux headless engine. |

## Packaged game simulation

Each run used the existing seeded test driver in place of human input. Early deaths are eliminations within three seconds of spawn. The following results use the Linux cross-export and a matching Linux headless runner. See the next table for the Windows binaries in the player ZIP.

| Session | Lake | Grove | First contact | End | Early deaths |
| --- | ---: | ---: | ---: | ---: | ---: |
| Runner | 40 | 35 | 6.58 s | 103.12 s | 3 |
| Anchor | 40 | 36 | 6.18 s | 103.60 s | 0 |
| Custom | 40 | 33 | 6.45 s | 109.92 s | 1 |

## Visual assessment

The old rear picture no longer protrudes through the opening. In the matched kitchen and workbench shots, the visible inside faces have plaster or workshop finishes. Warm light falls across the street and windows show rooms behind them. The checker pass shows regular projected squares across the main flat surfaces. Corners, pitched roofs and close-up small props can show changes of density. The high-frequency detail is most visible on wood, plaster and brick. Some low-poly furniture, distant foliage and repeated private façades remain visibly stylised. The lighting is an approximation. These are visual judgments from sampled viewpoints.

## Windows x64

The [Windows Server 2022 job](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/actions/runs/50365481524) passed on game commit 93b5783. It installed the pinned editor and templates, ran all suites, exported, unpacked the ZIP, and ran the packaged EXE with the headless trial driver. The graphical pass launched the same executable with the ANGLE Direct3D 11 fallback on Microsoft Basic Render Driver. All 44 capture calls finished. See the Windows [Free Roam](District/Windows/FreeRoam.png), [match](District/Windows/Street.png), [settings](District/Windows/Settings.png), [workshop](District/Windows/Workshop.png), [upstairs](District/Windows/Landing.png) and [library](District/Windows/Library.png) frames at 1024 × 720.

| Windows session | Lake | Grove | First contact | End | Early deaths |
| --- | ---: | ---: | ---: | ---: | ---: |
| Runner | 35 | 40 | 6.58 s | 111.75 s | 2 |
| Anchor | 40 | 34 | 6.18 s | 106.22 s | 1 |
| Custom | 40 | 33 | 6.45 s | 114.93 s | 2 |

The local environment was Linux. A local Wine prefix would not initialise. The separate Windows runner is the basis for the Windows result. No physical gaming PC, RTX 3060 or native Windows OpenGL driver was tested. The distribution uses the exact EXE and PCK downloaded from the Windows job. Only the documentation and evidence were refreshed when packaging. The SHA-256 of the original CI archive matched a5df5f1417b377bd45c1e5c7a73ed34bc5281805653e0f9328320fe23f1ad704. The refreshed archive has its own checksum.

| Packaged file | SHA-256 |
| --- | --- |
| SuburbanWarfare.exe | d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562 |
| SuburbanWarfare.pck | a5a50de270325658d201ad5bd60da4be8fbe49c6296ec83f39db545c0f77b3df |

## Frame samples

Device reported by the renderer was Mesa llvmpipe, LLVM 19.1.7, 256 bits, OpenGL 4.5 core profile, Mesa 25.0.7 on Linux. The desktop path used a virtual X display. No discrete GPU was present. These are CPU software rendering timings and engine memory estimates. They do not establish hardware VRAM use or a 60 FPS result.

Each preset ran at native 1920 × 1080 with 100% rendering scale, no VSync, no frame limit and no movie writer or fixed FPS. The audit used a 59° vertical field of view. Each of three locations supplied four timed frames after two settling frames. Each timed step moved 9 cm along X with a fixed look target. The reported values are medians over 12 samples per preset, with the interpolated 95th percentile of elapsed time between completed frames. No screenshot writes fall inside the timed intervals. The before and after passes ran separately from the walkthrough render. For this small sample on shared virtual hardware, CPU scheduling can materially affect frame times.

| Map | Preset | Median ms | P95 ms | Draw calls | Textures MiB | Video MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Reference | Medium | 6,545.8 | 7,143.0 | 467 | 374.4 | 444.6 |
| Reference | High | 6,920.9 | 7,387.5 | 993 | 407.6 | 477.8 |
| Mercer Bend 2.0 | Medium | 4,412.6 | 5,088.8 | 669 | 342.2 | 432.9 |
| Mercer Bend 2.0 | High | 4,696.9 | 6,012.7 | 1435 | 375.5 | 466.1 |

[Raw observations](District/Performance/samples.csv) · [Paired 1080p frames](District/Performance). The Street, Kitchen and South references use the same baseline cameras in Build/WalkAudit.gd. The reference frames are labelled old. The implementation frames are labelled new.

## Interpretation and remaining checks

The after frames show the rail, door surrounds and road returns at both settings. High adds the reflected street scene. Draw calls increased by about 43% on Medium and 45% on High. The measured texture allocation fell by roughly 32 MiB at either setting. Software frame times in this run were lower on the new level. The short sample, shared host, shader caching and different scene content prevent a general speedup claim.

| Priority | Location and reproduction | Status |
| --- | --- | --- |
| High | Run the 1080p Street, Kitchen and South loop on a Ryzen 5 5600 and RTX 3060, then sprint from 1472 to the library during a match. | Target of 16.7 ms unverified. The available software devices are far below real-time speed. Check stutter during the first traversal and translucent overdraw near the library. |
| Medium | On High, pan across the curb toward the sun at Linden Court, then pass the hedges at 1476. | Bright specular detail and fine vegetation warrant temporal checks on a real GPU. High uses more submissions for the reflection pass. Distance cuts can reveal small detail changes. |
| Medium | Follow a group through the workshop rear exit and up the stairs during a contested match. | Repeated solo crossings passed and all automated matches ended at 40. The tests do not guarantee crowd behaviour in every encounter. Some deaths within three seconds of respawn persisted. |
| Medium | Look from the library entrance at the books, then walk close to kitchen fixtures and the rear wall of the private houses. | The furniture and planting retain simplified silhouettes. Some façades repeat. A dedicated trim atlas, unique mesh LOD chains and a full close-up art pass remain opportunities. |
| Low | Compare the rim against the contact view at the north pool, then walk past mailbox hinges and the porch trim. | Millimetre-scale details share their supporting volume. The player can approach the rim, but there is no water entry. The debug overlay is enlarged by 1.3% to stay visible. |
| Low | Check all window reveals in motion, the private side yards and the exposure change under the library canopy. | Sampled visually and with automated probes. There was no exhaustive manual inspection from every angle, no per-pixel light-leak test and no certification of every non-structural mesh pair. |

## Continuous tour

The accompanying 45-second MP4 is a continuous, scripted Free Roam run, with ordinary movement, head motion, HUD, footsteps and ambience. It begins on the western extension, passes through 1472 and the north pool lane, crosses 1476, looks over Mercer Drive toward the blue workshop, then follows Linden Court into the library. No camera teleports or capture-only scenery are used. The clip was rendered with the Linux Compatibility player at 1280 × 720 on Low, using a 24 FPS movie clock. The movie clock cannot measure live frame rate. The separate Windows frame captures document the packaged game on the Windows runner.
