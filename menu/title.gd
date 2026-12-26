class_name Title
extends Control
## The name of the game, in letters that can't quite stand up.

const TEXT := "Floppy Kart"
const SIZE := 94
const FONT := preload("res://menu/fonts/lilita_one.woff2")
const YELLOW := Color(0.98, 0.78, 0.1)
const DARK := Color(0.07, 0.08, 0.11)
const OUTLINE := 24
const TAPE_HEIGHT := 11.0
const FLOP_EVERY := Vector2(1.6, 3.6)
const FLOP_SECONDS := 1.5

var _age := 0.0
var _flopping := 0
var _flop_age := 0.6
var _until_flop := 1.2
var _places: Array[float] = []


func _ready() -> void:
	var x := 0.0
	for letter in TEXT:
		_places.append(x)
		x += FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	_places.append(x)
	custom_minimum_size = Vector2(x, SIZE + 34.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_age += delta
	_flop_age += delta
	_until_flop -= delta
	if _until_flop < 0.0:
		_until_flop = randf_range(FLOP_EVERY.x, FLOP_EVERY.y)
		_flop_age = 0.0
		_flopping = randi() % TEXT.length()
		if TEXT[_flopping] == " ":
			_flopping += 1
	queue_redraw()


func _draw() -> void:
	_draw_tape()
	# All the outlines first, so that none covers its neighbour.
	for pass_number in 3:
		for i in TEXT.length():
			var width := _places[i + 1] - _places[i]
			var lean := sin(_age * 1.7 + i * 0.8) * 0.025
			var rise := sin(_age * 2.1 + i * 0.6) * 2.0
			if i == _flopping and _flop_age < FLOP_SECONDS:
				# Falls over, then springs back up.
				var share := _flop_age / FLOP_SECONDS
				lean += sin(share * PI * 5.0) * exp(-share * 4.0) * 0.75
			draw_set_transform(Vector2(_places[i] + width / 2.0, SIZE * 0.86 + rise), lean)
			var at := Vector2(-width / 2.0, 0.0)
			match pass_number:
				0: draw_string_outline(FONT, at + Vector2(3, 7), TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, OUTLINE, Color(0, 0, 0, 0.35))
				1: draw_string_outline(FONT, at, TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, OUTLINE, DARK)
				2:
					draw_string(FONT, at + Vector2(0, 3), TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(0.86, 0.55, 0.03))
					draw_string(FONT, at, TEXT[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, YELLOW)
	draw_set_transform(Vector2.ZERO)


## A strip of hazard tape underneath.
func _draw_tape() -> void:
	var top := SIZE + 14.0
	var end := _places[-1]
	draw_rect(Rect2(0, top, end, TAPE_HEIGHT), DARK)
	var x := -TAPE_HEIGHT + fposmod(_age * 9.0, 26.0) - 26.0
	while x < end:
		var stripe := PackedVector2Array()
		for corner: Vector2 in [Vector2(x + TAPE_HEIGHT, top), Vector2(x + TAPE_HEIGHT + 13.0, top), Vector2(x + 13.0, top + TAPE_HEIGHT), Vector2(x, top + TAPE_HEIGHT)]:
			stripe.append(Vector2(clampf(corner.x, 0.0, end), corner.y))
		if x + TAPE_HEIGHT + 13.0 > 1.0 and x < end - 1.0:
			draw_colored_polygon(stripe, YELLOW)
		x += 26.0
