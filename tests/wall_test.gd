extends "res://tests/kart_test.gd"
## Drifts into the walls beside the road at different angles, then tries to
## drive on. Karts should peel off instead of getting stuck.
## Run: godot --headless --fixed-fps 60 --path . -s tests/wall_test.gd

const SPEED := 20.0
## From glancing to nearly head-on.
const ANGLES: Array[float] = [0.35, 0.8, 1.2]
const PLACES: Array[float] = [0.07, 0.29, 0.4, 0.63, 0.72]

var _road: Node


func _run() -> void:
	_box = load("res://levels/lab_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_box.get_node("Race").set_physics_process(false)
	_road = _box.get_node("Road")
	_player = _box.get_node("Player")
	await _wait(0.5)
	_kart = _player.kart
	var only := OS.get_cmdline_user_args()
	for stats in (_box.garage if only.is_empty() else [_box.garage[int(only[0])]]):
		print("== ", stats.display_name)
		_kart.stats = stats
		for angle in ANGLES:
			await _test_angle(angle)
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_angle(angle: float) -> void:
	var waits := []
	var falls := 0
	for place in PLACES:
		for side: float in [1.0, -1.0]:
			var wait := await _hit_wall(place * _road.length, side, angle)
			if wait < 0.0:
				falls += 1
			else:
				waits.append(snappedf(wait, 0.1))
	var worst: float = waits.max() if waits else 0.0
	_check("peels off walls at %.0f deg" % rad_to_deg(angle), worst < 1.5, "seconds spent slow: %s" % [waits])
	if angle < 0.5:
		_check("scraping a wall doesn't throw the driver", falls <= 1, "%d of %d" % [falls, PLACES.size() * 2])
	else:
		print("  info %d of %d fell out" % [falls, PLACES.size() * 2])


## Returns the seconds spent nearly stopped, or -1 if the driver fell out.
func _hit_wall(distance: float, side: float, angle: float) -> float:
	if _player.kart == null:
		_player.place_at(_kart.global_position + Vector3.UP * 2.0, 0.0)
		_player.get_in(_kart)
	var place: Transform3D = _road.place_on(distance, side * (_road.half_width - 2.5), 0.7)
	_kart.place_at(place.origin, place.basis.get_euler().y - side * angle)
	await _wait(1.2)
	_kart.linear_velocity = -_kart.global_basis.z * SPEED
	# Otherwise the sudden speed counts as a crash.
	_kart._last_velocity = _kart.linear_velocity
	var slow := 0
	for tick in 300:
		if _player.kart == null:
			return -1.0
		_kart.throttle = 1.0
		if tick < 60:
			_kart.drift_held = true
			_kart.steer = -side
		else:
			_kart.drift_held = false
			var goal: Vector3 = _road.place_on(_road.distance_along(_kart.global_position) + 12.0).origin
			var to_goal: Vector3 = (goal - _kart.global_position).slide(Vector3.UP)
			_kart.steer = clampf((-_kart.global_basis.z).slide(Vector3.UP).signed_angle_to(to_goal, Vector3.UP) * 2.5, -1.0, 1.0)
		await physics_frame
		slow += int(_kart.linear_velocity.length() < 4.0)
	return slow / 60.0
