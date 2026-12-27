class_name HouseRule
## The twists a race can have. The host draws a few for the maps people can pick
## from. RuleKeeper makes them happen.

enum Kind { NONE, LOW_GRAVITY, ICE, BIG_HEADS, BUMPERS, PIES, GOLD, HUMVEES, GLUED, WHEELS, FAST }

const NAMES: Array[String] = ["", "Low gravity", "Black ice", "Big heads", "Bumper karts", "Pie fight", "Golden wheels", "Humvees only",
	"Superglued pairs", "Loose wheels", "Way too fast"]
const COLOR := Color(1.0, 0.36, 0.3)
## How likely it is that there are any at all after a race.
const CHANCE := 0.65
const MOST_AT_ONCE := 3
## These work everywhere, also on maps nobody has tried the others on.
const EVERYWHERE: Array[Kind] = [Kind.BIG_HEADS, Kind.PIES]
## The others only go with the maps where AI racers got round with them, by the
## folder of the map. See tests/rule_race_test.gd. Humvees and loose wheels are on
## none yet, because nobody has tried them.
const ALSO := {
	"levels": [Kind.LOW_GRAVITY, Kind.ICE, Kind.BUMPERS, Kind.GLUED, Kind.FAST],
	"golf": [Kind.LOW_GRAVITY, Kind.ICE, Kind.BUMPERS, Kind.GLUED, Kind.GOLD, Kind.FAST],
	"west": [Kind.BUMPERS, Kind.GLUED, Kind.GOLD, Kind.FAST],
	"army": [Kind.LOW_GRAVITY, Kind.ICE, Kind.BUMPERS, Kind.GLUED, Kind.GOLD, Kind.FAST],
	"mine": [Kind.LOW_GRAVITY, Kind.ICE, Kind.BUMPERS, Kind.GLUED, Kind.FAST],
	"space": [Kind.ICE, Kind.BUMPERS, Kind.FAST],
	"house": [Kind.BUMPERS, Kind.GLUED],
	"treehouse": [Kind.ICE, Kind.BUMPERS, Kind.GLUED, Kind.FAST],
}


static func name_of(rule: Kind) -> String:
	return NAMES[rule]


static func for_map(which: int) -> Array[Kind]:
	var found := EVERYWHERE.duplicate()
	if not Tracks.has_race(which):
		found.clear()
		return found
	found.append_array(ALSO.get(Tracks.scene_of(which).get_base_dir().get_file(), []))
	return found


## Which of these maps get one, by map. At least one race is always left without.
## Each rule turns up only once, and not the one that was just played.
static func draw(maps: Array, last := Kind.NONE) -> Dictionary:
	var offers := {}
	var races := maps.filter(Tracks.has_race)
	if not Settings.house_rules or races.size() < 2 or randf() > CHANCE:
		return offers
	races.shuffle()
	var used: Array[Kind] = [last]
	for which: int in races.slice(0, randi_range(1, mini(MOST_AT_ONCE, races.size() / 2))):
		var rule := one_for(which, used)
		if rule != Kind.NONE:
			offers[which] = rule
			used.append(rule)
	return offers


static func one_for(which: int, but_not: Array[Kind] = []) -> Kind:
	var fitting := for_map(which).filter(func(rule: Kind) -> bool: return rule not in but_not)
	return fitting.pick_random() if fitting else Kind.NONE
