class_name SoccerText
extends CanvasLayer
## Everything written on the screen during a match: the score and the clock at
## the top, GOAL! in the middle, and who did what at the end.

const LILITA := preload("res://menu/fonts/lilita_one.woff2")
const DARK := Color(0.07, 0.08, 0.11, 0.9)
const GO_SECONDS := 0.9
const LAST_SECONDS := 10
const LAST_CALLS: Array[int] = [60, 30]

var arena: SoccerArena

var _scores: Array[Label] = []
var _clock := Label.new()
var _big := Label.new()
var _small := Label.new()
var _results := HBoxContainer.new()
var _next := Label.new()
var _last_big := ""
var _last_score: Array[int] = [0, 0]
var _since_go := INF
var _was_on := false
var _last_count := 0
var _beep := AudioStreamPlayer.new()


## Minutes and seconds left, or gone by in overtime.
static func time_text(game: SoccerMatch) -> String:
	var left := ceili(game.time_left) if not game.is_overtime else floori(game.time_left)
	return "%s%d:%02d" % ["+" if game.is_overtime else "", left / 60, left % 60]


func _ready() -> void:
	layer = 2
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 14.0
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	for i in 3:
		var box := PanelContainer.new()
		var look := StyleBoxFlat.new()
		look.set_corner_radius_all(12)
		look.content_margin_left = 16.0
		look.content_margin_right = 16.0
		look.content_margin_top = 2.0
		look.content_margin_bottom = 4.0
		look.bg_color = DARK if i == 1 else Color(SoccerMatch.COLORS[i / 2].darkened(0.12), 0.94)
		box.add_theme_stylebox_override("panel", look)
		box.custom_minimum_size.x = 130.0 if i == 1 else 0.0
		top.add_child(box)
		if i == 1:
			_write(_clock, 38, 0)
			box.add_child(_clock)
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		var team := Label.new()
		team.text = SoccerMatch.TEAMS[i / 2].trim_prefix("The ")
		team.custom_minimum_size.x = 92.0
		_write(team, 27, 6)
		var score := Label.new()
		score.text = "0"
		score.custom_minimum_size.x = 34.0
		_write(score, 42, 8)
		_scores.append(score)
		row.add_child(team if i == 0 else score)
		row.add_child(score if i == 0 else team)
	_write(_big, 110, 26)
	_big.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	_big.offset_top = -210.0
	_big.offset_bottom = -70.0
	add_child(_big)
	_write(_small, 36, 12)
	_small.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	_small.offset_top = -78.0
	_small.offset_bottom = -24.0
	add_child(_small)
	_results.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_results.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_results.grow_vertical = Control.GROW_DIRECTION_BOTH
	_results.offset_top = 95.0
	_results.offset_bottom = 95.0
	_results.add_theme_constant_override("separation", 22)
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
	arena.game.changed.connect(_on_changed)


func _write(label: Label, size: int, outline: int) -> void:
	label.add_theme_font_override("font", LILITA)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", DARK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _on_changed() -> void:
	var game := arena.game
	for team in 2:
		if game.score[team] != _last_score[team]:
			_scores[team].text = str(game.score[team])
			if game.score[team] > 0:
				_pop(_scores[team], 1.8)
	_last_score = game.score.duplicate()
	var is_over := game.phase == SoccerMatch.Phase.RESULTS
	if is_over and not _results.visible:
		_list_players()
	_results.visible = is_over


func _process(delta: float) -> void:
	var game := arena.game
	_since_go += delta
	if game.is_on() and not _was_on:
		_since_go = 0.0
	_was_on = game.is_on()
	_clock.text = time_text(game)
	var is_late := game.is_overtime or game.time_left < LAST_SECONDS + 0.5
	_clock.add_theme_color_override("font_color", Color(1.0, 0.82, 0.2) if is_late else Color.WHITE)
	var big := _big_text(game)
	if big != _last_big:
		_last_big = big
		_big.text = big
		_big.add_theme_color_override("font_color", _big_color(game))
		if big:
			_pop(_big, 1.7)
	_small.text = _small_text(game)
	_next.text = "Next map in %d" % ceili(game.clock) if game.phase == SoccerMatch.Phase.RESULTS else "Waiting for everyone" if game.phase == SoccerMatch.Phase.WAITING and arena.online else ""
	_count(game)


