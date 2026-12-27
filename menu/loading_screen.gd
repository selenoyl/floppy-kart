class_name LoadingScreen
extends CanvasLayer
## Covers the screen while a level loads, with the game's face rolling along a
## strip of tape.

const DARK := Color(0.07, 0.08, 0.1)
const TAPE := Vector2(560.0, 22.0)
const FACE_SIZE := 84.0
const FADE_SECONDS := 0.25
const SECONDS_A_TIP := 5.0
const TIP_WIDTH := 900.0

## From 0 to 1. The bar slides there.
var progress := 0.0

var _shown := 0.0
var _cover := ColorRect.new()
var _bar := Control.new()
var _name := Label.new()
var _rule := Label.new()
var _tip := Label.new()
var _tip_since := 0
var _is_waiting := false
var _fade: Tween


func _ready() -> void:
	layer = 100
	_cover.color = DARK
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	_name.add_theme_font_override("font", preload("res://menu/fonts/lilita_one.woff2"))
	_name.add_theme_font_size_override("font_size", 46)
	_name.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_name.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_name.position.y -= 130.0
	_cover.add_child(_name)
	_rule.add_theme_font_override("font", preload("res://menu/fonts/lilita_one.woff2"))
	_rule.add_theme_font_size_override("font_size", 32)
	_rule.add_theme_color_override("font_color", HouseRule.COLOR)
	_rule.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_rule.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rule.position.y -= 190.0
	_cover.add_child(_rule)
	_tip.add_theme_font_override("font", preload("res://menu/fonts/fredoka.woff2"))
	_tip.add_theme_font_size_override("font_size", 26)
	_tip.add_theme_color_override("font_color", Color(0.82, 0.85, 0.9))
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.set_anchors_preset(Control.PRESET_CENTER)
	_tip.offset_left = -TIP_WIDTH / 2.0
	_tip.offset_right = TIP_WIDTH / 2.0
	_tip.offset_top = 56.0
	_cover.add_child(_tip)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_bar.draw.connect(_draw_bar)
	_cover.add_child(_bar)
	hide()


func open(place: String, rule := HouseRule.Kind.NONE) -> void:
	_rule.text = HouseRule.name_of(rule)
	if _fade:
		_fade.kill()
	_name.text = place
	_cover.modulate.a = 1.0
	progress = 0.0
	_shown = 0.0
	_is_waiting = false
	_change_tip()
	show()


func _change_tip() -> void:
	_tip.text = Tips.next()
	_tip_since = Time.get_ticks_msec()


## Done here, but others aren't.
func wait_for(people: Array[String]) -> void:
	progress = 1.0
	_tip.text = "Waiting for %s" % ", ".join(people) if people else ""
	_is_waiting = true


func close() -> void:
	if not visible:
		return
	_fade = create_tween()
	_fade.tween_property(_cover, "modulate:a", 0.0, FADE_SECONDS)
	_fade.tween_callback(hide)


func _process(delta: float) -> void:
	if visible:
		# A long frame mustn't make it leap.
		_shown = lerpf(_shown, progress, 1.0 - exp(-14.0 * minf(delta, 0.05)))
		_bar.queue_redraw()
		if not _is_waiting and Time.get_ticks_msec() - _tip_since > SECONDS_A_TIP * 1000.0:
			_change_tip()


func _draw_bar() -> void:
	var corner := -TAPE / 2.0
	_bar.draw_rect(Rect2(corner - Vector2.ONE * 4.0, TAPE + Vector2.ONE * 8.0), Color(0.16, 0.17, 0.21))
	var end := TAPE.x * _shown
	_bar.draw_rect(Rect2(corner, Vector2(end, TAPE.y)), Title.YELLOW)
	var x := -TAPE.y
	while x < end:
		var stripe := PackedVector2Array()
		for point: Vector2 in [Vector2(x + TAPE.y, 0), Vector2(x + TAPE.y + 18.0, 0), Vector2(x + 18.0, TAPE.y), Vector2(x, TAPE.y)]:
			stripe.append(corner + Vector2(clampf(point.x, 0.0, end), point.y))
		if x + TAPE.y + 18.0 > 1.0 and x < end - 1.0 and end > 2.0:
			_bar.draw_colored_polygon(stripe, DARK)
		x += 36.0
	# Rolls as far as it moves.
	var middle := Vector2(corner.x + end, corner.y - FACE_SIZE / 2.0 - 4.0)
	_bar.draw_set_transform(middle, end / (FACE_SIZE / 2.0))
	_bar.draw_texture_rect(preload("res://menu/face.png"), Rect2(-Vector2.ONE * FACE_SIZE / 2.0, Vector2.ONE * FACE_SIZE), false)
	_bar.draw_set_transform(Vector2.ZERO)
