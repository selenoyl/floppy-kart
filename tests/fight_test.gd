extends "res://tests/pedestrian_test.gd"
## Punching, lifting people, and brawls.
## Run: godot --headless --fixed-fps 60 --path . -s tests/fight_test.gd
## Add "-- 0" for only punches and lifting, or "-- 1" for only brawls.

const Mode := { IDLE = 0, WINDING = 1, SWINGING = 2 }

var _victim: Node
var _place: Transform3D


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	seed(4 if only.is_empty() else 4 + int(only[0]))
	_box = load("res://levels/lab_track.tscn").instantiate()
	_box.has_robots = false
	_box.starts_by_itself = false
	root.add_child(_box)
	_race = _box.get_node("Race")
	_road = _box.get_node("Road")
	_player = _box.get_node("Player")
	await _wait(1.0)
	_kart = _player.kart
	_people = _box.crowd.people
	_victim = _people[0]
	_place = _road.place_on(_road.distance_along(_victim.global_position), 0.0, 0.1)
	_put(_kart, 45.0)
	_player.place_at(_place.origin, 0.0)
	if only.is_empty() or only[0] == "0":
		await _test_jab()
		await _test_haymakers()
		await _test_being_hit()
		await _test_coming_apart()
		await _test_lifting()
		await _test_full_hands()
		await _test_overboard()
	if only.is_empty() or only[0] != "0":
		await _test_brawls()
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)


## Stands someone in front of the player, doing nothing.
func _face_off(gap := 1.1) -> void:
	Input.action_release("use_item")
	_release()
	for person in _people:
		if person != _victim:
			person.process_mode = Node.PROCESS_MODE_DISABLED
	_victim.get_node("Brain").set_physics_process(false)
	_victim.move_input = Vector3.ZERO
	_victim.get_node("Brain")._foe = null
	_box.crowd._punches.clear()
	_victim._hurt = 0.0
	_player._hurt = 0.0
	_player.item = 0
	_player.place_at(_place.origin, 0.0)
	_victim.place_at(_place.origin + Vector3.FORWARD * gap, PI)
	_box.get_node("FollowCamera").yaw = 0.0
	await _wait(0.7)


func _punch(hold: float) -> void:
	Input.action_press("use_item")
	_press("use_item")
	await _wait(hold)
	Input.action_release("use_item")
	await _wait(0.3)


func _test_jab() -> void:
	await _face_off()
	var before: Vector3 = _victim.global_position
	await _punch(0.05)
	await _wait(0.4)
	var moved := before.distance_to(_victim.global_position)
	_check("a quick click pushes them back", _victim.state == ON_FOOT and moved > 1.2 and moved < 3.0, "%.2f m" % moved)
	await _face_off(3.0)
	before = _victim.global_position
	await _punch(0.05)
	_check("too far away misses", before.distance_to(_victim.global_position) < 0.1)


func _test_haymakers() -> void:
	await _face_off()
	var stood_at: Vector3 = _victim.global_position
	await _punch(0.5)
	await _wait(0.5)
	var pushed := stood_at.distance_to(_victim.global_position)
	_check("a barely charged one only pushes harder", _victim.state == ON_FOOT and pushed > 2.2 and pushed < 5.0, "%.2f m" % pushed)
	var flown := {}
	for hold: float in [0.8, 1.3, 3.0]:
		await _face_off()
		var before: Vector3 = _victim.torso.global_position
		Input.action_press("use_item")
		_press("use_item")
		await _wait(hold)
		var bar: ProgressBar = _box.get_node("HUD/Progress")
		if hold == 1.3:
			_check("a bar fills up while holding", bar.visible and bar.value > 0.9, "%.2f" % bar.value)
		_check("nothing happens until letting go", _victim.state == ON_FOOT)
		Input.action_release("use_item")
		await _wait(0.4)
		_check("then it knocks them out", _victim.state == LIMP, "held %.1f s" % hold)
		await _wait(0.6)
		flown[hold] = before.distance_to(_victim.torso.global_position)
	_check("holding longer hits harder", flown[1.3] > flown[0.8] * 1.15, "%.1f and %.1f m" % [flown[0.8], flown[1.3]])
	_check("up to a point", absf(flown[3.0] - flown[1.3]) < 2.5, "%.1f m" % flown[3.0])
	await _until_state(_victim, ON_FOOT, 8.0)
	_check("they get up again", _victim.state == ON_FOOT)


func _test_being_hit() -> void:
	await _face_off()
	_victim.swing_held = true
	_victim.fists.wind_up()
	await _wait(1.0)
	_victim.swing_held = false
	await _wait(0.4)
	_check("a haymaker knocks the player out too", _player.state == LIMP)
	await _until_state(_player, ON_FOOT, 8.0)


func _spread(person: Node) -> float:
	var most := 0.0
	for part: Node3D in person.get_node("Parts").get_children():
		most = maxf(most, part.global_position.distance_to(person.torso.global_position))
	return most


