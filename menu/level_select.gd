class_name LevelSelect
extends Control
## A big carousel with a picture of every map. The scenery behind it wobbles
## into that of the map in front.

signal picked(which: int)
signal closed
## Another map has come to the front.
signal turned_to(which: int)

const PICTURES: Array[Texture2D] = [
	preload("res://menu/maps/lab.jpg"), preload("res://menu/maps/golf.jpg"), preload("res://menu/maps/west.jpg"),
	preload("res://menu/maps/army.jpg"), preload("res://menu/maps/mine.jpg"), preload("res://menu/maps/space.jpg"), preload("res://menu/maps/house.jpg"), preload("res://menu/maps/tree.jpg"), preload("res://menu/maps/highway.jpg"), preload("res://menu/maps/bay.jpg"), preload("res://menu/maps/moon.jpg"), preload("res://menu/maps/soccer.jpg"), preload("res://menu/maps/island.jpg"), preload("res://menu/maps/snow.jpg"), preload("res://menu/maps/city.jpg"), preload("res://menu/maps/fort.jpg"), preload("res://menu/maps/rink.jpg"), preload("res://menu/maps/test.jpg"), preload("res://menu/maps/room.jpg"),
]
const SCENERY: Array[Texture2D] = [
	preload("res://menu/maps/lab_scenery.jpg"), preload("res://menu/maps/golf_scenery.jpg"), preload("res://menu/maps/west_scenery.jpg"),
	preload("res://menu/maps/army_scenery.jpg"), preload("res://menu/maps/mine_scenery.jpg"), preload("res://menu/maps/space_scenery.jpg"), preload("res://menu/maps/house_scenery.jpg"), preload("res://menu/maps/tree_scenery.jpg"), preload("res://menu/maps/highway_scenery.jpg"), preload("res://menu/maps/bay_scenery.jpg"), preload("res://menu/maps/moon_scenery.jpg"), preload("res://menu/maps/soccer_scenery.jpg"), preload("res://menu/maps/island_scenery.jpg"), preload("res://menu/maps/snow_scenery.jpg"), preload("res://menu/maps/city_scenery.jpg"), preload("res://menu/maps/fort_scenery.jpg"), preload("res://menu/maps/rink_scenery.jpg"), preload("res://menu/maps/test_scenery.jpg"), preload("res://menu/maps/room_scenery.jpg"),
]
const LILITA := preload("res://menu/fonts/lilita_one.woff2")
const YELLOW := Color(0.98, 0.78, 0.1)
const CREAM := Color(1.0, 0.96, 0.86)
const DARK := Color(0.07, 0.08, 0.11)

const CARD := Vector2(560.0, 325.0)
## Where the middle of the front picture is, as a share of the height.
const CARDS_AT := 0.43
const FIRST_STEP := 440.0
const NEXT_STEP := 250.0
const SMALLER := 0.62
const SMALLEST := 0.44
## The carousel overshoots a little.
const PULL := 130.0
const DAMPING := 15.0
const WOBBLE_PULL := 260.0
const WOBBLE_DAMPING := 9.0
const MOST_SHAKE := 0.13
const CHANGE_SECONDS := 0.6
const DRIFT := 0.012

var _which := 0
var _play_text := ""
## All the maps on offer, in order.
var _maps: Array[int] = []
## Where the carousel is, in maps, and where it is going. Neither wraps.
var _at := 0.0
var _speed := 0.0
var _goal := 0
## The front picture shakes like jelly when it arrives.
var _shake := 0.0
var _shake_speed := 0.0
var _age := 0.0
var _nope := 0.0

## Which scenery is up, or -1 for whatever is behind the menu.
var _shown := -1
var _wanted := -1
var _since := INF
var _is_leaving := false
var _hides_world := false

var _back := ColorRect.new()
var _paint := ShaderMaterial.new()
var _cards: Array[TextureRect] = []
var _name := Label.new()
var _how := Label.new()
var _whoosh := AudioStreamPlayer.new()

@onready var _play: Button = %PlayHere
@onready var _bar: Control = %WhereBar


func _ready() -> void:
	_paint.shader = preload("res://menu/scenery.gdshader")
	_back.material = _paint
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Stays while the page itself is gone, to wobble away.
	_back.hide()
	get_parent().add_child.call_deferred(_back)
	for i in PICTURES.size():
		_cards.append(_new_card(i))
	_dress(_name, 64, 18)
	_dress(_how, 26, 9)
	_how.add_theme_color_override("font_color", YELLOW)
	_whoosh.stream = preload("res://sounds/whoosh.wav")
	_whoosh.volume_db = -13.0
	add_child(_whoosh)
	%WhereLeft.pressed.connect(_step.bind(-1))
	%WhereRight.pressed.connect(_step.bind(1))
	%WhereBack.pressed.connect(func() -> void: closed.emit())
	_play.pressed.connect(_pick)


