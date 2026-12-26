# Floppy Kart

Crash test dummies, terrible karts. Working title.

## Download and play

Windows: get the zip from the Releases page, unzip it, and run `FloppyKart.exe`.
Windows may warn about an unknown publisher; choose More info, then Run anyway.

To make the zip's exe yourself, use Project > Export > Windows in Godot.

## Play from Godot

1. Install Godot 4.8 or newer (the standard version).
2. In Godot, choose Import and pick `project.godot`.
3. Press F5.

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Accelerate / brake and reverse | W / S | Right / left trigger |
| Steer | A / D | Left stick |
| Hop / drift | Space, hold while turning | A |
| Run | WASD | Left stick |
| Look around on foot | Mouse | Right stick |
| Jump | Space | A |
| Go limp, hold to stay down | Ctrl | B |
| Pick up, press again to drop. Hold to hang on to a kart | Right click | Right bumper |
| Use item, or throw what you're carrying | Left click | X |
| Get in, get out, heave a tipped kart upright | E | Y |
| Flip the nearest kart upright | R | Back |
| Next kart type | Tab | D-pad right |
| Tuning sliders | T | |
| Start the race, skip the tour, or skip to the results | Enter | D-pad up |
| Watch someone else after finishing | A / D | Left stick |
| Menu | Esc | Start |

## Race

Pick **Single player**, then **Lab track**. The race starts by itself: 2 laps against 7 robots.
Online, it waits for friends to join; the host can press Enter to start sooner.
Hit the accelerator right on GO for a boost. Hold it down too early and the engine chokes.
Points add up from race to race: 15 for 1st, then 12, 10, 8, 6, 4, 2 and 1.
If you leave the track, drive up the bank beside the wall to get back on.
To reshape the track, open `levels/lab_track.tscn`, select Road and drag the curve's points.

## People beside the track

| Who | What they do | When hit |
| --- | --- | --- |
| Cardboard test people | Cross the road, and stop in the middle of it | Fly, get up furious. Hit the same one 3 times and they come for your kart |
| Clipboard robots | Roll out to measure crashes | Fly |
| Subject Zero | Crosses very slowly | She's fine. You aren't |

They live under Crowd in `levels/lab_track.tscn`. To add one, drag in a scene from `people/`.

AI racers who lose their kart run for another, jump onto passing ones, or use soda to fly to one.
Be rough with one while you're both on foot and it throws you.

## Play together

One player picks **Host game** and reads out the code in the top right corner. Everyone else picks
**Join game** and types it in. For now this works between copies on the same PC, or PCs on the same
home network. Windows may ask to let the game through its firewall the first time; allow it on
private networks.

To try it alone, open the game twice.

## Moves

Getting out at speed means bailing out.

To steal a kart, grab it with right click and hang on for 2 seconds. Hard turns shake people off.

Hold a drift until the sparks turn blue or orange, then let go for a boost. Orange lasts longer.
While drifting, steering tightens or widens the slide, and it stays about where you leave it.
Keep steering the other way to swing across to the other side and keep the charge.

## Change how a kart handles

Press T while playing, move the sliders, and press Save to write them to that kart's file.
Saving works when you run the game from the Godot editor. You can also edit the files in
`karts/stats` directly. To add a kart,
duplicate one, give it a body scene, and add it to the Garage list on the root node of
`levels/test_box.tscn`.

## Test

    godot --headless --fixed-fps 60 --path . -s tests/drive_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/stunt_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/dummy_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/steal_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/race_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/robot_race_test.gd -- 1
    godot --headless --fixed-fps 60 --path . -s tests/wall_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/item_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/corkscrew_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/pedestrian_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/show_test.gd
    godot --headless --path . -s tests/online_test.gd
    godot --headless --path . -s tests/online_test.gd -- lag
    godot --headless --path . -s tests/online_kart_test.gd
    godot --headless --path . -s tests/online_kart_test.gd -- lag
    godot --headless --path . -s tests/online_race_test.gd
    godot --headless --path . -s tests/online_race_test.gd -- lag

## The lab track

`levels/track_road.gd` builds the road from its curve. `corkscrew_from` and `corkscrew_to` say where it rolls all the way over; the curve should be straight there. Karts stick to the corkscrew as long as they keep moving. Stop upside down and you fall off.

The number of AI racers is chosen in the menu, for single player and for hosting. Friends who join take over an AI racer's place, and the AI racer moves to an empty place for the next race.

## Items

Drive through the floating crates to get one. Left click uses it; hold S as well to use it behind you.

| Item | What it does | How it backfires |
| --- | --- | --- |
| Plunger | Tows you to the kart ahead, or to a wall | You go wherever they go |
| Leaf blower | Blows karts, people and boxes away | Pushes you backwards |
| Soda crate | A long boost. Behind you, it's a mine. On foot, it's a bomb | Hit a wall while boosting and it explodes |
| Angry goose | Chases and pecks the nearest driver | That may be you |
| Bubble wrap | Saves you from the next hit | You bounce |

After changing an item's model, `godot --path . -s tools/make_icons.gd` takes its picture again.

## Sounds and fonts

`python3 tools/make_sounds.py` makes every sound in `sounds/` (needs numpy). The menu fonts are Lilita One
and Fredoka, both under the SIL Open Font License; the licences sit beside them in `menu/fonts`.
