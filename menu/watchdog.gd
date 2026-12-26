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

var _thread := Thread.new()
var _beat := 0
var _doing := "starting"
var _is_over := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	process_physics_priority = -1000
	if DisplayServer.get_name() == "headless":
		return
	_look_back()
	_note("starting")
	RenderingServer.frame_pre_draw.connect(_note.bind("drawing"))
	RenderingServer.frame_post_draw.connect(_note.bind("showing the picture"))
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


func _process(_delta: float) -> void:
	_note("getting a frame ready")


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
