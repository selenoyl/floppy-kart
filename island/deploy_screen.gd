class_name DeployScreen
extends CanvasLayer
## Where to come back and with which guns, chosen on a map of the island before
## the start and after every loss. With only one place to come back to, there is
## no map.

const MAP_SIZE := Vector2(647.0, 484.0)
const WIDEST := 704.0
## More than that, and the cards get lower.
const FEW := 3
const SHOWS_AFTER := 1.7
const DARK := Color(0.07, 0.08, 0.11, 0.92)
const PICKED := Color(1.0, 0.8, 0.15)
const PAPER := Color(1.0, 0.96, 0.86)
const NAMES := {
	Item.Kind.RIFLE: "Rifle", Item.Kind.GRENADE: "Grenades", Item.Kind.MACHINE_GUN: "Machine gun",
	Item.Kind.BAZOOKA: "Bazooka", Item.Kind.SNIPER: "Sniper rifle", Item.Kind.DYNAMITE: "Dynamite",
	Item.Kind.MINE: "Landmines", Item.Kind.TENNIS: "Tennis gun", Item.Kind.BLUNDERBUSS: "Blunderbuss",
}

var battle: Battle

## Kept from one time to the next.
static var role := 0
var _where := FlagMatch.SHIP
var _has_asked := false
var _down_for := 0.0
var _root := Control.new()
var _map := IslandChart.new()
var _spots: Array[Button] = []
var _cards: Array[Button] = []
var _rows: Array[HBoxContainer] = []
## The class of each card: those they have.
var _offered: Array[int] = []
var _go := Button.new()
var _title := Label.new()


## The picture, with a flag for each place and a dot for each friend.
class IslandChart extends Control:
	var battle: Battle
	var picture: Texture2D
	var picked := -1

	func place(at: Vector3) -> Vector2:
		return (Vector2(at.x, at.z) - battle.shown().position) / battle.shown().size * size

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_texture_rect(picture, Rect2(Vector2.ZERO, size), false)
		draw_rect(Rect2(Vector2.ZERO, size), PAPER, false, 6.0)
		var mine := battle.game.player_of(battle.player)
		if mine == null:
			return
		for there in battle.game.players:
			if there.team == mine.team and there != mine and there.back_in < 0.0 and is_instance_valid(there.dummy) and there.dummy:
				var at := place(there.dummy.global_position)
				draw_circle(at, 4.5, Color.WHITE)
				draw_circle(at, 3.2, SoccerMatch.COLORS[there.team])


func _ready() -> void:
	layer = 1
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = preload("res://menu/theme.tres")
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.09, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	var middle := HBoxContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	middle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	middle.grow_vertical = Control.GROW_DIRECTION_BOTH
	middle.offset_top = 34.0
	middle.offset_bottom = 34.0
	middle.add_theme_constant_override("separation", 34)
	_root.add_child(middle)
	_map.battle = battle
	_map.picture = battle.chart()
	var room := MAP_SIZE
	if battle.shown().size.aspect() > WIDEST / 400.0:
		room = Vector2(WIDEST, WIDEST / battle.shown().size.aspect())
	_map.custom_minimum_size = room
	_map.size = room
	_map.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _map.picture:
		middle.add_child(_map)
		for where in FlagMatch.SHIP + 1:
			_add_spot(where)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_child(right)
	_write(_title, 40, 10)
	right.add_child(_title)
	for which in FlagMatch.ROLES.size():
		if Arsenal.has_class(Wallet.kit, which):
			_offered.append(which)
	if role not in _offered:
		role = 0
	if _offered.size() > FEW:
		right.add_theme_constant_override("separation", 9)
	for which in _offered:
		_add_card(right, which)
	_go.custom_minimum_size = Vector2(470, 66)
	_go.add_theme_font_override("font", SoccerText.LILITA)
	_go.add_theme_font_size_override("font_size", 34)
	_go.pressed.connect(_deploy)
	right.add_child(_go)
	_root.hide()


func _write(label: Label, size: int, outline: int) -> void:
	label.add_theme_font_override("font", SoccerText.LILITA)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_outline_color", SoccerText.DARK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _add_spot(where: int) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(46, 46)
	button.size = Vector2(46, 46)
	if where < FlagMatch.SHIP:
		button.position = _map.place(battle.game.posts[where].at) - button.size / 2.0
	button.pressed.connect(func() -> void: _pick(where))
	button.draw.connect(_draw_spot.bind(button, where))
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_map.add_child(button)
	var label := Label.new()
	_write(label, 17, 6)
	label.text = battle.home_name() if where == FlagMatch.SHIP else battle.post_name(where)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = -3.0
	label.offset_bottom = 20.0
	button.add_child(label)
	_spots.append(button)


