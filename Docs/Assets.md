# Asset register

| Item | Creator and source | Rights and credit |
| --- | --- | --- |
| Mercer Bend, HUD, lighting, animation, sound code and insignia | Created for this project | Project source and generated assets. |
| Title portrait and garage | Original AI-generated key artwork for the fictional setting | Packaged as Art/AfterRain.jpg. This illustration appears behind the live menu. |
| Human mesh, morphs, skeleton and skin weights | MakeHuman Community, MPFB2 base mesh and targets, MakeHuman default rig | CC0 asset data. Fitted and reduced to 16 joints by Build/Fit.py. |
| Facial textures, eyes, hair and brows | MakeHuman system assets, including Data Collection AB, Joel Palmius and Jonas Hauquier | CC0. The game uses two adult facial maps with additional shading. |
| Clothing | Fisherman sweater, short gloves and ankle boots by MRT from the Toigo packs, cargo pants by Cortu Johnstone | CC0 from the MakeHuman community asset packs. Includes game-size diffuse and normal textures. |
| Headgear, headset, vest, badges and first-person view | Custom geometry and fitted derivatives in Build/Fit.py | Based on the credited clothed figure. The unprocessed source packs are excluded from the game. |
| 10/22 visual prop | Modeled for the game from the user's reference photographs in Build/Prop.py | Custom render mesh and shader. Brand names describe the requested appearance. The reference photographs are not bundled. No endorsement, manufacturer CAD, instrument recordings or 3D scans are implied. |
| Irradiance.png | Generated from the Mercer Bend layout by Build/Survey.gd, Build/Bounce.cpp and Build/PackLight.py | Original diffuse lighting and directional visibility field. |
| Cars, foliage, grass and material shaders | Build/Wagon.py, Build/Branches.py and Game | Original geometry and procedural details. |
| Surface textures and sky | Poly Haven contributors, see inventory below | CC0 asset files. Material channels have been resized and repacked for the game. |
| Map preview and screenshots | In-engine captures | The lobby shows the same late-afternoon setting as the match. |
| After the Sirens, weather, footsteps and impact cues | Original synthesis in Build/Score.py and Game/Sound.gd | Original 80-second stereo loop and effects. No commercial music or third-party samples. |
| Display.ttf | Barlow Condensed Bold by the Barlow Project Authors, Jeremy Tribby and contributors. https://github.com/jpt/barlow | SIL OFL 1.1. Unmodified font, redistributable with the included Barlow-LICENSE.txt. |
| Godot runtime and built-in theme font | Godot Engine contributors, Juan Linietsky and Ariel Manzur. https://github.com/godotengine/godot/tree/4.7.2-stable | MIT engine. Third-party components have their own licenses. See Godot-LICENSE.txt and Godot-COPYRIGHT.txt. Official runtime in Windows archive only. |
| Built-in ANGLE translation layer | Official Godot Windows export templates. The ANGLE Project Authors. | Bundled for Direct3D fallback. See ANGLE-LICENSE.txt and engine notices. |

## Source records

- [MakeHuman asset packs](https://static.makehumancommunity.org/assets/assetpacks/) and [system assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html)
- [MPFB2 asset snapshot](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data)
- [MakeHuman rig data](https://github.com/makehumancommunity/makehuman/tree/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/rigs)
- [CC0 1.0 public domain dedication](https://creativecommons.org/publicdomain/zero/1.0/)

The credits apply to character asset data. The game does not bundle the MakeHuman or MPFB application code. The source branch includes the optional art conversion scripts and the game-ready files.

## Poly Haven surfaces and lighting

The following are [CC0 assets](https://polyhaven.com/license). Build/SurfaceSource.py records the download paths. Build/Materials.py packs OpenGL normal X and Y and roughness into the three channels of each NR texture.

- Bark · [bark_brown_02](https://polyhaven.com/a/bark_brown_02)
- Brick · [brick_wall_04](https://polyhaven.com/a/brick_wall_04)
- Floor · [wood_floor_deck](https://polyhaven.com/a/wood_floor_deck)
- Grain · [wood_table_worn](https://polyhaven.com/a/wood_table_worn)
- Lawn · [grass_path_2](https://polyhaven.com/a/grass_path_2)
- Oak · [dark_wood](https://polyhaven.com/a/dark_wood)
- Road · [asphalt_02](https://polyhaven.com/a/asphalt_02)
- Roof · [roof_slates_02](https://polyhaven.com/a/roof_slates_02)
- Timber · [weathered_planks](https://polyhaven.com/a/weathered_planks)
- Walk · [concrete_floor_02](https://polyhaven.com/a/concrete_floor_02)
- Wall · [painted_plaster_wall](https://polyhaven.com/a/painted_plaster_wall)
- Dusk · [kloppenheim_06_puresky](https://polyhaven.com/a/kloppenheim_06_puresky)
