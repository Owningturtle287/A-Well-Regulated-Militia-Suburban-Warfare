# Mercer Bend gameplay · 0.12.0

Choose **Play → Classes**. For the combination in the recording, use **Custom**, **Smoke Bomb**, **Rally**, **Salvager**, **Walnut** and **Glacier**. Select **Veteran** in the lobby, then **Start Match**. The teams play to 40 or the six-minute limit. Free Roam uses the same player movement and view without the team simulation.

## Controls

|Action|Keyboard|Gamepad|
|---|---|---|
|Jump or climb a suitable ledge|Space once or twice|A once or twice|
|Crouch or go prone|Ctrl once or twice|B once or twice|
|Exit prone with clearance|Ctrl or Space|B or A|
|Slide at running speed|Shift + Ctrl|Sprint with L3, then B|
|Pocket knife|G|R3|
|Prepare Smoke Bomb, then release to throw|Hold Q|Hold LB|
|Cancel a held canister|I|Y|
|Reload, also while sprinting|R|X|

Change the double-tap interval under **Settings → Controls** from 150 to 400 ms. The default is 250 ms. Both taps use the current jump or crouch binding. Bindings 2 includes the knife. The loader keeps the version 2 save format and appends unused keys for older 15- and 16-entry binding arrays. Smoke color persists per class. Mid-match class edits take effect on the next spawn.

A slide consumes its crouch press. Start a climb with two presses from the ground. The second must arrive within the chosen interval. The capsule follows three swept segments over a confirmed ledge. The motor checks depth, headroom, and landing support, aborting on a new obstruction. Both circular pools have a walkable shallow basin and a climbable rim. Movement in water uses ordinary walking and climbing. No swimming system is included.

## Match tuning

- **Game/Rules.gd** holds class profiles, cadence, hit values and lifetimes. At each physics tick **Competitor** decays residual aim displacement, applies player or bot input and schedules a shot if ready. **Match** samples the resolved aim and seeded spread before applying the next impulse. The classic profile begins at 0.0036 radians, ramps by 0.00104 for up to six steps and caps vertical displacement at 0.084. Lateral displacement is bounded at ±0.012. Recovery begins after 106 ms. Reduced motion suppresses presentation layers while preserving match rules.
- The iron-sight camera includes the resolved offset once. During aim the stationary reticle disappears. A short pale X confirms contact. A longer red X and a text award confirm a kill. The sound has a sharper head variant. Reduced dynamics softens both.
- Health starts at 100. Head, torso and limbs deal 34, 20 and 17 game points. Three head, five torso or six limb hits are lethal without recovery. A mixed 34 + 20 + 17 leaves 29. **Trace** maps skull, pelvis, spine, neck and paired limb bones to animated volumes. Overlap priority is head, torso, limbs. There is one damage event per flight. Team protection, assists, spawn protection and health recovery still apply.
- The pocket knife plays for 0.78 s with one event at 0.39 s for 55 points. The action locks shooting and reloading. In a reload, firing with rounds left interrupts it. Sprint alone keeps the exchange running and only completion transfers ammo.
- A dedicated shot layer uses triangles from the crossover, glazing, trim, mirrors and seats. Movement keeps the coarse vehicle hull. Intact house panes block movement. A shot records each pane it passes, leaves a crack and checks the remaining path. The glass starts at 34% opacity. The pool uses viewing angle and known liner depth to estimate absorption.
- A shared shot event supplies one visible socket, short emission cards and a smoke tail. A maximum of three nearby lights can pulse. Reduced flashes disables these lights and attenuates the cards. Solid and glass marks last 10 active seconds, water ripples 0.84 s. Mesh marks are attached to their host. The bounded effect pool recycles the oldest entries under saturation.
- Sound uses separate transient, body and tail voices. Enterable footprints and exterior door links provide a two-metre blend across thresholds. Obstruction softens the direct path. Independent tail sends use the emitter and listener positions. Street voices are dry. The mix caps active voices at 72.

## Items and timing

Each Smoke Bomb user starts with one charge. Holding the control keeps the cosmetic effect active indefinitely. Early release queues the throw after the opening gesture. The release marker spends one charge. Inspect can cancel before throwing. Switching modes waits until the action is over. Death before release cancels and leaves the unspent charge in the drop. Once released the canister continues independently. A wall bounce cannot start the two-second timer. The first ground contact starts it exactly once. The cloud grows and dissipates over a five-second lifetime. No-contact throws expire at 12 seconds or on leaving the district. A round change removes all outstanding items.

Salvager collects nearby visible drops automatically. The record snapshots the sum of loaded and spare rounds at death, capped at 25. Only compatible reserve space is filled, to 100. The loaded count is unchanged. An unspent Smoke Bomb has a separate balance and requires the matching tactical and space under the two-charge cap. Claims debit only the amount transferred. The fallen character disappears at 20 seconds. A marker remains for available loot until 40 seconds. Reserve restores Echo or grants up to 25 reserve rounds to a Smoke Bomb user. A second smoke charge requires Salvager.

## District inventory

|Address|Floors|Street glazing|
|---|---|---|
|1472|2|Open central upstairs aperture|
|1476|2|Open central upstairs aperture|
|1473|1|No upper room|
|1477|1|No upper room|
|1480|1|No upper room|
|22 Linden Court, library|1|Civic building with no upper room|

The expanded district keeps its footprint. The generator omits whole window assemblies behind full-height tools or shelves. Both upstairs openings retain perimeter trim. The north-up minimap is cached from district bounds, roads, lots, pools and vehicles. It shows only the interpolated local marker and heading. Floors share the same horizontal coordinates.

## Reproduction and limits

Use the pinned Godot 4.7.2 editor. Run the commands in the project README. **Build/GameplayTests.gd** exercises the new rules against the production scene. For a diagnostic render, set **SW_CAPTURE_DIR** to an existing folder and run the editor with `--fixed-fps 30 --script Build/FieldReview.gd`. The three overlaid views mark solid vehicle hits in orange, glass in blue and other rays in mint. **Build/Veteran.gd** is an offline showcase controller. It supplies scripted movement, aiming and button input to the normal player in a live 4v4 Veteran match. It is excluded from the player build.

The animation uses procedural wrist poses, a constrained climb and a fixed fall pose. Small intersections can occur at steep angles, during fast blends or near furniture. The pickup record is independent of that pose. Atmospheric smoke uses layered surfaces. Acoustic zones approximate rooms by building and portal, without solving sound propagation through each interior wall. Collision detail, software-rendered visual checks and headless timing tests do not establish hardware frame rates.
