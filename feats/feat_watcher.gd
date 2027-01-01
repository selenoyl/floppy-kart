class_name FeatWatcher
extends Node
## Watches the player for achievements. Each PC looks after its own player, and
## the host tells others about what only it can know, such as who hit whom.

const MPH := 2.237
const YARDS := 1.094
const FEET := 3.281
const MILES := 1.0 / 1609.0
const SECONDS_BETWEEN_SAVES := 30.0
const BIG := 20
const ROCKET_SECONDS := 0.5
const THEFT_SECONDS := 1.5
const ONLY_HOST_KNOWS: Array[String] = ["punches", "knockouts", "blowups", "launches", "zeros", "kart_balls", "balls_sunk", "pool_wins", "holes", "swats", "fores", "splashes", "bridges", "bridge_blasts", "giant_leaps", "trains", "saloons", "golden_sprees", "overboards", "poker_wins", "poker_straights", "poker_stacks", "shot_down", "sniped", "long_shots", "flattened", "shaken", "blackjack_wins", "blackjacks", "dealers", "putts", "aces", "golf_rounds", "golfers", "shafts", "ore_carts", "stamped", "drilled", "lasered", "bed_bounces", "toasted", "vacuumed", "pawed", "flings", "hives", "owls", "tree_falls", "goals", "saves", "own_goals", "close_calls", "waves", "crabs", "geysers", "abductions", "mice", "fondues", "roadkills", "semis", "tolls", "island_hits", "flag_captures", "flag_defenses", "air_raids", "planes_downed", "bridges_downed", "mined_rides", "floor_hits", "rink_hits", "crushed", "replaced", "giants_felled", "mechs_scrapped", "boards_nailed", "sentries", "bunker_buys"]

var _level: Level
var _me: Dummy
var _is_host := false
var _known := {}
var _until_save := SECONDS_BETWEEN_SAVES

var _state := Dummy.State.ON_FOOT
var _item := Item.Kind.NONE
var _air := 0.0
var _trick := 0
var _was_apart_myself := false
var _was_pied := false
var _was_jetting := false
var _was_glued := false
var _was_boosting := false
var _jet_from := 0.0
var _last_place := Vector3.ZERO
var _since_pulling := INF
var _has_fallen := false
var _phase := -1


func _ready() -> void:
	_level = get_parent()
	add_to_group("feats")
	_me = _level.player
	_is_host = _level.multiplayer.is_server()
	_last_place = _me.global_position
	if _level.has_node("Jukebox"):
		Feats.add("visits")
	_level.coins.changed.connect(func(amount: int) -> void:
		if amount > 0:
			Feats.add("coins", amount))


func _exit_tree() -> void:
	Feats.save()


## Host only: this one did something worth counting.
func credit(who: Dummy, what: String) -> void:
	if not _is_host:
		return
	if who == _me:
		_count(what)
	elif _level.sync:
		_level.sync.tell_feat(who, ONLY_HOST_KNOWS.find(what))


## Told by the host.
func hear(number: int) -> void:
	if number >= 0 and number < ONLY_HOST_KNOWS.size():
		_count(ONLY_HOST_KNOWS[number])


func _count(what: String) -> void:
	Feats.add(what)
	if what == _level.rings_for:
		_level.crosshair.ding()


func _physics_process(delta: float) -> void:
	if _is_host:
		_watch_everyone()
	if _me.kart:
		_watch_driving(delta)
	else:
		_watch_walking(delta)
	_watch_me(delta)
	_last_place = _me.global_position
	_until_save -= delta
	if _until_save <= 0.0:
		_until_save = SECONDS_BETWEEN_SAVES
		Feats.save()


func _watch_everyone() -> void:
	for dummy: Dummy in get_tree().get_nodes_in_group("dummies"):
		if dummy not in _known:
			_known[dummy] = true
			dummy.launched.connect(func(by: Dummy) -> void: credit(by, "launches"))
			dummy.tree_exiting.connect(func() -> void: _known.erase(dummy))


## Host only: what a hit did to someone, given how they were before it.
func judge(by: Dummy, victim: Dummy, was_limp: bool, was_apart: bool) -> void:
	if victim.is_in_pieces and not was_apart:
		credit(by, "blowups")
	if victim.state == Dummy.State.LIMP and not was_limp:
		credit(by, "knockouts")


