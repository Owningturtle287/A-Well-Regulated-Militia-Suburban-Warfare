# A Well Regulated Militia: Suburban Warfare

Windows x64 preview v0.6.0 · Mercer Bend

Extract the entire ZIP and start SuburbanWarfare.exe. Choose Play → Free Roam to try the new movement on your own. Play → Start Match starts the usual four-on-four match.

## First-person movement

- Walk, sprint, sidestep and stop. Your steps follow the distance you cover. Walking into a wall stops the footfalls and head bob.
- Press Ctrl during a sprint to slide. Steer with movement input and pull back to slow down. On a controller, use B while sprinting.
- Jump as you approach a low planter to vault it. The game checks for headroom and moves the player through the collision scene. A short input buffer helps just before landing, and a small grace window helps near ledges.
- Look down to see your legs. The local body and its shadow use the same skeleton. Changing direction shifts your weight and the forearm follows through.

## Camera and comfort

The camera blends movement between physics updates and reads your current look direction every frame. Acceleration, steps, breathing and landing contribute separately. Under Settings → Camera you can adjust head movement, tilt, landing motion, hand movement and the extra field of view during sprints. Head bob, visible legs and Reduced Motion are also available here. Preferences carry over from v0.5.5.

Free Roam has a speed and movement display, no bots and no time limit. Press Esc to adjust the camera or reset your position. Press H to hide the display.

The unsigned Godot 4.7.2 preview works offline. See PLAY.txt for controls and Docs/Verification.md for test conditions and limitations.
