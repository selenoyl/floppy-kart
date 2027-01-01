class_name Dares
## Three small challenges a day, the same all day long. Missing one costs
## nothing. Kept in user://dares.cfg.

const FILE := "user://dares.cfg"
const A_DAY := 3
## Can be done anywhere, or not only on one map.
const ANYWHERE := -1

## Each is: its id, what to do, what to count, how many it takes, what it pays,
## which map it needs, and whether it has to be done in one go.
const ALL := [
	["races", "Finish 3 races", "races", 3, 60, ANYWHERE, false],
	["win", "Win a race", "wins", 1, 60, ANYWHERE, false],
	["podiums", "Finish in the top 3 twice", "podiums", 2, 60, ANYWHERE, false],
	["clean", "Finish a race without falling out", "clean_races", 1, 60, ANYWHERE, false],
	["rocket", "Boost off the line twice", "rocket_starts", 2, 40, ANYWHERE, false],
	["tricks", "Do 8 tricks", "tricks", 8, 50, ANYWHERE, false],
	["stack", "Run 2 boosts at once", "most_boosts", 2, 40, ANYWHERE, true],
	["fast", "Go 70 mph", "top_speed", 70, 50, ANYWHERE, true],
	["air", "Stay in the air for 2 seconds in a kart", "longest_air", 2, 50, ANYWHERE, true],
	["drift", "Drift for 40 seconds in all", "drift_seconds", 40, 50, ANYWHERE, false],
	["miles", "Drive 5 miles", "miles", 5, 60, ANYWHERE, false],
	["three", "Drive 10 seconds with a wheel missing", "three_wheels", 10, 50, ANYWHERE, false],
	["punch", "Land 12 punches", "punches", 12, 40, ANYWHERE, false],
	["knock", "Knock out 4 people", "knockouts", 4, 50, ANYWHERE, false],
	["pieces", "Punch someone to pieces", "blowups", 1, 50, ANYWHERE, false],
	["launch", "Launch 5 with your kart", "launches", 5, 50, ANYWHERE, false],
	["steal", "Take 2 karts from their drivers", "steals", 2, 60, ANYWHERE, false],
	["balls", "Hit 5 karts with tennis balls", "kart_balls", 5, 50, ANYWHERE, false],
	["jet", "Light a jetpack", "jets", 1, 40, ANYWHERE, false],
	["coins", "Collect 100 coins", "coins", 100, 50, ANYWHERE, false],
	["pool", "Sink 4 balls in the Break Room", "balls_sunk", 4, 40, ANYWHERE, false],
	["putt", "Sink 2 golf balls behind the Break Room", "putts", 2, 40, ANYWHERE, false],
	["blackjack", "Win 2 hands of blackjack", "blackjack_wins", 2, 40, ANYWHERE, false],
	["chicken", "Hit 2 chickens. They're fine.", "chickens", 2, 40, Tracks.LAB, false],
	["holes", "Drive into 2 holes on the mini golf course", "holes", 2, 50, Tracks.GOLF, false],
	["saloon", "Drive through the saloon twice", "saloons", 2, 50, Tracks.WEST, false],
	["leap", "Clear the giant jump in Boomtown", "giant_leaps", 1, 50, Tracks.WEST, false],
	["plane", "Drive through the cargo plane twice", "planes", 2, 50, Tracks.ARMY, false],
	["mine", "Finish a race in Crumple Mine", "mine_races", 1, 60, Tracks.MINE, false],
	["ore", "Get thrown by the ore launcher twice", "ore_launches", 2, 50, Tracks.SPACE, false],
	["bed", "Bounce off the bed twice", "bed_bounces", 2, 50, Tracks.HOUSE, false],
	["goals", "Score 2 goals in the Dummy Dome", "goals", 2, 50, Tracks.SOCCER, false],
	["flag", "Take a flag on Crash Island", "flag_captures", 1, 60, Tracks.ISLAND, false],
	["island", "Take out 8 enemies on Crash Island", "island_hits", 8, 50, Tracks.ISLAND, false],
	["ski", "Fly off the ski jump on Cold Snap", "ski_jumps", 1, 50, Tracks.SNOW, false],
	["city", "Take 2 flags in Wreckingham", "flag_captures", 2, 60, Tracks.CITY, false],
	["upstairs", "Take out 3 enemies a floor below you in Wreckingham", "floor_hits", 3, 50, Tracks.CITY, false],
	["fort", "Take out 20 Replacements at Fort Scrap", "replaced", 20, 50, Tracks.FORT, false],
	["boards", "Nail up 5 boards at Fort Scrap", "boards_nailed", 5, 50, Tracks.FORT, false],
	["rink", "Knock out 5 people at the roller rink", "rink_hits", 5, 50, Tracks.RINK, false],
	["fling", "Get flung by the giant branch", "flings", 1, 50, Tracks.TREE, false],
	["close", "Squeeze past traffic 5 times on Rush Hour", "close_calls", 5, 50, Tracks.HIGHWAY, false],
	["geyser", "Get launched by a geyser at Whiplash Bay", "geysers", 1, 50, Tracks.BAY, false],
	["abduct", "Get abducted at Lunar Impact", "abductions", 1, 50, Tracks.MOON, false],
	["mouse", "Get thrown by a giant mouse at Lunar Impact", "mice", 1, 50, Tracks.MOON, false],
	["wave", "Get swept away by the big wave at Whiplash Bay", "waves", 1, 50, Tracks.BAY, false],
]
enum { ID, WHAT, COUNTS, GOAL, PAYS, MAP, AT_ONCE }

