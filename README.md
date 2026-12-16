# A Well Regulated Militia: Suburban Warfare

**Windows x64 preview 0.6.6** · Offline · Solo Free Roam and four-on-four matches

![After the Sirens menu at Mercer Bend](Docs/Captures/Main.jpg)

Select **Play → Start Match**. The first side to 40 wins, with a six-minute limit. You can choose Runner or Anchor, copy a preset to Custom and edit it under **Classes**. Esc pauses. See [PLAY.txt](PLAY.txt) for controls, installation, graphics and save recovery.

## New in 0.6.6

Try **Play → Free Roam**. Press **R** on the keyboard or **X** on the controller after using some ammo. A partial reload takes 2.20 seconds. At zero the same opening continues into a right-hand reach and visible bolt movement, with a separate sound on the return. The full animation takes 3.16 seconds. Both versions update the counter once, at the end.

The first-person model now has two fitted gloves, fuller sleeves, stitched cuffs and a wristwatch. The exchange uses curved hand paths synchronized with new stereo effects. **H** hides the HUD for a closer look.

![First-person reload in Free Roam](Docs/Captures/Release.jpg)

## Combat feedback

**Play → Start Match** lets you hear both teams across Mercer Bend. Stereo position, distance, walls and interiors shape the sound. Shot travel, drop and slowing now happen between frames. The game checks the full path at each physics step. Hit confirmation waits for contact.

**Settings → Combat feedback** controls kick, directional flinch, blood overlay and other players’ shot volume. Damage adds a red texture at the edges of the screen. It clears during health recovery. Characters react through the torso, head, eyelids and arms.

![Combat feedback settings](Docs/Captures/Feedback.jpg)

**V** or **D-pad right** changes the game firing mode. The HUD shows it in Free Roam too. The player and other characters share the same animation clock.

![Returning with a fresh magazine](Docs/Captures/Return.jpg)

**Classes** shows five match ratings. They determine damage, range, accuracy, mobility and fire rate. The exterior model has revised metal shading, a recessed front face, sharper sight details and a 4096 × 2048 procedural layer over the wood maps. These are game-specific visuals and fictional ratings.

![Class ratings and model](Docs/Captures/Classes.jpg)

## Movement and Free Roam

**Play → Free Roam** opens Mercer Bend without bots or a clock. Try the controls at your own pace. A small display tracks your current movement and speed. Press H to hide it. Esc opens camera settings and a position reset.

![Solo movement on Mercer Bend](Docs/Captures/FreeRoam.jpg)

Hold Shift to sprint, press Ctrl while running to slide, and pull back to brake. Steer during a slide or jump to leave it. Press Space while approaching a low planter to vault. On a gamepad use the left stick button, B and A. Footsteps and body movement follow actual travel, including when a wall stops you. Ground contact, acceleration and the direction of a turn affect how the body settles.

![Sliding through the neighborhood](Docs/Captures/Slide.jpg)

**Settings → Camera** controls head movement, sideways tilt, landing response, arm swing and the sprint field of view. Switch off head bob or hide the legs independently. Reduced Motion suppresses secondary camera movement and the sprint field change while keeping your individual choices. Camera orientation follows the latest look input even between physics steps.

![Camera preferences](Docs/Captures/Camera.jpg)

## Roster

Play → Roster lets you view the eight fitted characters and movement cycles. Drag to turn or tilt the model, then scroll to zoom. Use the right stick and triggers on a controller. The local first-person body shares the player character's rig and materials.

## Mercer Bend

Mercer Bend retains the single late-afternoon sky after rain. Shaded porches, interiors, the street, characters and first-person surfaces draw light from the same baked volume. Reduced Motion holds exposure steady and Reduce Flashes reduces bloom and light scatter. High and Epic add live reflections on wet roads, contact shading and light shafts.

![Sun across the street after rain](Docs/Captures/Sunbreak.jpg)

## Get the build

The player archive is named `SuburbanWarfare-Win64-v0.6.6.zip`. Extract the entire folder and launch `SuburbanWarfare.exe`. The adjacent PCK contains game code, resources and font data. Requires a Windows x64 PC with a compatible graphics driver for OpenGL or the included Direct3D translation layer. The game is unsigned. No editor, account, web browser or network required.

The [Windows desktop workflow](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/actions/workflows/desktop.yml?query=branch%3Abuild%2Fmercer-bend) stores the Windows ZIP and SHA-256 file in the SuburbanWarfare-Windows artifact on successful builds. The supplied ZIP can be checked from its containing directory with `Get-FileHash .\SuburbanWarfare-Win64-v0.6.6.zip -Algorithm SHA256`.

## Rendering

Settings shows the graphics device selected by the OS and driver, OpenGL version, display resolution and frame rate. Integrated Intel and detected software devices default to Low, others to Medium. Presets change shadow distance, multisampling, reflections, decoration and impact budgets. VSync and FPS limiting are independent. Fullscreen uses desktop resolution. A 12-second confirmation protects mode and resolution changes.

