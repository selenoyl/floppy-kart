class_name RaceTrack
extends Level
## What every race shares: the grid of karts, the robots, the prizes and the
## rows of coins.

signal race_over

const HUMVEE := preload("res://karts/stats/humvee.tres")
const GRID_ROW := 5.5
const PARKING_GAP := 3.2
## Races start by themselves once everyone from the lobby has loaded, or after
## this long at the very most.
const SECONDS_ALONE := 0.3
const SECONDS_FOR_STRAGGLERS := 90.0
## Then everyone picks the next map.
const SECONDS_BETWEEN_RACES := 15.0
## How fast a kart goes round by itself once its driver has finished.
const COASTING := 0.6
const COASTING_LANE := 4.0

## For 1st place, 2nd and so on.
const PRIZES: Array[int] = [80, 60, 45, 35, 25, 20, 15, 10]
## For everyone after those.
const LAST_PRIZE := 5
## How firmly other PCs' clocks follow the host's.
const CLOCK_CATCH_UP := 0.8
const MOST_CLOCK_ERROR := 1.0
const SPRAY_SPEED := 4.0

const COINS_IN_A_ROW := 5
const COIN_GAP := 3.0
const COIN_ROWS_EVERY := 58.0
const COIN_HEIGHT := 0.9

## Turn off to race only against other players.
@export var has_robots := true
@export var starts_by_itself := true

## The twist of this race, if it has one. Set before adding the level.
var rule: HouseRule.Kind = HouseRule.Kind.NONE
## The Grand Prix this race is part of, if any. Guests have no say in it.
var cup: Cup

## Runs everything that moves by itself here, the same for everyone.
var time := 0.0
## How far from the middle of the road spare karts wait, beyond the wall.
var parking_side := 17.0

var _sprays := {}
var _traps: Array[Node] = []
var _karts: Array[Kart] = []
## Host only: the robot in each slot, as [id, dummy].
var _robots := {}
## The race entry of a robot whose slot a player has just taken.
var _taken_over: Race.Racer
var _taken_kart: Kart
var _prop_starts := {}
var _has_won_prize := false
var _recorder: ReplayRecorder
var _has_shown_replay := false

## Whether everyone has moved on from the results.
var _has_gone_on := false

@onready var _road: TrackRoad = $Road
@onready var _race: Race = $Race
@onready var _rocket_start: RocketStart = $RocketStart


func _enter_tree() -> void:
	if online:
		rule = online.rule
		cup = online.cup
	for i in _grid_size():
		var kart: Kart = KART.instantiate()
		kart.name = "Kart%d" % i
		kart.stats = HUMVEE if rule == HouseRule.Kind.HUMVEES else garage[i % garage.size()]
		$Karts.add_child(kart)
		_karts.append(kart)


func _ready() -> void:
	if has_node("SandTraps"):
		_traps = $SandTraps.get_children()
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		if is_ancestor_of(prop):
			_prop_starts[prop] = prop.global_transform
	crowd = $Crowd
	for i in _karts.size():
		_karts[i].road = _road
		_line_up(i)
	super()
	items.road = _road
	if online:
		_race.points_so_far = online.points
	if cup:
		_race.points_so_far = cup.points
	_race.laps = online.laps if online else Settings.laps
	_race.changed.connect(_give_prize)
	var ghosts := GhostStart.new()
	ghosts.name = "GhostStart"
	ghosts.race = _race
	add_child(ghosts)
	if ReplayRecorder.is_wanted and not is_show:
		_recorder = ReplayRecorder.new()
		_recorder.track = self
		_recorder.race = _race
		add_child(_recorder)
		_race.changed.connect(_show_replay)
	if rule != HouseRule.Kind.NONE:
		var keeper := RuleKeeper.new()
		keeper.name = "RuleKeeper"
		keeper.rule = rule
		keeper.track = self
		keeper.race = _race
		add_child(keeper)
	if multiplayer.is_server() and player.kart == null:
		player.get_in(first_kart())
	if multiplayer.is_server():
		give_own_kart(player)
		_fill_grid()
		_park_spares()
		if sync:
			sync.players_changed.connect(_on_players_changed)
		if starts_by_itself:
			_race.time_to_start.connect(_on_time_to_start)
			_race.changed.connect(_on_race_changed)
			_race.start_in(0.0 if is_show else SECONDS_FOR_STRAGGLERS if online else SECONDS_ALONE)


func racer_of(dummy: Dummy) -> Race.Racer:
	return _race.racer_for(dummy)


func first_kart() -> Kart:
	return _karts[0]


func spot(slot: int) -> Vector3:
	var beside := 2.4 if slot % 2 else -2.4
	return _road.place_on(_grid_distance(slot), _grid_side(slot) + beside * 0.6, 0.1).origin


