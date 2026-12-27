class_name BattleText
extends CanvasLayer
## Everything written on the screen during the battle: captures, tickets and the
## clock at the top, who got whom on the right, where the flags are, and the
## lists at the end.

const FEED_SECONDS := 6.0
const MOST_NEWS := 5
const GO_SECONDS := 0.9
const TOLD_SECONDS := 2.6
const EDGE := 58.0

var battle: IslandBattle

var _scores: Array[Label] = []
var _tickets: Array[Label] = []
var _clock := Label.new()
var _big := Label.new()
var _small := Label.new()
var _next := Label.new()
var _feed := VBoxContainer.new()
var _results := HBoxContainer.new()
var _marks := FlagMarks.new()
var _told := ""
var _told_color := Color.WHITE
var _told_for := 0.0
var _last_big := ""
var _since_go := INF
var _was_on := false
var _last_count := 0
var _beep := AudioStreamPlayer.new()


## Shows which way both flags are, at the edge of the screen when off it.
class FlagMarks extends Control:
	var battle: IslandBattle

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var camera := get_viewport().get_camera_3d()
		if camera == null or not battle.game.is_on():
			return
		for flag in battle.game.flags:
			var is_mine := flag.carrier and flag.carrier.dummy == battle.player
			if is_mine:
				continue
			var at := flag.at + Vector3.UP * 3.4
			var back := camera.global_transform.affine_inverse() * at
			var spot := camera.unproject_position(at)
			var middle := size / 2.0
			if back.z > -0.5 or not Rect2(Vector2.ONE * EDGE, size - Vector2.ONE * EDGE * 2.0).has_point(spot):
				var way := Vector2(back.x, -back.y if back.z < 0.0 else absf(back.y) + 0.3 * absf(back.z)).normalized()
				var reach := middle - Vector2.ONE * EDGE
				spot = middle + way * minf(reach.x / maxf(absf(way.x), 0.001), reach.y / maxf(absf(way.y), 0.001))
			# Out of the way of the sights.
			var there := 1.0
			if battle.player.is_aiming():
				there = lerpf(0.12, 1.0, smoothstep(40.0, 130.0, spot.distance_to(middle)))
			var seen := Color(1.0, 1.0, 1.0, there)
			var color := SoccerMatch.COLORS[flag.team] * seen
			var is_busy := flag.place != FlagMatch.Place.HOME
			var big := 1.0 + (0.12 * sin(Time.get_ticks_msec() * 0.008) if is_busy else 0.0)
			draw_set_transform(spot, 0.0, Vector2.ONE * big)
			draw_circle(Vector2.ZERO, 17.0, Color(0.07, 0.08, 0.11, 0.75) * seen)
			draw_line(Vector2(-6, -10), Vector2(-6, 11), Color(0.95, 0.93, 0.88) * seen, 2.5)
			draw_colored_polygon(PackedVector2Array([Vector2(-5, -10), Vector2(10, -5), Vector2(-5, 1)]), color)
			if is_busy:
				draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 28, color, 3.0, true)
			draw_set_transform(Vector2.ZERO)
			var far := "%d m" % roundi(battle.player.global_position.distance_to(flag.at))
			draw_string_outline(SoccerText.LILITA, spot + Vector2(-30, 36), far, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, 5, SoccerText.DARK * seen)
			draw_string(SoccerText.LILITA, spot + Vector2(-30, 36), far, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, seen)


func _ready() -> void:
	layer = 2
	_marks.battle = battle
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marks)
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
		look.bg_color = SoccerText.DARK if i == 1 else Color(SoccerMatch.COLORS[i / 2].darkened(0.12), 0.94)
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
		var names := VBoxContainer.new()
		names.add_theme_constant_override("separation", -6)
		names.custom_minimum_size.x = 104.0
		var team := Label.new()
		team.text = SoccerMatch.TEAMS[i / 2].trim_prefix("The ")
		_write(team, 24, 6)
		names.add_child(team)
		var tickets := Label.new()
		_write(tickets, 17, 5)
		names.add_child(tickets)
		_tickets.append(tickets)
		var score := Label.new()
		score.text = "0"
		score.custom_minimum_size.x = 34.0
		_write(score, 44, 8)
		_scores.append(score)
		row.add_child(names if i == 0 else score)
		row.add_child(score if i == 0 else names)
	for label: Array in [[_big, 100, -210.0, -80.0], [_small, 34, -84.0, -34.0]]:
		_write(label[0], label[1], 22 if label[0] == _big else 12)
		label[0].set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
		label[0].offset_top = label[2]
		label[0].offset_bottom = label[3]
		add_child(label[0])
	_feed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.offset_top = 16.0
	_feed.offset_right = -18.0
	_feed.add_theme_constant_override("separation", 3)
	add_child(_feed)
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
	battle.game.changed.connect(_on_changed)
	battle.game.heard.connect(_on_news)


