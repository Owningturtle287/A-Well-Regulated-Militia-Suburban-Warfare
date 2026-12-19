# Mercer Bend 0.13.0

## Changes

- The first-person rig again uses the 0.11.0 camera and hand impulses while aiming. The simulation accumulates half the vertical rise of 0.12.0. Cadence, lateral drift, recovery and damage are unchanged.
- Use C to crouch, double-tap C to go prone, or press C at sprint speed to slide. B still controls stance on a gamepad. Use Settings → Bindings 1 to change it. The loader migrates the old Ctrl default if C is free. An older file cannot distinguish an intentional Ctrl from the old default. Reassign Ctrl once to keep it. An existing C conflict keeps both previous choices until you swap them in Settings.
- A dry local sound confirms a hit. A head hit has a higher accent. A kill takes priority and adds a second transient, thicker red arms, dots at the tips and a longer fade. The center stays open in ADS. Use the Interface and Master sliders or Reduced dynamics.
- Each bot now makes its own decisions from direct sightings, sound and delayed reports. It can fire at an uncertain last observation through smoke. The map, hit volumes, inventory, projectile and scoring rules still apply.
- The shared Smoke Bomb travels roughly three times as far on level ground. The release gesture, charges, first-ground delay, color choices and cloud lifetime are unchanged.

## Controls and tuning

|Setting or source|Default|Effect|
|---|---|---|
|Controls → Double tap|250 ms|150–400 ms for prone and climb|
|Combat feedback → Kick motion|100%|Visual travel only. Reduced motion disables the cosmetic camera impulse and reduces hand travel.|
|Competitor.gd · AIM_SCALE|0.5|Applies once to the vertical impulse and once to the independent cap|
|Rules.gd · classic profile|0.0018 first, 0.00052 increment, 0.042 cap after scaling|Radians of vertical gameplay displacement, recovery starts after 106 ms|
|SmokeThrow.tres|19.6 forward, 5.8 lift, 0.32 movement inheritance, 0.55 ground carry|Shared release and bounce in game units|
|Match.gd · marker|150 ms / 260 ms|Ordinary / lethal confirmation. One highest-priority cue per displayed frame.|
|Agents.tres · scan interval|195 / 133 / 90 ms|Practice, Regular, Veteran with timing variation|
|Agents.tres · response|550 / 345 / 235 ms|Base reaction with uncertainty, reacquisition and turn time|
|Agents.tres · turn speed|3.25 / 4.32 / 5.45 rad/s|Individual factor 0.86–1.14, acceleration limited|
|Agents.tres · recall / reports|3.65 s / 1.65 s|Reports travel in 230–620 ms, send cooldown 2.7 s|
|Agents.tres · exploration / reward|15% / ±0.65|Route and region weights decay with a 26 s half-life, then reset per match|
|Agents.tres · scans / paths|2 / 2 per tick|At most three visibility samples per opponent per scan. Transparent crossings can require additional queries.|

The vision sampler is the only part of the controller that reads rival poses. The decision state keeps a dated position, measured motion, source and confidence. It stops extrapolating after 420 ms. The squad service manages expiring reports, destination leases and passage priority. Agents reconsider plans under late score pressure. A committed climb can ignore distant reports while direct sightings still interrupt it.

Launch with `SuburbanWarfare.exe -- --bot-debug`. During a match press F8 to cycle through the seven observers and off. The panel shows each agent's current estimate, last expired observation, message, commitments and recent decisions. The normal launch leaves this off. Diagnostic scripts live under Build and are excluded from the player.

## Fixed-step measurements

Godot 4.7.2, Linux headless. The Version 11 reference is export commit `625cf00` on feature/mercer-rendering-rig. The later documentation commit `e3a0a3a` has the same Game code. The immediate baseline is `c3266bf` on feature/mercer-gameplay. TuningBench used the same 90° horizontal field setting, 60 Hz physics, standing ADS pose and 18 shots without counter-input. Residual pitch is measured 250 ms after the final shot. Cosmetic deltas compare an identical dry pose.

|Build|Peak aim (rad)|Residual (rad)|Prop pitch (rad)|Camera impulse (rad)|Prop travel (scene units)|Settle (ticks)|
|---|---:|---:|---:|---:|---:|---:|
|0.11.0|0|0|0.03765|0.01160|0.007505|10|
|0.12.0|0.084|0.023123|0|0|0.007152|6|
|0.13.0|0.042|0.011561|0.03765|0.01160|0.007507|10|