func _watch_driving(delta: float) -> void:
	var kart := _me.kart
	if _me.state != Dummy.State.DRIVING:
		return
	var speed := kart.linear_velocity.length()
	Feats.reach("top_speed", floorf(speed * MPH))
	if speed > 2.0 and speed < 90.0:
		Feats.add("miles", speed * delta * MILES)
	_air = 0.0 if kart.wheels_on_ground > 0 or _me.is_jetting else _air + delta
	Feats.reach("longest_air", _air)
	if kart.drift_side != 0:
		Feats.add("drift_seconds", delta)
	if kart.trick > 0 and _trick <= 0:
		Feats.add("tricks")
	_trick = kart.trick
	Feats.reach("most_boosts", kart.boost_stack())
	var lost := kart.wheels_lost()
	Feats.reach("most_wheels_lost", lost)
	if lost and speed > 4.0:
		Feats.add("three_wheels", delta)
	var race := _race()
	if race and race.phase == Race.Phase.RACING and race.clock < ROCKET_SECONDS and kart.is_boosting and not _was_boosting:
		Feats.add("rocket_starts")
	_was_boosting = kart.is_boosting
	if _state != Dummy.State.DRIVING and kart.stats.gun == KartStats.Gun.CANNON:
		Feats.add("tanks")
	if _state != Dummy.State.DRIVING and _since_pulling < THEFT_SECONDS:
		_since_pulling = INF
		Feats.add("steals")


func _watch_walking(delta: float) -> void:
	_air = 0.0
	# Fists use the same bar, so only while hanging on to a kart.
	_since_pulling = 0.0 if _me.hanging_on and _me.pull_progress > 0.8 else _since_pulling + delta
	if _me.state == Dummy.State.ON_FOOT and _me.lost & (Dummy.LEG_L | Dummy.LEG_R):
		var step := (_me.global_position - _last_place).slide(Vector3.UP).length()
		if step < 0.5:
			Feats.add("hop_yards", step * YARDS)


func _watch_me(_delta: float) -> void:
	if _me.state == Dummy.State.LIMP and _state != Dummy.State.LIMP:
		_has_fallen = true
		if not _me.flopped:
			Feats.add("falls")
	_state = _me.state
	if _me.is_in_pieces and not _was_apart_myself:
		Feats.add("times_apart")
	_was_apart_myself = _me.is_in_pieces
	if _me.is_pied and not _was_pied:
		Feats.add("pies")
	_was_pied = _me.is_pied
	if _me.is_jetting and not _was_jetting:
		Feats.add("jets")
		_jet_from = _me.global_position.y
	if _me.is_jetting:
		Feats.reach("jet_feet", (_me.global_position.y - _jet_from) * FEET)
	_was_jetting = _me.is_jetting
	var is_glued := _me.kart != null and _level.items.is_glued(_me.kart)
	if is_glued and not _was_glued:
		Feats.add("glued")
	_was_glued = is_glued
	_watch_item()
	if _me.global_position.y < -9.0 and _last_place.y >= -9.0:
		Feats.add("falls_out")
	_watch_race()


func _watch_item() -> void:
	var item := _me.item
	if item == _item:
		return
	if _item == Item.Kind.MALFUNCTION and Malfunction.is_on(_level):
		Feats.add("malfunctions")
	_item = item
	if item == Item.Kind.NONE:
		return
	if not Weapon.is_one(item):
		Feats.reach("held_%d" % item, 1)
		var kinds := range(1, Item.COUNT + 1).filter(func(kind: int) -> bool: return Feats.counts.get("held_%d" % kind, 0) > 0)
		Feats.reach("kinds_held", kinds.size())
	elif Weapon.is_gun(item) and _race():
		Feats.add("guns_found")


func _race() -> Race:
	return _level.get_node_or_null("Race")


func _watch_race() -> void:
	var race := _race()
	if race == null or race.phase == _phase:
		return
	_phase = race.phase
	if _phase == Race.Phase.COUNTDOWN:
		_has_fallen = false
	var mine := race.racer_for(_me)
	if _phase != Race.Phase.RESULTS or mine == null or mine.finished_at < 0.0:
		return
	var count := race.racers.size()
	var had := Tracks.open_ones()
	if _level.has_node("Windmill"):
		Feats.add("golf_races")
	elif _level.has_node("Train"):
		Feats.add("west_races")
	elif _level.has_node("Barrage"):
		Feats.add("army_races")
	elif _level.has_node("Shaft"):
		Feats.add("mine_races")
	elif _level.has_node("Meteor"):
		Feats.add("space_races")
	elif _level.has_node("Vacuum"):
		Feats.add("house_races")
	elif _level.has_node("Catapult"):
		Feats.add("tree_races")
	elif _level.has_node("Traffic"):
		Feats.add("highway_races")
	elif _level.has_node("Coconuts"):
		Feats.add("bay_races")
	elif _level.has_node("Saucers"):
		Feats.add("moon_races")
	Feats.add("races")
	for track in Tracks.TO_PICK:
		if Tracks.is_open(track) and not had >> track & 1:
			Feats.announce("New track: %s" % Tracks.NAMES[track], "You can pick it from the menu now")
	if count > 1 and mine.place == 1:
		Feats.add("wins")
	if count > 3 and mine.place <= 3:
		Feats.add("podiums")
	if count >= 8 and mine.place == count:
		Feats.add("lasts")
	if count >= BIG:
		Feats.add("big_races")
		if mine.place == 1:
			Feats.add("big_wins")
	if not _has_fallen:
		Feats.add("clean_races")
	if _level.sync and _level.sync.people().size() > 1:
		Feats.add("friend_races")
		if _is_host:
			Feats.add("hosted_races")
	Feats.save()
