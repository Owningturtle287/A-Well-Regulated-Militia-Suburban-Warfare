# Mercer Bend 2.0

[Access map](Mercer-Bend.svg) · [Matched pictures](Comparison.md) · [Validation](Verification.md) · [Credits](Assets.md)

## Explore the district

Choose **Play → Free Roam**. The start is outside the open workshop bay. Cross the curved road to 1476, go up the stairs on your right and look back across the landing. Return downstairs, leave through the kitchen and turn east toward the water tower. The signed end of Linden Court gives way to a pedestrian entrance to the library. Both greenways connect to the outside walks. Wren Lane leads to the south greenway and basketball court. Walks around the houses stay playable even where a front door is closed.

| Address | Use | Floors | What to look for |
| --- | --- | ---: | --- |
| 1472 | Green house | 2 | West stair, sitting room, east galley, upper bed and bath |
| 1473 | Lilac cottage | 1 | Offset hall, dining area, galley and a quiet rear bedroom |
| 1476 | Yellow house | 2 | Dual living room openings, prep island, east stair, upper bath and bedroom |
| 1477 | Blue workshop home | 1 | Raised rolling bay door, paint shelves, long bench and side living quarters |
| 1480 | Cedar studio | 1 | Open front room with a galley, separate bedroom and rear dining space |
| 22 | Public library | 1 | Open stacks, reading tables and doors on the north and south faces |

The other 18 private addresses are 1469, 1470, 1471, 1474, 1479, 1481, 1482, 1483, 11, 13, 16, 17, 18, 19, 20, 21, 24 and 26. Private homes use solid volumes and window dressings. An open home has no invisible door, no simulated lock and no swinging leaf in its passage. The six descriptions cover different portions of residential life. The smaller homes do not each contain every room in a full residential programme.

## Boundary survey

The reference at 548fc01 closed its outer fences on X = ±60 and Z = ±45 m. The new perimeter fence centrelines are at X = ±90 and Z = ±60 m. This measures the gross ground plan in both versions. Building footprints and obstacles lie inside these bounds. The capsule, walls and in-world cover reduce the area on which a player can stand.

| Perimeter | East to west | North to south | Enclosed area |
| --- | ---: | ---: | ---: |
| Reference | 120 m | 90 m | 10,800 m² |
| 2.0 | 180 m | 120 m | 21,600 m² |

The ratio is 2.00. This excludes upstairs space, the distant house silhouettes, the tower, perimeter planting and the extra ground under the horizon. In [Neighborhood.json](Neighborhood.json), positive Z points south. The two numbers in each anchor are X and Z on the front wall. The sign named inward turns lot depth into world Z. Each link stores the building or gate, X, Z, clear width, axis, floor elevation and use. Axis zero means travel north or south. The two stair records give X, bottom Z, landing Z, lot centre and house number. Exclusion rectangles store centre and full extents. The first point on each route is its initial position.

## Construction and collision

The authoring pass writes flat part records to Art/Bend.bin, with a little-endian byte count and zlib payload. Game/Bend.gd reads the same list for drawing, collision, navigation and Build/Survey.gd. Walls split at actual opening extents. Room plaster, exterior skin, sill, lintel, trim and glass are separate elements. Interior windows sit in real gaps. Closed glass blocks the capsule. The rear frame in 1476 was removed from the threshold, with a replacement artwork mounted on the cross wall. The compiler checks room props, including decorative components, against openings and wall spans.

| Visible feature | Contact and permitted intersections |
| --- | --- |
| Glazing and doors | A thin static pane occupies each glazed opening. The casing overlaps its own jamb. Thresholds and baseboards do not add extra colliders. |
| Stairs | Visible risers meet a smooth collision ramp. A hole in the upper slab, side walls, guards and two landings keep movement on the flight. The stairwell continues above the ramp. |
| Seating, tables, cabinets, shelves | Main silhouettes use simple boxes. Books, pulls, cutlery, vents, picture frames, rugs and lamp shades belong to their host. Small details are passable. |
| Mail, bins and signs | Rounded letterboxes use a post, body and conservative crown. Hinge, flag and plaque share their support. Bins and benches use a main volume. Cones have a foot and a narrow core. |
| Pool | A 3.65 m radius cylinder matches the side wall. Rail segments overlap at their joins. Thin rim and supports have no separate collision. No swimming simulation. |
| Garden and street | Tree trunks, poles, planters, fences and posts block movement. Leaves and soft planting can be brushed through. A planted median uses one box beneath the foliage. Cars use lower body and cabin volumes. Mirrors and wheels share those volumes. |
| Pavement | Narrow curb transitions, markings and grates ride over a continuous flat walking surface. These centimetre-scale details produce no controller steps. Gutter and sidewalk strips stop at the curved junction returns. |
| Private lots | The sealed building spans its footprint. Parapets, roof cheeks, gutters, downpipes and window casings dress the structural boundary. |

