# A Well Regulated Militia: Suburban Warfare

**Windows x64 preview 0.15.0** · Offline · Solo Free Roam and four-on-four matches

![After the Sirens menu at Mercer Bend](Docs/Captures/Main.jpg)

Select **Play → Start Match**. The first side to 40 wins, with a six-minute limit. You can choose Runner or Anchor, copy a preset to Custom and edit it under **Classes**. Esc pauses. See [PLAY.txt](PLAY.txt) for controls, installation, graphics and save recovery.

## Civilian update in 0.15.0

The default character wears a rolled ivory Oxford, charcoal denim and a brown leather watch. Open **Roster** for a relaxed view, then select a movement to see the carry pose. **Career** keeps all five outfit and wristwear IDs. The second outfit now uses a blue work shirt. Bots, replay and first person share each character’s skin and clothing palette.

[Civilian rig, matched frames, test results and known limitations](Docs/Civilian.md) · [Roster](Docs/Civilian/Showroom.jpg) · [Reload at quarter speed](Docs/Civilian/After/Reload.mp4)

## Gameplay in 0.14.0

[Gameplay polish and test results](Docs/Polish.md)

Keep aiming through a reload. Tap C to toggle crouch, tap twice for prone or use it during a sprint to slide. Double-tap jump near an open or shattered window. Press jump to skip the first-person replay. The respawn timer keeps running during playback.

### Previous tuning

The first-person kick follows Version 11 again. Vertical aim travel is half the 0.12.0 value. C replaces Ctrl for stance, and the Smoke Bomb reaches about three times farther. Hit cues have their own sound channel. Bots share delayed reports, choose separate routes and can lose track of you.

[Changes, tuning, observer controls and measured results](Docs/Tuning.md) · [Paired matches](Docs/Tuning/League.txt) · [Test logs](Docs/Tuning/Checks.txt)

The minimap follows your position and facing. Try a sprint reload, double tap C to go prone, or double tap Space at the rim of either pool to climb in or out. Tap G for the pocket knife. In **Classes**, select Smoke Bomb and Salvager. Hold Q to prepare the canister and release to throw. Choose a color for each class.

[Gameplay notes and verification](Docs/Gameplay.md) covers shared recoil, bone hit regions, room audio, glass, smoke timing, input changes and known limitations. The screenshots in earlier sections document their original versions.

## Rendering and arm animation in 0.11.0

Walk from Mercer Drive into the kitchen at 1476, look up at the bench lights in 1477, then try an inspection and a reload in Free Roam. The new bake respects wall boundaries. The road separates rain-darkened asphalt from standing water. Both hands follow the displayed prop between physics ticks, with elbow, wrist and finger motion driven by the same pose.

[Render settings, rig tests and remaining limits](Docs/Rendering.md) · [Street pan](Docs/Rendering/pan.mp4) · [Hand sequence](Docs/Rendering/motion.mp4)

![Workshop before on the left and after on the right](Docs/Rendering/Workshop.jpg)

## Mercer Bend 2.0

The neighbourhood now covers 180 × 120 m. Start in **Play → Free Roam**, cross Mercer Drive to the yellow house at 1476 and take the stairs on the right. Leave by the kitchen. Follow Linden Court north to the library under the water tower. The paths behind the houses lead west to the second pool and south to Wren Court.

![Mercer Drive after rain](Docs/District/Street.jpg)

[Address and access map](Docs/Mercer-Bend.svg) · [Tour, regeneration and test guide](Docs/District.md) · [Comparison gallery](Docs/Comparison.md)

Earlier gameplay and character illustrations in Docs/Captures were recorded on the preceding map. Current map comparisons live in Docs/District.

## Previous changes in 0.9.1

![Curved charging handle and stock relief](Docs/Captures/Port.jpg)

The 10/22 has a curved charging handle, a stepped ejection port and a bevel in the wood under the receiver. Each shot throws a hollow brass case from the open port. The cases spin, bounce off scenery and settle on the ground. The top rail and 25-round BX-25 carry over from 0.9.0.

In **Play → Classes**, press **R** or controller **X** to preview the reload at any viewing angle. In **Free Roam**, press **I** or controller **Y** for the in-hand view. See [carbine artwork and scale](Docs/Carbine.md) for the reference mapping, an estimate of magazine size and instructions for recording the demo.

## Previous changes in 0.8.0

This update combines the audio and progression milestones. The new **Career** page tracks completed rounds, wins, kills, assists and longest streak. All seven ranks and six unlocks are local. Switch sleeves and wristwear here, then try them in Free Roam. Gear is cosmetic.

![Career and wardrobe](Docs/Captures/Career.jpg)

**Settings → Audio → Radio voices** adjusts Marshal and Vale independently of the effects mix. Eighteen AI-voiced radio cues cover lead changes, score, time, respawns, equipment and results. Six stereo reports alternate for the player. Other players use a separate spatial mix with travel delay, occlusion and room reflections.

**Classes** lets you zoom in and preview the animated selector using the fire mode binding or controller Y. The stock samples wood from the supplied photograph. In a match the faster Auto cadence has lighter hand and camera movement. Short lanes show much less projectile fall.

