class_name CoinCounter
extends HBoxContainer
## How many coins the player has, in the corner. Jumps when that changes.

const JUST_CHANGED_SECONDS := 1.6

var _shown := -1
var _recent := 0
var _recent_left := 0.0
var _count := Label.new()
var _change := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	var picture := TextureRect.new()
	picture.texture = preload("res://coins/coin.png")
	picture.custom_minimum_size = Vector2(46, 46)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	for label: Label in [_count, _change]:
		label.add_theme_font_override("font", preload("res://menu/fonts/lilita_one.woff2"))
		label.add_theme_font_size_override("font_size", 40 if label == _count else 28)
		label.add_theme_constant_override("outline_size", 12)
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.045, 0.06, 0.85))
		add_child(label)


func on_change(amount: int) -> void:
	if signi(amount) != signi(_recent):
		_recent = 0
	_recent += amount
	_recent_left = JUST_CHANGED_SECONDS
	_change.text = "%+d" % _recent
	_change.add_theme_color_override("font_color", Color(0.55, 1.0, 0.5) if _recent > 0 else Color(1.0, 0.45, 0.35))
	_count.pivot_offset = _count.size / 2.0
	_count.scale = Vector2.ONE * 1.3


func _process(delta: float) -> void:
	if _shown != Wallet.coins:
		_shown = Wallet.coins
		_count.text = str(_shown)
	_count.scale = _count.scale.lerp(Vector2.ONE, 1.0 - exp(-12.0 * delta))
	if _recent_left > 0.0:
		_recent_left -= delta
		_change.modulate.a = clampf(_recent_left * 3.0, 0.0, 1.0)
		if _recent_left <= 0.0:
			_recent = 0
