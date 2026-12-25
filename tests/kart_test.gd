extends SceneTree
## Shared helpers for tests that drive a kart around the test box.
## Add "-- 0" (or 1, 2) when running a test to use a single kart.

var _failures := 0
var _box: Node3D
var _kart: Node
var _player: Node
## Clears out the parked karts and people, so nothing gets in the way.
var _empty_box := true
var _keep_bad_driver := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_box = load("res://levels/test_box.tscn").instantiate()
	root.add_child(_box)
	_kart = _box.get_node("Kart")
	_player = _box.get_node("Player")
	if _empty_box:
		_box.get_node("ParkedKarts").free()
		_box.get_node("People").free()
	elif not _keep_bad_driver:
		_box.get_node("People/BadDriver").free()
		_box.get_node("ParkedKarts/RovingKart").free()
	var only := OS.get_cmdline_user_args()
	var karts: Array = _box.garage if only.is_empty() else [_box.garage[int(only[0])]]
	for stats in karts:
		print("== ", stats.display_name)
		_kart.stats = stats
		await _test_kart(stats)
	await _test_once()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


## Runs for every kart.
func _test_kart(_stats: Resource) -> void:
	pass


## Runs once, after the karts.
func _test_once() -> void:
	pass


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)


func _restart(point: Vector3) -> void:
	_release()
	_kart.place_at(point, 0.0)
	if _player.kart != _kart:
		_player.get_in(_kart)
	await _wait(1.5)


func _hold(actions: Array, seconds: float) -> void:
	_release()
	for action in actions:
		Input.action_press(action)
	await _wait(seconds)
	_release()


func _release() -> void:
	for action in ["accelerate", "brake", "steer_left", "steer_right", "drift", "grab", "go_limp"]:
		Input.action_release(action)


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


func _check(what: String, passed: bool, detail := "") -> void:
	if not passed:
		_failures += 1
	print("  %s %s  %s" % ["ok  " if passed else "FAIL", what, detail])