func _write(label: Label, size: int, outline: int) -> void:
	label.add_theme_font_override("font", SoccerText.LILITA)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", SoccerText.DARK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _on_changed() -> void:
	var game := battle.game
	for team in 2:
		if _scores[team].text != str(game.score[team]):
			_scores[team].text = str(game.score[team])
			_pop(_scores[team], 1.8)
		_tickets[team].text = "%d %s" % [game.tickets[team], "ticket" if game.tickets[team] == 1 else "tickets"] if game.tickets[team] > 0 or not game.is_on() else "%d standing" % game.left_of(team)
	var is_over := game.phase == FlagMatch.Phase.RESULTS
	if _results.visible or is_over:
		_list_players()


func _process(delta: float) -> void:
	var game := battle.game
	_since_go += delta
	_told_for -= delta
	if game.is_on() and not _was_on:
		_since_go = 0.0
	_was_on = game.is_on()
	# At the end, and for as long as its button is held.
	var shows := game.phase == FlagMatch.Phase.RESULTS or game.is_on() and Input.is_action_pressed("next_kart") and not battle.is_menu_open()
	if shows and not _results.visible:
		_list_players()
	_results.visible = shows
	var left := ceili(game.time_left)
	_clock.text = "%d:%02d" % [left / 60, left % 60]
	_clock.add_theme_color_override("font_color", Color(1.0, 0.82, 0.2) if left <= 30 else Color.WHITE)
	var big := _big_text(game)
	if big != _last_big:
		_last_big = big
		_big.text = big
		if big:
			_pop(_big, 1.6)
	_big.add_theme_color_override("font_color", SoccerMatch.COLORS[game.winner()].lightened(0.25) if game.phase == FlagMatch.Phase.RESULTS and game.winner() >= 0 else Color.WHITE)
	_small.text = _small_text(game)
	_small.add_theme_color_override("font_color", _told_color if _told_for > 0.0 and game.is_on() else Color.WHITE)
	_next.text = "Next map in %d" % ceili(game.clock) if game.phase == FlagMatch.Phase.RESULTS else "Waiting for everyone" if game.phase == FlagMatch.Phase.WAITING and battle.online else ""
	var count := ceili(game.clock) if game.phase == FlagMatch.Phase.READY else 0
	if count > 0 and count <= 3 and count != _last_count:
		_beep.play()
	_last_count = count


func _big_text(game: FlagMatch) -> String:
	match game.phase:
		FlagMatch.Phase.READY:
			return str(clampi(ceili(game.clock), 1, 3)) if game.clock <= 3.0 else ""
		FlagMatch.Phase.PLAYING:
			if _since_go < GO_SECONDS:
				return "GO!"
			var mine := game.player_of(battle.player)
			if mine and mine.back_in >= 0.0 and not mine.is_gone():
				return str(maxi(ceili(mine.back_in), 1))
		FlagMatch.Phase.RESULTS:
			var won := game.winner()
			return "%s win!" % SoccerMatch.TEAMS[won] if won >= 0 else "It's a draw!"
	return ""


func _small_text(game: FlagMatch) -> String:
	match game.phase:
		FlagMatch.Phase.READY:
			var mine := game.player_of(battle.player)
			return "You're with the %s" % SoccerMatch.TEAMS[mine.team].trim_prefix("The ") if mine else ""
		FlagMatch.Phase.PLAYING:
			if _told_for > 0.0:
				return _told
			var watched := battle.watched()
			if watched:
				return "Watching %s" % _name_of(watched)
	return ""


