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
| Pick up, press again to drop. Hold to lift someone or hang on to a kart | Right click | Right bumper |
| Use item, or throw what you're carrying | Left click | X |
| Punch with empty hands, hold for a haymaker | Left click | X |
| Aim a gun, or the gun on a tank | Mouse | Right stick |
| Look down the sights | Right click, holding a gun | Right bumper |
| Drop the item you have | Q | D-pad down |
| Get in, get out, heave a tipped kart upright | E | Y |
| Flip the nearest kart upright | R | Back |
| Next kart type | Tab | D-pad right |
| Tuning sliders | T | |
| Start the race, skip the film before it, or skip to the results | Enter | D-pad up |
| Watch someone else after finishing | A / D | Left stick |
| Menu | Esc | Start |
| Show the frame rate | F3 | |
| Talk to people nearby, online | Hold V | Hold LB |
| Soccer: jump, to where you steer. Again in the air to dodge that way | Space | A |
| Soccer: watch the ball, or the road | C | Right stick click |
| Battles: first person, or over the shoulder | B | Right stick click |
| Crouch | Hold C | Hold left stick click |
| Battles: swap guns | 1, 2, 3, mouse wheel or X | D-pad left |
| Battles: bury a landmine (from the Armory) | 3, then left click | D-pad left, then X |
| Battles: swap seats | F | D-pad up |
| Battles: use the radio in the bunker | E | Y |
| Battles: fly a plane, faster or slower | Mouse, W / S | Right stick, RT / LT |
| Battles: roll a plane | A / D | Left stick |
| Battles: plane wheels up or down | G | Left stick click |
| Battles: drop a bomb from a plane | Space | A |
| Battles: jump out with a parachute | E | Y |

**Graphics** in Settings is on Auto, which turns the detail down by itself if races don't run smoothly. If it still runs slowly, set it to Low. **Show FPS** tells how fast it goes.

## Race

Pick **Single player**, then **Crash Lab**. The race starts by itself: 2 laps against 7 robots, unless
you pick other numbers. Up to 20 can race, players and robots together. With more than 8 they line up three
abreast, and it takes about twice the work of a race of 8, so turn the number down if the game slows. Online, the host picks them in the lobby and presses Start.
Hit the accelerator right on GO for a boost. Hold it down too early and the engine chokes.
Boosts stack: an item, a boost pad, a drift, a good start and a trick can all run at once, and each
one on top makes you faster.
Hop just as you leave a ramp to do a trick, which gives a boost when you land.
Come up short on the big jump and the net throws you back to try again.
Cutting the course counts, as long as you skip less than half a lap at a time.
Finish a race on Crash Lab and **Mini golf** opens. Finish one there and **Boomtown** opens. After that comes **Camp Crumple**. Online, it goes by what the host has opened.
Points add up from race to race: 15 for 1st, then 12, 10, 8, 6, 4, 2 and 1.
If you leave the track, drive up the bank beside the wall to get back on.
To reshape the track, open `levels/lab_track.tscn`, select Road and drag the curve's points.

Every hard bump dents your kart. Enough of them and a wheel pops off: the kart is slower, pulls to one
side and wobbles until a spare turns up after 45 seconds, or you use a toolbox.

## People beside the track

Chickens live on the road. They get out of the way, or they don't. They are fine. They are only for show, so
each PC has its own (`levels/chickens.gd`).

| Who | What they do | When hit |
| --- | --- | --- |
| Dummies on their break | Cross the road, and stop in the middle of it | Fly, get up furious. Hit the same one 3 times and they come for your kart |
| Dummies in hard hats | Walk out to measure crashes | Fly, then get up and carry on measuring |
| Subject Zero | Crosses very slowly | She's fine. You aren't |

A quick punch whacks people back. Hold it until the bar turns red and it knocks them out instead.
Anyone who takes too many in a short time comes apart, then pulls themselves together.
Punch one and they punch back. When a proper fight breaks out, some of the others run over and join
in, and some only cheer.

