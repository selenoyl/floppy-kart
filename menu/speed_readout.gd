extends Label
## F3 shows how fast the game runs: drawn frames a second, the slowest frame of
## the last second, and how long each step of the race takes to work out.

var _slowest := 0.0
var _shown_for := 0.0


func _ready() -> void:
	hide()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_F3:
		visible = not visible


func _process(delta: float) -> void:
	if not visible:
		return
	_slowest = maxf(_slowest, delta)
	_shown_for += delta
	if _shown_for < 1.0:
		return
	text = "%d fps   slowest frame %d ms   race %.1f ms   %d draws" % [
		Engine.get_frames_per_second(), roundi(_slowest * 1000.0),
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
	]
	_slowest = 0.0
	_shown_for = 0.0
