class_name LoadingScreen
extends CanvasLayer
## Covers the screen while a level loads, with a kart wheel that never stops
## spinning. Long jobs call beat() now and then, or it would.

const DARK := Color(0.07, 0.08, 0.1)
const TAPE := Vector2(560.0, 22.0)
const WHEEL_AT := Vector2(0.0, -96.0)
const WHEEL_RADIUS := 60.0
const TURNS_A_SECOND := 1.1
## A long job shows the wheel again after this long.
const BEAT_MS := 24
const FADE_SECONDS := 0.25
const SECONDS_A_TIP := 5.0
const TIP_WIDTH := 900.0

## The one that is open now, if any.
static var _open: LoadingScreen
static var _last_beat := 0

## From 0 to 1. The bar slides there.
var progress := 0.0

var _shown := 0.0
var _cover := ColorRect.new()
var _bar := Control.new()
var _wheel := Node2D.new()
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
	_name.position.y -= 236.0
	_cover.add_child(_name)
	_rule.add_theme_font_override("font", preload("res://menu/fonts/lilita_one.woff2"))
	_rule.add_theme_font_size_override("font_size", 32)
	_rule.add_theme_color_override("font_color", HouseRule.COLOR)
	_rule.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_rule.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rule.position.y -= 292.0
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
	_wheel.position = WHEEL_AT
	_wheel.draw.connect(_draw_wheel)
	_bar.add_child(_wheel)
	hide()


func _exit_tree() -> void:
	if _open == self:
		_open = null
	get_viewport().disable_3d = false


## For long jobs behind the loading screen: keeps the wheel spinning although no
## frame can be finished yet. Costs nothing at any other time.
static func beat() -> void:
	if _open == null or Time.get_ticks_msec() - _last_beat < BEAT_MS:
		return
	_open._turn_wheel()
	# Only the screen, as the level is still half built.
	var view := _open.get_viewport()
	var had_none := view.disable_3d
	view.disable_3d = true
	RenderingServer.force_draw()
	view.disable_3d = had_none
	_last_beat = Time.get_ticks_msec()


static func is_open() -> bool:
	return _open != null


func _turn_wheel() -> void:
	_wheel.rotation = fposmod(Time.get_ticks_msec() / 1000.0 * TURNS_A_SECOND, 1.0) * TAU
	_last_beat = Time.get_ticks_msec()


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
	_open = self if DisplayServer.get_name() != "headless" else null
	_turn_wheel()


func _change_tip() -> void:
	_tip.text = Tips.next()
	_tip_since = Time.get_ticks_msec()


## Done here, but others aren't.
func wait_for(people: Array[String]) -> void:
	progress = 1.0
	_tip.text = "Waiting for %s" % ", ".join(people) if people else ""
	_is_waiting = true


func close() -> void:
	_open = null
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
		_turn_wheel()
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


## Knobbly tire, white wall and the crash test mark on the hub.
func _draw_wheel() -> void:
	var rubber := Color(0.23, 0.24, 0.29)
	for i in 16:
		_wheel.draw_set_transform(Vector2.from_angle(i * TAU / 16.0) * WHEEL_RADIUS, i * TAU / 16.0)
		_wheel.draw_rect(Rect2(-7.0, -7.0, 13.0, 14.0), rubber)
	_wheel.draw_set_transform(Vector2.ZERO)
	_wheel.draw_circle(Vector2.ZERO, WHEEL_RADIUS, rubber, true, -1.0, true)
	_wheel.draw_circle(Vector2.ZERO, WHEEL_RADIUS * 0.7, Color(0.93, 0.93, 0.9), true, -1.0, true)
	_wheel.draw_circle(Vector2.ZERO, WHEEL_RADIUS * 0.62, Color(0.13, 0.14, 0.17), true, -1.0, true)
	for i in 5:
		var way := Vector2.from_angle(i * TAU / 5.0)
		_wheel.draw_line(way * WHEEL_RADIUS * 0.3, way * WHEEL_RADIUS * 0.64, Title.YELLOW, 13.0, true)
	var hub := WHEEL_RADIUS * 0.36
	_wheel.draw_circle(Vector2.ZERO, hub, Title.YELLOW, true, -1.0, true)
	for quarter: float in [0.0, PI]:
		var slice := PackedVector2Array([Vector2.ZERO])
		for i in 9:
			slice.append(Vector2.from_angle(quarter + i * PI / 16.0) * hub)
		_wheel.draw_colored_polygon(slice, DARK)
	_wheel.draw_arc(Vector2.ZERO, hub, 0.0, TAU, 40, DARK, 4.0, true)
