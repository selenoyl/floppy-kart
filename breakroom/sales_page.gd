class_name SalesPage
extends StandPage
## What the wardrobe and the armory have in common: prices, and the sounds of
## buying something or not having enough for it.

const PANEL_WIDTH := 560.0
const BOUGHT := Color(1.0, 0.85, 0.3)
const TOO_DEAR := Color(1.0, 0.5, 0.42)

var _buy := AudioStreamPlayer.new()
var _nope := AudioStreamPlayer.new()
var _tick := AudioStreamPlayer.new()


func _add_sounds() -> void:
	for sound: Array in [[_buy, "buy", -6.0], [_nope, "nope", -8.0], [_tick, "tick", -10.0]]:
		sound[0].stream = load("res://sounds/%s.wav" % sound[1])
		sound[0].volume_db = sound[2]
		add_child(sound[0])


## Two lines of text, and what it costs, or else what it says instead.
func _new_sale(text: String, instead: String, cost: int, high := 84.0) -> Button:
	var row := Button.new()
	row.custom_minimum_size = Vector2(PANEL_WIDTH - 14.0, high)
	var words := Label.new()
	words.text = text
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	words.offset_top = 2.0
	words.offset_bottom = -2.0
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 21)
	words.add_theme_constant_override("outline_size", 6)
	words.add_theme_color_override("font_outline_color", Color(0.05, 0.055, 0.075))
	row.add_child(words)
	var tag := _new_tag(instead if instead else str(cost), cost, instead != "")
	tag.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	tag.offset_left = -170.0
	tag.offset_right = -16.0
	tag.offset_top = -14.0
	tag.offset_bottom = 14.0
	row.add_child(tag)
	row.mouse_entered.connect(row.grab_focus)
	row.focus_entered.connect(_tick.play)
	return row


## What it says at the bottom of a tile. Prices get a coin.
func _new_tag(text: String, cost: int, is_owned: bool) -> Control:
	var tag := HBoxContainer.new()
	tag.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tag.offset_top = -30.0
	tag.offset_bottom = -4.0
	tag.alignment = BoxContainer.ALIGNMENT_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_owned:
		var coin := TextureRect.new()
		coin.texture = preload("res://coins/coin.png")
		coin.custom_minimum_size = Vector2(20, 20)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tag.add_child(coin)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.055, 0.075))
	label.add_theme_color_override("font_color", BOUGHT if text in ["Wearing", "On", "Yours"] else Color.WHITE if is_owned or cost <= Wallet.coins else TOO_DEAR)
	tag.add_child(label)
	return tag


## Shakes its head.
func _refuse(button: Button) -> void:
	_nope.play()
	var shake := button.create_tween()
	var home := button.position.x
	for by: float in [7.0, -7.0, 5.0, -5.0, 0.0]:
		shake.tween_property(button, "position:x", home + by, 0.04)
