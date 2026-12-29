class_name StuntBowl
extends Level
## A stadium to mess about in: no laps and no clock, only stunts. StuntShell
## builds it and StuntScore keeps count of what the player gets up to.

const ADS_AT: Array[float] = [-44.0, 0.0, 44.0]
const PLACES_ACROSS := 10
const PLACE_GAP := 3.4
const FIRST_ROW := 36.0
const ROW_GAP := 5.0
const DELIVERY_HEIGHT := 5.0
const STICKY_SECONDS := 0.12
const WEIGHT_ON_WALLS := 0.5
const STURDINESS := 1.35
const PINS_AT := Vector3(0, 0, 58)
const PIN_GAP := 2.3
## Pins stand up again this long after the first one fell.
const PIN_SECONDS := 9.0
## Springs in the floor.
const SPRINGS: Array[Vector3] = [Vector3(12, 0, -34), Vector3(-12, 0, -34), Vector3(46, 0, 72), Vector3(-46, 0, -76), Vector3(46, 0, -60)]

## Past the loop and the corkscrew, over the buses through the hoop, and down the
## tower. See OpeningFlight.
const FLIGHTS := [
	[2.7, [Vector3(48, 27, 88), Vector3(30, 23, 80), Vector3(8, 18, 70)], [Vector3(8, 2, 0), Vector3(0, 3, -8), Vector3(-8, 4, -16)]],
	[2.2, [Vector3(-29, 4, 58), Vector3(-29, 5, 38), Vector3(-31, 5, 18)], [Vector3(-40, 7, 34), Vector3(-40, 7, 20), Vector3(-41, 5, -14)]],
	[2.1, [Vector3(42, 5.5, 44), Vector3(42, 9.4, 26), Vector3(42, 9.2, 13), Vector3(42, 7.6, 0)], [Vector3(42, 9, 13), Vector3(42, 8.6, 0), Vector3(40, 4, -20), Vector3(34, 3, -34)]],
	[2.4, [Vector3(2, 17, -72), Vector3(0, 14.5, -58), Vector3(0, 7.5, -44), Vector3(0, 6.5, -30), Vector3(0, 7.2, -13)], [Vector3(0, 9, -48), Vector3(0, 6, -34), Vector3(0, 5, -20), Vector3(0, 6.4, 0), Vector3(0, 2, 36)]],
]

## Set by the game, which shows everyone the place before they set off.
var has_opening := false
## Turn off to have the place without robots.
@export var has_robots := true

var shell: StuntShell
var pins: Array[RigidBody3D] = []
## While it is still there.
var opening: OpeningFlight
## The player's. Not there behind the start menu.
var score: StuntScore

var _karts: Array[Kart] = []
var _vehicles: Array[Kart] = []
## Host only: the robot in each slot, as [id, dummy].
var _robots := {}
var _taken_kart: Kart
var _pins_down_for := 0.0


func _enter_tree() -> void:
	for i in _grid_size():
		var kart: Kart = KART.instantiate()
		kart.name = "Kart%d" % i
		kart.stats = garage[i % garage.size()]
		$Karts.add_child(kart)
		_karts.append(kart)
	for parked: Array in parking():
		var kart: Kart = KART.instantiate()
		kart.name = "Vehicle%d" % _vehicles.size()
		kart.stats = parked[0]
		kart.position = parked[1]
		kart.rotation.y = parked[2]
		$Karts.add_child(kart)
		_vehicles.append(kart)
	for kart in _karts + _vehicles:
		kart.sticky_seconds = STICKY_SECONDS
		kart.weight_on_walls = WEIGHT_ON_WALLS
		kart.sturdiness = STURDINESS
	shell = make_shell()
	shell.name = "Shell"
	add_child(shell)
	move_child(shell, 0)
	for at in springs():
		var spring := SpringPlate.new()
		spring.position = at
		$Springs.add_child(spring, true)
	for row in pin_rows():
		for i in row + 1:
			var pin: RigidBody3D = preload("res://stunts/pin.tscn").instantiate()
			pin.name = "Pin%d" % pins.size()
			$Pins.add_child(pin)
			pins.append(pin)


func _ready() -> void:
	for i in _karts.size():
		_karts[i].place_at(spot(i) + Vector3.UP * 0.55, heading(i))
	_set_pins()
	super()
	if not is_show:
		score = StuntScore.new()
		score.name = "StuntScore"
		score.level = self
		add_child(score)
	if has_opening and not is_show and not flights().is_empty():
		opening = OpeningFlight.new()
		opening.name = "OpeningFlight"
		opening.level = self
		opening.flights = flights()
		opening.title = title()
		opening.subtitle = "Free roam"
		add_child(opening)
		var ghosts := GhostOpening.new()
		ghosts.name = "GhostOpening"
		ghosts.level = self
		add_child(ghosts)
	if multiplayer.is_server():
		if player.kart == null:
			player.get_in(_karts[0])
		_add_robots()
		if sync:
			sync.players_changed.connect(func() -> void: _add_robots.call_deferred())


