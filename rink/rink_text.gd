class_name RinkText
extends CanvasLayer
## Everything written on the screen at the roller rink, besides the stunts: the
## clock, who is ahead, knockouts, and the list at the end.

const LILITA := preload("res://menu/fonts/lilita_one.woff2")
const DARK := Color(0.07, 0.05, 0.13, 0.9)
const MINE := Color(1.0, 0.82, 0.2)
const PINK := Color(1.0, 0.45, 0.75)
const GO_SECONDS := 0.9
const LAST_SECONDS := 10
const LAST_CALLS: Array[int] = [60, 30]
const ROWS := 5
const HIT_SECONDS := 1.6

var rink: RollerRink

var _clock := Label.new()
var _big := Label.new()
var _small := Label.new()
var _hit := Label.new()
var _next := Label.new()
var _rows: Array[Dictionary] = []
var _board := VBoxContainer.new()
var _results := PanelContainer.new()
var _last_big := ""
var _last_points := 0
var _last_hits := 0
var _hit_left := 0.0
var _since_go := INF
var _was_on := false
var _last_count := 0
var _beep := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 2
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel(DARK, 12))
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = 14.0
	box.custom_minimum_size.x = 130.0
	_write(_clock, 38, 0)
	box.add_child(_clock)
	add_child(box)
	_board.position = Vector2(20, 16)
	_board.add_theme_constant_override("separation", 4)
	add_child(_board)
	for i in ROWS + 1:
		_rows.append(_add_row())
	for part: Array in [[_big, 110, 26, -210.0, -70.0], [_small, 36, 12, -78.0, -24.0], [_hit, 34, 10, 40.0, 90.0]]:
		_write(part[0], part[1], part[2])
		part[0].set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
		part[0].offset_top = part[3]
		part[0].offset_bottom = part[4]
		add_child(part[0])
	_hit.add_theme_color_override("font_color", PINK)
	_results.add_theme_stylebox_override("panel", _panel(Color(0.07, 0.05, 0.13, 0.88), 14))
	_results.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_results.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_results.grow_vertical = Control.GROW_DIRECTION_BOTH
	_results.offset_top = 95.0
	_results.offset_bottom = 95.0
	_results.hide()
	add_child(_results)
	_write(_next, 26, 8)
	_next.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_next.offset_top = -56.0
	_next.offset_bottom = -18.0
	add_child(_next)
	_beep.stream = preload("res://sounds/beep.wav")
	_beep.volume_db = -6.0
	add_child(_beep)
	rink.game.changed.connect(_on_changed)


func _panel(color: Color, corner: int) -> StyleBoxFlat:
	var look := StyleBoxFlat.new()
	look.bg_color = color
	look.set_corner_radius_all(corner)
	look.content_margin_left = 14.0
	look.content_margin_right = 14.0
	look.content_margin_top = 2.0
	look.content_margin_bottom = 4.0
	return look