func _dress(label: Label, font_size: int, outline: int) -> void:
	label.add_theme_font_override("font", LILITA)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", DARK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 20
	add_child(label)


func _new_card(which: int) -> TextureRect:
	var card := TextureRect.new()
	card.texture = PICTURES[which]
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.size = CARD
	card.pivot_offset = CARD / 2.0
	card.material = ShaderMaterial.new()
	card.material.shader = preload("res://menu/map_picture.gdshader")
	card.material.set_shader_parameter("size", CARD)
	card.gui_input.connect(_on_card_input.bind(which))
	var shadow := Panel.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0, 0, 0, 0.35)
	look.set_corner_radius_all(24)
	look.shadow_color = Color(0, 0, 0, 0.3)
	look.shadow_size = 16
	shadow.add_theme_stylebox_override("panel", look)
	shadow.position = Vector2(8.0, 14.0)
	shadow.size = CARD
	shadow.show_behind_parent = true
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(shadow)
	var lock := Control.new()
	lock.name = "Lock"
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.position = CARD / 2.0
	lock.draw.connect(_draw_lock.bind(lock, which))
	card.add_child(lock)
	add_child(card)
	move_child(card, 0)
	return card


## A padlock on the closed ones.
func _draw_lock(on: Control, which: int) -> void:
	if Tracks.is_open(which):
		return
	on.draw_arc(Vector2(0, -22), 26.0, PI, TAU, 24, DARK, 24.0, true)
	on.draw_arc(Vector2(0, -22), 26.0, PI, TAU, 24, CREAM, 12.0, true)
	var body := StyleBoxFlat.new()
	body.bg_color = YELLOW
	body.border_color = DARK
	body.set_border_width_all(6)
	body.set_corner_radius_all(14)
	on.draw_style_box(body, Rect2(-46, -24, 92, 74))
	on.draw_circle(Vector2(0, 6), 9.0, DARK)
	on.draw_rect(Rect2(-4.5, 8, 9, 22), DARK)


## Shows these maps, with this one in front.
func open(maps: Array[int], which: int, play_text: String) -> void:
	_play_text = play_text
	_maps = maps
	_goal = maxi(maps.find(which), 0)
	_at = _goal
	_speed = 0.0
	_is_leaving = false
	for i in _cards.size():
		_cards[i].visible = i in maps
		_cards[i].get_node("Lock").queue_redraw()
		_cards[i].material.set_shader_parameter("closed", 0.0 if Tracks.is_open(i) else 1.0)
	_come_to_front()
	_lay_out()
	_play.grab_focus()


## The map in front.
func which() -> int:
	return _which


## Lets the scenery wobble away again.
func leave() -> void:
	if _wanted == -1 and _shown == -1:
		return
	_is_leaving = true
	_wanted = -1
	_uncover()


## Takes it away at once, for when something else covers the screen.
func drop() -> void:
	_uncover()
	_shown = -1
	_wanted = -1
	_since = INF
	_back.hide()


func _uncover() -> void:
	if _hides_world:
		_hides_world = false
		get_viewport().disable_3d = false


