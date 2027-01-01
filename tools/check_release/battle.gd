extends Node
## A long battle between robots in the release engine, which crashes where the
## editor only complains. LEVEL is numbered as in Tracks, HALVES is how many half
## minutes to play. See run.sh.


func _ready() -> void:
	if not OS.has_environment("LEVEL"):
		return
	process_mode = PROCESS_MODE_ALWAYS
	_go.call_deferred()


func _go() -> void:
	Settings.keeps_changes = false
	Settings.robots = 17
	seed(int(OS.get_environment("SEED")))
	var game: Node = get_tree().current_scene
	game._start_level(int(OS.get_environment("LEVEL")), false)
	for i in 200:
		await get_tree().physics_frame
	var b: Node = game._level
	b.game.ask(0, 5, true)
	for minute in int(OS.get_environment("HALVES")):
		for i in 1800:
			await get_tree().physics_frame
		print("played %d s, phase %d, tickets %s" % [(minute + 1) * 30, b.game.phase, b.game.tickets])
	get_tree().quit(0)