The earlier presentation had no shared aim accumulator. A single tap now peaks at 0.0018 rad. The test samples moving and stationary hip and ADS sequences separately and checks equal bot and player shot vectors. The slight displacement difference comes from retaining ADS stabilization for ordinary carry motion.

A level lane at zero pitch, standing still, produced median horizontal release-to-contact travel of **6.801 → 20.332 game metres (2.99×)** in three repetitions at 120 Hz. The older code exposed only the position at tick end, so the comparison uses the finest swept interval. At 60 Hz the corresponding measurements were 6.857 and 20.332. The new build stores the exact first contact before rolling. Tests also cover movement, ±10° pitch, a thin wall, a slope, boundary cleanup, inventory and the two-second timer at 30, 60 and 120 Hz.

## Match study

[Paired results and event counts](Tuning/League.txt) · [Regression, bench and play logs](Tuning/Checks.txt)

Twenty-four seeds (730–753) ran on **each** build. Eight per difficulty. The first slot stood still, ran across the district, or used a bot. The other seven slots were sampled every 0.5 seconds. Each of the 48 matches reached the 40-point target. A separate repeat of seed 740 reproduced the candidate record on the same machine. Different platforms can diverge in physics and navigation.

|Measure|0.12.0|0.13.0|
|---|---:|---:|
|Distinct openings by slot, summed across seven slots|20|73|
|Mean cells visited per match|53.08|68.71|
|Central occupancy|26.19%|14.08%|
|Outer occupancy|7.06%|12.90%|
|Matches with upper-floor activity|8|22|
|Little displacement|2.54%|1.97%|
|Little displacement despite movement request|2.28%|1.19%|
|Mean pairwise route overlap|0.392|0.346|
|Matching turn samples|2.734%|0.103%|

An opening is the sequence of 10 m cells at 2, 4 and 6 seconds. Route overlap is intersection over union of visited cell sets. The central rectangle spans 30 by 20 m around the origin. Outer samples are over 60 m east or west or over 26 m north or south. Little displacement means under 0.22 m between samples within one life. A movement request above 0.4 distinguishes a possible stall. These proxies include deliberate stops and reversals. Matched turns require a yaw step above 0.015 rad and a pairwise difference below 0.0003 rad at the sampled tick. Dedicated checks bound both angular speed and acceleration.

|Difficulty|First-shot delay|Hits / shots|Hit rate|
|---|---:|---:|---:|
|Practice|656 ms|3,551 / 18,688|19.00%|
|Regular|448 ms|3,401 / 15,528|21.90%|
|Veteran|338 ms|3,499 / 13,695|25.55%|

First-shot delay includes tracking, reacquisition and action locks, conditioned on a shot being fired. Hit counts use resolved, unprotected opponent hits. The log groups shots by estimated distance below 12, 12 to under 25 and at least 25 m and by clear, partial or remembered evidence. Low sample counts warrant caution.

## Verification and limitations

The headless suites cover input, motion, gameplay, agent behavior, hit feedback, career, view, rifle and district geometry. Use `godot --headless --fixed-fps 60 --script Build/AgentTests.gd`, then repeat with TuningBench.gd. For an individual scenario set LEAGUE_INDEX to 0–23 and run Build/BotLeague.gd the same way. Run Build/FeedbackMix.gd without fixed FPS using the Dummy audio driver. The real-time mix probe measures ten overlapping reports and cues, with a −1 dB master ceiling. The dry channel stays silent in the report-only control. No extra ducking was needed in that test. Hardware speaker and headphone listening remains unverified.

Manual checks used Linux Mesa software rendering with input advanced in batches, including extended hands-off intervals, in a Veteran and a Regular match. The sight lift and return were visible, and a thrown canister cleared the hand. Obstructions can crowd the first-person view near vehicles. Short stops and imperfect routes remain possible. These observations and match statistics do not establish human-equivalent play.

The Windows workflow runs the fixed-step suites headlessly, exports the game, extracts the ZIP, runs three full bot matches, then renders 46 inspection scenes with ANGLE. These include the aiming impulse, lethal marker, observer, climb, reload and match results. The workflow log for this commit gives the Windows result. The hosted software adapter cannot establish physical GPU performance or hardware controller feel.