![Studio detail](Docs/Captures/Materials.jpg)

**R** or **X** triggers a two-handed exchange. Only an empty reload includes the final handle pull and its audio cues. The default outfit uses the character's own hand mesh with fuller bare forearms, rolled cuffs and a wristwatch. The former glove slot now selects a blue Oxford with bare hands.

![First-person reload in Free Roam](Docs/Captures/Release.jpg)

## Combat feedback

**Play → Start Match** lets you hear both teams across Mercer Bend. Stereo position, distance, walls and interiors shape the sound. Shot travel, drop and slowing now happen between frames. The game checks the full path at each physics step. Hit confirmation waits for contact.

**Settings → Combat feedback** controls kick, directional flinch, blood overlay and other players’ shot volume. Damage adds a red texture at the edges of the screen. It clears during health recovery. Characters react through the torso, head, eyelids and arms.

![Combat feedback settings](Docs/Captures/Feedback.jpg)

**V** or **D-pad right** changes the game firing mode. The HUD shows it in Free Roam too. The player and other characters share the same animation clock.

![Returning with a fresh magazine](Docs/Captures/Return.jpg)

**Classes** shows five match ratings. Damage summarizes the hit-zone table. The other ratings tune range, accuracy, mobility and fire rate. The exterior model has revised metal shading, a recessed front face, sharper sight details and a 4096 × 2048 procedural layer over the wood maps. These are game-specific visuals and fictional ratings.

![Class ratings and model](Docs/Captures/Classes.jpg)

## Movement and Free Roam

**Play → Free Roam** opens Mercer Bend without bots or a clock. Try the controls at your own pace. A small display tracks your current movement and speed. Press H to hide it. Esc opens camera settings and a position reset.

![Solo movement on Mercer Bend](Docs/Captures/FreeRoam.jpg)

Hold Shift to sprint, press C while running to slide, and pull back to brake. Steer during a slide or jump to leave it. Double tap Space while approaching a low planter to climb. On a gamepad use the left stick button, B and A. Footsteps and body movement follow actual travel, including when a wall stops you. Ground contact, acceleration and the direction of a turn affect how the body settles.

![Sliding through the neighborhood](Docs/Captures/Slide.jpg)

**Settings → Camera** controls head movement, sideways tilt, landing response, arm swing and the sprint field of view. Switch off head bob or hide the legs independently. Reduced Motion suppresses secondary camera movement and the sprint field change while keeping your individual choices. Camera orientation follows the latest look input even between physics steps.

![Camera preferences](Docs/Captures/Camera.jpg)

## Roster

Play → Roster lets you view the eight fitted characters and movement cycles. Drag to turn or tilt the model, then scroll to zoom. Use the right stick and triggers on a controller. The local first-person body shares the player character's rig and materials.

## Mercer Bend

Mercer Bend retains the single late-afternoon sky after rain. Shaded porches, interiors, the street, characters and first-person surfaces draw light from the same baked volume. Reduced Motion holds exposure steady and Reduce Flashes reduces bloom and light scatter. High and Epic add live reflections on wet roads, contact shading and light shafts.

![Low sun before and after the wet road pass](Docs/Rendering/Sun.jpg)

## Get the build

The player archive is named `SuburbanWarfare-Win64-v0.15.0.zip`. Extract the entire folder and launch `SuburbanWarfare.exe`. The adjacent PCK contains game code, resources and font data. Requires a Windows x64 PC with a compatible graphics driver for OpenGL or the included Direct3D translation layer. The game is unsigned. No editor, account, web browser or network required.

The [Windows desktop workflow](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/actions/workflows/desktop.yml?query=branch%3Afeature%2Fmercer-polish) stores the Windows ZIP and SHA-256 file in the SuburbanWarfare-Windows artifact on successful builds. The supplied ZIP can be checked from its containing directory with `Get-FileHash .\SuburbanWarfare-Win64-v0.15.0.zip -Algorithm SHA256`.

## Rendering

Settings shows the graphics device selected by the OS and driver, OpenGL version, display resolution and frame rate. Integrated Intel and detected software devices default to Low, others to Medium. Presets change shadow distance, multisampling, reflections, decoration and impact budgets. VSync and FPS limiting are independent. Fullscreen uses desktop resolution. A 12-second confirmation protects mode and resolution changes.

![1476 kitchen before and after](Docs/Rendering/Kitchen.jpg)

## Build from source

This branch contains the Windows preview built with **Godot 4.7.2 stable, ed1daf0bf**, GDScript and the Compatibility renderer. All runtime assets are included. No art generation or download step is needed to run or export the game. The Unreal source on main is separate from this build.

Run from the repository root on Windows x64 using PowerShell 7, built-in curl and tar. The installer downloads and checks the official Godot editor and template archives. Only development requires downloads.

```powershell
$Engine = Join-Path $env:LOCALAPPDATA 'SW-Tools/Godot-4.7.2'
./Build/Install.ps1 -EngineRoot $Engine
./Build/Package.ps1 -EngineRoot $Engine -Configuration release
```

