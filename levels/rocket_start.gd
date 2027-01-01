class_name RocketStart
extends Node
## Hitting the accelerator right on GO, or just before, gives a boost. Too early
## and the engine chokes. Each PC judges its own player, so lag doesn't matter.

enum Result { BOOST, CHOKE }

## Seconds before GO.
const EARLIEST := 1.1
const CHOKES_BEFORE := 2.0
## Seconds after GO.
const LATEST := 0.35
const BOOST_SECONDS := 1.0
const CHOKE_SECONDS := 0.9
const ROBOT_CHANCE := 0.25

@export var race: Race
@export var player: Dummy

var _held_since := -1.0
var _was_counting := false
## Just after GO, for anyone who hadn't touched the accelerator yet.
var _can_still_boost := false
## Karts that can't move yet, and how long for.
var _choking := {}

@onready var _level: Level = get_parent()


func is_choking(kart: Kart) -> bool:
	return _choking.has(kart)


func _physics_process(delta: float) -> void:
	for kart: Variant in _choking.keys():
		_choking[kart] -= delta
		if _choking[kart] <= 0.0 or not is_instance_valid(kart):
			_choking.erase(kart)
	var is_counting := race.phase == Race.Phase.COUNTDOWN and not race.is_touring()
	if is_counting:
		if player.kart == null or player.kart.throttle < 0.5:
			_held_since = -1.0
		elif _held_since < 0.0:
			_held_since = race.clock
	elif _was_counting and race.phase == Race.Phase.RACING:
		_go()
	elif _can_still_boost:
		if race.clock > LATEST:
			_can_still_boost = false
		elif player.kart and player.kart.throttle >= 0.5:
			_can_still_boost = false
			_start_with(Result.BOOST)
	_was_counting = is_counting


func _go() -> void:
	_can_still_boost = _held_since < 0.0
	if _held_since >= CHOKES_BEFORE:
		_start_with(Result.CHOKE)
	elif _held_since >= 0.0 and _held_since <= EARLIEST:
		_start_with(Result.BOOST)
	_held_since = -1.0
	if multiplayer.is_server():
		for racer: Race.Racer in race.present():
			if racer.id <= 0 and randf() < ROBOT_CHANCE:
				_give(racer.dummy, Result.BOOST)


func _start_with(result: Result) -> void:
	if race.racer_for(player) == null:
		return
	_give(player, result)
	if not multiplayer.is_server():
		_tell_host.rpc_id(1, result)


@rpc("any_peer", "reliable")
func _tell_host(result: Result) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and _level.sync and id in _level.sync.players and race.phase == Race.Phase.RACING and race.clock < 1.5:
		_give(_level.sync.players[id].dummy, result)


func _give(dummy: Dummy, result: Result) -> void:
	var kart := dummy.kart
	if kart == null:
		return
	if result == Result.BOOST:
		kart.boost(Kart.Boost.START, BOOST_SECONDS)
	elif result == Result.CHOKE:
		_choking[kart] = CHOKE_SECONDS
		if multiplayer.is_server():
			_level.items.happen(Items.Event.POP, kart.global_position)