A half-metre ground grid covers the fenced neighbourhood. The second grid opens only inside the two upstairs envelopes. Both derive solids from the collision pass, with an additional 0.405 m clearance each side. The standing capsule radius is 0.335 m, with 1.81 m standing height and 1.14 m crouched height. Doorways are gaps between wall cells with explicit access markers. The planner forbids cutting diagonal corners, preserves turns and links the floors via stair landings. Match respawn pads and Free Roam arrival are part of the district data.

## Materials and light

The renderer remains Godot Compatibility. Static surfaces use projected world coordinates with a surface-relative tangent basis. The source colour texture supplies sRGB albedo. The linear data texture holds OpenGL normal X and Y and roughness. Metal hardware uses a separate material. Contact occlusion and the indirect field remain independent of colour. The sky contribution to glass and pool water is view dependent. High and Epic keep the existing reduced-resolution street reflection. Low uses a 2048 shadow atlas and shorter distance. Medium and higher keep 4096.

| Material | Source pixels | Effective base pixels per metre |
| --- | ---: | ---: |
| Plaster | 2048 | 999 |
| Painted lap finish | 2048 | 644 across, 958 vertically |
| Brick | 2048 | 759 |
| Deck floor | 2048 | 569 |
| Walk | 2048 | 585 |
| Lawn | 2048 | 554 |
| Timber | 2048 | 708–853 |
| Grain detail | 2048 | 1,463 |
| Roof | 2048 | 512 in projection |
| Asphalt | 2048 | 483 |

Values describe the dominant projected axes before mip selection. Smaller channels and repeated assets vary. The 2K tile sets come from the native sources listed in Assets.md. The project uses mipmaps, anisotropic filtering on these surfaces and desktop S3TC import for the common sets. No upscaled 4K sets were introduced. Details such as trim, rain grates, lettering and muntins primarily use mesh geometry and shared finishes.

The indirect field spans 192 × 128 m in 32 height slices. At 2.5 samples per metre each slice is 480 × 320, packed 8 × 4 into 3840 × 1280. The separate 1536 × 1024 contact mask keeps eight samples per metre. The 20 cm bake grid records opaque shapes and lamps. Transparent window glass and water are omitted from that occlusion pass. Real-time lamp range and fades supplement the baked field. A static approximation cannot fully remove light bleeding at thin partitions.

World statics use 24 m cells and material batches, interiors have a group per address and level, tree cards use 17 m cells and grass uses 12 m multimesh cells. Large interiors are grouped by floor. Detail batches retire at 43 m with a 5 m margin, grass at 32 m and distant tree cards at 125 m. These are distance cutoffs. There is no bespoke simplified mesh for every house.

## Rebuild and inspect

Use Godot 4.7.2 stable ed1daf0bf, Python 3, NumPy, SciPy, Pillow and an OpenMP C++17 compiler. Run in a throwaway checkout when trying earlier phases. Each generation replaces the compiled layout and inventory. The supplied project already contains the baked assets.

```sh
export GODOT=/absolute/path/to/godot
"$GODOT" --headless --import
python3 Build/Neighborhood.py gray
"$GODOT" --headless --fixed-fps 60 --script Build/DistrictTests.gd
python3 Build/Neighborhood.py slice
"$GODOT"
python3 Build/Neighborhood.py full
python3 Build/Atlas.py
sh Build/Bake.sh
"$GODOT" --headless --fixed-fps 60 --script Build/DistrictTests.gd
"$GODOT" --headless --fixed-fps 60 -- --trials
mkdir -p review
"$GODOT" --audio-driver Dummy --disable-vsync --script Build/WalkAudit.gd -- "$PWD/review" "$PWD/Build/Views.json"
"$GODOT" --fixed-fps 24 --write-movie "$PWD/walk.avi" --script Build/Walkthrough.gd
```

Set VIEWS_ONLY=1 to skip timing. Set DIAGNOSTICS=1 with the extra views to overlay the collision wires and show a 32-cell texture checker. These two passes are separate from the gameplay recording. The tour script replays movement and look commands in Free Roam from a single initial placement. It uses the normal physics ticks, lens, arms, HUD and sound. It needs a working display. The AV clip can be encoded with FFmpeg.

```sh
ffmpeg -i walk.avi -t 45 -c:v libx264 -crf 16 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart tour.mp4
```

For Windows x64 use PowerShell 7 from the root of the implementation branch. Build/Install.ps1 checks the pinned download hashes. The package script runs the integration tests and checks a fresh extraction. The RenderTest switch uses the ANGLE fallback. See PLAY.txt for runtime switches.

```powershell
./Build/Install.ps1
./Build/Package.ps1 -EngineRoot "$env:RUNNER_TEMP/godot" -RenderTest
```

Godot references include the [renderer guide](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [3D performance guide](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html) and [4.7 image importer](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_images.html).