Build output goes in Artifacts/out. Use -Output for another location, -ProjectRoot for another checkout and -Configuration debug for a development export. Logs and temporary test installations stay outside the player archive. The Windows job adds -RenderTest to run the packaged ANGLE renderer in the extracted folder. Source changes are built on hosted Windows runners. Branch builds produce workflow artifacts. Publishing a release is a separate step.

For local development open project.godot or run these commands with the 4.7.2 editor available as godot.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script Build/GameplayTests.gd
godot --headless --fixed-fps 60 --script Build/DistrictTests.gd
godot --headless --fixed-fps 60 --script Build/InputTests.gd
godot --headless --fixed-fps 60 --script Build/MotionTests.gd
godot --headless --fixed-fps 60 --script Build/FeedbackTests.gd
godot --headless --fixed-fps 60 --script Build/ViewTests.gd
godot --headless --fixed-fps 60 --script Build/CareerTests.gd
godot --headless --fixed-fps 60 --script Build/RifleTests.gd
godot --headless --fixed-fps 60 -- --smoke
godot --headless --fixed-fps 60 -- --trials
godot -- --captures
```

The movement suite exercises the local motor, camera, visibility, clearance and menu transitions. The combat suite checks projectile timing and collisions, animation events, view settings, sound routing and reset behavior. The career suite checks persistence, rewards, audio arbitration, visible selector motion and path curvature. The capture pass saves frames in the per-user game directory or the SW_CAPTURE_DIR directory. It uses a staged encounter and forces High. Test runs use dedicated preference files.

## Project guide

- [Verification and limits](Docs/Verification.md) covers results, tuning, target hardware and open checks.
- [Map plan](Docs/Mercer-Bend.svg) shows the boundary, access points, storeys and test routes.
- [Asset register](Docs/Assets.md) includes third-party credits and redistribution details.
- [Representative captures](Docs/Captures) show the actual game on the Linux software renderer.
- Match.gd owns scoring and spawns. Competitor.gd shares actions between human input and AI. Rules.gd holds tuning. Options.gd manages local preferences. Main.gd coordinates the camera, menus and local loop.
- Locomotion.gd handles player movement and contacts at 60 Hz. FirstPerson.gd computes the camera, arm and local body poses and interpolates them for display.
- Bend.gd and Kit.gd build the environment and navigation. Cast.gd applies the individual outfits and face shapes. Rig.gd animates the skeleton and handles foot contact. Interface.gd and Sound.gd present the match.


## Optional art tools

The checked-in Art and Audio files are sufficient for Godot. Rebuilding Classic.bin also requires embreex for the occlusion bake. To regenerate the character from the credited community assets, run Build/CharacterSource.py in an empty scratch directory and pass its Artwork directory to Build/Fit.py from the project root. Fit.py and Palms.py share Anatomy.py. Run Build/Palms.py with the same argument for the first-person skin mesh. FieldMix.py generates the new effects. The complete encoded radio bank ships with the project, while the optional voice processing step expects the original uncut performances. Run python3 Build/Badges.py from the project root to rebuild the name tapes. The source retrieval script downloads external asset packs. It is outside runtime and CI. Build/Branches.py, Build/Prop.py and Build/Score.py regenerate the foliage atlas, prop geometry and audio. Run Build/ActionAudio.py after Build/Score.py to regenerate the combat audio. Build/ReloadAudio.py can also regenerate the stereo reload clips on its own. These scripts use Python 3, NumPy, SciPy, Pillow and FFmpeg with libvorbis. See Docs/Assets.md for source details.

Build/Wagon.py generates the crossover. Build/Lettering.py uses fontTools and the bundled typeface to make the relief mask. To regenerate the surface maps, run `python3 Build/SurfaceSource.py` then `python3 Build/Materials.py Surfaces` with curl and ImageMagick available. The first command downloads the source maps into Surfaces. Only the optimized set under Art is needed in the game.

## Regenerating the map

The shipped data is ready to run. To edit the district, change Build/Neighborhood.py and follow [the regeneration steps](Docs/District.md). Build/Atlas.py reads the same compiled layout used by the game.

## Rebuilding indirect lighting

The checked-in `Art/Irradiance.png` is ready for gameplay and export. Rebuild it after changes to static geometry, light positions or architectural colors. With Godot 4.7.2, a C++17 compiler with OpenMP support, Python 3, NumPy, SciPy and Pillow on Linux, run the following from this branch.

```sh
GODOT=/absolute/path/to/godot sh Build/Bake.sh
```

Build/Survey.gd follows the deterministic map generation pass and emits simplified opaque surfaces, foliage, vehicles and light sources. Build/Bounce.cpp traces a 20 cm voxel grid, then samples 144 directions per probe at 40 cm intervals. The RGB channels represent diffuse sky and two approximate bounces, including a 38-direction secondary pass. Alpha records visibility toward the sun. Build/PackLight.py filters between connected cells and tiles 32 height slices into one lossless atlas. Keep alpha-border repair, sRGB conversion, mipmaps and lossy compression disabled for this data texture. Changing the sun vector requires updating Game/Bend.gd, Game/SkyLight.gdshaderinc, Game/Grove.gdshader and the visibility march in Build/Bounce.cpp together.
