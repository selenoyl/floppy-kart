class_name FeatCard
extends PanelContainer
## One achievement: a medal, what it is, how far along it is and what it pays.

const HEAVY := preload("res://menu/fonts/lilita_one.woff2")
const LIGHT := preload("res://menu/fonts/fredoka.woff2")
const BACK := Color(0.09, 0.1, 0.13, 0.86)
const BACK_DONE := Color(0.2, 0.16, 0.06, 0.92)
const GOLD := Color(0.98, 0.78, 0.1)
const DIM := Color(0.72, 0.75, 0.8)


func show_feat(feat: Array, is_done: bool) -> void:
	var is_secret: bool = feat.size() > Feats.HIDDEN and not is_done
	var style := StyleBoxFlat.new()
	style.bg_color = BACK_DONE if is_done else BACK
	style.set_corner_radius_all(10)
	style.set_content_margin_all(9)
	style.content_margin_left = 12
	style.content_margin_right = 14
	if is_done:
		style.border_width_left = 5
		style.border_color = GOLD
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	add_child(line)
	var medal := Medal.new()
	medal.custom_minimum_size = Vector2(46, 46)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medal.is_earned = is_done
	line.add_child(medal)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 1)
	line.add_child(words)
	_say(words, "???" if is_secret else feat[Feats.NAME], 22, GOLD if is_done else Color.WHITE, true)
	_say(words, "A secret" if is_secret else feat[Feats.WHAT], 16, DIM, false)
	if not is_done and not is_secret and feat[Feats.GOAL] > 1:
		words.add_child(_bar(feat))
	var pay := HBoxContainer.new()
	pay.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pay.add_theme_constant_override("separation", 4)
	line.add_child(pay)
	var coin := TextureRect.new()
	coin.texture = preload("res://coins/coin.png")
	coin.custom_minimum_size = Vector2(22, 22)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pay.add_child(coin)
	pay.visible = feat[Feats.PAYS] > 0
	_say(pay, str(feat[Feats.PAYS]), 19, Color.WHITE if is_done else DIM, true)


func _say(where: Control, text: String, font_size: int, color: Color, is_heavy: bool) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_font_override("font", HEAVY if is_heavy else LIGHT)
	where.add_child(label)


func _bar(feat: Array) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(130, 8)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = Feats.progress(feat)
	for part: Array in [["background", Color(1, 1, 1, 0.12)], ["fill", GOLD]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(4)
		bar.add_theme_stylebox_override(part[0], box)
	row.add_child(bar)
	var count: float = Feats.counts.get(feat[Feats.COUNTS], 0.0)
	_say(row, "%d / %d" % [floori(count), feat[Feats.GOAL]], 14, DIM, false)
	return row
