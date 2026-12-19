# A Well Regulated Militia — Suburban Warfare

Windows x64 preview v0.11.0 · Mercer Bend 2.0 · Godot 4.7.2

Extract the entire ZIP and open SuburbanWarfare.exe. Keep its PCK beside it. This build runs offline. It uses your existing display and input settings. The executable is unsigned.

## Lighting and first-person motion

Version 0.11.0 adds a wall-aware lighting bake, separate wet and dry surface response, fixture and shelf detail, and an articulated arm rig for the existing prop. The off-line [visual review](Rendering.md) includes original and revised frames, short clips, test results and recovery instructions. The game uses Compatibility with the included Windows ANGLE fallback.

## Walk the new block

Choose Play → Free Roam for the untimed walkthrough. Use the [access map](Mercer-Bend.svg) to find the five open homes, the public library and both stairways. Private addresses have closed doors. Choose Start Match for the original team rules.

See [the verification report](Verification.md) for hardware limits and test coverage. The Windows package is an unsigned preview.

## Inspect the 10/22

Open Play → Classes and press R or controller X to preview the BX-25 reload. Drag and zoom to see the moving release, recessed bolt and charging handle. In Free Roam press I or controller Y to see the new walnut profile and hardware. The trigger and bolt also respond to shots on both player and character models.

The curved handle moves inside the stepped right-side window. The stock drops below the opening and rises toward the rear of the receiver. Spent .22 cases tumble to the right after each shot and make a light metallic sound on impact. Grass dampens the bounce.

Both finishes use the 25-round magazine. The projection below the stock is an estimate based on the references in [Carbine.md](Carbine.md). Match timing, ammo counts and progression are unchanged.

## Hear the neighborhood

Start a team match to hear the two AI radio voices. Marshal follows the clock and score. Vale calls squad events. Important announcements take priority. Choose **Settings → Audio → Radio voices** to change their volume or **Accessibility → Captions** to read them.

The player has six stereo shot variations. Other players have three spatial variations. Walls, distance and enclosed spaces change the sound. **Combat feedback** has separate controls for other players’ shots, camera kick, flinch and blood. Reduced dynamics softens loud reports.

## Track your career

Open **Career** from the main menu to pick your sleeves and watch. Two options in each category are available immediately. Six more cosmetic choices unlock over seven ranks. Try them in Free Roam.

Finish a match to earn 150 XP plus 100 per elimination, 50 per assist and 200 for a win. The results page shows the XP earned, total and rank. Free Roam and unfinished rounds do not earn XP. Your record and settings share the local profile.

## See the changes

Use **Classes** to rotate the model and zoom in. Press **V** or controller **Y** there to preview the selector. In play use **V** or **D-pad right**. Auto cycles faster with less camera and hand motion. Short streets have a flatter flight path. Flight, falloff and automatic fire use fictional match settings.

The visible guard, trigger, selector and magazine surround have new contours. The walnut uses a native-resolution sample from the supplied photograph. The bare hands use the character skin atlas. The first-person hands and sleeves share an articulated arm chain with forearm twist, rolled cloth and watch straps. A partial reload takes 2.20 seconds. The 3.16-second empty take adds bolt travel and two synchronized metallic sounds.

Mercer Bend uses one sky with two baked diffuse bounces. Improvements include light near walls and the edge of the map, pavement reflections, tree edges, post-process filtering, utility wire ends, debris height, planter details, parked props and carport supports. The map still uses stylized geometry. See Docs/Verification.md for test coverage and limitations.