#region What is here

func make_shell() -> StuntShell:
	return StuntShell.new()


func springs() -> Array[Vector3]:
	return SPRINGS


func pin_rows() -> int:
	return 4


## Things to drive that stand about: what, where and which way round.
func parking() -> Array:
	return [[MOTOR_POOL[0], Vector3(-24, 1.2, 62), 0.0], [MOTOR_POOL[1], Vector3(24, 1.2, 62), 0.0]]


## What a jump from there to here was besides time in the air, as pairs of a name
## and what it is worth.
func jumped(from: Vector3, to: Vector3, seconds: float) -> Array:
	var found := []
	if seconds > 0.4 and to.z - from.z > 11.0 and absf(from.x) < 5.0 and from.y > 2.0 and from.z < -20.0 and from.z > -36.0:
		found.append(["The Drop", 300.0])
	if seconds > StuntScore.LEAST_AIR and absf(from.x - 42.0) < 6.0 and absf(to.x - 42.0) < 7.0 and absf(to.z - from.z) > 27.0 and from.z > -6.0 and from.z < 32.0:
		found.append(["Bus jump", 400.0])
	return found


## What the screens say between stunts.
func title() -> String:
	return "The Stunt Bowl"


func flights() -> Array:
	return FLIGHTS

#endregion


## The player waits until the camera is back. The rest are playing already.
func is_done(dummy: Dummy) -> bool:
	return dummy == player and is_opening()


func is_opening() -> bool:
	return is_instance_valid(opening) and opening.is_flying


## Robots set off during it, except those with somebody in front of them.
func holds_back(slot: int) -> bool:
	return is_opening() and (slot >= PLACES_ACROSS or opening.is_waiting())


func all_karts() -> Array[Kart]:
	return _karts + _vehicles


## Those that belong to people rather than robots, by where they start.
func played_karts() -> Array[Kart]:
	if online == null:
		return [_karts[0]]
	var found: Array[Kart] = []
	for slot: int in online.members.values():
		if slot < _karts.size():
			found.append(_karts[slot])
	return found


func first_kart() -> Kart:
	return _karts[0]


func loose_parts() -> Array[Node3D]:
	var found: Array[Node3D] = []
	found.assign($Springs.get_children())
	return found


func spot(slot: int) -> Vector3:
	var place := slot % PLACES_ACROSS
	var side := 1.0 if place % 2 else -1.0
	return Vector3(side * ((place + 1) / 2) * PLACE_GAP, 0.1, FIRST_ROW + slot / PLACES_ACROSS * ROW_GAP)


## Which way that one faces.
func heading(_slot: int) -> float:
	return 0.0


func look_spots() -> Array[Vector3]:
	return [Vector3(0, 6, 40), Vector3(-30, 8, 0), Vector3(20, 10, -30), Vector3(30, 10, 40)]


func coin_spots() -> Array:
	var found := []
	var up := Vector3.UP * 0.9
	for stunt in shell.stunts:
		var every := 5 if stunt.name != "Camel humps" else 13
		for i in range(6, stunt.frames.size() - 3, every):
			var frame := stunt.frames[i]
			found.append([frame.origin + frame.basis.y * 0.9, Coins.GOLD if (i - 6) / every % 4 == 0 else Coins.SILVER])
	for hoop in shell.hoops:
		for i in 6:
			found.append([hoop * (Vector3(cos(i * TAU / 6.0), sin(i * TAU / 6.0), 0.0) * 0.55), Coins.GOLD])
	# Up on the deck, all the way round.
	var out := StuntShell.DECK_WIDTH / 2.0
	for i in 72:
		var way := Vector2.from_angle(i * TAU / 72.0)
		var core := shell.bowl - Vector2.ONE * shell.bend
		var at := Vector2(way.x * core.x * 1.4, way.y * core.y * 1.4).clamp(-core, core) + way * (shell.bend + out)
		found.append([Vector3(at.x, StuntShell.deck_height(), at.y) + up, Coins.GOLD if i % 6 == 0 else Coins.SILVER])
	return found


#region Who is here

func _grid_size() -> int:
	if online:
		return online.grid
	return clampi(Settings.robots + 1 if has_robots else 1, 1, Online.BIGGEST_GRID)


## Fills up with the chosen number of robots, in places nobody has.
func _add_robots() -> void:
	if not has_robots or not is_inside_tree():
		return
	var taken := [0]
	if sync:
		taken = online.members.values()
	for slot in _karts.size():
		if _robots.size() < Settings.robots and slot not in taken and slot not in _robots:
			_add_robot(slot)