They live under Crowd in `levels/lab_track.tscn`. To add one, drag in a scene from `people/`.

AI racers who lose their kart run for another, jump onto passing ones, or use soda to fly to one.
Be rough with one while you're both on foot and it throws you.

## Camp Crumple

A race through an army base, or a gunfight with a road through it. Guns lie about in the towers, tents and trenches, and come out of
the item crates. The walls beside the road have gaps, so you can leave whenever you like.

| Gun | What it does |
| --- | --- |
| Rifle | Hold left click. A second or two of it knocks a driver out of their kart |
| Bazooka | One rocket, everyone near where it lands |
| Long rifle | Right click for the scope. One hit does it, at any distance |

Humvees and tanks stand in the motor pool and around the field. Get in with E like any kart. Turn the gun with the mouse and hold left
click to fire. They can race too: a humvee is about as quick as a kart, a tank is slow and hard to stop. An empty one that
is left somewhere goes back to its parking spot after a while.

Fuel barrels blow up when shot, and set off the ones next to them. Mortars land inside the red rings on the road. Robots shoot back.

`army/army_track.gd` runs the vehicles, `army/barrage.gd` the mortars, and `items/weapon.gd` has the numbers for the guns.
To park another one, add a Marker3D with `army/parking_spot.gd` under MotorPool in `army/army_track.tscn`.

## Break Room

Where everyone waits between races. Also under **Single player**. The regulars drink oil at the bar until
someone starts a fight. Walk over a weapon to take it and press Q to drop it. Weapons come back by themselves.

| Weapon | What it does |
| --- | --- |
| Golf club | Hold left click, let go, and someone leaves |
| Trash can lid | Stops punches, clubs, nuts and tennis balls from the front. Also good for hitting people |
| Rubber chicken | Squeaks. Reaches further than a fist |
| Nut blunderbuss | Blows away everyone in front of it, and kicks |
| Tennis ball gun | Hold left click. Enough balls in a row knock people over |
| Pool cue | Longest reach of them all. Also plays pool |

Stand at the **pool table** with a cue, look where the white ball should go, hold left click and let go.
Every ball sunk pays 5 coins, clearing the table 25 more, and sinking the white one costs 5. Leave the
black one for last.

The races are through the shutters. They open for whoever can start a race, which online is the host, and
the race starts once that player has walked through.

Stand by a free stool at the **poker table** to play Texas hold'em for coins against three regulars and
anyone else who sits down, five players at most. Whatever is in front of you goes back in your pocket when
you leave or a race starts. Someone knocked off their stool keeps their seat for 25 seconds, but folds. The
host's PC deals, and only tells others about their own cards. The rules are in `poker/poker_game.gd`, and how
the regulars think in `poker/poker_bot.gd`.

Stand at the **jukebox** to pick a tune, or hit it to skip one. Everyone online hears the same.

`items/weapon.gd` has their numbers. `breakroom/patron_brain.gd` runs the regulars.

## Coins

They lie about on the tracks: silver is worth 1, gold 10 and red 50. Finishing a race pays too. Getting
knocked out spills some of them, and getting blown to pieces spills most, for anyone to pick up. Going
limp on purpose doesn't.

Step onto the mat at the **Wardrobe** in the Break Room to spend them on hats, hair, eyes, mouths, whiskers,
jackets, kart upgrades and sets of wheels, which go on whatever kart you drive. Point at something to try it on. Everyone online sees what you wear.

The **Armory** in the corner by the bar is the same for the battles: bigger magazines, quicker reloads and harder hits for
each gun, more grenades, rockets and dynamite, landmines (nobody has any before they buy them) and two more classes, the
Ace and the Breacher. A gun with everything bought for it turns to gold, and everyone sees that too.

