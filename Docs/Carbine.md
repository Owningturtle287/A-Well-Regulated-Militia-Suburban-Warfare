# 10/22 carbine and BX-25

The 0.9.0 model is shared by Classes, the first-person view and the other players. Both stock finishes use the same silhouette. The only magazine in this asset is the curved 25-round BX-25.

![Carbine with the curved magazine](Captures/Carbine.jpg)

## Inspect the model

Open **Play → Classes**. Drag to rotate, scroll to zoom and press **R** to preview an empty reload. Press **V** to move the selector. The corresponding controller buttons are **X** and **Y**. The preview follows the current keyboard bindings. It leaves match ammo and mode unchanged.

In **Free Roam**, **I** raises the rifle for inspection. The left hand moves the magazine during both reloads. On an empty reload, the right hand also reaches up to the handle. The trigger and bolt now animate during each shot. The selector represents the game's existing fictional fire modes.

![First-person inspection](Captures/Inspect.jpg)

## From the reference sheets to the game

The numbers below follow the supplied sheet with the 51-entry legend. The other drawing uses different numbers. The mesh represents visible surfaces and moving details. Concealed springs and internal assemblies are outside the scope of the model.

| Reference | Visible features | Game animation |
| --- | --- | --- |
| 1–3, 23, 36 | Tapered barrel, band, band fastener, front ramp, gold bead and notched rear leaf | Fixed to the body |
| 6, 10, 17, 35 | Recessed receiver window, brushed metal face, dark edge detail and stepped handle | Bolt and handle move together on shots and the empty reload |
| 11–12, 16, 45–46 | Shaped fore-end, raised comb, curved buttplate, screw heads and underside hardware | Stock follows the hands |
| 38, 41–42 | Ringed button, red accent, relieved scope base and four fasteners | The button moves independently |
| 7, 33–34, 47–49 | Guard, housing, trigger, nearby tab and magazine release | Separate trigger and release pivots |
| Replacement for 30 | Two-tone moulded shell, shoulder, seam, recessed badge, fastener and silver top | Two instances share one BX-25 mesh per finish |

## Scale and sources

The [Ruger carbine profile](https://ruger.com/products/1022Carbine/images/1103.jpg) guided the stock and receiver outlines. Ruger lists a [37-inch overall length for its original carbine design](https://www.ruger.com/products/1022250th/specSheets/11030.html). Its [BX-25 announcement](https://ruger.com/news/2011-04-29b.html) describes the nylon shell and stainless steel details. The [side photograph](https://webimages.theisens.com/m/680dc4356cd5d53/Base-90361.jpg) informed the curve and lettering.

Ruger does not state a seated projection in the cited material. An [owner report](https://www.reddit.com/r/1022/comments/swghah/) puts it at approximately five inches below the rifle. The visual target is therefore about 13.5% of the overall silhouette, measured from the underside of the stock to the lowest point of the seated magazine. This is a visual estimate. The view model and world rig retain their existing camera-specific scale factors.

## Reproduce the asset and footage

The prebuilt model is in Art/Classic.bin. To regenerate it from the repository root, use Python 3 with NumPy, SciPy and embreex. Run `python Build/Prop.py`. It batches surfaces by joint and finish, bakes local occlusion separately for each articulated group and writes a compressed mesh. The lettering mask uses `python Build/Lettering.py` and fontTools. Runtime assembly and material selection live in Game/Classic.gd.

Run the following with the pinned Godot editor after importing the project.

```sh
godot --headless --fixed-fps 60 --script Build/RifleTests.gd
godot --fixed-fps 24 --write-movie /tmp/review.avi --script Build/RifleReview.gd
```

The review script moves the camera around the Classes model and slows one firing cycle. It then switches to the live Free Roam camera with three rounds remaining, inspects, aims, fires three times and plays the empty reload at normal speed. It uses the game's 60 Hz simulation and records the sound mix. Movie capture requires a graphics display. Choose a writable output path outside the project.
