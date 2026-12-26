extends SceneTree
## Karts from the showroom: buying gets you one in a race, and it drives.
## Run: godot --headless --fixed-fps 60 --path . -s tests/showroom_test.gd

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(5)
	load("res://menu/settings.gd").keeps_changes = false
	var showroom: GDScript = load("res://karts/showroom.gd")
	var wallet: GDScript = load("res://coins/wallet.gd")
	for which in 4:
		_check("the look remembers ride %d" % which, showroom.ridden(showroom.with(-1 if which % 2 else 12345, which)) == which)
	wallet.look = showroom.with(0, 3)
	var track: Node = load("res://levels/lab_track.tscn").instantiate()
	root.add_child(track)
	var kart: Node = track.player.kart
	_check("you start in the one you bought", kart.stats == showroom.karts()[2], kart.stats.display_name)
	for number in 8:
		_check("kart %d has a number of its own" % number, track.stats_number(track.stats_from(number)) == number)
	var seen := []
	for i in 5:
		track.press(track.player, 32)
		seen.append(track.player.kart.stats.display_name)
	_check("you can swap between that and the homemade ones", seen[3] == "Dentissimo" and seen[4] == seen[0], str(seen))
	track.player.look = 0
	track.give_own_kart(track.player)
	_check("without one you get a homemade kart", kart.stats in track.garage)
	var branded: int = track._karts.filter(func(other: Node) -> bool: return other.stats in showroom.karts()).size()
	print("   %d of the robots have one" % branded)
	track.free()
	await physics_frame
	for stats: Resource in showroom.karts():
		await _drive(stats)
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


## Straight on, then one hard turn.
func _drive(stats: Resource) -> void:
	var box: Node = load("res://levels/test_box.tscn").instantiate()
	root.add_child(box)
	box.get_node("ParkedKarts").free()
	box.get_node("People").free()
	var kart: Node = box.get_node("Kart")
	kart.stats = stats
	kart.place_at(Vector3(-20, 0.6, 40), 0.0)
	for i in 60:
		await physics_frame
	var at_rest: float = kart.global_position.y
	var fastest := 0.0
	var quick := 0.0
	for i in 60 * 4:
		kart.throttle = 1.0
		await physics_frame
		fastest = maxf(fastest, kart.forward_speed())
		if i == 60:
			quick = fastest
		if kart.global_position.z < -25.0:
			break
	for i in 60:
		kart.steer = 1.0
		await physics_frame
	_check("%s stays on its wheels" % stats.display_name, kart.up.y > 0.8 and kart.wheels_on_ground > 2, "%.1f m/s, %.1f after a second, rests at %.2f" % [fastest, quick, at_rest])
	_check("%s goes" % stats.display_name, fastest > stats.top_speed * 0.8)
	box.free()
	await physics_frame


func _check(what: String, is_good: bool, detail := "") -> void:
	print("  %s %s  %s" % ["ok  " if is_good else "FAIL", what, detail])
	_failures += int(not is_good)
