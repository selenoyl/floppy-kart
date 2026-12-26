class_name Tracks
## Every place there is to go, and which of them are open yet. Races open up by
## finishing the one before.

enum { LAB, GOLF, WEST, TEST_AREA, BREAK_ROOM }

const SCENES: Array[String] = [
	"res://levels/lab_track.tscn", "res://golf/golf_track.tscn", "res://west/west_track.tscn",
	"res://levels/test_box.tscn", "res://breakroom/break_room.tscn",
]
const NAMES: Array[String] = ["Crash Lab", "Mini golf", "Boomtown", "Test area", "The Break Room"]
## The host picks from the first ones. The Break Room comes after them.
const TO_PICK := 4
## Why a track is still closed.
const TO_OPEN := {GOLF: "Finish a race on Crash Lab", WEST: "Finish a race on Mini golf"}


static func has_race(which: int) -> bool:
	return which < TEST_AREA


## Whether whoever plays on this PC has opened it.
static func is_open(which: int) -> bool:
	var golf: float = Feats.counts.get("golf_races", 0.0)
	if which == GOLF:
		# Those that weren't anywhere else were on Crash Lab.
		return Feats.counts.get("races", 0.0) > golf + Feats.counts.get("west_races", 0.0)
	return which != WEST or golf > 0.0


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