![A staged first-person encounter](Docs/Captures/Street.jpg)

## Build from source

This branch contains the Windows preview built with **Godot 4.7.2 stable, ed1daf0bf**, GDScript and the Compatibility renderer. All runtime assets are included. No art generation or download step is needed to run or export the game. The Unreal source on main is separate from this build.

Run from the repository root on Windows x64 using PowerShell 7, built-in curl and tar. The installer downloads and checks the official Godot editor and template archives. Only development requires downloads.

```powershell
$Engine = Join-Path $env:LOCALAPPDATA 'SW-Tools/Godot-4.7.2'
./Build/Install.ps1 -EngineRoot $Engine
./Build/Package.ps1 -EngineRoot $Engine -Configuration release
```

Build output goes in Artifacts/out. Use -Output for another location, -ProjectRoot for another checkout and -Configuration debug for a development export. Logs and temporary test installations stay outside the player archive. The Windows job adds -RenderTest to run the packaged ANGLE renderer in the extracted folder. Source changes are built on hosted Windows runners. A trusted v0.6.6 tag can publish a prerelease only if the checks succeed and the token has release permissions.

For local development open project.godot or run these commands with the 4.7.2 editor available as godot.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script Build/InputTests.gd
godot --headless --fixed-fps 60 --script Build/MotionTests.gd
godot --headless --fixed-fps 60 --script Build/FeedbackTests.gd
godot --headless --fixed-fps 60 -- --smoke
godot --headless --fixed-fps 60 -- --trials
godot -- --captures
```

The movement suite exercises the local motor, camera, visibility, clearance and menu transitions. The combat suite checks projectile timing and collisions, animation events, view settings, sound routing and reset behavior. The capture pass saves frames in the per-user game directory or the SW_CAPTURE_DIR directory. It uses a staged encounter and forces High. Test runs use dedicated preference files.

## Project guide

- [Verification and limits](Docs/Verification.md) covers results, tuning, target hardware and open checks.
- [Map plan](Docs/Mercer-Bend.svg) labels the three routes and major locations.
- [Asset register](Docs/Assets.md) includes third-party credits and redistribution details.
- [Representative captures](Docs/Captures) show the actual game on the Linux software renderer.
- Match.gd owns scoring and spawns. Competitor.gd shares actions between human input and AI. Rules.gd holds tuning. Options.gd manages local preferences. Main.gd coordinates the camera, menus and local loop.
- Locomotion.gd handles player movement and contacts at 60 Hz. FirstPerson.gd computes the camera, arm and local body poses and interpolates them for display.
- Bend.gd and Kit.gd build the environment and navigation. Cast.gd applies the individual outfits and face shapes. Rig.gd animates the skeleton and handles foot contact. Interface.gd and Sound.gd present the match.


## Optional art tools

The checked-in Art and Audio files are sufficient for Godot. To regenerate the character from the credited community assets, run Build/CharacterSource.py in an empty scratch directory and pass its Artwork directory to Build/Fit.py from the project root. Fit.py imports Build/Tailor.py. Run python3 Build/Badges.py from the project root to rebuild the name tapes. The source retrieval script downloads external asset packs. It is outside runtime and CI. Build/Branches.py, Build/Prop.py and Build/Score.py regenerate the foliage atlas, prop geometry and audio. Run Build/ActionAudio.py after Build/Score.py to regenerate the combat audio. Build/ReloadAudio.py can also regenerate the stereo reload clips on its own. These scripts use Python 3, NumPy, SciPy, Pillow and FFmpeg with libvorbis. See Docs/Assets.md for source details.

Build/Wagon.py generates the crossover. Build/Lettering.py uses fontTools and the bundled typeface to make the relief mask. To regenerate the surface maps, run `python3 Build/SurfaceSource.py` then `python3 Build/Materials.py Surfaces` with curl and ImageMagick available. The first command downloads the source maps into Surfaces. Only the optimized set under Art is needed in the game.

## Rebuilding indirect lighting

The checked-in `Art/Irradiance.png` is ready for gameplay and export. Rebuild it after changes to static geometry, light positions or architectural colors. With Godot 4.7.2, a C++17 compiler with OpenMP support, Python 3, NumPy, SciPy and Pillow on Linux, run the following from this branch.

```sh
GODOT=/absolute/path/to/godot sh Build/Bake.sh
```

Build/Survey.gd follows the deterministic map generation pass and emits simplified opaque surfaces, foliage, vehicles and light sources. Build/Bounce.cpp traces a 20 cm voxel grid, then samples 84 directions per probe at 40 cm intervals. The RGB channels represent diffuse sky and one approximate bounce. Alpha records visibility toward the sun. Build/PackLight.py denoises the result and tiles 32 height slices into one lossless atlas. Keep alpha-border repair, sRGB conversion, mipmaps and lossy compression disabled for this data texture. Changing the sun vector requires updating Game/Bend.gd, Game/SkyLight.gdshaderinc, Game/Grove.gdshader and the visibility march in Build/Bounce.cpp together.