`items/arsenal.gd` has the classes, what is for sale, the prices and what each level does, all packed into one number
(`Wallet.kit`). Everyone sends theirs to the host along with the class they chose, and the host puts it on their dummy
(`Dummy.kit`). `breakroom/armory_page.gd` is the page, and `items/gilding.gd` makes the gold.

`outfits/outfit.gd` lists the clothes and prices, and `tools/make_outfits.gd` makes them.
`tools/fit_hair.gd` checks that no hair comes through any hat.
`karts/upgrades.gd` has the upgrades. `karts/wheels.gd` has the wheels, and `tools/make_wheels.gd` builds them.

## Achievements

There are 170, under **Achievements** on the start screen, and each pays coins. `feats/feats.gd` lists them with
what they count, how many it takes and what they pay. To add one, add a line there. `feats/feat_watcher.gd` does
the counting; for something it doesn't count yet, call `Feats.add("name")` where it happens.

## Play together

One player picks **Host game**, which opens the Break Room, and reads out the join code in the corner.
Everyone else picks **Join game** and types it in. Esc shows the code and the race settings. The host
chooses the track and the number of AI racers there and presses **Start**, or just walks through one of the
race doors. After the results, everyone votes for the next map, with their heads bouncing on top of it. The Break Room is always one of the choices. Alone, you just pick. The host can change the laps and AI racers there. Races wait until everyone has loaded. The host can also take everyone back from the pause menu. Friends can
join in the middle of a race too.

Type a **username** in Settings and everyone sees it in the lobby, the standings and the results.

The map in the bottom right corner shows the shape of the track, everyone on it, and you as the arrow.

Whoever wins a fight near the edge of a track may pick up the loser, carry them over and throw them off it.

Up to 20 can play. The host's PC sends everyone their own copy of the race, so with many friends the one with the
best upload speed should host.

Everyone needs the same version of the game.

The host's game asks the home router to let friends in (UPnP), so codes work over the internet as well
as at home. The lobby says whether that worked. If it didn't, any of these will do:

- Turn on UPnP in the router's settings, then host again.
- Forward UDP port 24555 to the host's PC in the router's settings.
- Have a friend host instead. Only the host's router matters.

The host's Windows may ask to let the game through its firewall the first time; it has to be allowed.
Anyone with the code can work out the host's internet address, so only give it to friends.
If the router can't say what its internet address is, the game asks a public address server
(Google's or Cloudflare's).

To try it alone, open the game twice.

## Moves

Getting out at speed means bailing out.

Take enough punches and an arm or a leg comes off for a while. Take more and all of you does.

To steal a kart, grab it with right click and hang on for 2 seconds. Hard turns shake people off.

Hold a drift until the sparks turn blue or orange, then let go for a boost. Orange lasts longer.
While drifting, steering tightens or widens the slide, and it stays about where you leave it.
Keep steering the other way to swing across to the other side and keep the charge.

## Change how a kart handles

Press T while playing, move the sliders, and press Save to write them to that kart's file.
Saving works when you run the game from the Godot editor. You can also edit the files in
`karts/stats` directly. To add a kart,
duplicate one, give it a body scene, and add it to the Garage list on the root node of
`levels/test_box.tscn`, which is the grey box the tests use.

## The Stunt Bowl

It has no laps and nothing to win but points. `stunts/stunt_shell.gd` builds it: every road is a
list of places and which way is up at each, so a new loop or ramp is a few lines. Robots drive
whatever is in its list of stunts. The film at the start is `FLIGHTS` in `stunts/stunt_bowl.gd`, flown
by `levels/opening_flight.gd`, which any map without a race can use. `tools/levels/gen_stunts.py` puts pads, crates and weapons in it.

## The Roller Rink

Everybody for themselves, against the clock. Landed stunt combos and knockouts give points, and the
most points win. The laps setting is how many minutes it takes, plus one. Wheels hardly grip on the
ice, but do on ramps, walls and the carpet. `rink/rink_shell.gd` builds the hall out of the Stunt
Bowl's parts, `rink/rink_match.gd` counts, and `tools/levels/gen_rink.py` puts pads, crates and
weapons in it. A knocked-out driver is worth 400 and a skater 100. When a malfunction hits, the
disco ball comes down and goes after people.