func _write(label: Label, size: int, outline: int) -> void:
	label.add_theme_font_override("font", LILITA)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", DARK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _add_row() -> Dictionary:
	var box := PanelContainer.new()
	var look := _panel(DARK, 9)
	box.add_theme_stylebox_override("panel", look)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	box.add_child(line)
	var labels := []
	for wide: float in [22.0, 138.0, 78.0]:
		var label := Label.new()
		label.custom_minimum_size.x = wide
		_write(label, 21, 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if wide > 100.0 else HORIZONTAL_ALIGNMENT_RIGHT
		label.clip_text = wide > 100.0
		line.add_child(label)
		labels.append(label)
	box.hide()
	_board.add_child(box)
	return {box = box, look = look, labels = labels}


func _on_changed() -> void:
	var game := rink.game
	var all := game.standings()
	var mine := game.player_of(rink.player)
	# The best few, and the player if they aren't one of those.
	var shown := all.slice(0, ROWS)
	if mine and mine not in shown:
		shown.append(mine)
	for i in _rows.size():
		var row := _rows[i]
		row.box.visible = i < shown.size() and game.phase != RinkMatch.Phase.RESULTS
		if i >= shown.size():
			continue
		var who: RinkMatch.Player = shown[i]
		var texts := [str(game.place_of(who)), rink.name_of(who), StuntScore.with_commas(who.points)]
		for k in 3:
			if row.labels[k].text != texts[k]:
				row.labels[k].text = texts[k]
			row.labels[k].add_theme_color_override("font_color", Color(0.1, 0.06, 0.02) if who == mine else Color.WHITE)
		row.look.bg_color = Color(MINE, 0.94) if who == mine else DARK
	if mine:
		if mine.hits > _last_hits:
			var gained := mine.points - _last_points
			_hit.text = "Knockout  +%d" % (gained if gained in [RinkMatch.FOR_SKATER, RinkMatch.FOR_DRIVER] else RinkMatch.FOR_DRIVER)
			_hit_left = HIT_SECONDS
			_pop(_hit, 1.6)
		_last_hits = mine.hits
		_last_points = mine.points
	var is_over := game.phase == RinkMatch.Phase.RESULTS
	if is_over and not _results.visible:
		_list_players()
	_results.visible = is_over


func _process(delta: float) -> void:
	var game := rink.game
	_since_go += delta
	if game.is_on() and not _was_on:
		_since_go = 0.0
	_was_on = game.is_on()
	var left := ceili(game.time_left)
	_clock.text = "%d:%02d" % [left / 60, left % 60]
	_clock.add_theme_color_override("font_color", MINE if game.time_left < LAST_SECONDS + 0.5 else Color.WHITE)
	var big := _big_text(game)
	if big != _last_big:
		_last_big = big
		_big.text = big
		if big:
			_pop(_big, 1.7)
	_small.text = _small_text(game)
	_hit_left = maxf(_hit_left - delta, 0.0)
	_hit.modulate.a = clampf(_hit_left / 0.4, 0.0, 1.0)
	_next.text = "Next map in %d" % ceili(game.clock) if game.phase == RinkMatch.Phase.RESULTS else "Waiting for everyone" if game.phase == RinkMatch.Phase.WAITING and rink.online else ""
	_count(game)


func _count(game: RinkMatch) -> void:
	var count := 0
	if game.phase == RinkMatch.Phase.KICKOFF:
		count = ceili(game.clock)
	elif game.is_on() and game.time_left <= LAST_SECONDS:
		count = ceili(game.time_left)
	if count > 0 and count != _last_count:
		_beep.play()
	_last_count = count


func _big_text(game: RinkMatch) -> String:
	match game.phase:
		RinkMatch.Phase.KICKOFF:
			return str(maxi(ceili(game.clock), 1))
		RinkMatch.Phase.PLAYING:
			if _since_go < GO_SECONDS:
				return "GO!"
			if game.time_left <= LAST_SECONDS and game.time_left > 0.0:
				return str(ceili(game.time_left))
		RinkMatch.Phase.TIME:
			return "TIME!"
		RinkMatch.Phase.RESULTS:
			var best := game.standings()
			if best:
				return "You win!" if best[0].dummy == rink.player and game.place_of(best[0]) == 1 else "%s wins!" % rink.name_of(best[0])
	return ""


func _small_text(game: RinkMatch) -> String:
	match game.phase:
		RinkMatch.Phase.KICKOFF:
			return "Stunts and knockouts. Most points wins."
		RinkMatch.Phase.PLAYING:
			if ceili(game.time_left) in LAST_CALLS:
				return "%d seconds left" % ceili(game.time_left)
	return ""


func _pop(label: Label, size: float) -> void:
	label.pivot_offset = label.size / 2.0
	create_tween().tween_property(label, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * size).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _list_players() -> void:
	for old in _results.get_children():
		old.queue_free()
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 1)
	_results.add_child(grid)
	var all := rink.game.standings()
	var size := 25 if all.size() <= 8 else 20 if all.size() <= 13 else 15
	for heading: String in ["", "Name", "Points", "Knockouts", "Best combo"]:
		_cell(grid, heading, size, PINK)
	for who in all:
		var color := MINE if who.dummy == rink.player else Color.WHITE
		for text: String in [str(rink.game.place_of(who)), rink.name_of(who), StuntScore.with_commas(who.points), str(who.hits), StuntScore.with_commas(who.best)]:
			_cell(grid, text, size, color)


func _cell(grid: GridContainer, text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	_write(label, size, 4)
	label.add_theme_color_override("font_color", color)
	if grid.get_child_count() % grid.columns == 1:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.custom_minimum_size.x = 180.0
	grid.add_child(label)