## The day they are for, as a date.
static var day := ""
static var today: Array = []
## By id. Done ones are at their goal.
static var progress := {}

## Today's that aren't done, by what they count.
static var _open := {}
static var _is_changed := false


static func load_saved() -> void:
	var file := ConfigFile.new()
	if Settings.keeps_changes and file.load(FILE) == OK:
		day = str(file.get_value("dares", "day", ""))
		progress = file.get_value("dares", "progress", {})
		today = ALL.filter(func(dare: Array) -> bool: return dare[ID] in progress)
	refresh()


## Draws new ones if it is another day. Only between races, so nobody loses one
## at midnight just before the finish.
static func refresh(date := Time.get_date_string_from_system()) -> void:
	if date != day or today.size() < A_DAY:
		day = date
		today = pick(date)
		progress = {}
		for dare: Array in today:
			progress[dare[ID]] = 0.0
		_is_changed = true
		save()
	_open.clear()
	for dare: Array in today:
		if not is_done(dare):
			_open.get_or_add(dare[COUNTS], []).append(dare)


## The same all day, and only what can be done on the maps that are open.
static func pick(date: String) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(date)
	var left := ALL.filter(func(dare: Array) -> bool: return dare[MAP] == ANYWHERE or Tracks.is_open(dare[MAP]))
	var found := []
	for i in A_DAY:
		found.append(left.pop_at(dice.randi() % left.size()))
	return found


static func is_done(dare: Array) -> bool:
	return progress.get(dare[ID], 0.0) >= dare[GOAL]


## Told of everything Feats counts.
static func note(what: String, amount: float, is_at_once: bool) -> void:
	if what not in _open:
		return
	for dare: Array in _open[what].duplicate():
		var before: float = progress[dare[ID]]
		var now := maxf(before, amount) if is_at_once else before + amount
		if now == before:
			continue
		progress[dare[ID]] = minf(now, dare[GOAL])
		_is_changed = true
		if is_done(dare):
			_open[what].erase(dare)
			Feats.fresh.append(["", "Daily dare", dare[WHAT], "", 1, dare[PAYS]])
			Wallet.add(dare[PAYS])
			Wallet.save()
			save()


static func save() -> void:
	if not _is_changed or not Settings.keeps_changes:
		return
	var file := ConfigFile.new()
	file.set_value("dares", "day", day)
	file.set_value("dares", "progress", progress)
	if Watchdog.save(file, FILE) == OK:
		_is_changed = false