func _exit_tree() -> void:
	_uncover()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_step(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_step(1)
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
	elif _play.has_focus() and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		get_viewport().set_input_as_handled()
		_step(-1 if event.is_action_pressed("ui_left") else 1)


func _on_card_input(event: InputEvent, which: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if which == _which:
			_pick()
		else:
			_step(roundi(_away(_maps.find(which))))


func _step(by: int) -> void:
	_goal += by
	_come_to_front()
	_whoosh.pitch_scale = randf_range(0.95, 1.15)
	_whoosh.play()


func _pick() -> void:
	if Tracks.is_open(_which):
		picked.emit(_which)
	else:
		_nope = 1.0
		_shake_speed += 2.5


## The map the carousel is going to.
func _come_to_front() -> void:
	_which = _maps[posmod(_goal, _maps.size())]
	_wanted = _which
	_shake_speed += 3.4
	_name.text = Tracks.NAMES[_which]
	_name.pivot_offset = _name.size / 2.0
	var is_open := Tracks.is_open(_which)
	_how.visible = not is_open
	if not is_open:
		_how.text = "%s to open it" % Tracks.TO_OPEN[_which]
	_play.text = _play_text if is_open else "Locked"
	turned_to.emit(_which)
	%Laps.modulate.a = 1.0 if Tracks.has_race(_which) or Tracks.has_match(_which) else 0.35
	%Robots.modulate.a = 1.0 if Tracks.has_robots(_which) else 0.35


## How far from the front this one is, going the short way round.
func _away(place: int) -> float:
	var many := float(_maps.size())
	return fposmod(place - _at + many / 2.0, many) - many / 2.0


func _process(delta: float) -> void:
	_age += delta
	_run_scenery(delta)
	if not is_visible_in_tree():
		return
	var step := minf(delta, 1.0 / 30.0)
	_speed += ((_goal - _at) * PULL - _speed * DAMPING) * step
	_at += _speed * step
	_shake_speed += (-_shake * WOBBLE_PULL - _shake_speed * WOBBLE_DAMPING) * step
	_shake = clampf(_shake + _shake_speed * step, -MOST_SHAKE, MOST_SHAKE)
	_nope = move_toward(_nope, 0.0, step * 2.2)
	_lay_out()


func _lay_out() -> void:
	var middle := Vector2(size.x / 2.0, size.y * CARDS_AT)
	var most := _maps.size() / 2.0
	for place in _maps.size():
		var card := _cards[_maps[place]]
		var away := _away(place)
		var far := absf(away)
		var x := signf(away) * (FIRST_STEP * minf(far, 1.0) + NEXT_STEP * maxf(far - 1.0, 0.0))
		var wide := lerpf(1.0, SMALLER, minf(far, 1.0))
		if far > 1.0:
			wide = lerpf(SMALLER, SMALLEST, minf(far - 1.0, 1.0))
		var front := clampf(1.0 - far, 0.0, 1.0)
		x += sin(_nope * 22.0) * 16.0 * _nope * front
		var rise := sin(_age * 1.6 + place * 1.3) * 4.0 + 26.0 * minf(far, 2.0)
		card.position = middle + Vector2(x, rise) - CARD / 2.0
		card.scale = Vector2(wide * (1.0 + _shake * front), wide * (1.0 - _shake * front))
		card.rotation = clampf(away, -1.4, 1.4) * 0.07 + _speed * 0.012 + sin(_age * 1.1 + place) * 0.008
		card.z_index = 10 - roundi(far * 4.0)
		card.modulate.a = clampf((most - far) * 3.0, 0.0, 1.0)
		card.material.set_shader_parameter("dim", 0.32 * minf(far, 1.0))
		card.material.set_shader_parameter("frame", CREAM.lerp(YELLOW, front))
	# The words sit on the bottom edge of the picture in front.
	_name.size = Vector2(size.x, 80.0)
	_name.pivot_offset = _name.size / 2.0
	_name.position = Vector2(0.0, middle.y + CARD.y / 2.0 - 34.0)
	_name.scale = Vector2(1.0 - _shake * 1.6, 1.0 + _shake * 1.6)
	_name.rotation = -0.02 + sin(_age * 1.3) * 0.01
	_how.size = Vector2(size.x, 36.0)
	_how.position = Vector2(sin(_nope * 22.0) * 12.0 * _nope, middle.y - CARD.y / 2.0 + 24.0)


func _run_scenery(delta: float) -> void:
	_since += delta
	var is_changing := _since < CHANGE_SECONDS
	# One at a time. When someone flicks through them fast, the ones in
	# between are skipped.
	if not is_changing and _shown != _wanted:
		_paint.set_shader_parameter("from_nothing", _shown == -1)
		_paint.set_shader_parameter("to_nothing", _wanted == -1)
		if _shown >= 0:
			_paint.set_shader_parameter("from_place", SCENERY[_shown])
		if _wanted >= 0:
			_paint.set_shader_parameter("to_place", SCENERY[_wanted])
		_shown = _wanted
		_since = 0.0
		_back.show()
		get_parent().move_child(_back, 0)
		is_changing = true
	elif not is_changing:
		if _shown == -1:
			_back.hide()
		elif not _hides_world:
			# Nothing of the world can be seen now.
			_hides_world = true
			get_viewport().disable_3d = true
	if not _back.visible:
		return
	var share := clampf(_since / CHANGE_SECONDS, 0.0, 1.0)
	_paint.set_shader_parameter("share", ease(share, 1.7))
	_paint.set_shader_parameter("since", minf(_since, 9.0))
	_paint.set_shader_parameter("shape", _back.size.x / maxf(_back.size.y, 1.0))
	var mouse := (get_global_mouse_position() / get_viewport_rect().size - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_paint.set_shader_parameter("drift", Vector2(sin(_age * 0.23), cos(_age * 0.31) * 0.6) * DRIFT * 0.7 + mouse * DRIFT)
