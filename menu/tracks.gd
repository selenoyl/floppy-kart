class_name Tracks
## Every place there is to go, and which of them are open yet. Races open up by
## finishing the one before.

enum { LAB, GOLF, WEST, ARMY, MINE, SPACE, HOUSE, TREE, HIGHWAY, BAY, MOON, SOCCER, ISLAND, SNOW, CITY, FORT, RINK, STUNTS, BREAK_ROOM }

const SCENES: Array[String] = [
	"res://levels/lab_track.tscn", "res://golf/golf_track.tscn", "res://west/west_track.tscn",
	"res://army/army_track.tscn", "res://mine/mine_track.tscn", "res://space/space_track.tscn", "res://house/house_track.tscn", "res://treehouse/treehouse_track.tscn", "res://highway/highway_track.tscn", "res://tropics/tropic_track.tscn", "res://moon/moon_track.tscn", "res://soccer/soccer_arena.tscn", "res://island/island_battle.tscn", "res://snow/snow_battle.tscn", "res://city/city_battle.tscn", "res://fort/fort_battle.tscn", "res://rink/roller_rink.tscn", "res://stunts/stunt_bowl.tscn", "res://breakroom/break_room.tscn",
]
const NAMES: Array[String] = ["Crash Lab", "Mini golf", "Boomtown", "Camp Crumple", "Crumple Mine", "Nowhere Rock", "The Big House", "The Treehouse", "Rush Hour", "Whiplash Bay", "Lunar Impact", "The Dummy Dome", "Crash Island", "Cold Snap", "Wreckingham", "Fort Scrap", "The Roller Rink", "The Stunt Bowl", "The Break Room"]
## The host picks from the first ones. The Break Room comes after them.
## How many maps there are to choose from after a race, with the Break Room.
const CHOICES := 6
const TO_PICK := 18
## Why a track is still closed.
const TO_OPEN := {GOLF: "Finish a race on Crash Lab", WEST: "Finish a race on Mini golf", ARMY: "Finish a race in Boomtown", MINE: "Finish a race at Camp Crumple",
		SPACE: "Finish a race in Crumple Mine", HOUSE: "Finish a race at Nowhere Rock", TREE: "Finish a race in The Big House", HIGHWAY: "Finish a race in The Treehouse", BAY: "Finish a race on Rush Hour", MOON: "Finish a race at Whiplash Bay"}
## What counts the races finished on each. Those that weren't on any of these were
## on Crash Lab.
const COUNTS := {GOLF: "golf_races", WEST: "west_races", ARMY: "army_races", MINE: "mine_races", SPACE: "space_races", HOUSE: "house_races", TREE: "tree_races", HIGHWAY: "highway_races", BAY: "bay_races", MOON: "moon_races"}

## The same for the others.
const MATCHES := {SOCCER: "soccer_matches", ISLAND: "island_matches", SNOW: "snow_matches", CITY: "city_matches", FORT: "fort_matches", RINK: "rink_matches"}


## Not on any list. It has its own button in the menu.
const TRAINING := -1
const TRAINING_SCENE := "res://training/training.tscn"


## Tests of the basics go to the grey box where the Stunt Bowl is now.
static var uses_grey_box := false
const GREY_BOX := "res://levels/test_box.tscn"


static func scene_of(which: int) -> String:
	if which == STUNTS and uses_grey_box:
		return GREY_BOX
	return TRAINING_SCENE if which == TRAINING else SCENES[which]


static func name_of(which: int) -> String:
	return "Training" if which == TRAINING else NAMES[which]


static func has_race(which: int) -> bool:
	return which < SOCCER


## Something to win without a race.
static func has_match(which: int) -> bool:
	return which in MATCHES


static func has_teams(which: int) -> bool:
	return which == SOCCER or is_battle(which)


## Flags, guns and tickets.
static func is_battle(which: int) -> bool:
	return which in [ISLAND, SNOW, CITY]


## Guns, but everyone is on the same side.
static func is_horde(which: int) -> bool:
	return which == FORT


## Laps, minutes for soccer and the rink, tickets in a battle or waves at the
## fort, which all take the same setting.
static func length_name(which: int) -> String:
	return "Minutes" if which == SOCCER or which == RINK else "Tickets (per person)" if is_battle(which) else "Waves" if is_horde(which) else "Laps"


static func length_of(which: int, laps: int) -> int:
	return SoccerArena.minutes(laps) if which == SOCCER or which == RINK else tickets(laps) if is_battle(which) else waves(laps) if is_horde(which) else laps


## Whether robots come along.
static func has_robots(which: int) -> bool:
	return which != BREAK_ROOM


## Whether whoever plays on this PC has opened it.
static func is_open(which: int) -> bool:
	if which not in TO_OPEN:
		return true
	if which != GOLF:
		return Feats.counts.get(COUNTS[which - 1], 0.0) > 0.0
	var on_lab: float = Feats.counts.get("races", 0.0)
	for count: String in COUNTS.values():
		on_lab -= Feats.counts.get(count, 0.0)
	return on_lab > 0.0


## Open, but nobody on this PC has finished a race there yet.
static func is_new(which: int) -> bool:
	if has_match(which):
		return Feats.counts.get(MATCHES[which], 0.0) == 0.0
	if not has_race(which) or not is_open(which):
		return false
	return which != LAB and Feats.counts.get(COUNTS[which], 0.0) == 0.0


## Where a race can lead next. Nothing ever ends in the Stunt Bowl, so that is only
## for hosts and players who pick it themselves.
static func after_a_race() -> Array[int]:
	var found: Array[int] = []
	for which in SCENES.size():
		if has_race(which) or has_match(which) or which == BREAK_ROOM:
			found.append(which)
	return found


## A few of those to pick from, since they don't all fit on the screen: what is
## new first, then any others, and always the way back to the Break Room. Not the
## last one again if there are enough others. With too few open, it shows what
## could be opened next.
static func some_after(last: int, can_go: Callable) -> Array[int]:
	var others := after_a_race()
	others.erase(BREAK_ROOM)
	others.shuffle()
	var rank := func(which: int) -> int:
		return 3 if not can_go.call(which) else 2 if which == last else 0 if is_new(which) else 1
	var found: Array[int] = []
	for wanted in 3:
		found.append_array(others.filter(func(which: int) -> bool: return rank.call(which) == wanted))
	var shut := others.filter(func(which: int) -> bool: return rank.call(which) == 3)
	shut.sort()
	found.append_array(shut)
	found.resize(mini(found.size(), CHOICES - 1))
	found.sort()
	found.append(BREAK_ROOM)
	return found


## Each, in a battle. Here and not there, or the scripts go round in circles.
static func tickets(laps: int) -> int:
	return (laps + 1) * 4


## Of Replacements, at the fort.
static func waves(laps: int) -> int:
	return 4 + laps * 2


static func all() -> Array[int]:
	var found: Array[int] = []
	found.assign(range(SCENES.size()))
	return found


## One bit for each open track, to tell others about.
static func open_ones() -> int:
	var found := 0
	for which in SCENES.size():
		found |= int(is_open(which)) << which
	return found


## The next open one that way.
static func step(from: int, by: int) -> int:
	var which := posmod(from + by, TO_PICK)
	while by != 0 and not is_open(which):
		which = posmod(which + by, TO_PICK)
	return which
