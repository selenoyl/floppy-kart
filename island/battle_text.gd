class_name BattleText
extends CanvasLayer
## Everything written on the screen during the battle: tickets, the clock and the
## flags at the top, who got whom on the right, how hurt you are, and the lists
## at the end.

const FEED_SECONDS := 6.0
const MOST_NEWS := 5
const GO_SECONDS := 0.9
const TOLD_SECONDS := 2.6
const EDGE := 58.0
## Down there are the gun and its ammo.
const CORNER := Vector2(196.0, 196.0)
const BAR := Vector2(300.0, 20.0)

var battle: IslandBattle

var _scores: Array[Label] = []
var _clock := Label.new()
var _big := Label.new()
var _small := Label.new()
var _next := Label.new()
var _feed := VBoxContainer.new()
var _results := HBoxContainer.new()
var _marks := FlagMarks.new()
var _row := FlagRow.new()
var _taking := TakingBar.new()
var _health := HealthBar.new()
var _told := ""
var _told_color := Color.WHITE
var _told_for := 0.0
var _last_big := ""
var _since_go := INF
var _was_on := false
var _last_count := 0
var _beep := AudioStreamPlayer.new()


static func draw_flag(on: CanvasItem, spot: Vector2, color: Color, seen := Color.WHITE, big := 1.0) -> void:
	on.draw_set_transform(spot, 0.0, Vector2.ONE * big)
	on.draw_circle(Vector2.ZERO, 17.0, Color(0.07, 0.08, 0.11, 0.75) * seen)
	on.draw_line(Vector2(-6, -10), Vector2(-6, 11), Color(0.95, 0.93, 0.88) * seen, 2.5)
	on.draw_colored_polygon(PackedVector2Array([Vector2(-5, -10), Vector2(10, -5), Vector2(-5, 1)]), color * seen)
	on.draw_set_transform(Vector2.ZERO)


## Someone is changing this one.
static func is_busy(post: FlagMatch.Post) -> bool:
	return post.there[0] > 0 and post.there[1] > 0 or absf(post.raised) < 1.0 and post.there[0] + post.there[1] > 0


## Shows which way every flag is, at the edge of the screen when off it.
class FlagMarks extends Control:
	var battle: IslandBattle

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var camera := get_viewport().get_camera_3d()
		if camera == null or not battle.game.is_on() or battle.is_out(battle.player) and battle.watched() == null:
			return
		var middle := size / 2.0
		for post in battle.game.posts:
			var at := post.at + Vector3.UP * 8.2
			var back := camera.global_transform.affine_inverse() * at
			var spot := camera.unproject_position(at)
			if back.z > -0.5 or not Rect2(Vector2.ONE * EDGE, size - Vector2.ONE * EDGE * 2.0).has_point(spot):
				var way := Vector2(back.x, -back.y if back.z < 0.0 else absf(back.y) + 0.3 * absf(back.z)).normalized()
				var reach := middle - Vector2.ONE * EDGE
				spot = middle + way * minf(reach.x / maxf(absf(way.x), 0.001), reach.y / maxf(absf(way.y), 0.001))
			# Clear of both corners at the bottom.
			if spot.y > size.y - CORNER.y and (spot.x < CORNER.x or spot.x > size.x - CORNER.x):
				spot.y = size.y - CORNER.y
			# Out of the way of the sights.
			var there := 1.0
			if battle.player.is_aiming():
				there = lerpf(0.12, 1.0, smoothstep(40.0, 130.0, spot.distance_to(middle)))
			var far := battle.player.global_position.distance_to(post.at)
			if far < FlagMatch.POST_REACH:
				# The bar says it all.
				continue
			var seen := Color(1.0, 1.0, 1.0, there)
			var color := TeamFlag.color_of(post.raised)
			BattleText.draw_flag(self, spot, color, seen, 0.9 + (0.12 * sin(Time.get_ticks_msec() * 0.008) if BattleText.is_busy(post) else 0.0))
			if BattleText.is_busy(post):
				draw_arc(spot, 17.0, 0.0, TAU, 28, color * seen, 3.0, true)
			var text := "%d m" % roundi(far)
			draw_string_outline(SoccerText.LILITA, spot + Vector2(-30, 33), text, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, 5, SoccerText.DARK * seen)
			draw_string(SoccerText.LILITA, spot + Vector2(-30, 33), text, HORIZONTAL_ALIGNMENT_CENTER, 60, 14, seen)


## All five below the clock, in the order they lie along the island.
class FlagRow extends Control:
	var battle: IslandBattle

	func _process(_delta: float) -> void:
		visible = battle.game.is_on()
		queue_redraw()

	func _draw() -> void:
		for post in battle.game.posts:
			var spot := Vector2(size.x / 2.0 + (post.which - 2) * 44.0, 20.0)
			var color := TeamFlag.color_of(post.raised)
			BattleText.draw_flag(self, spot, color)
			if absf(post.raised) < 1.0:
				draw_arc(spot, 18.0, -PI / 2.0, -PI / 2.0 + TAU * absf(post.raised), 28, color, 3.0, true)


