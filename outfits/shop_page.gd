class_name ShopPage
extends CanvasLayer
## The wardrobe: tabs of clothes and one for the kart. Pointing at something
## tries it on, and pressing it buys it or puts it on.

signal closed
## Only for my own eyes, until it is bought.
signal tried_on(look: int)
signal chosen(look: int)
signal turned(by: float)

const KART_TAB := 6
const COLUMNS := 4
const TILE := Vector2(122, 136)
const PANEL_WIDTH := 560.0
const BOUGHT := Color(1.0, 0.85, 0.3)
const TOO_DEAR := Color(1.0, 0.5, 0.42)

var _tab := 0
## What was just taken off stays off until something else is pointed at.
var _just_off := 0
var _tabs: Array[Button] = []
var _column := VBoxContainer.new()
var _tiles := GridContainer.new()
var _rows := VBoxContainer.new()
var _back := Button.new()
var _buy := AudioStreamPlayer.new()
var _nope := AudioStreamPlayer.new()
var _tick := AudioStreamPlayer.new()


func _ready() -> void:
	layer = 5
	hide()
	for sound: Array in [[_buy, "buy", -6.0], [_nope, "nope", -8.0], [_tick, "tick", -10.0]]:
		sound[0].stream = load("res://sounds/%s.wav" % sound[1])
		sound[0].volume_db = sound[2]
		add_child(sound[0])
	# Dragging anywhere turns the dummy round.
	var screen := Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.theme = preload("res://menu/theme.tres")
	screen.gui_input.connect(_on_drag)
	add_child(screen)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.055, 0.075, 0.78)
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = PANEL_WIDTH + 48.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)
	_column.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_column.offset_left = 24.0
	_column.offset_right = PANEL_WIDTH + 24.0
	_column.offset_top = 18.0
	_column.offset_bottom = -18.0
	_column.add_theme_constant_override("separation", 10)
	screen.add_child(_column)
	var heading := Label.new()
	heading.text = "Wardrobe"
	heading.theme_type_variation = "Heading"
	_column.add_child(heading)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	_column.add_child(tabs)
	for i in KART_TAB + 1:
		var tab := Button.new()
		tab.text = Outfit.SLOT_NAMES[i] if i < KART_TAB else "Kart"
		tab.add_theme_font_size_override("font_size", 20)
		tab.pressed.connect(_open_tab.bind(i))
		tab.mouse_entered.connect(tab.grab_focus)
		tab.focus_entered.connect(_tick.play)
		tabs.add_child(tab)
		_tabs.append(tab)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_column.add_child(scroll)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(both)
	_tiles.columns = COLUMNS
	_tiles.add_theme_constant_override("h_separation", 10)
	_tiles.add_theme_constant_override("v_separation", 10)
	both.add_child(_tiles)
	_rows.add_theme_constant_override("separation", 10)
	both.add_child(_rows)
	_back.text = "Back"
	_back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_back.pressed.connect(close)
	_back.mouse_entered.connect(_back.grab_focus)
	_back.focus_entered.connect(func() -> void: tried_on.emit(Wallet.look))
	_column.add_child(_back)


func open() -> void:
	show()
	_open_tab(_tab)
	_tabs[_tab].grab_focus()


func close() -> void:
	if visible:
		hide()
		Wallet.save()
		tried_on.emit(Wallet.look)
		closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _on_drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turned.emit(event.relative.x * 0.012)


func _open_tab(which: int) -> void:
	_just_off = 0
	_tab = which
	for i in _tabs.size():
		_tabs[i].theme_type_variation = "Chosen" if i == which else ""
		_tabs[i].modulate = Color.WHITE if i == which else Color(1, 1, 1, 0.65)
	_fill()
	tried_on.emit(Wallet.look)


func _fill() -> void:
	for old: Node in _tiles.get_children() + _rows.get_children():
		old.queue_free()
	if _tab == KART_TAB:
		for kind: Upgrades.Kind in Upgrades.Kind.values():
			_rows.add_child(_new_row(kind))
	else:
		for thing in range(1, Outfit.THINGS[_tab].size() + 1):
			_tiles.add_child(_new_tile(_tab as Outfit.Slot, thing))