func _name_of(who: FlagMatch.Player) -> String:
	return Online.name_of(who.slot, who.dummy == battle.player) if who.id > 0 else Leaderboard.NAMES[who.slot]


func _on_news(news: FlagMatch.News, by: FlagMatch.Player, victim: FlagMatch.Player) -> void:
	var mine := battle.game.player_of(battle.player)
	match news:
		FlagMatch.News.WRECKED:
			_add_news([[_name_of(by), by.team], ["wrecked", -1], [_name_of(victim), victim.team]], by == mine or victim == mine)
		FlagMatch.News.FELL_APART:
			_add_news([[_name_of(victim), victim.team], ["fell apart", -1]], victim == mine)
		FlagMatch.News.LOST_AT_SEA:
			_add_news([[_name_of(victim), victim.team], ["went swimming", -1]], victim == mine)
		FlagMatch.News.TAKEN:
			_tell("You have the flag!" if by == mine else "%s has the %s' flag" % [_name_of(by), _team(1 - by.team)], by.team)
		FlagMatch.News.DROPPED:
			_tell("The %s' flag is on the ground" % _team(1 - by.team), 1 - by.team)
		FlagMatch.News.RETURNED:
			var team := by.team if by else battle.game.news_team
			_tell("The %s' flag is back home" % _team(team), team)
		FlagMatch.News.CAPTURED:
			_tell("Point for the %s!" % _team(by.team), by.team)
			battle.get_node("Cheer").play()
		FlagMatch.News.LAST_STAND:
			_tell("The %s are out of tickets!" % _team(battle.game.news_team), battle.game.news_team)
		FlagMatch.News.RAID:
			_tell("%s called in an air raid" % _name_of(by), by.team)


func _team(which: int) -> String:
	return SoccerMatch.TEAMS[which].trim_prefix("The ")


func _tell(what: String, team: int) -> void:
	_told = what
	_told_color = SoccerMatch.COLORS[team].lightened(0.4)
	_told_for = TOLD_SECONDS
	_pop(_small, 1.25)


func _add_news(words: Array, is_about_me: bool) -> void:
	var box := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(SoccerText.DARK, 0.72)
	look.set_corner_radius_all(8)
	look.content_margin_left = 10.0
	look.content_margin_right = 10.0
	look.content_margin_top = 1.0
	look.content_margin_bottom = 2.0
	if is_about_me:
		look.border_color = Color(1.0, 0.95, 0.8)
		look.set_border_width_all(2)
	box.add_theme_stylebox_override("panel", look)
	box.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	box.add_child(row)
	for word: Array in words:
		var label := Label.new()
		label.text = word[0]
		_write(label, 18, 4)
		label.add_theme_color_override("font_color", SoccerMatch.COLORS[word[1]].lightened(0.35) if word[1] >= 0 else Color(0.9, 0.9, 0.9))
		row.add_child(label)
	_feed.add_child(box)
	if _feed.get_child_count() > MOST_NEWS:
		_feed.get_child(0).free()
	var fade := box.create_tween()
	fade.tween_interval(FEED_SECONDS)
	fade.tween_property(box, "modulate:a", 0.0, 0.5)
	fade.tween_callback(box.queue_free)


func _pop(label: Label, size: float) -> void:
	label.pivot_offset = label.size / 2.0
	create_tween().tween_property(label, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * size).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Two lists, the best first.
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
		var there := battle.game.players.filter(func(who: FlagMatch.Player) -> bool: return who.team == team)
		there.sort_custom(func(a: FlagMatch.Player, b: FlagMatch.Player) -> bool: return [a.captures, a.hits, -a.losses] > [b.captures, b.hits, -b.losses])
		var size := 23 if there.size() <= 6 else 18
		for heading: String in [SoccerMatch.TEAMS[team], "Flags", "Hits", "Losses"]:
			_cell(grid, heading, size, SoccerMatch.COLORS[team].lightened(0.35))
		for who: FlagMatch.Player in there:
			var color := Color(1.0, 0.82, 0.2) if who.dummy == battle.player else Color.WHITE
			for text: String in [_name_of(who), str(who.captures), str(who.hits), str(who.losses)]:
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
