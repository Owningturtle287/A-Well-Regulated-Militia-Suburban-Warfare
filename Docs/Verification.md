# Mercer Bend 2.0 verification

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
| Props | The physical overlap pass identifies the exact shape in the engine. It checked glazing, rails, closed homes, porch supports, plinths, room objects, mail, bins, poles, cones, benches, plant beds, street posts, medians, fences, pools, vehicles, trees and the basketball post. This is a sample at each collider, not every possible impact direction. |
| Navigation | Every address was approached with the real controller from its front walk to the rear setback. Both flights passed repeated floor-to-floor paths with a fresh path query during traversal. Gates were crossed six successive times apiece. Closed centres are solid on the grid. Live opponent avoidance can still change a route. |
| Movement | Build/DistrictTests.gd returned 1,232 checks passed with zero failures. Seated props and rails deliberately block the capsule. The production controller dimensions and movement code are unchanged. |
| Existing suites | 56 input checks, 27 motion, 43 feedback, 21 career and 34 rifle checks passed. Input tests now read the new 1476 stair anchors and check the new atlas dimensions. Free Roam and the match/menu smoke sequence passed. |
| Windows export | The Windows Desktop release export produced a PE32+ x86-64 executable and adjacent PCK. Both are required. Three matches ran from the exported PCK using the matching Linux headless engine. |

## Packaged game simulation

Each run used the existing seeded test driver in place of human input. Early deaths are eliminations within three seconds of spawn. The high count in the first trial warrants attention when assessing spawn protection.

| Session | Lake | Grove | First contact | End | Early deaths |
| --- | ---: | ---: | ---: | ---: | ---: |
| Runner | 40 | 35 | 6.58 s | 103.12 s | 3 |
| Anchor | 40 | 36 | 6.18 s | 103.60 s | 0 |
| Custom | 40 | 33 | 6.45 s | 109.92 s | 1 |

## Visual assessment

The old rear picture no longer protrudes through the opening. In the matched kitchen and workbench shots, the visible inside faces have plaster or workshop finishes. Warm light falls across the street and windows show rooms behind them. The checker pass shows regular projected squares across the main flat surfaces. Corners, pitched roofs and close-up small props can show changes of density. The high-frequency detail is most visible on wood, plaster and brick. Some low-poly furniture, distant foliage and repeated private façades remain visibly stylised. The lighting is an approximation. These are visual judgments from sampled viewpoints.

## Platform and performance

Timing and platform validation are tracked separately from fixed-step play tests. No native Windows session or RTX 3060 was available locally. The attempted local Wine 10 prefix failed to initialise, so no Wine result is claimed. The Linux software renderer is unsuitable for certifying a desktop frame-rate target.