func _count(game: SoccerMatch) -> void:
	var count := 0
	if game.phase == SoccerMatch.Phase.KICKOFF:
		count = ceili(game.clock)
	elif game.is_on() and not game.is_overtime and game.time_left <= LAST_SECONDS:
		count = ceili(game.time_left)
	if count > 0 and count != _last_count:
		_beep.play()
	_last_count = count


func _big_text(game: SoccerMatch) -> String:
	match game.phase:
		SoccerMatch.Phase.KICKOFF:
			return str(maxi(ceili(game.clock), 1))
		SoccerMatch.Phase.PLAYING:
			if _since_go < GO_SECONDS:
				return "GO!"
			if not game.is_overtime and game.time_left <= LAST_SECONDS and game.time_left > 0.0:
				return str(ceili(game.time_left))
		SoccerMatch.Phase.GOAL:
			return "GOAL!"
		SoccerMatch.Phase.RESULTS:
			var won := game.winner()
			return "%s win!" % SoccerMatch.TEAMS[won] if won >= 0 else "It's a draw!"
	return ""


func _big_color(game: SoccerMatch) -> Color:
	if game.phase == SoccerMatch.Phase.GOAL:
		var scorer := game.player_with(game.scorer_id)
		if scorer:
			return SoccerMatch.COLORS[1 - scorer.team if game.was_own_goal else scorer.team].lightened(0.25)
	elif game.phase == SoccerMatch.Phase.RESULTS and game.winner() >= 0:
		return SoccerMatch.COLORS[game.winner()].lightened(0.25)
	return Color.WHITE


func _small_text(game: SoccerMatch) -> String:
	match game.phase:
		SoccerMatch.Phase.KICKOFF:
			if game.is_overtime:
				return "Overtime! Next goal wins"
			var mine := game.player_of(arena.player)
			return "You're with the %s" % SoccerMatch.TEAMS[mine.team].trim_prefix("The ") if mine and game.goals_so_far == 0 else ""
		SoccerMatch.Phase.GOAL:
			var scorer := game.player_with(game.scorer_id)
			if scorer:
				return "%s, into their own goal" % _name_of(scorer) if game.was_own_goal else _name_of(scorer)
		SoccerMatch.Phase.PLAYING:
			if not game.is_overtime and ceili(game.time_left) in LAST_CALLS:
				return "%d seconds left" % ceili(game.time_left)
	return ""


func _name_of(who: SoccerMatch.Player) -> String:
	return Online.name_of(who.slot, who.dummy == arena.player) if who.id > 0 else Leaderboard.NAMES[who.slot]


func _pop(label: Label, size: float) -> void:
	label.pivot_offset = label.size / 2.0
	create_tween().tween_property(label, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * size).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Two lists, best scorers first.
func _list_players() -> void:
	for old in _results.get_children():
		old.queue_free()
	for team in 2:
		var box := PanelContainer.new()
		var look := StyleBoxFlat.new()
		look.bg_color = Color(0.07, 0.08, 0.11, 0.86)
		look.border_color = SoccerMatch.COLORS[team]
		look.border_width_top = 8
		look.set_corner_radius_all(14)
		look.set_content_margin_all(16.0)
		box.add_theme_stylebox_override("panel", look)
		box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_results.add_child(box)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 20)
		grid.add_theme_constant_override("v_separation", 2)
		box.add_child(grid)
		var there := arena.game.players.filter(func(who: SoccerMatch.Player) -> bool: return who.team == team)
		there.sort_custom(func(a: SoccerMatch.Player, b: SoccerMatch.Player) -> bool: return [a.goals, a.saves, a.touches] > [b.goals, b.saves, b.touches])
		var size := 23 if there.size() <= 6 else 18
		for heading: String in [SoccerMatch.TEAMS[team], "Goals", "Saves", "Touches"]:
			_cell(grid, heading, size, SoccerMatch.COLORS[team].lightened(0.35))
		for who: SoccerMatch.Player in there:
			var color := Color(1.0, 0.82, 0.2) if who.dummy == arena.player else Color.WHITE
			for text: String in [_name_of(who), str(who.goals), str(who.saves), str(who.touches)]:
				_cell(grid, text, size, color)


func _cell(grid: GridContainer, text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	_write(label, size, 4)
	label.add_theme_color_override("font_color", color)
	if grid.get_child_count() % 4 == 0:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.custom_minimum_size.x = 170.0
	grid.add_child(label)
