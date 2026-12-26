extends SceneTree
## Hosting for friends on the internet, against a pretend router. Needs python3.
## Run: godot --headless --path . -s tests/doorway_test.gd

const PORT := 24850
const HOST := preload("res://online/online.gd")

var _failures := 0
var _log := ProjectSettings.globalize_path("user://fake_router.log")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var codes: GDScript = load("res://online/join_code.gd")
	var home: String = _new_online("Probe").home_address()
	await _try("good", codes.from_address("11.22.33.44"), true, ["open %d UDP 7200" % PORT, "close %d UDP" % PORT])
	await _try("permanent", codes.from_address("11.22.33.44"), true, ["open %d UDP 0" % PORT, "close %d UDP" % PORT])
	await _try("refuses", codes.from_address("11.22.33.44"), false, [])
	await _try("shared", codes.from_address("203.0.113.9"), false, [])
	await _try("", codes.from_address(home), false, [])
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


## Hosts with a router that acts like that, or none at all, and has a friend in
## the same home join.
func _try(behaviour: String, code: String, is_open: bool, expected_log: Array) -> void:
	print("== router: ", behaviour if behaviour else "none")
	DirAccess.remove_absolute(_log)
	var router := -1
	if behaviour:
		router = OS.create_process("python3", [ProjectSettings.globalize_path("res://tests/fake_router.py"), behaviour, _log])
		await _until(func() -> bool: return "ready" in _read_log(), 10.0)
	var host: Node = _new_online("Host")
	host.doorway.address_servers = ["127.0.0.1:24856"] as Array[String]
	_check("starts hosting", host.host() == "" and host.is_host())
	var began := Time.get_ticks_msec()
	await _until(func() -> bool: return host.code != "", 15.0)
	_check("the code is for the right address", host.code == code, "%s after %.1f s" % [host.code, (Time.get_ticks_msec() - began) / 1000.0])
	_check("knows whether friends elsewhere can join", host.is_open_to_internet == is_open)

	var friend: Node = _new_online("Friend")
	var joined := [false]
	friend.joined_lobby.connect(func() -> void: joined[0] = true)
	friend.join(host.code)
	await _until(func() -> bool: return joined[0], 5.0)
	_check("a friend in the same home gets in", joined[0] and host.members.size() == 2)
	friend.leave()
	host.leave()
	await _until(func() -> bool: return host.doorway._threads.is_empty(), 5.0)
	var lines := Array(_read_log().split("\n", false)).filter(func(line: String) -> bool: return line != "ready")
	_check("the router was asked to open and close", lines == expected_log, str(lines))
	_drop(friend)
	_drop(host)
	if router > 0:
		OS.kill(router)
		await create_timer(0.3).timeout


## Each gets its own connection, and the same path, as on two PCs.
func _new_online(place: String) -> Node:
	var spot := Node.new()
	spot.name = place
	root.add_child(spot)
	set_multiplayer(MultiplayerAPI.create_default_interface(), spot.get_path())
	var online: Node = HOST.new()
	online.name = "Online"
	online.port = PORT
	spot.add_child(online)
	return online


func _drop(online: Node) -> void:
	var spot := online.get_parent()
	set_multiplayer(null, spot.get_path())
	spot.free()


func _read_log() -> String:
	return FileAccess.get_file_as_string(_log) if FileAccess.file_exists(_log) else ""


func _until(done: Callable, seconds: float) -> void:
	var began := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - began < seconds * 1000.0:
		await process_frame


func _check(what: String, passed: bool, detail := "") -> void:
	if not passed:
		_failures += 1
	print("  %s %s  %s" % ["ok  " if passed else "FAIL", what, detail])
