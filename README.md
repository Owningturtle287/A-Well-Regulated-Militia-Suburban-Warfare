# A Well Regulated Militia: Suburban Warfare

**Windows x64 preview 0.5.0** · Offline · One player and seven CPU competitors

![After the Sirens menu at Mercer Bend](Docs/Captures/Main.jpg)

Select **Play → Start Match**. The first side to 40 wins, with a six-minute limit. You can choose Runner or Anchor, copy a preset to Custom and edit it under **Classes**. Esc pauses. See [PLAY.txt](PLAY.txt) for controls, installation, graphics and save recovery.

## What's new in 0.5.0

Mercer Bend now has a single late-afternoon sky after rain. Warm light on the siding, cool shade, illuminated windows and reflections all follow the same sun. The lobby uses an in-engine preview and goes straight to match options. Existing v0.4.0 preferences keep their supported settings and discard the old lighting choice on save.

![Sun across the street after rain](Docs/Captures/Sunbreak.jpg)

The new indirect lighting bake samples the actual level layout. Shaded porches, interiors, the street, characters and first-person surfaces all draw light from a shared volume. Exposure adapts as you enter and leave buildings. **Reduced Motion** holds exposure steady. **Reduce Flashes** reduces bloom and light scatter.

![Workshop lighting](Docs/Captures/Workshop.jpg)

High and Epic use a reflected camera for wet roads, screen-space ambient occlusion and light shafts. Low and Medium retain the same atmosphere, shadows and color balance with cheaper reflections and shading.

![Kitchen in the yellow house](Docs/Captures/Kitchen.jpg)

## Get the build

The player archive is named `SuburbanWarfare-Win64-v0.5.0.zip`. Extract the entire folder and launch `SuburbanWarfare.exe`. The adjacent PCK contains game code, resources and font data. Requires a Windows x64 PC with a compatible graphics driver for OpenGL or the included Direct3D translation layer. The game is unsigned. No editor, account, web browser or network required.

The [Windows desktop workflow](https://github.com/Owningturtle287/A-Well-Regulated-Militia-Suburban-Warfare/actions/workflows/desktop.yml?query=branch%3Abuild%2Fmercer-bend) stores the Windows ZIP and SHA-256 file in the SuburbanWarfare-Windows artifact on successful builds. The supplied ZIP can be checked from its containing directory with `Get-FileHash .\SuburbanWarfare-Win64-v0.5.0.zip -Algorithm SHA256`.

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

Build output goes in Artifacts/out. Use -Output for another location, -ProjectRoot for another checkout and -Configuration debug for a development export. Logs and temporary test installations stay outside the player archive. The Windows job adds -RenderTest to run the packaged ANGLE renderer in the extracted folder. Source changes are built on hosted Windows runners. A trusted v0.5.0 tag can publish a prerelease only if the checks succeed and the token has release permissions.

For local development open project.godot or run these commands with the 4.7.2 editor available as godot.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script Build/InputTests.gd
godot --headless --fixed-fps 60 -- --smoke
godot --headless --fixed-fps 60 -- --trials
godot -- --captures
```

The capture pass saves frames in the per-user game directory or the SW_CAPTURE_DIR directory. It uses a staged encounter and forces High. Test runs use dedicated preference files.

## Project guide

- [Verification and limits](Docs/Verification.md) covers results, tuning, target hardware and open checks.
- [Map plan](Docs/Mercer-Bend.svg) labels the three routes and major locations.
- [Asset register](Docs/Assets.md) includes third-party credits and redistribution details.
- [Representative captures](Docs/Captures) show the actual game on the Linux software renderer.
- Match.gd owns scoring and spawns. Competitor.gd shares actions between human input and AI. Rules.gd holds tuning. Options.gd manages local preferences. Main.gd controls the camera, menus and local loop.
- Bend.gd and Kit.gd build the environment and navigation. Rig.gd poses the characters. Interface.gd and Sound.gd present the match.


## Optional art tools

The checked-in Art and Audio files are sufficient for Godot. To regenerate the character from the credited community assets, run Build/CharacterSource.py in an empty scratch directory and pass its Artwork directory to Build/Fit.py from the project root. The source retrieval script downloads external asset packs. It is outside runtime and CI. Build/Branches.py, Build/Prop.py and Build/Score.py regenerate the foliage atlas, prop geometry and audio. These scripts use Python 3, NumPy, SciPy, Pillow and FFmpeg with libvorbis. See Docs/Assets.md for source details.

Build/Wagon.py generates the crossover. Build/Lettering.py uses fontTools and the bundled typeface to make the relief mask. To regenerate the surface maps, run `python3 Build/SurfaceSource.py` then `python3 Build/Materials.py Surfaces` with curl and ImageMagick available. The first command downloads the source maps into Surfaces. Only the optimized set under Art is needed in the game.

## Rebuilding indirect lighting

The checked-in `Art/Irradiance.png` is ready for gameplay and export. Rebuild it after changes to static geometry, light positions or architectural colors. With Godot 4.7.2, a C++17 compiler with OpenMP support, Python 3, NumPy, SciPy and Pillow on Linux, run the following from this branch.

```sh
GODOT=/absolute/path/to/godot sh Build/Bake.sh
```

Build/Survey.gd follows the deterministic map generation pass and emits simplified opaque surfaces, foliage, vehicles and light sources. Build/Bounce.cpp traces a 20 cm voxel grid, then samples 84 directions per probe at 40 cm intervals. The RGB channels represent diffuse sky and one approximate bounce. Alpha records visibility toward the sun. Build/PackLight.py denoises the result and tiles 32 height slices into one lossless atlas. Keep alpha-border repair, sRGB conversion, mipmaps and lossy compression disabled for this data texture. Changing the sun vector requires updating Game/Bend.gd, Game/SkyLight.gdshaderinc, Game/Grove.gdshader and the visibility march in Build/Bounce.cpp together.