## Crash Island

Each team comes from its own ship, and all five flags are white at the start. Whoever stands at a flag brings down the
enemy's, and then their own goes up. Every loss costs a ticket, and so does holding fewer flags than the others.
A team that is out of tickets, with nobody left standing, has lost.

- `island/flag_match.gd` is the referee, and holds the names of the flags and what each role carries (`ROLES`).
- `island/island_battle.gd` is the level: who is hurt, who swims, and who comes back where.
- `island/island_ground.gd` is the land itself, told by how far round the horseshoe something is. The sea shader has
  the same shape in it, so change both. `island/island_shell.gd` puts everything on it and `island/island_ship.gd` is
  the ships. The landing boats hang beside them (`Kart.is_hanging`) from the ropes in `island/davits.gd`, and there is no
  way back up.
- `island/island_brain.gd` thinks for the robots, some a lot better than others (`SKILLS`). They find their way on
  foot, by road and by boat with `island/island_map.gd`.
- `tools/check_looks/run.sh` looks at every map and every vehicle before each version: things that flicker, float, have
  holes or stick into the road, ground that comes up through a floor, and land that can't be seen from above. `known.txt` lists what is meant to be so.
  `tools/check_scenes.py`, run by it too, finds settings in scenes that Godot drops without a word.
  `tests/island_test.gd` checks the rest: ropes that hold on, boats that stay dry inside, and heads that are on.
- `island/air_raid.gd` is the raid and the planes in it that can be shot down. The anti-air guns are karts that are
  bolted down (`karts/stats/flak.tres`, made by `tools/make_flak.gd`). `riders` in a kart's stats are its places for
  passengers, and the first of them has the gun and looks along it (`Aiming.is_at_gun`). `back_rider` is the one who
  sits on the back edge with a hand on the roll bar.