## Rows of silver along the road, swinging from side to side, and gold where it
## takes some nerve: over the big jump, round the stunts and by the walls.
func coin_spots() -> Array:
	var found := []
	var row := 0
	var distance := 45.0
	while distance < _road.length - 30.0:
		var end := distance + COINS_IN_A_ROW * COIN_GAP
		if not _road.is_near_jump(end, 30.0) and not _road.is_in_stunt(distance) and not _road.is_in_stunt(end):
			for i in COINS_IN_A_ROW:
				var side := sin(row * 1.9 + i * 0.22) * 4.6
				found.append([_road.place_on(distance + i * COIN_GAP, side, COIN_HEIGHT).origin, Coins.SILVER])
			if row % 4 == 2:
				var edge := (_road.edge - 1.4) * (1.0 if row % 8 == 2 else -1.0)
				found.append([_road.place_on(distance + 28.0, edge, COIN_HEIGHT).origin, Coins.GOLD])
		row += 1
		distance += COIN_ROWS_EVERY
	for stunt in _road.stunts():
		for i in 4:
			found.append([_road.place_on(lerpf(stunt.x, stunt.y, (i + 0.5) / 4.0), 0.0, COIN_HEIGHT).origin, Coins.GOLD])
	if _road.has_jump():
		found.append_array(_jump_coins())
	return found


func _jump_coins() -> Array:
	var found := []
	for i in 5:
		var share := i / 4.0
		var place := _road.place_on(lerpf(_road.jump_from, _road.jump_to, share)).origin
		place.y = lerpf(_road.place_on(_road.jump_from - 0.5).origin.y, _road.place_on(_road.jump_to + 0.5).origin.y, share) + 1.2 + sin(share * PI) * 1.8
		found.append([place, Coins.RED if i == 2 else Coins.GOLD])
	return found


func _give_prize() -> void:
	if _race.phase != Race.Phase.RESULTS:
		_has_won_prize = false
	elif not _has_won_prize and not is_show:
		var racer := _race.racer_for(player)
		if racer:
			_has_won_prize = true
			coins.win(PRIZES[racer.place - 1] if racer.place <= PRIZES.size() else LAST_PRIZE)


## The hardest hit once more, before the results.
func _show_replay() -> void:
	if _race.phase != Race.Phase.RESULTS:
		_has_shown_replay = false
	elif not _has_shown_replay:
		_has_shown_replay = true
		while _recorder.is_busy() and _race.phase == Race.Phase.RESULTS:
			await get_tree().physics_frame
			if not is_inside_tree():
				return
		if _race.phase != Race.Phase.RESULTS or _has_gone_on:
			return
		var clip := _recorder.finish()
		if clip and _input.is_listening:
			var replay := Replay.new()
			replay.name = "Replay"
			replay.track = self
			replay.clip = clip
			add_child(replay)


func make_room(slot: int) -> void:
	_taken_over = null
	_taken_kart = null
	if slot in _robots:
		_taken_over = _race.racer_for(_robots[slot][1])
		_taken_kart = _robots[slot][1].kart
		_remove_robot(slot)


## Takes over the kart and position of the robot that had this slot, if any.
func player_arrived(id: int, dummy: Dummy, slot: int) -> void:
	var kart := _taken_kart if _taken_kart else _karts[slot]
	if kart.driver == null:
		if _taken_kart == null:
			_line_up(slot)
		dummy.get_in(kart)
	give_own_kart(dummy)
	if _taken_over:
		_taken_over.id = id
		_taken_over.dummy = dummy
		_taken_over.points = 0
	elif _race.phase in [Race.Phase.COUNTDOWN, Race.Phase.RACING]:
		_race.racers.append(_racer(id, slot, dummy))


func place_share(dummy: Dummy) -> float:
	var racer := _race.racer_for(dummy)
	return (racer.place - 1.0) / maxf(_race.racers.size() - 1.0, 1.0) if racer else 0.5


## A kart left behind by someone else goes back to being homemade.
func give_own_kart(dummy: Dummy) -> void:
	if dummy.kart == null or not multiplayer.is_server() or rule == HouseRule.Kind.HUMVEES or _race.phase not in [Race.Phase.WAITING, Race.Phase.COUNTDOWN]:
		return
	var bought := Showroom.ridden(dummy.look)
	if bought != Showroom.HOMEMADE:
		dummy.kart.stats = Showroom.karts()[bought - 1]
	elif dummy.kart.stats in Showroom.karts():
		dummy.kart.stats = garage[_karts.find(dummy.kart) % garage.size()]