## How far the flag is that you stand at.
class TakingBar extends Control:
	var battle: IslandBattle

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var game := battle.game
		if not game.is_on() or battle.is_out(battle.player):
			return
		var post := game.post_near(battle.player.global_position)
		var mine := game.player_of(battle.player)
		if post == null or mine == null:
			return
		var spot := Vector2(size.x / 2.0 - BAR.x / 2.0, 142.0)
		var name := FlagMatch.POST_NAMES[post.which]
		draw_string_outline(SoccerText.LILITA, spot + Vector2(0, -8), name, HORIZONTAL_ALIGNMENT_CENTER, BAR.x, 24, 8, SoccerText.DARK)
		draw_string(SoccerText.LILITA, spot + Vector2(0, -8), name, HORIZONTAL_ALIGNMENT_CENTER, BAR.x, 24)
		if post.holder == mine.team and absf(post.raised) == 1.0 and post.there[1 - mine.team] == 0:
			return
		draw_rect(Rect2(spot - Vector2.ONE * 3.0, BAR + Vector2.ONE * 6.0), Color(0.07, 0.08, 0.11, 0.85))
		draw_rect(Rect2(spot, Vector2(BAR.x * absf(post.raised), BAR.y)), TeamFlag.color_of(signf(post.raised)))
		if post.is_contested():
			draw_string_outline(SoccerText.LILITA, spot + Vector2(0, 46), "Contested", HORIZONTAL_ALIGNMENT_CENTER, BAR.x, 20, 7, SoccerText.DARK)
			draw_string(SoccerText.LILITA, spot + Vector2(0, 46), "Contested", HORIZONTAL_ALIGNMENT_CENTER, BAR.x, 20, Color(1.0, 0.8, 0.2))


## Above the gun in the corner, and red edges when there isn't much left.
class HealthBar extends Control:
	var battle: IslandBattle
	var _shown := 1.0
	var _ouch := 0.0

	func _process(delta: float) -> void:
		var mine := battle.game.player_of(battle.player)
		visible = mine != null and battle.game.is_on() and mine.back_in < 0.0
		if not visible:
			_shown = 1.0
			_ouch = 0.0
			return
		if mine.health < _shown - 0.03:
			_ouch = 1.0
		_ouch = move_toward(_ouch, 0.0, delta * 1.6)
		_shown = move_toward(_shown, mine.health, delta * 2.5)
		queue_redraw()

	func _draw() -> void:
		var low := clampf(1.0 - _shown / 0.55, 0.0, 1.0)
		var red := maxf(_ouch * 0.5, low * (0.5 + 0.12 * sin(Time.get_ticks_msec() * 0.006)))
		if red > 0.01:
			for i in 12:
				var edge := 7.0 * i
				draw_rect(Rect2(Vector2.ONE * edge, size - Vector2.ONE * edge * 2.0), Color(0.85, 0.08, 0.05, red * pow(1.0 - i / 12.0, 2.0)), false, 7.0)
		var spot := Vector2(24.0, size.y - 24.0 - 140.0 - 24.0)
		draw_rect(Rect2(spot - Vector2.ONE * 3.0, Vector2(146.0, 18.0)), Color(0.07, 0.08, 0.11, 0.85))
		draw_rect(Rect2(spot, Vector2(140.0 * clampf(_shown, 0.0, 1.0), 12.0)), Color(0.95, 0.2, 0.15).lerp(Color(0.45, 0.9, 0.35), smoothstep(0.25, 0.7, _shown)))


func _ready() -> void:
	layer = 2
	for layer_part: Control in [_health, _marks, _taking]:
		layer_part.battle = battle
		layer_part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer_part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer_part)
	_row.battle = battle
	_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_row.offset_top = 70.0
	_row.offset_bottom = 110.0
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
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
		var names := Label.new()
		names.text = SoccerMatch.TEAMS[i / 2].trim_prefix("The ")
		names.custom_minimum_size.x = 104.0
		_write(names, 24, 6)
		var score := Label.new()
		score.text = "0"
		score.custom_minimum_size.x = 60.0
		_write(score, 40, 8)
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
		if _scores[team].text != str(game.tickets[team]):
			_scores[team].text = str(game.tickets[team])
			_scores[team].add_theme_color_override("font_color", Color(1.0, 0.82, 0.2) if game.tickets[team] <= game.full_tickets * 0.15 and game.is_on() else Color.WHITE)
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
	var screen: DeployScreen = battle.get_node_or_null("DeployScreen")
	var is_choosing := screen != null and screen.is_open()
	_big.visible = not is_choosing
	_small.visible = not is_choosing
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
		FlagMatch.Phase.RESULTS:
			var won := game.winner()
			return "%s win!" % SoccerMatch.TEAMS[won] if won >= 0 else "It's a draw!"
	return ""


func _small_text(game: FlagMatch) -> String:
	match game.phase:
		FlagMatch.Phase.READY:
			var mine := game.player_of(battle.player)
			return "You're with the %s" % SoccerMatch.TEAMS[mine.team].trim_prefix("The ") if mine and mine.back_in < 0.0 else ""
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
			_add_news([[_name_of(victim), victim.team], ["was lost at sea", -1]], victim == mine)
		FlagMatch.News.TAKEN:
			_tell("The %s took the %s" % [_team(battle.game.news_team), FlagMatch.POST_NAMES[battle.game.news_post]], battle.game.news_team)
			if mine and battle.game.news_team == mine.team:
				battle.get_node("Cheer").play()
		FlagMatch.News.LOST:
			_tell("The %s lost the %s" % [_team(battle.game.news_team), FlagMatch.POST_NAMES[battle.game.news_post]], battle.game.news_team)
		FlagMatch.News.LAST_STAND:
			_tell("The %s are out of tickets!" % _team(battle.game.news_team), battle.game.news_team)
		FlagMatch.News.RAID:
			_tell("%s called in an air raid" % _name_of(by), by.team)
		FlagMatch.News.PLANE_DOWN:
			_tell("%s shot down a plane" % _name_of(by), by.team)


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