func _test_coming_apart() -> void:
	await _face_off()
	_victim._hurt = 0.0
	for i in 5:
		_victim.take_punch(_player, Vector3.FORWARD, 0.0)
		await _wait(0.1)
	_check("five quick jabs are not enough", _victim.state == ON_FOOT and not _victim.is_in_pieces)
	await _wait(0.6)
	_player.place_at(_victim.global_position + Vector3.BACK * 1.1, 0.0)
	_victim._hurt = 7.0
	await _punch(0.05)
	_check("one more and they come apart", _victim.state == LIMP and _victim.is_in_pieces)
	await _wait(0.7)
	_check("with parts all over the place", _spread(_victim) > 2.0, "%.1f m" % _spread(_victim))
	await _until_state(_victim, ON_FOOT, 9.0)
	await _wait(0.3)
	_check("then they pull themselves together", _victim.state == ON_FOOT and not _victim.is_in_pieces and _spread(_victim) < 1.1, "%.2f m" % _spread(_victim))
	_victim.go_limp(Vector3(2, 6, 0))
	var widest := 0.0
	for i in 90:
		await physics_frame
		widest = maxf(widest, _spread(_victim))
	_check("and stay that way", widest < 1.25, "%.2f m" % widest)
	await _until_state(_victim, ON_FOOT, 9.0)
	_victim._hurt = 7.0
	await _wait(2.0)
	_check("whacks wear off", _victim._hurt < 6.5)
	_victim._hurt = 0.0


func _test_lifting() -> void:
	await _face_off(0.9)
	Input.action_press("grab")
	await _wait(0.6)
	var bar: ProgressBar = _box.get_node("HUD/Progress")
	_check("lifting someone takes a moment", _player.held == null and _victim.is_gripped and bar.visible and bar.value > 0.2, "%.2f" % bar.value)
	await _wait(1.2)
	_check("then they go overhead", _player.held == _victim.torso and _victim.is_carried and not _victim.is_gripped)
	_check("and the bar goes away", not bar.visible)
	Input.action_release("grab")
	_press("use_item")
	await _wait(0.2)
	_check("left click throws them", not _victim.is_carried and _victim.torso.linear_velocity.length() > 6.0)
	await _face_off(0.9)
	Input.action_press("grab")
	await _wait(0.5)
	Input.action_release("grab")
	await _wait(0.2)
	_check("letting go early puts them down", not _victim.is_gripped and _player.pull_progress == 0.0 and _victim.state == ON_FOOT)


func _test_full_hands() -> void:
	await _face_off()
	_player.item = 5
	await _punch(0.5)
	_check("no punching with an item in hand", _player.fists.mode == Mode.IDLE and _victim.state == ON_FOOT)
	_box.items.clear()
	_player.item = 0


## The winner of a fight carries the player to the edge and throws them off.
func _test_overboard() -> void:
	await _face_off(1.0)
	var brain: Node = _victim.get_node("Brain")
	brain._foe = _player
	brain._fight_left = 14.0
	brain._wants_to_lift = true
	brain._foe_down_for = 0.01
	brain.set_physics_process(true)
	_player.go_limp(Vector3.UP)
	var was_carried := false
	for i in 60 * 14:
		await physics_frame
		if _player.is_carried:
			was_carried = true
		elif was_carried:
			break
		else:
			_player._limp_seconds = 2.0
	_check("the winner picks up the loser", was_carried)
	await _wait(1.0)
	var side: float = (_road.place_on(_road.distance_along(_player.torso.global_position)).affine_inverse() * _player.torso.global_position).x
	_check("and throws them off the track", absf(side) > _road.edge, "%.1f m from the middle, road ends at %.1f" % [side, _road.edge])


func _test_brawls() -> void:
	var joined := 0
	var cheered := 0
	var stayed_out := 0
	var most_fighting := 0
	for go in 4:
		await _face_off()
		for i in _people.size():
			var person: Node = _people[i]
			person.process_mode = Node.PROCESS_MODE_INHERIT
			person.get_node("Brain").go_home()
			person.get_node("Brain")._until_next_brawl = 0.0
		var near := _people.slice(1, 7)
		for i in near.size():
			near[i].place_at(_place * Vector3(-7.0 + i * 2.5, 0.1, 9.0), 0.0)
		_victim.get_node("Brain").set_physics_process(true)
		_box.crowd._punches.clear()
		await _wait(0.1)
		for i in 2:
			_box.crowd.see_punch(_player, _victim)
		_check("two punches are not a brawl", near.all(func(person: Node) -> bool: return person.get_node("Brain")._foe == null))
		_box.crowd.see_punch(_player, _victim)
		var fighting := near.filter(func(person: Node) -> bool: return person.get_node("Brain")._foe != null).size()
		var cheering := near.filter(func(person: Node) -> bool: return person.get_node("Brain")._cheer_left > 0.0).size()
		joined += fighting
		cheered += cheering
		stayed_out += near.size() - fighting - cheering
		var punches := {}
		for i in 60 * 10:
			await physics_frame
			for punch in _box.crowd._punches:
				punches[punch] = true
			most_fighting = maxi(most_fighting, _people.filter(func(person: Node) -> bool: return person.fists.mode != Mode.IDLE).size())
		print("  brawl %d: %d joined, %d cheered, %d punches landed" % [go, fighting, cheering, punches.size() - 3])
		_check("they really hit each other", punches.size() > 6, "%d punches in 10 s" % (punches.size() - 3))
	_check("some join in", joined >= 4, "%d of 24" % joined)
	_check("some only cheer or stay out of it", cheered >= 1 and stayed_out >= 1, "%d and %d" % [cheered, stayed_out])
	await _wait(20.0)
	var still := _people.filter(func(person: Node) -> bool: return person.get_node("Brain")._foe != null)
	_check("it blows over", still.is_empty(), "%d still fighting after 30 s" % still.size())
