class_name Watchdog
extends Node
## Notices when the game freezes, and writes down what it was doing in
## stuck.txt next to the logs. A frozen game can't do that itself, so another
## thread keeps an eye on it.

const FILE := "user://logs/stuck.txt"
## Exists while the game runs. If it is still there at the next start, the game
## crashed or was killed, and it says where.
const RUNNING := "user://running.txt"
const CRASHES := "user://logs/crashes.txt"
const STUCK_MS := 9000
## Every frame that takes much longer than the others, and what went on in it.
const HITCHES := "user://logs/hitches.txt"
const HITCH := 0.075
const MOST_HITCHES := 150
const LOOK_EVERY_MS := 500

## What is on, set by the game: the map and how far the race is.
static var place := "starting up":
	set(where):
		place = where
		_leave_note()
## What the game was doing when it crashed last time, if it did.
static var crashed_at := ""
## Whether another window is in front, for the same reason.
static var away := "":
	set(how):
		away = how
		_leave_note()
static var _is_on := false
## Milliseconds that saving took since the last frame.
static var _saving := 0.0

var _thread := Thread.new()
var _beat := 0
var _doing := "starting"
var _is_over := false
var _usual := 0.017
var _since_loading := 0.0
var _hitches := 0
## Real time in microseconds. What the engine calls a frame's time stops at 133 ms.
var _started_at := 0
var _draws_at := 0
var _drawn_at := 0
var _spent := PackedInt64Array([0, 0, 0])
## What came into the game in this frame and the last.
var _added: Array[String] = []
var _added_now: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	process_physics_priority = -1000
	if DisplayServer.get_name() == "headless":
		return
	_look_back()
	if _is_on:
		_add_line(HITCHES, "%s  v%s  started  %s, %s" % [Time.get_datetime_string_from_system(false, true), ProjectSettings.get_setting("application/config/version"),
			RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	_note("starting")
	get_tree().node_added.connect(_on_added)
	RenderingServer.frame_pre_draw.connect(_on_draws)
	RenderingServer.frame_post_draw.connect(_on_drawn)
	_thread.start(_watch)


func _exit_tree() -> void:
	_is_over = true
	if _thread.is_started():
		_thread.wait_to_finish()
	if _is_on:
		_is_on = false
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUNNING))


## Not in tests, nor for a second copy of the game on the same PC.
func _look_back() -> void:
	if not Settings.keeps_changes:
		return
	if FileAccess.file_exists(RUNNING):
		crashed_at = FileAccess.get_file_as_string(RUNNING)
		_add_line(CRASHES, crashed_at)
	_is_on = true
	_leave_note()


## Saves a file, and remembers how long that took.
static func save(file: ConfigFile, path: String) -> Error:
	var since := Time.get_ticks_usec()
	var problem := file.save(path)
	_saving += (Time.get_ticks_usec() - since) / 1000.0
	return problem


static func _leave_note() -> void:
	if not _is_on:
		return
	var file := FileAccess.open(RUNNING, FileAccess.WRITE)
	if file:
		file.store_string("%s   v%s   %s   %s   %s" % [Time.get_datetime_string_from_system(false, true),
			ProjectSettings.get_setting("application/config/version"), RenderingServer.get_video_adapter_name(), place, away])
		file.close()


static func _add_line(path: String, line: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.seek_end()
		file.store_line(line)
		file.close()


func _physics_process(_delta: float) -> void:
	_note("moving things")


func _process(delta: float) -> void:
	_note("getting a frame ready")
	var now := Time.get_ticks_usec()
	# This runs last, so whatever comes between here and drawing isn't ours.
	if _started_at:
		_spent = [now - maxi(_drawn_at, _started_at), maxi(_draws_at - _started_at, 0), maxi(_drawn_at - _draws_at, 0)]
		delta = (now - _started_at) / 1000000.0
	_started_at = now
	_look_for_hitch(delta)
	_saving = 0.0


func _on_draws() -> void:
	_note("drawing")
	_draws_at = Time.get_ticks_usec()


func _on_drawn() -> void:
	_note("showing the picture")
	_drawn_at = Time.get_ticks_usec()


## Not while loading, when everything takes long.
func _look_for_hitch(delta: float) -> void:
	_added_now = _added
	_added = []
	if delta < maxf(HITCH, _usual * 3.0) or LoadingScreen.is_open() or not _is_on or _hitches >= MOST_HITCHES or get_tree().paused:
		_usual = lerpf(_usual, minf(delta, HITCH), 0.05)
		_since_loading = 0.0 if LoadingScreen.is_open() else _since_loading + delta
		return
	_since_loading += delta
	_hitches += 1
	_add_line(HITCHES, "%s  v%s  %d ms (usually %d)  %.1f s into %s  spent %d ms on the picture, %d ms before it, %d ms on moving, showing and code (physics %d ms, saving %d ms), %d draws, %d triangles, graphics %d  %s  new: %s" % [
		Time.get_time_string_from_system(), ProjectSettings.get_setting("application/config/version"), roundi(delta * 1000.0), roundi(_usual * 1000.0), _since_loading, place,
		_spent[2] / 1000, _spent[1] / 1000, _spent[0] / 1000, roundi(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0), roundi(_saving),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Graphics.step(), away, ", ".join(_added_now.slice(0, 8))])


func _on_added(node: Node) -> void:
	if _added.size() < 8:
		_added.append("%s in %s" % [node.name, node.get_parent().name])


func _note(what: String) -> void:
	_doing = what
	_beat = Time.get_ticks_msec()


func _watch() -> void:
	var told := false
	while not _is_over:
		OS.delay_msec(LOOK_EVERY_MS)
		var quiet := Time.get_ticks_msec() - _beat
		if quiet < STUCK_MS:
			told = false
		elif not told:
			told = true
			_write_down(quiet)


func _write_down(quiet: int) -> void:
	_add_line(FILE, "%s   v%s   nothing for %.1f s, since: %s   place: %s   up for %.0f s   memory %d MB   %s" % [
		Time.get_datetime_string_from_system(false, true), ProjectSettings.get_setting("application/config/version"),
		quiet / 1000.0, _doing, place, Time.get_ticks_msec() / 1000.0, OS.get_static_memory_usage() / 1000000, away])