- `island/island_defenses.gd` is the trenches, tank traps, concrete teeth and the small bunkers at the tips. A trench is
  cut out of the ground itself (`TRENCHES` of the map's `IslandLand`), so nothing can come up through its floor. Wheels roll over it
  on a shallow dip that only they notice (`Dummy.DITCHES`), and robots walk around it, unless they want in:
  `island/island_trenches.gd` has the places in them where one sees who comes up from the beach. Robots hold a flag
  from there or dive in when a fight starts close by, and duck between bursts. A shot that would only hit the wall in
  front starts at the eyes instead (`Items._is_wall_ahead`), for players too.
- Out of your own eyes (`FollowCamera.is_first_person`, and at the gun of a jeep, a boat or an anti-air gun) your body
  is out of sight (`Dummy.shows_body`), except for its shadow. `items/view_arms.gd` draws arms instead, from the hands
  to below the view, and `ItemView` holds the gun in front of the eyes (`HELD`)
  and hides a jetpack on their own back.
- `island/island_bridge.gd` is the two bridges, over the channels at the map's `CUT`. Anything that blows up near one
  wears it down (`Items.explode` tells the group `bang_sensitive`), and then its middle is gone for 5 minutes. The host
  decides and tells everyone. While a bridge is out, robots swim (`IslandMap.set_bridge`) and leave their jeep in front of
  the hole (`IslandBattle.bridge_out`). `island/bridge_job.gd` is a robot that blows one up, with dynamite and an
  ambush or with rockets, and `BridgeJob.worth` says when that helps its team. Tanks and planes ask it too. The sea shader has to know the same channels as `IslandGround.shore`.
- Boats only go as far as the beach (`Kart.way_to_water`), and can be backed off it again.
- The planes are karts too, with `flies` in their stats (`Kart._fly`). They go where their pilot looks. Their body comes
  from `tools/make_plane.gd`, and `dummies/chute.gd` is the parachute. The legs swing into the wings one after the
  other, as told by `Kart.GEAR_LEGS`, by themselves a moment after takeoff or with G. The wing guns aim at where the
  cursor points, `Aiming.GUNS_MEET` metres ahead.
- Everything there with wheels, a rudder or a barrel can be shot to bits (`Kart.can_blow_up`): it smokes, burns for a
  few seconds and blows up, and there is another one 20 seconds later. Crews can get out in time.
- Ladders are lists of a foot, a way and a height (`Dummy.ladders`), and whoever walks into one climbs it.
- `island/deploy_screen.gd` is where people choose. Make its picture again with `tools/make_island_map.gd` after
  changing the island.
- After changing a kart's body or a set of wheels, run `tools/fit_wheels.gd`, which finds out how far out every set has
  to sit to stay clear of every body, and how much smaller it has to be not to stick way out. Add `-- check` to only look. `tests/seat_test.gd` checks that drivers sit on the seat with both hands on the wheel.
- `tools/make_boat.gd` and `tools/make_explosives.gd` make the landing boat, the grenade, the dynamite and the landmine.
- `island/mines.gd` is every buried landmine. They go under open ground only (`Mines.place_for`), three for each player,
  and how many someone carries depends on what they bought.
  The other team's feet get a click and then a bang, and wheels go off at once. Only one's own team sees the little
  flags. Shooting one sets it off, and so does a bang close by. The host keeps the list, and sends it when it changes.

    godot --headless --fixed-fps 60 --path . -s tests/island_test.gd  # ONLY=rules, eyes, sea, bridges, trenches, guns, rides, planes, ladders, wrecks, armory, mines, ski, dugouts, demolition or watch for a part, SIDE=east or west for one bridge, MAP=snow for Cold Snap
    godot --headless --path . -s tests/online_island_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/leftover_check.gd -- res://breakroom/break_room.tscn  # nodes nobody frees

## Cold Snap

The other battle map, with the same rules: a harbor with a lighthouse, a logging camp, a trawler stuck in a frozen lake,
radar domes on a hill, and a train that got snowed in. Planes take off from the ice.

- `snow/snow_battle.gd` is a `IslandBattle` and only says what is different: wheels slide on the lake, and the ski jump
  counts for a feat.
- `snow/snow_land.gd` is the land (`IslandLand`), and `snow/snow_shell.gd` puts everything on it (`IslandShell`).
  `IslandGround.land` is whichever map is being played. A third map needs the same three files, and its shore in the
  sea shader.
- `MAP=snow` makes the tests and tools for the island do this one.

## Wreckingham

The battle inside a bombed-out city: five flags among ruins one can walk through, with stairs up to windows that look
out over the streets. Jeeps and tanks come from a yard at each end of town.

- `levels/flag_battle.gd` is what every battle with flags has in common. `city/city_battle.gd` is this one.
- `city/ruin.gd` builds one house: walls with windows, doors and gates, floors, stairs, and bites that took out a part of
  it. Everything of it goes into one mesh per quarter, painted by `city/walls.gdshader`: bricks under plaster outside,
  wallpaper inside. `city/city_shell.gd` says which house stands where, and puts up streets, rubble, trams and smoke.
- `city/city_map.gd` is the way from one place to another, on foot (also up and down the stairs) and on wheels.
  `city/city_brain.gd` sends robots to windows with a view of a flag.
- New things to keep out of the way of people go through `_mine` in the shell, or the robots walk into them.

      godot --headless --fixed-fps 60 --path . -s tests/city_test.gd  # ONLY=map, walls, stairs or watch for a part
      godot --headless --path . -s tests/online_city_test.gd
      xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 -s tools/make_island_map.gd -- city/city_battle  # the chart

## Fort Scrap

Everyone against the Replacements, the newer model that took over at the lab. They come out of three crates in waves and
go for the oil tank in the middle of a fort made of containers. The host's laps setting says how many waves.

- `levels/battle.gd` is what the battles and the fort have in common: classes, guns, health, tickets, coming back, and
  the robots. `levels/builder.gd` is what puts boxes, signs and crates together for their shells.
- `fort/horde_battle.gd` is the level and `fort/horde_match.gd` its rules: waves, scrap, prices, boards on the gates and
  who won. How big and how fast a wave is depends on how many defend, where a robot counts for a bit less.
- `fort/horde.gd` moves all of them, as numbers and not as nodes, so 56 at a time are cheap. `fort/horde_looks.gd` draws
  each kind with one MultiMesh, and `fort/horde.gdshader` swings their arms and legs. `fort/horde_map.gd` is the way to
  the oil from every square.
- `fort/fort_works.gd` is whatever moves or can be bought: boards, the oil, the crusher and the sentries.
- `fort/bunker.gd` is what is behind the back wall: a hall, bunks, a mess and the armory. Its stations stand in the order
  of `Arsenal.Perk`, and prices are in `HordeMatch.PERK_PRICES`. What people buy there is added to their kit by
  `HordeMatch.kit_of` and is gone with the next match. `fort/bunker.gdshader` works out the light of the lamps.
- `fort/defender_brain.gd` is for the robots that help.

    godot --headless --fixed-fps 60 --path . -s tests/fort_test.gd  # ONLY=map, kinds, mech, jets, shop, bunker, posts or waves for a part
    godot --headless --path . -s tests/online_fort_test.gd

## No freezes

Graphics cards prepare every new look when it is first drawn, which can freeze the game for seconds.
`levels/warm_up.gd` draws all of them behind the loading screen, and `Level._light_evenly` keeps the
number down. This lists what it missed:

    godot --headless --fixed-fps 60 --path . -s tests/warm_up_test.gd

## Test

    godot --headless --fixed-fps 60 --path . -s tests/drive_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/coin_test.gd
    godot --headless --path . -s tests/online_room_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/stunt_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/dummy_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/steal_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/race_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/robot_race_test.gd -- 1
    godot --headless --fixed-fps 60 --path . -s tests/wall_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/item_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/army_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/gadget_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/chaos_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/break_room_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/feats_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/corkscrew_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/pedestrian_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/fight_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/bend_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/jump_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/show_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/west_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/rink_test.gd
    godot --headless --path . -s tests/online_rink_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/bay_test.gd
    godot --headless --path . -s tests/online_bay_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/moon_test.gd
    godot --headless --path . -s tests/online_moon_test.gd
    godot --headless --path . -s tests/online_test.gd
    godot --headless --path . -s tests/online_test.gd -- lag
    godot --headless --path . -s tests/doorway_test.gd
    godot --headless --fixed-fps 60 --path . -s tests/menu_fit_test.gd  # nothing hangs over the edge of the menus
    godot --headless --path . -s tests/lobby_test.gd
    godot --headless --path . -s tests/lobby_test.gd -- lag
    godot --headless --path . -s tests/online_kart_test.gd
    godot --headless --path . -s tests/online_kart_test.gd -- lag
    godot --headless --path . -s tests/online_chaos_test.gd
    godot --headless --path . -s tests/online_race_test.gd
    godot --headless --path . -s tests/online_race_test.gd -- lag

## The mini golf track

Finishing a race on Crash Lab opens it (`menu/tracks.gd`). Everything on it is in `golf/`.

- **Sand** slows you to a crawl, unless you're boosting.
- **The loop** needs no run-up, but don't stop at the top.
- **The windmill**'s blades swat whatever is under them.
- **Giant balls** roll across the road in three places. The signs say "Fore!" for a reason.
- **The holes** are pipes. The green flag comes out further ahead and the red one further back. They swap every
  11 seconds.
- **The pond** throws you back if you miss the jump.
- A malfunction here makes the ball machine overflow.

## Boomtown

Finishing a race on mini golf opens it. Everything in it is in `west/`.

- **The giant bridge** (`west/giant_bridge.gd`) is full of dynamite. The first one across in each race lights the
  fuse, and it blows 2 seconds later, with whoever is on it. After that there is a 70 m gap to jump. Anyone who is
  moving makes it. Anyone who creeps over the edge lands in the river, which throws them back.
- **The train** crosses the road in two places and stops for nobody. The crossings flash and ring first.
- **The saloon** cuts the corner after Main Street. The doors swing.
- A malfunction here is a chicken stampede.

## Rush Hour

A highway at dusk, driven the wrong way. Four of its five lanes come towards you.

- `highway/highway_traffic.gd` runs the traffic. Where every car is follows from the race's clock, so
  every PC works it out alone and nothing about it is sent. Only the host decides who gets hit.
- Squeezing past something gives a small boost.
- **Car carriers** drive along in the last lane with their ramps down.
- **The gas station** and **the truck stop** cut two corners. They are on the inside.
- **The toll plaza** has a gate in every lane, and nobody pays.
- **The bridge** is out. Anyone who falls short lands on the road below and drives on from there.
- A malfunction here puts every driver to sleep.
- `tools/levels/gen_highway.py` makes the level, and `make_highway_things.py` its sounds and trailers.

## Whiplash Bay

A tropical island: beach, pier, jungle, volcano and a village. Finishing a race on Rush Hour opens it.
Everything in it is in `tropics/`.

- **The big wave** (`big_wave.gd`) washes over the beach every so often. The signs with the lamps warn first.
- **The crabs** cross the road. They pinch.
- **The monkey** on the totem throws coconuts at the road.
- **The geysers** shoot karts up. They bubble first.
- **The lava jump** can be made in every kart, also the slowest. `tests/bay_test.gd` checks that.
- **The short cut** goes along the side of the volcano.
- The sea, the lava and the crater throw people and karts back onto the road (`sea_net.gd`).
- A malfunction here is a VOLCANO TANTRUM.
- `tools/levels/bayshape.py` has the shape of the land, and `gen_bay.py` makes the level from it.

## Lunar Impact

The moon: a base, a deep crater, a mine where the cheese comes from, and a crack in the ground full of fondue. Finishing a race at Whiplash Bay opens it.
Everything in it is in `moon/`.

- **Low gravity**, a third of normal. `levels/floaty_track.gd` sets it, for Nowhere Rock too. Anything that works out a throw has to ask the level for it.
- **The flying saucers** (`saucers.gd`) go up and down stretches of the road. Their light flickers first, then lifts karts and people and drops them further along, or now and then further back.
- **The mice** (`mice.gd`) run across the cheese mine (`cheese_mine.gd`).
- **The golfer** (`moon_golfer.gd`) hits balls onto the road.
- **The fondue jump** can be made in every kart, also the slowest and without a run-up. `tests/moon_test.gd` checks that.
- **There is a lot of moon** beside the road, at least 270 m of it all around (`moon_outskirts.gd`): craters, dunes, a few things to find, and a rim of hills at the end. All of it can be driven on.
- The fondue throws people and karts back onto the road. So does the far side of the moon, for whoever drives off over the hills.
- A malfunction here is an ABDUCTION: nine more saucers fly round the track.
- `tools/levels/moonshape.py` has the shape of the land, and `gen_moon.py` makes the level from it.

## The lab track

`levels/track_road.gd` builds the road from its curve. `jump_from` and `jump_to` are the ends of the gap in the big jump. `corkscrew_from` and `corkscrew_to` say where it rolls all the way over; the curve should be straight there. Karts stick to the corkscrew as long as they keep moving. Stop upside down and you fall off.

Maps are picked from a carousel (`menu/level_select.gd`), alone and in the lobby. Each map has two pictures in `menu/maps/`: one for its card and one of the scenery that wobbles in behind it (`menu/scenery.gdshader`).

The number of AI racers is chosen in the menu, for single player and for hosting. Friends who join take over an AI racer's place, and the AI racer moves to an empty place for the next race.

## Items

Drive through the floating crates to get one. Left click uses it; hold S as well to use it behind you.

| Item | What it does | How it backfires |
| --- | --- | --- |
| Plunger | Tows you to the kart ahead, or to a wall | You go wherever they go |
| Leaf blower | Blows karts, people and boxes away | Pushes you backwards a little |
| Soda crate | A long boost. Behind you, it's a mine. On foot, it's a bomb | Hit a wall while boosting and it explodes |
| Angry goose | Chases and pecks the nearest driver | That may be you |
| Bubble wrap | Saves you from the next hit | You bounce |
| Axle grease | Leaves a puddle behind you that spins karts round and trips people | It doesn't care whose kart |
| Airbag | Throws everyone near you back | On foot, it launches you too |
| Bowling ball | Rolls off down the road, flattening people and taking a wheel off each kart it hits | It keeps going round the bend |
| Spring | Leaps over trouble, and squashes whoever is under you when you land | Mind where you land |
| Toolbox | Puts lost wheels back, toughens the kart and gives a short boost. On foot, it mends the kart next to you | |
| Boxing glove | Knocks the driver ahead out of their kart | Short reach |
| Cream pie | Homes in on a driver's face. They can't see much for a while | |
| Superglue | Sticks you to the kart nearest you for 10 seconds. On foot, sticks two other karts together | You're stuck to them too |
| Golden wheel (rare) | For 10 seconds after the first click, every click is a boost. Clicking faster makes you faster | Corners |
| Malfunction (rare) | Breaks the building for a while. On the lab track gravity goes, in the Stunt Bowl it goes too, at the rink the disco ball comes loose, at the bay the volcano goes off, on the moon the saucers come, at mini golf it rains balls, in Boomtown the chickens come, and Camp Crumple starts its artillery drill | For everyone |

Guns and jetpacks are hidden around the tracks. Drive or walk over one to take it. `levels/malfunction.gd` has
what can go wrong; each level picks one with `malfunction_kind()`.

- **Tennis ball gun** and **nut blunderbuss**: they work from the driver's seat too. Move the mouse to look and
  aim. Enough tennis balls in a row spin a kart out. Out here they run empty.
- **Jetpack**: left click lights it and there is no off switch. In a kart it pulls you out of your seat and the kart goes on without you. On foot you go where you look, and hitting a wall
  ends it. It burns for 15 seconds.

After changing an item's model, `godot --path . -s tools/make_icons.gd` takes its picture again.

## Sounds, music and fonts

`python3 tools/make_sounds.py` makes every sound in `sounds/` (needs numpy), and `tools/make_music.py` every
tune in `music/` (needs numpy and ffmpeg). `tools/make_coin_icon.py` draws the coin (needs Pillow).
The menu fonts are Lilita One
and Fredoka, both under the SIL Open Font License; the licences sit beside them in `menu/fonts`.

## Loading screen tips

They are in `menu/tips.gd`, one per line. Add your own.

## Icon

The icon is drawn in `tools/icon.svg`. `icon.png` and `icon.ico` are made from it.

## When it crashes

After a crash the game offers to draw with Direct3D instead of OpenGL (also in Settings). `tools/check_release/run.sh GODOT FOLDER` loads every script and map with the release engine, which turns down things the editor lets through; run it before sending a build out. `logs/crashes.txt` in the
game's own folder (`%APPDATA%\Godot\app_userdata\Floppy Kart` on Windows) says which map it was on, and
`logs/stuck.txt` what it was doing if it froze. While another window is in front, the game draws less, and a race alone pauses (`menu/away.gd`). Prepared shaders aren't kept between games on purpose: handing old ones
back to the driver was the likely cause of crashes up to 0.16.