func _draw_spot(button: Button, where: int) -> void:
	var middle := button.size / 2.0
	var mine := battle.game.player_of(battle.player)
	var color := SoccerMatch.COLORS[mine.team if mine else FlagMatch.DENTS] if where == FlagMatch.SHIP else TeamFlag.color_of(battle.game.posts[where].raised)
	var is_picked := _where == where and not button.disabled
	if is_picked:
		draw_ring(button, middle, 21.0 + sin(Time.get_ticks_msec() * 0.006), PICKED, 4.0)
	elif not button.disabled and (button.is_hovered() or button.has_focus()):
		draw_ring(button, middle, 21.0, Color.WHITE, 3.0)
	button.draw_circle(middle, 17.0, Color(DARK, 0.9 if not button.disabled else 0.6))
	if where == FlagMatch.SHIP:
		if battle is IslandBattle:
			button.draw_colored_polygon(PackedVector2Array([middle + Vector2(-12, 1), middle + Vector2(12, 1), middle + Vector2(7, 9), middle + Vector2(-8, 9)]), color)
			button.draw_rect(Rect2(middle + Vector2(-5, -6), Vector2(8, 6)), color)
		else:
			# A tent.
			button.draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -10), middle + Vector2(13, 8), middle + Vector2(5, 8), middle + Vector2(0, -2), middle + Vector2(-5, 8), middle + Vector2(-13, 8)]), color)
	else:
		button.draw_line(middle + Vector2(-6, -10), middle + Vector2(-6, 11), PAPER, 2.5)
		button.draw_colored_polygon(PackedVector2Array([middle + Vector2(-5, -10), middle + Vector2(10, -5), middle + Vector2(-5, 1)]), color)


func draw_ring(on: Control, middle: Vector2, radius: float, color: Color, width: float) -> void:
	on.draw_arc(middle, radius, 0.0, TAU, 32, color, width, true)


func _add_card(to: Control, which: int) -> void:
	var card := Button.new()
	var is_low := _offered.size() > FEW
	card.custom_minimum_size = Vector2(470, 88 if is_low else 104)
	card.pressed.connect(func() -> void:
		role = which
		_dress_cards())
	to.add_child(card)
	_cards.append(card)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 20.0
	row.offset_right = -12.0
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	_rows.append(row)
	_fill_card(row, which)


## The name of a class and all it takes along, which can change during a match.
func _fill_card(row: HBoxContainer, which: int) -> void:
	for old in row.get_children():
		row.remove_child(old)
		old.queue_free()
	var is_low := _offered.size() > FEW
	var name := Label.new()
	_write(name, 27, 0)
	name.text = FlagMatch.ROLE_NAMES[which]
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name)
	var things := Arsenal.things(which, battle.game.kit_of(battle.game.player_of(battle.player), Wallet.kit))
	for kind: Item.Kind in things:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -4)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.custom_minimum_size.x = 102.0 if things.size() < 4 else 80.0
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(box)
		var icon := TextureRect.new()
		icon.texture = Item.ICONS[kind]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2.ONE * (54 if is_low else 68)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
		var what := Label.new()
		_write(what, 16, 0)
		what.text = NAMES[kind]
		box.add_child(what)


func _dress_cards() -> void:
	for i in _cards.size():
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var look := StyleBoxFlat.new()
			look.set_corner_radius_all(14)
			look.bg_color = Color(0.2, 0.22, 0.3, 0.96) if _offered[i] == role else DARK
			look.set_border_width_all(4)
			look.border_color = PICKED if _offered[i] == role else Color(1, 1, 1, 0.55) if state in ["hover", "focus"] else Color(1, 1, 1, 0.12)
			_cards[i].add_theme_stylebox_override(state, look)


func _pick(where: int) -> void:
	_where = where


func _deploy() -> void:
	_has_asked = true
	battle.game.ask(role, _where, true)
	# Goes away once the host agrees.


func is_open() -> bool:
	return _root.visible


func _process(delta: float) -> void:
	var game := battle.game
	var mine := game.player_of(battle.player)
	var is_down := mine != null and mine.back_in >= 0.0 and not mine.is_gone() and game.phase in [FlagMatch.Phase.READY, FlagMatch.Phase.PLAYING]
	_down_for = _down_for + delta if is_down else 0.0
	var shows := is_down and (game.phase == FlagMatch.Phase.READY or _down_for > SHOWS_AFTER)
	if shows != _root.visible:
		_root.visible = shows
		# It would stick out from under the cards.
		battle.get_node("HUD/CoinCounter").visible = not shows
		_open(mine) if shows else _close()
	if not shows:
		return
	for where in _spots.size():
		_spots[where].disabled = not game.can_start(mine.team, where)
		_spots[where].queue_redraw()
	if not game.can_start(mine.team, _where):
		var starts := game.starts_of(mine.team)
		if not starts.is_empty():
			_where = starts[-1]
			_has_asked = false
	if _spots:
		_spots[FlagMatch.SHIP].position = _map.place(battle.home_of(mine.team)) - _spots[FlagMatch.SHIP].size / 2.0
	var left := ceili(mine.back_in)
	var can := game.can_start(mine.team, _where)
	_go.disabled = left > 0 or not can or _has_asked and game.phase == FlagMatch.Phase.PLAYING
	_go.text = "Deploy in %d" % left if left > 0 else "Deploy"
	var menu: PauseMenu = get_tree().get_first_node_in_group("pause_menu")
	if menu == null or not menu.visible:
		# The menu may have just handed the mouse back to the game.
		if battle.is_menu_open() == false:
			battle.set_listening(false)
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if get_viewport().gui_get_focus_owner() == null and not _go.disabled:
			_go.grab_focus()


func _open(mine: FlagMatch.Player) -> void:
	_has_asked = false
	_title.text = battle.deploy_title(mine)
	_title.add_theme_color_override("font_color", SoccerMatch.COLORS[mine.team].lightened(0.35))
	if not battle.game.can_start(mine.team, _where):
		_where = mine.wants
	for i in _rows.size():
		_fill_card(_rows[i], _offered[i])
	_dress_cards()
	battle.set_listening(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close() -> void:
	var menu: PauseMenu = get_tree().get_first_node_in_group("pause_menu")
	if (menu == null or not menu.visible) and battle.game.phase != FlagMatch.Phase.RESULTS:
		battle.set_listening(true)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
