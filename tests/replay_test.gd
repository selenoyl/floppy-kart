extends SceneTree
## The hardest hit is kept, shown again and put away, and films are well formed.
## Run: godot --headless --fixed-fps 60 --path . -s tests/replay_test.gd

const RACING := 2
const LIMP := 4

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var recorders: GDScript = load("res://replay/recorder.gd")
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 19
	recorders.is_wanted = true
	var level: Node = load("res://levels/lab_track.tscn").instantiate()
	level.starts_by_itself = false
	root.add_child(level)
	level.race_over.connect(func() -> void: pass)
	var race: Node = level.get_node("Race")
	race.tour_seconds = 0.0
	await _wait(5)
	level._start_race()
	await _until(func() -> bool: return race.phase == RACING, 600)
	await _wait(200)
	var recorder: Node = level._recorder
	var victim: Node = race.racers[5].dummy
	var took := Time.get_ticks_usec()
	for i in 600:
		recorder._physics_process(0.0)
	took = Time.get_ticks_usec() - took
	_check("recording 20 racers costs next to nothing", took / 600.0 < 1500.0, "%.2f ms a step, %d karts and dummies" % [took / 600000.0, recorder._actors.size()])
	recorder._start_over()
	await _wait(130)
	await _until(func() -> bool: return victim.state != LIMP, 600)
	var before: Vector3 = victim.torso.global_position
	victim.go_limp(Vector3(5, 60, 0))
	await _wait(5)
	_check("a hard hit is noticed", recorder._next != null and recorder._next.victim == victim)
	await _wait(220)
	var clip: Object = recorder.best
	_check("and kept with what led up to it", clip != null and clip.victim == victim and clip.hit - clip.from > 90 and clip.to - clip.hit >= 200)
	_check("nothing that weighs less takes its place", not _hit_and_look(race.racers[8].dummy, recorder))
	await _wait(150)
	race._finish()
	await _wait(5)
	var replay: Node = level.get_node_or_null("Replay")
	_check("it is shown before the results", replay != null and not victim.visible and not level.get_node("RaceText").visible)
	_check("and says who it was", replay.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text.begins_with("Hardest hit: ") and label.text.length() > 13))
	replay._at = clip.hit
	_check("the copy starts where it happened", replay._victim_place(clip.hit).distance_to(before) < 2.5, "%.2f m off" % replay._victim_place(clip.hit).distance_to(before))
	var steps := 0
	var times := 0
	var last := 0.0
	while is_instance_valid(replay) and steps < 2200:
		if replay._at < last:
			times += 1
		last = replay._at
		await process_frame
		steps += 1
	_check("it is shown twice", times == 1)
	_check("it ends by itself, and everything is back", steps < 1700 and victim.visible and level.get_node("RaceText").visible and level.get("_input").is_listening, "%.1f s" % (steps / 60.0))

	# A hit in the last moment of a race.
	race.phase = RACING
	level._has_shown_replay = false
	recorder._start_over()
	await _wait(140)
	victim = race.racers[7].dummy
	victim.go_limp(Vector3(5, 60, 0))
	await _wait(10)
	level.items.happen(0, victim.torso.global_position)
	race._finish()
	await _wait(5)
	_check("a hit at the very end is filmed first", not level.has_node("Replay") and recorder.is_busy())
	await _until(func() -> bool: return level.has_node("Replay"), 260)
	clip = recorder.best
	_check("and then shown whole, with its effects", level.has_node("Replay") and clip.victim == victim and clip.to - clip.hit >= 200 and clip.events.size() > 0, "%d events" % clip.events.size())
	level.get_node("Replay").stop()

	var picture := Image.create(960, 540, false, Image.FORMAT_RGB8)
	picture.fill(Color.ORANGE)
	took = Time.get_ticks_usec()
	var jpeg := picture.save_jpg_to_buffer(0.82)
	took = Time.get_ticks_usec() - took
	var film: Object = load("res://replay/avi.gd").new()
	film.open("user://replay_test.avi", Vector2i(960, 540), 25)
	for i in 10:
		film.add(jpeg)
	film.close()
	var bytes := FileAccess.get_file_as_bytes("user://replay_test.avi")
	_check("the film is as long as its head says", bytes.decode_u32(4) == bytes.size() - 8 and bytes.decode_u32(48) == 10 and bytes.slice(0, 4).get_string_from_ascii() == "RIFF", "%.1f ms to pack a picture" % (took / 1000.0))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://replay_test.avi"))
	print("%d failure(s)" % _failures)
	quit(1 if _failures else 0)


func _hit_and_look(dummy: Node, recorder: Node) -> bool:
	dummy.go_limp(Vector3(0, 9, 0))
	for i in 4:
		recorder._physics_process(0.0)
	return recorder._next != null and recorder._next.victim == dummy


func _check(what: String, is_good: bool, detail := "") -> void:
	_failures += int(not is_good)
	print("  %s %s%s" % ["ok  " if is_good else "FAIL", what, "  (%s)" % detail if detail else ""])


func _wait(steps: int) -> void:
	for i in steps:
		await physics_frame


func _until(done: Callable, steps: int) -> void:
	for i in steps:
		if done.call():
			return
		await physics_frame