func _new_tile(slot: Outfit.Slot, thing: int) -> Button:
	var tile := Button.new()
	tile.custom_minimum_size = TILE
	var thing_name := Outfit.thing_name(slot, thing)
	var is_worn := Outfit.worn(Wallet.look, slot) == thing
	var picture := TextureRect.new()
	picture.texture = Outfit.icon(slot, thing)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	picture.offset_bottom = -30.0
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(picture)
	var cost := Outfit.price(slot, thing)
	tile.add_child(_new_tag("Wearing" if is_worn else "Owned" if thing_name in Wallet.owned else str(cost), cost, is_worn or thing_name in Wallet.owned))
	tile.focus_entered.connect(func() -> void:
		_tick.play()
		if thing != _just_off:
			_just_off = 0
			tried_on.emit(Outfit.with(Wallet.look, slot, thing)))
	tile.mouse_entered.connect(tile.grab_focus)
	tile.pressed.connect(_on_tile.bind(slot, thing, tile))
	return tile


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
	label.add_theme_color_override("font_color", BOUGHT if text == "Wearing" else Color.WHITE if is_owned or cost <= Wallet.coins else TOO_DEAR)
	tag.add_child(label)
	return tag


func _new_row(kind: Upgrades.Kind) -> Button:
	var level := Upgrades.level(Wallet.look, kind)
	var row := Button.new()
	row.custom_minimum_size = Vector2(PANEL_WIDTH - 14.0, 84)
	var words := Label.new()
	words.text = "%s   %d / %d\n%s" % [Upgrades.NAMES[kind], level, Upgrades.MOST, Upgrades.DOES[kind]]
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 21)
	words.add_theme_constant_override("outline_size", 6)
	words.add_theme_color_override("font_outline_color", Color(0.05, 0.055, 0.075))
	row.add_child(words)
	var is_full := level >= Upgrades.MOST
	var cost: int = 0 if is_full else Upgrades.PRICES[level]
	var tag := _new_tag("Best there is" if is_full else str(cost), cost, is_full)
	tag.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	tag.offset_left = -170.0
	tag.offset_right = -16.0
	tag.offset_top = -14.0
	tag.offset_bottom = 14.0
	row.add_child(tag)
	row.mouse_entered.connect(row.grab_focus)
	row.focus_entered.connect(func() -> void:
		_tick.play()
		tried_on.emit(Wallet.look))
	row.pressed.connect(_on_row.bind(kind, row))
	return row


func _on_tile(slot: Outfit.Slot, thing: int, tile: Button) -> void:
	_just_off = 0
	var thing_name := Outfit.thing_name(slot, thing)
	if thing_name not in Wallet.owned:
		if not Wallet.spend(Outfit.price(slot, thing)):
			_refuse(tile)
			return
		Wallet.owned[thing_name] = true
		_buy.play()
	elif Outfit.worn(Wallet.look, slot) == thing:
		_just_off = thing
		thing = Outfit.NOTHING
	_choose(Outfit.with(Wallet.look, slot, thing), tile)


func _on_row(kind: Upgrades.Kind, row: Button) -> void:
	var level := Upgrades.level(Wallet.look, kind)
	if level >= Upgrades.MOST or not Wallet.spend(Upgrades.PRICES[level]):
		_refuse(row)
		return
	_buy.play()
	_choose(Upgrades.with(Wallet.look, kind, level + 1), row)


func _choose(look: int, pressed: Button) -> void:
	Wallet.wear(look)
	chosen.emit(look)
	var place := pressed.get_index()
	var under := pressed.get_parent()
	_fill()
	# The old ones are still there until the end of the frame.
	await get_tree().process_frame
	if visible and place < under.get_child_count():
		under.get_child(place).grab_focus()


## Shakes its head.
func _refuse(button: Button) -> void:
	_nope.play()
	var shake := button.create_tween()
	var home := button.position.x
	for by: float in [7.0, -7.0, 5.0, -5.0, 0.0]:
		shake.tween_property(button, "position:x", home + by, 0.04)
