extends SceneTree
## Falls into the net under the jump, or the water there, all over the place.
## Everyone has to be back on the road after one bounce, whatever stands around.
## Run: MAP=lab|golf|west|army WHAT=kart|foot godot --headless --fixed-fps 60 --path . -s tests/net_test.gd

const MAPS := {
	lab = ["res://levels/lab_track.tscn", "BounceNet"], golf = ["res://golf/golf_track.tscn", "Pond"],
	west = ["res://west/west_track.tscn", "River"], army = ["res://army/army_track.tscn", "BounceNet"],
}
const MOST_SECONDS := 16.0
## Of the size of it, from one side to the other.
const PLACES: Array[float] = [-0.44, -0.22, 0.0, 0.22, 0.42]

var _failures := 0
var _box: Node
var _me: Node
var _kart: Node
var _net: Node
var _is_kart := true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(3)
	load("res://menu/settings.gd").keeps_changes = false
	var map: Array = MAPS[OS.get_environment("MAP") if OS.has_environment("MAP") else "west"]
	_is_kart = OS.get_environment("WHAT") != "foot"
	_box = load(map[0]).instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_me = _box.get_node("Player")
	_kart = _me.kart
	_net = _box.get_node(map[1])
	await _frames(40)
	for person: Node in _box.crowd.people:
		person.process_mode = Node.PROCESS_MODE_DISABLED
	_me.set_process(false)
	await _fall_all_over("")
	if _box.has_node("Bridge"):
		_box.get_node("Race").flags = 3
		await _frames(30)
		await _fall_all_over(" with the bridge gone")
	await _keep_missing()
	print("%d failure(s)" % _failures)
	quit(mini(_failures, 1))


func _fall_all_over(when: String) -> void:
	var shape: Node3D = _net.get_node("Shape")
	var box: AABB = shape.shape.get_debug_mesh().get_aabb()
	var stuck := []
	var count := 0
	for along in PLACES:
		for across in PLACES:
			var at: Vector3 = shape.global_transform * (box.get_center() + Vector3(along * box.size.x, box.size.y / 2.0 + 3.5, across * box.size.z))
			var bounces := await _fall(at)
			if bounces < 0:
				continue
			count += 1
			if bounces != 1:
				stuck.append("%s: %d" % [at.round(), bounces])
	# Not all of a pond that isn't square is a pond.
	_check("%s out after one bounce%s" % ["karts get" if _is_kart else "people get", when], count > 12 and stuck.is_empty(), "%d falls, not from %s" % [count, stuck])


## Falling short again and again can't go on forever.
func _keep_missing() -> void:
	await _fall(_net.global_position + Vector3.UP * 4.0)
	var road: Node = _net.road
	var tries := 1
	while tries < 5 and road.distance_along(_net._place_of(_kart if _is_kart else _me)) < road.jump_to:
		_net._age += 15.0
		tries += 1
		await _fall(_net.global_position + Vector3.UP * 4.0, false)
	_check("the third miss in a row gets them across", tries == 3, "%d tries" % tries)


## How many bounces it took to get out, 99 if they never did, and -1 if there is
## no net right there.
func _fall(at: Vector3, is_first := true) -> int:
	_net._flying.clear()
	if is_first:
		_net._fell_in.clear()
		_net._misses.clear()
	var who: Node3D = _kart if _is_kart else _me
	if _is_kart:
		_kart.fix()
		if _me.kart != _kart:
			_me.place_at(at + Vector3.UP * 3.0, 0.0)
			_me.get_in(_kart)
	elif _me.kart:
		_me.climb_out()
		await _frames(90)
	who.place_at(at, 0.0)
	var bounces := 0
	var was_flying := false
	var on_road := 0
	for i in int(MOST_SECONDS * 60.0):
		await physics_frame
		var is_flying: bool = who in _net._flying
		bounces += int(is_flying and not was_flying)
		was_flying = is_flying
		var spot: Vector3 = _net._place_of(who)
		var is_there: bool = spot.y > _net._lip(who) - 4.0 and (_kart.wheels_on_ground > 2 if _is_kart else _me.state == Dummy.State.ON_FOOT)
		on_road = on_road + 1 if is_there else 0
		if bounces > 0 and on_road > 30:
			return bounces
		if bounces == 0 and i > 150:
			return -1
		if bounces > 3:
			break
	return 99


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(what: String, is_right: bool, more := "") -> void:
	print("  %s  %s  %s" % ["ok " if is_right else "FAIL", what, more])
	_failures += int(not is_right)
