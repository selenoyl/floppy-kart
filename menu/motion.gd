class_name Motion
## Small movements for the menus.

const BIGGER := 1.045


## Buttons swell when highlighted and give when pressed.
static func add_to(button: BaseButton) -> void:
	button.focus_entered.connect(_swell.bind(button, BIGGER, 0.22))
	button.focus_exited.connect(_swell.bind(button, 1.0, 0.12))
	button.button_down.connect(_swell.bind(button, 0.98, 0.05))
	button.button_up.connect(func() -> void: _swell(button, BIGGER if button.has_focus() else 1.0, 0.16))


static func _swell(button: BaseButton, to: float, seconds: float) -> void:
	if not button.is_inside_tree():
		return
	button.pivot_offset = Vector2(0.0, button.size.y / 2.0) if button.size.x > 120.0 else button.size / 2.0
	_tween(button).tween_property(button, "scale", Vector2.ONE * to, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _tween(button: Control) -> Tween:
	if button.has_meta("motion"):
		button.get_meta("motion").kill()
	var tween := button.create_tween()
	button.set_meta("motion", tween)
	return tween


## The rows of a page unfold one after another.
static func unfold(page: Control) -> void:
	var delay := 0.0
	for row in page.get_children():
		if row is Control and row.visible:
			row.modulate.a = 0.0
			row.create_tween().tween_property(row, "modulate:a", 1.0, 0.16).set_delay(delay)
			delay += 0.03