func _add_robot(slot: int) -> void:
	var dummy: Dummy = WorldSync.DUMMY.instantiate()
	dummy.name = "Robot%d" % slot
	dummy.paint = WorldSync.PAINTS[slot]
	dummy.takes_items = true
	dummy.look = Showroom.with(Wheels.with(Outfit.random(0.3), Wheels.random()), Showroom.HOMEMADE)
	dummy.position = spot(slot)
	add_brain(dummy)
	dummy.get_node("Brain").slot = slot
	add_child(dummy, true)
	_robots[slot] = [sync.add_robot(dummy, slot) if sync else -slot, dummy]
	if _karts[slot].driver == null:
		_karts[slot].place_at(spot(slot) + Vector3.UP * 0.55, heading(slot))
		dummy.get_in(_karts[slot])


func add_brain(dummy: Dummy) -> void:
	var brain := StuntBrain.new()
	brain.name = "Brain"
	brain.level = self
	dummy.add_child(brain)


func robots_at(stunt: StuntShell.Stunt) -> int:
	return _robots.values().filter(func(robot: Array) -> bool: return robot[1].get_node("Brain").at_stunt == stunt).size()


func _be_a_show() -> void:
	super()
	add_brain(player)


func make_room(slot: int) -> void:
	_taken_kart = null
	if slot not in _robots:
		return
	var dummy: Dummy = _robots[slot][1]
	_taken_kart = dummy.kart
	if sync:
		sync.remove_robot(_robots[slot][0])
	dummy.leave_world()
	dummy.queue_free()
	_robots.erase(slot)


func player_arrived(_id: int, dummy: Dummy, slot: int) -> void:
	var kart := _taken_kart if _taken_kart else _karts[slot]
	if kart.driver and kart.driver != dummy:
		kart = _karts[slot]
	if kart.driver == null:
		if _taken_kart == null:
			kart.place_at(spot(slot) + Vector3.UP * 0.55, heading(slot))
		dummy.get_in(kart)

#endregion

## Drops the closest empty kart next to someone on foot.
func give_kart(dummy: Dummy) -> void:
	if dummy.kart:
		return
	var best: Kart = null
	for kart in _karts:
		if kart.driver == null and (best == null or kart.global_position.distance_to(dummy.global_position) < best.global_position.distance_to(dummy.global_position)):
			best = kart
	if best == null:
		return
	var at := dummy.global_position - dummy.global_position.slide(Vector3.UP).limit_length(1.0) * 3.0
	best.place_at(Vector3(at.x, maxf(dummy.global_position.y, 0.0) + DELIVERY_HEIGHT, at.z), dummy.global_rotation.y)
	best.fix()


## On foot it calls for a kart.
func _reset(dummy: Dummy) -> void:
	if dummy.kart:
		dummy.kart.flip_upright()
	elif dummy.state == Dummy.State.ON_FOOT:
		var near := dummy.nearest_kart()
		if near and near.is_tipped():
			near.flip_upright()
		else:
			give_kart(dummy)


func _rescue_kart(kart: Kart) -> void:
	var at := shell.keep_in_bowl(kart.global_position, 12.0)
	kart.place_at(Vector3(at.x, 1.0, at.z), kart.global_rotation.y)


func _rescue_dummy(dummy: Dummy) -> void:
	dummy.place_at(shell.keep_in_bowl(dummy.global_position, 12.0) * Vector3(1, 0, 1) + Vector3.UP * 0.3, 0.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if not multiplayer.is_server():
		return
	for kart in _karts + _vehicles:
		if shell.outside_by(kart.global_position) > StuntShell.DECK_WIDTH + 1.5:
			_rescue_kart(kart)
	_pins_down_for = _pins_down_for + delta if pins_down() > 0 else 0.0
	if _pins_down_for > PIN_SECONDS:
		_set_pins()


func pins_down() -> int:
	return pins.filter(func(pin: RigidBody3D) -> bool: return pin.global_basis.y.y < 0.75 or pin.global_position.y > 1.0).size()


func _set_pins() -> void:
	_pins_down_for = 0.0
	for row in pin_rows():
		for i in row + 1:
			var pin := pins[row * (row + 1) / 2 + i]
			pin.linear_velocity = Vector3.ZERO
			pin.angular_velocity = Vector3.ZERO
			pin.global_transform = Transform3D(Basis.IDENTITY, PINS_AT + Vector3((i - row / 2.0) * PIN_GAP, 0.02, row * PIN_GAP * 0.87))
			pin.reset_physics_interpolation()
			pin.sleeping = true