## Puts a kart and its driver back on the road. Only tests use this.
func give_kart(dummy: Dummy) -> void:
	var kart := dummy.kart if dummy.kart else dummy.nearest_kart(INF)
	if kart == null:
		return
	var place := _road.place_on(_race.rescue_distance(dummy), 0.0, 0.8)
	kart.place_at(place.origin, place.basis.get_euler().y)
	if dummy.kart == null:
		dummy.get_in(kart)


## Finished, so the kart drives itself while its driver watches the others.
func is_done(dummy: Dummy) -> bool:
	var racer := _race.racer_for(dummy)
	return racer != null and (_race.phase == Race.Phase.RESULTS or _race.phase == Race.Phase.RACING and racer.finished_at >= 0.0)


## The kart would go on collecting for somebody who is watching others.
func is_past_coins(dummy: Dummy) -> bool:
	return is_done(dummy)


func drive_itself(kart: Kart) -> Vector2:
	var angle := _road.turn_needed(kart, COASTING_LANE)
	return Vector2(clampf(angle * 2.5, -1.0, 1.0), COASTING * (1.0 if absf(angle) < 0.5 else 0.5))


func press(dummy: Dummy, presses: int) -> void:
	if _race.phase == Race.Phase.COUNTDOWN or _race.phase == Race.Phase.WAITING and starts_by_itself:
		presses &= PlayerInput.NEXT_KART
	elif _race.phase == Race.Phase.RACING:
		presses &= ~PlayerInput.NEXT_KART
	super(dummy, presses)


func _unhandled_input(event: InputEvent) -> void:
	if not multiplayer.is_server() or not event.is_action_pressed("start_race"):
		return
	if _race.phase == Race.Phase.WAITING:
		_start_race()
	elif _race.phase == Race.Phase.RESULTS:
		_go_on()
	else:
		_race.skip_ahead()


func _process(delta: float) -> void:
	super(delta)
	# Also in the moment before it, for whoever is on the gas already.
	var is_held := _race.phase == Race.Phase.COUNTDOWN or _race.phase == Race.Phase.WAITING and starts_by_itself or online != null and not online.is_everyone_in and starts_by_itself
	for kart in _karts:
		kart.is_held = is_held or _rocket_start.is_choking(kart)
	var is_waiting := _race.phase == Race.Phase.WAITING and _race.starts_in > SECONDS_ALONE
	if is_waiting and multiplayer.is_server() and _is_everyone_here():
		_race.start_in(SECONDS_ALONE)


func _physics_process(delta: float) -> void:
	super(delta)
	time += delta
	if _race.phase == Race.Phase.RACING:
		var error := _race.clock - time
		time += error if absf(error) > MOST_CLOCK_ERROR else error * CLOCK_CATCH_UP * delta
	if _traps:
		for kart in _karts:
			_feel_sand(kart)


## The clock for things drawn between two steps.
func drawn_time() -> float:
	return time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second


func _feel_sand(kart: Kart) -> void:
	kart.is_in_sand = kart.is_on_ground() and _traps.any(func(trap: SandTrap) -> bool: return trap.holds(kart.global_position))
	if kart.is_in_sand and kart not in _sprays:
		var spray: CPUParticles3D = $Spray.duplicate()
		kart.add_child(spray)
		spray.position = Vector3(0, 0.05, 0.6)
		_sprays[kart] = spray
	if kart in _sprays:
		_sprays[kart].emitting = kart.is_in_sand and kart.linear_velocity.length() > SPRAY_SPEED


func _start_race() -> void:
	for prop: RigidBody3D in _prop_starts:
		prop.global_transform = _prop_starts[prop]
		prop.linear_velocity = Vector3.ZERO
		prop.angular_velocity = Vector3.ZERO
		prop.reset_physics_interpolation()
	items.clear()
	crowd.go_home()
	_fill_grid()
	var entrants: Array[Race.Racer] = []
	if sync:
		for id: int in sync.people():
			entrants.append(_racer(id, sync.players[id].slot, sync.players[id].dummy))
	else:
		entrants.append(_racer(1, 0, player))
		if is_show:
			player.get_node("Brain").get_ready()
	for slot: int in _robots:
		entrants.append(_racer(_robots[slot][0], slot, _robots[slot][1]))
		_robots[slot][1].get_node("Brain").get_ready()
	for racer in entrants:
		racer.dummy.place_at(spot(racer.slot), 0.0)
	for i in _karts.size():
		_line_up(i)
	for racer in entrants:
		racer.dummy.get_in(_karts[racer.slot])
	_park_spares()
	_race.start(entrants)


func _is_everyone_here() -> bool:
	return online.is_everyone_in and online.members.keys().all(func(id: int) -> bool: return id in sync.players or id not in online.loaded)


