class_name DaresCard
extends PanelContainer
## Today's three, in a corner of the start menu.

const WIDTH := 372.0

var _rows := VBoxContainer.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	var paint := StyleBoxFlat.new()
	paint.bg_color = FeatCard.BACK
	paint.set_corner_radius_all(12)
	paint.set_content_margin_all(14)
	add_theme_stylebox_override("panel", paint)
	_rows.add_theme_constant_override("separation", 7)
	add_child(_rows)


func refresh() -> void:
	for row in _rows.get_children():
		row.free()
	_write(_rows, "Daily dares", 22, FeatCard.GOLD, FeatCard.HEAVY)
	for dare: Array in Dares.today:
		var is_done := Dares.is_done(dare)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		_rows.add_child(row)
		var what := _write(row, dare[Dares.WHAT], 17, FeatCard.DIM if is_done else Color.WHITE, FeatCard.LIGHT)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_done:
			_write(row, "Done", 17, FeatCard.GOLD, FeatCard.HEAVY)
			continue
		if dare[Dares.GOAL] > 1:
			_write(row, "%d/%d" % [floori(Dares.progress[dare[Dares.ID]]), dare[Dares.GOAL]], 15, FeatCard.DIM, FeatCard.LIGHT)
		var coin := TextureRect.new()
		coin.texture = preload("res://coins/coin.png")
		coin.custom_minimum_size = Vector2(20, 20)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(coin)
		_write(row, str(dare[Dares.PAYS]), 17, Color.WHITE, FeatCard.HEAVY)
	reset_size()


func _write(where: Control, text: String, font_size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	where.add_child(label)
	return label
