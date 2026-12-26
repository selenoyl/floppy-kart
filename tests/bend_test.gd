extends "res://tests/kart_test.gd"
## How much dummies bend, and that they settle down again.
## Run: godot --headless --fixed-fps 60 --path . -s tests/bend_test.gd


func _run() -> void:
	seed(3)
	_box = load("res://levels/test_box.tscn").instantiate()
	root.add_child(_box)
	_kart = _box.get_node("Kart")
	_player = _box.get_node("Player")
	await _test_running()
	await _test_landing()
	await _test_folding()
	await _test_grandma()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


## The angle between the hips and the chest.
func _bend_of(dummy: Node) -> float:
	var hips: Node3D = dummy.get_node("Parts/Hips")
	return hips.global_basis.y.angle_to(dummy.torso.global_basis.y)


func _test_running() -> void:
	_player.place_at(Vector3(30, 0.1, 45), 0.0)
	await _wait(1.0)
	var still := 0.0
	for i in 120:
		await physics_frame
		still = maxf(still, _bend_of(_player))
	_check("sways a little on the spot", still > 0.02 and still < 0.2, "%.2f" % still)
	Input.action_press("move_forward")
	var running := 0.0
	for i in 60:
		await physics_frame
		running = maxf(running, _bend_of(_player))
	Input.action_release("move_forward")
	var stopping := 0.0
	for i in 40:
		await physics_frame
		stopping = maxf(stopping, _bend_of(_player))
	_check("bends when running and stopping", running > 0.15 and stopping > 0.2, "%.2f and %.2f" % [running, stopping])
	await _wait(2.0)
	_check("then settles down", _bend_of(_player) < 0.15, "%.2f" % _bend_of(_player))


func _test_landing() -> void:
	var hips: Node3D = _player.get_node("Parts/Hips")
	var standing: float = hips.global_position.y - _player.global_position.y
	_player.place_at(_player.global_position + Vector3.UP * 2.0, 0.0)
	var lowest := INF
	for i in 90:
		await physics_frame
		if _player.is_on_floor():
			lowest = minf(lowest, hips.global_position.y - _player.global_position.y)
	_check("knees give when landing", _player.state == 0 and standing - lowest > 0.06 and standing - lowest < 0.35, "%.2f m" % (standing - lowest))
	var now: float = hips.global_position.y - _player.global_position.y
	_check("and straighten again", absf(now - standing) < 0.03, "%.2f m" % (now - standing))


func _test_folding() -> void:
	var most := 0.0
	var widest_gap := 0.0
	for go in 5:
		_player.place_at(Vector3(30, 0.1, 45), go * 1.3)
		await _wait(0.3)
		_player.go_limp(Vector3(3, 7, 4))
		for i in 80:
			await physics_frame
			most = maxf(most, _bend_of(_player))
			widest_gap = maxf(widest_gap, _gap_at_waist())
	_check("folds in the middle when limp", most > 0.5 and most < 1.4, "%.2f" % most)
	_check("without coming apart at the waist", widest_gap < 0.09, "%.3f m" % widest_gap)


func _gap_at_waist() -> float:
	var hips: Node3D = _player.get_node("Parts/Hips")
	return (hips.global_transform * Vector3(0, 0.06, 0)).distance_to(_player.torso.global_position)


## Too old for that.
func _test_grandma() -> void:
	var zero: Node = load("res://people/subject_zero.tscn").instantiate()
	zero.get_node("Brain").free()
	_box.add_child(zero)
	zero.place_at(Vector3(35, 0.1, 45), 0.0)
	var most := 0.0
	for i in 120:
		await physics_frame
		zero.move_input = Vector3(0, 0, -0.2)
		most = maxf(most, _bend_of(zero))
	_check("grandma hardly bends", most < 0.13, "%.2f" % most)