func _on_time_to_start() -> void:
	if _race.phase == Race.Phase.RESULTS:
		_go_on()
	else:
		_start_race()


## On to the next map. With nobody there to ask, the same race starts again.
func _go_on() -> void:
	if _has_gone_on:
		return
	if online == null and race_over.get_connections().is_empty():
		_start_race()
		return
	_has_gone_on = true
	_race.starts_in = -1.0
	if cup:
		cup.count(_race)
	if online:
		online.open_vote()
	else:
		race_over.emit()


func _on_race_changed() -> void:
	if _race.phase == Race.Phase.RESULTS and _race.starts_in < 0.0 and not _has_gone_on:
		_race.start_in(SECONDS_BETWEEN_RACES + (_recorder.seconds_left() if _recorder else 0.0))


## Adds the chosen number of robots, or as many as fit.
func _fill_grid() -> void:
	if not has_robots:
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
	dummy.look = Showroom.with(Wheels.with(Outfit.random(0.3), Wheels.random()), Showroom.random())
	if cup and cup.look_of_robot(slot) >= 0:
		dummy.look = cup.look_of_robot(slot)
	dummy.position = spot(slot)
	_add_brain(dummy)
	add_child(dummy, true)
	_robots[slot] = [sync.add_robot(dummy, slot) if sync else -slot, dummy]
	if _karts[slot].driver == null:
		_line_up(slot)
		dummy.get_in(_karts[slot])
		give_own_kart(dummy)


func _add_brain(dummy: Dummy) -> void:
	var brain := RacerBrain.new()
	brain.name = "Brain"
	brain.level = self
	brain.road = _road
	brain.race = _race
	brain.wits = randf()
	brain.skill = lerpf(0.85, 0.98, brain.wits)
	dummy.add_child(brain)


## Everyone races by themselves, straight away.
func _be_a_show() -> void:
	super()
	_add_brain(player)
	_race.tour_seconds = 0.0


func _remove_robot(slot: int) -> void:
	var dummy: Dummy = _robots[slot][1]
	sync.remove_robot(_robots[slot][0])
	dummy.leave_world()
	dummy.queue_free()
	_robots.erase(slot)


## Fills the gap when a player leaves, unless a race is on.
func _on_players_changed() -> void:
	if _race.phase in [Race.Phase.WAITING, Race.Phase.RESULTS]:
		_fill_grid.call_deferred()


func _racer(id: int, slot: int, dummy: Dummy) -> Race.Racer:
	var racer := Race.Racer.new()
	racer.id = id
	racer.slot = slot
	racer.dummy = dummy
	return racer


## Puts a kart in its place on the starting grid.
func _line_up(slot: int) -> void:
	var place := _road.place_on(_grid_distance(slot), _grid_side(slot), 0.65)
	_karts[slot].place_at(place.origin, place.basis.get_euler().y)


## Moves karts nobody is in off the road, or they'd block the finish line.
func _park_spares() -> void:
	for slot in _karts.size():
		if _karts[slot].driver == null:
			var place := _road.place_on(-slot * PARKING_GAP, parking_side)
			_karts[slot].place_at(Vector3(place.origin.x, _road.ground_height + 0.65, place.origin.z), place.basis.get_euler().y - PI / 2.0)


func _grid_size() -> int:
	if online:
		return online.grid
	return clampi(Settings.robots + 1 if has_robots else 1, Online.SMALLEST_GRID, Online.BIGGEST_GRID)


## Two abreast, or three when there are many.
func _grid_distance(slot: int) -> float:
	if _karts.size() <= Online.SMALLEST_GRID:
		return -4.0 - slot * GRID_ROW * 0.5
	@warning_ignore("integer_division")
	return -4.0 - (slot / 3) * GRID_ROW - (slot % 3) * 1.6


func _grid_side(slot: int) -> float:
	if _karts.size() <= Online.SMALLEST_GRID:
		return 3.0 if slot % 2 else -3.0
	return (slot % 3 - 1) * 4.8


func _rescue_kart(kart: Kart) -> void:
	var place := _road.place_on(_road.before_stunts(_road.distance_along(kart.global_position)), 0.0, 1.0)
	kart.place_at(place.origin, place.basis.get_euler().y)


func _rescue_dummy(dummy: Dummy) -> void:
	var place := _road.place_on(_race.rescue_distance(dummy), 0.0, 0.5)
	dummy.place_at(place.origin, place.basis.get_euler().y)


## Only turns tipped-over karts back on their wheels.
func _reset(dummy: Dummy) -> void:
	var kart := dummy.kart if dummy.kart else dummy.nearest_kart()
	if kart and kart.is_tipped():
		kart.flip_upright()
