class_name Alert
extends Node
## A malfunction: the whole base takes the race for an attack. Soldiers beside
## the road open fire, crews drive whatever is parked up onto it, and the mortars
## pick out racers. Only the host does any of it; other PCs hand out the guns.

const SECONDS := 60.0
## So many crews at first, and then another now and then.
const CREWS := 5
const SECONDS_BETWEEN_MORE := 7.0
## Everyone gets a gun one by one, so that it doesn't start all at once.
const ARMING_SECONDS := 3.0
const BETWEEN_CREWS := 0.7
const ANY_HUMAN := 0.6

var level: ArmyTrack

var _time := 0.0
var _soldiers: Array[Soldier] = []
var _crews := 0
var _until_crew := 1.5


static func gun_of(number: int, dummy: Dummy) -> Item.Kind:
	if dummy.is_unmovable:
		return Item.Kind.NONE
	return Item.Kind.BAZOOKA if number % 7 == 3 else Item.Kind.RIFLE


func _ready() -> void:
	for i in level.crowd.people.size():
		var dummy := level.crowd.people[i]
		if gun_of(i, dummy) == Item.Kind.NONE:
			continue
		var soldier := Soldier.new(dummy, self)
		soldier.gun = gun_of(i, dummy)
		soldier.starts_at = ARMING_SECONDS * fposmod(i * 0.618, 1.0)
		_soldiers.append(soldier)
	if multiplayer.is_server():
		for soldier in _soldiers:
			soldier.dummy.get_node("Brain").orders = soldier
		level.get_node("Barrage").hunt(SECONDS - 4.0)


## Also when a new race starts in the middle of it.
func _exit_tree() -> void:
	if level.has_node("Barrage"):
		level.get_node("Barrage").stop()
	for soldier in _soldiers:
		if not is_instance_valid(soldier.dummy):
			continue
		soldier.stand_down()
		if multiplayer.is_server():
			soldier.dummy.get_node("Brain").orders = null


func _physics_process(delta: float) -> void:
	_time += delta
	for soldier in _soldiers:
		soldier.hold_gun(_time)
	_until_crew -= delta
	if multiplayer.is_server() and _until_crew < 0.0 and _time < SECONDS - 10.0:
		_crews += 1
		_until_crew = BETWEEN_CREWS if _crews < CREWS else SECONDS_BETWEEN_MORE
		_man_something()


## Puts a soldier nobody is looking at into something that is parked.
func _man_something() -> void:
	var road := level.items.road
	# What is parked at the bottom of the ditch would never get up here in time.
	var vehicles := level.parked_vehicles().filter(func(vehicle: Kart) -> bool:
		var place := vehicle.global_position
		return absf(place.y - road.place_on(road.distance_along(place)).origin.y) < 4.0)
	if vehicles.is_empty():
		return
	# Tanks first. They are funnier.
	vehicles.shuffle()
	vehicles.sort_custom(func(a: Kart, b: Kart) -> bool: return a.stats.has_treads and not b.stats.has_treads)
	var vehicle: Kart = vehicles[0] if _crews % 3 else vehicles[-1]
	var free := _soldiers.filter(func(soldier: Soldier) -> bool:
		return soldier.dummy.state == Dummy.State.ON_FOOT and not soldier.is_crew)
	var unseen := free.filter(func(soldier: Soldier) -> bool: return not level.crowd.is_watched(soldier.dummy.global_position))
	if unseen.is_empty():
		unseen = free
	if unseen.is_empty():
		return
	var soldier: Soldier = unseen.pick_random()
	soldier.is_crew = true
	var dummy := soldier.dummy
	dummy.process_mode = Node.PROCESS_MODE_INHERIT
	dummy.item = Item.Kind.NONE
	dummy.place_at(vehicle.global_position + vehicle.global_basis.x * 2.0, vehicle.global_rotation.y)
	dummy.get_in(vehicle)


## Whoever is still racing, or was thrown out while doing so.
func targets() -> Array[Dummy]:
	var found: Array[Dummy] = []
	for racer in level._race.racers:
		if racer.finished_at < 0.0 and is_instance_valid(racer.dummy) and not racer.dummy.is_in_pieces:
			found.append(racer.dummy)
	if found.is_empty():
		found.append(level.player)
	return found


## The closest one, but players count as closer than they are.
func target_near(place: Vector3, reach: float) -> Dummy:
	var best: Dummy = null
	for dummy in targets():
		var gap := dummy.global_position.distance_to(place)
		if gap > reach:
			continue
		gap *= 1.0 if dummy.has_node("Brain") else ANY_HUMAN
		if best == null or gap < best.get_meta("gap"):
			best = dummy
			best.set_meta("gap", gap)
	return best
