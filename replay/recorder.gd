class_name ReplayRecorder
extends Node
## Remembers where all karts and dummies were for the last few seconds, and
## keeps the hardest hit of the race. Every PC does this for itself.

## Every actor is looked at once in this many steps. They take turns, so no step
## has much to do.
const EVERY := 3
const SAMPLES := 84
const LEAD := 1.7
const AFTERMATH := 2.0
## Slower than this and nobody wants to see it again.
const LEAST_HIT := 7.0
## What happens to the player is more fun to watch.
const MINE := 1.25
const STEPS_BEFORE_JUDGING := 3
const STEP := 1.0 / 60.0

class Actor:
	var node: Node3D
	## Which of the steps is this one's.
	var turn := 0
	## A kart is one thing, and a dummy as many as it has parts.
	var things: Array[Node3D] = []
	var ring: Array[Transform3D] = []
	var spare: Array[Transform3D] = []

	func _init(of: Node3D, made_of: Array[Node3D]) -> void:
		node = of
		things = made_of
		ring.resize(things.size() * SAMPLES)
		spare.resize(ring.size())

class Clip:
	var from := 0
	var hit := 0
	var to := 0
	var victim: Dummy
	var speed := 0.0
	## What the track's clock said at the hit.
	var time := 0.0
	var actors: Array[Actor] = []

static var is_wanted := DisplayServer.get_name() != "headless"

var track: RaceTrack
var race: Race
var best: Clip

var _actors: Array[Actor] = []
var _step := 0
## The rings are only good from here on.
var _good_from := 0
var _states := {}
## Dummies who just went limp, and when.
var _fresh := {}
var _next: Clip


func _ready() -> void:
	# After everything has moved.
	process_physics_priority = 60


func _physics_process(_delta: float) -> void:
	if race.phase != Race.Phase.RACING:
		if race.phase == Race.Phase.COUNTDOWN:
			_start_over()
		return
	if _step % 30 == 0:
		_find_actors()
	for i in range(_step % EVERY, _actors.size(), EVERY):
		var actor := _actors[i]
		if not is_instance_valid(actor.node):
			continue
		@warning_ignore("integer_division")
		var at := _step / EVERY % SAMPLES * actor.things.size()
		for thing in actor.things:
			actor.ring[at] = thing.global_transform
			at += 1
	_look_for_hits()
	_step += 1
	if _next and _step >= _next.to:
		_keep()


func _start_over() -> void:
	best = null
	_next = null
	_fresh.clear()
	_states.clear()
	_good_from = _step


func _find_actors() -> void:
	var known := {}
	for actor in _actors:
		if is_instance_valid(actor.node):
			known[actor.node] = true
	for kart: Kart in get_tree().get_nodes_in_group("karts"):
		if kart not in known and (kart.driver or kart.linear_velocity.length() > 1.0):
			_add(kart, [kart])
	for racer in race.racers:
		if is_instance_valid(racer.dummy) and racer.dummy not in known:
			var parts: Array[Node3D] = []
			parts.assign(racer.dummy.get_node("Parts").get_children())
			_add(racer.dummy, parts)


func _add(node: Node3D, things: Array[Node3D]) -> void:
	var actor := Actor.new(node, things)
	actor.turn = _actors.size() % EVERY
	_actors.append(actor)


func _look_for_hits() -> void:
	for racer in race.racers:
		var dummy := racer.dummy
		if not is_instance_valid(dummy):
			continue
		if dummy.state != _states.get(dummy):
			_states[dummy] = dummy.state
			if dummy.state == Dummy.State.LIMP:
				_fresh[dummy] = _step
	for dummy: Variant in _fresh.keys():
		if not is_instance_valid(dummy):
			_fresh.erase(dummy)
		elif _step >= _fresh[dummy] + STEPS_BEFORE_JUDGING:
			_judge(dummy, _fresh[dummy])
			_fresh.erase(dummy)


func _judge(dummy: Dummy, step: int) -> void:
	var speed := dummy.torso.linear_velocity.length() * (MINE if dummy == track.player else 1.0)
	if dummy.flopped or speed < LEAST_HIT or best and speed <= best.speed or _next and speed <= _next.speed:
		return
	_next = Clip.new()
	_next.victim = dummy
	_next.speed = speed
	_next.hit = step
	_next.from = maxi(step - roundi(LEAD / STEP), _good_from)
	_next.to = step + roundi(AFTERMATH / STEP)
	_next.time = track.time - (_step - step) * STEP


## The race is over, so whatever there is has to do.
func finish() -> Clip:
	if _next:
		_keep()
	return best


## Puts the rings away with the clip and goes on with the other ones, so nothing
## has to be copied.
func _keep() -> void:
	best = _next
	_next = null
	best.to = mini(best.to, _step - EVERY)
	best.actors.clear()
	for actor in _actors:
		var kept := Actor.new(actor.node, []) if is_instance_valid(actor.node) else null
		if kept:
			kept.turn = actor.turn
			kept.things = actor.things
			kept.ring = actor.ring
			best.actors.append(kept)
		actor.ring = actor.spare
		actor.spare = kept.ring if kept else actor.ring
	_good_from = _step


## Where one of an actor's things was at this step, in between samples too.
static func place_at(ring: Array[Transform3D], things: int, thing: int, turn: int, step: float) -> Transform3D:
	var sample := (step - turn) / EVERY
	var now := floori(sample)
	var a := ring[posmod(now, SAMPLES) * things + thing]
	var b := ring[posmod(now + 1, SAMPLES) * things + thing]
	# Someone who was put back on the road didn't fly there.
	if a.origin.distance_squared_to(b.origin) > 16.0:
		return a
	return a.interpolate_with(b, sample - now)
