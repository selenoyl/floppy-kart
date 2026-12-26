extends "res://tests/kart_test.gd"
## The bad driver, and dragging drivers out of their karts.
## Run: godot --headless --fixed-fps 60 --path . -s tests/steal_test.gd

var _driver: Node
var _brain: Node


func _init() -> void:
	_empty_box = false
	_keep_bad_driver = true


func _test_kart(stats: Resource) -> void:
	_driver = _box.get_node("People/BadDriver")
	_brain = _driver.get_node("Brain")
	_player.place_at(Vector3(55, 0.1, 55), 0.0)
	await _test_roaming()
	_brain.set_physics_process(false)
	await _test_steal(stats)
	await _test_steal_from_panicking_driver(stats)
	await _test_shake_off(stats)
	await _test_takes_another_kart()


func _test_roaming() -> void:
	var travelled := 0.0
	var longest_still := 0.0
	var still := 0.0
	var last: Vector3 = _driver.global_position
	for i in 60 * 40:
		await physics_frame
		var step := last.distance_to(_driver.global_position)
		travelled += step
		still = still + 1.0 / 60.0 if step < 0.005 else 0.0
		longest_still = maxf(longest_still, still)
		last = _driver.global_position
	_check("bad driver gets around", travelled > 80.0, "%.0f m in 40 s" % travelled)
	_check("never gets stuck", longest_still < 6.0, "longest stop %.1f s" % longest_still)


## Seats the driver in the test kart with the player on foot behind it.
func _set_up_robbery(stats: Resource) -> void:
	_release()
	_player.place_at(Vector3(30, 0.1, 47.3), 0.0)
	_driver.get_in(_kart)
	_kart.stats = stats
	_kart.place_at(Vector3(30, 1, 45), 0.0)
	await _wait(1.0)


func _test_steal(stats: Resource) -> void:
	await _set_up_robbery(stats)
	Input.action_press("grab")
	await _wait(0.3)
	_check("grabs an occupied kart", _player.hanging_on == _kart and _kart.driver == _driver)
	_kart.throttle = 0.35
	await _wait(1.0)
	var bar: ProgressBar = _box.get_node("HUD/Progress")
	_check("a bar shows how far along it is", bar.visible and absf(bar.value - _player.pull_progress) < 0.1, "%.2f" % bar.value)
	_check("takes a while", _kart.driver == _driver and _player.pull_progress > 0.3, "%.0f%%" % (_player.pull_progress * 100.0))
	await _wait(1.0)
	_check("throws the driver out", _driver.kart == null and _driver.state == _driver.State.LIMP)
	var biggest_step := 0.0
	var last: Vector3 = _kart.to_local(_player.torso.global_position)
	for i in 50:
		await physics_frame
		var now: Vector3 = _kart.to_local(_player.torso.global_position)
		biggest_step = maxf(biggest_step, last.distance_to(now))
		last = now
	var gap: Vector3 = _kart.to_local(_driver.torso.global_position)
	_check("old driver is clear of the kart", absf(gap.x) > 0.8 or absf(gap.z) > 1.2, str(gap.snappedf(0.1)))
	_check("takes the seat", _player.kart == _kart and _player.state == _player.State.DRIVING)
	_check("swings in smoothly", biggest_step < 0.25, "biggest step %.2f m" % biggest_step)
	await _hold(["accelerate"], 1.0)
	_check("drives the stolen kart", _kart.forward_speed() > 6.0, "%.1f m/s" % _kart.forward_speed())


func _test_steal_from_panicking_driver(stats: Resource) -> void:
	await _set_up_robbery(stats)
	_brain.set_physics_process(true)
	Input.action_press("grab")
	await _wait(3.5)
	_check("robs a panicking driver", _player.kart == _kart)
	_brain.set_physics_process(false)


func _test_shake_off(stats: Resource) -> void:
	await _set_up_robbery(stats)
	Input.action_press("grab")
	await _wait(0.2)
	_check("grabs on again", _player.hanging_on == _kart)
	_kart.throttle = 1.0
	await _wait(0.6)
	_kart.steer = 1.0
	await _wait(1.1)
	_check("hard turns shake the thief off", _kart.driver == _driver and _player.hanging_on == null)
	_kart.throttle = 0.0
	_kart.steer = 0.0
	_release()
	await _wait(1.0)


func _test_takes_another_kart() -> void:
	_driver.place_at(Vector3(0, 0.1, 25), 0.0)
	_brain.set_physics_process(true)
	var ticks := 0
	while _driver.state != _driver.State.DRIVING and ticks < 900:
		await physics_frame
		ticks += 1
	_check("finds itself another kart", _driver.kart != null, "%.1f s" % (ticks / 60.0))
