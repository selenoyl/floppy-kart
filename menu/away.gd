class_name Away
extends Node
## Looks after the game while another window is in front. Some graphics drivers
## lock up when asked to draw just as the windows swap places, so it holds off
## for a moment both ways, and draws less often in between.

signal left
signal came_back

const HOLD_SECONDS := 0.6
const FRAMES_PER_SECOND := 30

var is_away := false
var _had_mouse := false
var _hold := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if not is_node_ready() or DisplayServer.get_name() == "headless":
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not is_away:
		_leave()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and is_away:
		_return()


func _leave() -> void:
	is_away = true
	_had_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.max_fps = FRAMES_PER_SECOND
	_hold_off()
	Watchdog.away = "another window in front"
	left.emit()


func _return() -> void:
	is_away = false
	_hold_off()
	Watchdog.away = "just back from another window"
	came_back.emit()


func _hold_off() -> void:
	_hold = HOLD_SECONDS
	RenderingServer.render_loop_enabled = false


func _process(delta: float) -> void:
	if _hold <= 0.0:
		return
	_hold -= delta
	if _hold > 0.0:
		return
	RenderingServer.render_loop_enabled = true
	if not is_away:
		Engine.max_fps = 0
		Watchdog.away = ""
		if _had_mouse:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The mouse isn't wanted back, as a menu has opened meanwhile.
func keep_mouse_free() -> void:
	_had_mouse = false


func _exit_tree() -> void:
	RenderingServer.render_loop_enabled = true
