# A Well Regulated Militia — Suburban Warfare

Windows x64 preview v0.6.5 · Mercer Bend

Extract the entire archive and open SuburbanWarfare.exe. Keep the PCK alongside it. This unsigned Godot 4.7.2 preview works offline. See PLAY.txt for controls and Docs/Verification.md for the test environment and known limitations.

## Try it in a match

Choose **Play → Start Match**. Both teams now have positional shot audio. Nearby sounds arrive quickly and distant ones arrive later, lose high frequencies and fade with distance. Walls soften the sound. Nearby surface impacts leave short-lived dust and marks.

Hits move the head, torso and arms of the character. Your own view reacts to the direction of the hit. A textured red border builds as health falls. The border clears with health recovery and resets at respawn.

## Try it at your own pace

Choose **Play → Free Roam** to explore alone. The lower-right panel displays ammo and the current mode. **V** or **D-pad right** switches between Single and Auto. You can reassign the keyboard or mouse control in Settings → Bindings 2. The panel flashes briefly to confirm the change.

Press **R** or **X** after using some ammo. The view turns sideways, the glove carries the old magazine out of view and a separate one replaces it. Five sound cues follow the animation. An interrupted animation keeps your previous count. An empty reload takes longer.

Open **Classes** to rotate and zoom the model. A shared 4096 × 2048 procedural grain layer adds detail to the two wood finishes. Five game ratings govern damage, falloff and range, spread, movement while aiming and shot timing.

## Tune the experience

In **Settings → Combat feedback**, adjust blood coverage, kick, hit flinch and the sound of other players' shots. Set Blood overlay to zero for a clear view. Reduce flashes and Reduced motion are available here as well. Audio → Effects still controls the overall effects volume.

Projectiles travel over time, lose speed and curve down. A collision test covers each segment of the path. All ratings and motion use fictional game balance. The exterior prop is decorative, and the sound effects are original synthesis.
