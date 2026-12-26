class_name ShopPage
extends StandPage
## The wardrobe: tabs of clothes, two for the kart and one for colors. Pointing at something
## tries it on, and pressing it buys it or puts it on.

## Only for my own eyes, until it is bought.
signal tried_on(look: int)
signal chosen(look: int)
signal turned(by: float)
## The set of wheels to show next to the dummy, or 0 for none.
signal wheels_shown(which: int)
## The same for karts.
signal kart_shown(which: int)

const KART_TAB := 6
const WHEEL_TAB := 7
const COLOR_TAB := 8
const SWATCHES := 10
const SWATCH := Vector2(46, 46)
const TONES: Array[Vector2] = [Vector2(0.45, 1.0), Vector2(0.9, 0.95), Vector2(0.9, 0.5)]
const PLAIN: Array[Color] = [
	Color(0.05, 0.05, 0.05), Color(0.3, 0.3, 0.32), Color(0.6, 0.6, 0.62), Color(0.95, 0.95, 0.92),
	Color(0.2, 0.12, 0.07), Color(0.42, 0.25, 0.13), Color(0.7, 0.45, 0.25), Color(0.95, 0.8, 0.55), Color(0.9, 0.7, 0.62),
]
const COLUMNS := 4
const TILE := Vector2(122, 136)
const KART_TILE := Vector2(172, 152)
const PANEL_WIDTH := 560.0
const BOUGHT := Color(1.0, 0.85, 0.3)
const TOO_DEAR := Color(1.0, 0.5, 0.42)

var _tab := 0
## What was just taken off stays off until something else is pointed at.
var _just_off := 0
var _tabs: Array[Button] = []
var _column: VBoxContainer
var _tiles := GridContainer.new()
var _rows := VBoxContainer.new()
var _buy := AudioStreamPlayer.new()
var _nope := AudioStreamPlayer.new()
var _tick := AudioStreamPlayer.new()


func _ready() -> void:
	for sound: Array in [[_buy, "buy", -6.0], [_nope, "nope", -8.0], [_tick, "tick", -10.0]]:
		sound[0].stream = load("res://sounds/%s.wav" % sound[1])
		sound[0].volume_db = sound[2]
		add_child(sound[0])
	_column = _new_panel("Wardrobe", PANEL_WIDTH)
	# Dragging anywhere turns the dummy round.
	$Screen.gui_input.connect(_on_drag)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	_column.add_child(tabs)
	for i in COLOR_TAB + 1:
		var tab := Button.new()
		tab.text = Outfit.SLOT_NAMES[i] if i < KART_TAB else ["Kart", "Wheels", "Colors"][i - KART_TAB]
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
	var back := _new_back_button()
	back.focus_entered.connect(func() -> void: tried_on.emit(Wallet.look))
	_column.add_child(back)


func open() -> void:
	super()
	_open_tab(_tab)
	_tabs[_tab].grab_focus()


func close() -> void:
	if visible:
		Wallet.save()
		tried_on.emit(Wallet.look)
		wheels_shown.emit(Wheels.ORDINARY)
		kart_shown.emit(Showroom.HOMEMADE)
	super()


func _process(delta: float) -> void:
	if visible:
		var turn := Input.get_axis("look_left", "look_right")
		if turn != 0.0:
			turned.emit(turn * delta * 3.0)


func _input(event: InputEvent) -> void:
	super(event)
	if visible and event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_open_tab(posmod(_tab + (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), _tabs.size()))
		_tabs[_tab].grab_focus()
		get_viewport().set_input_as_handled()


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
	wheels_shown.emit(Wheels.on(Wallet.look) if which == WHEEL_TAB else Wheels.ORDINARY)
	kart_shown.emit(Showroom.ridden(Wallet.look) if which == KART_TAB else Showroom.HOMEMADE)


func _fill() -> void:
	for old: Node in _tiles.get_children() + _rows.get_children():
		old.queue_free()
	_tiles.columns = Showroom.FILES.size() if _tab == KART_TAB else COLUMNS
	if _tab == KART_TAB:
		for which in range(1, Showroom.FILES.size() + 1):
			_tiles.add_child(_new_tile(KART_TAB, which))
		for kind: Upgrades.Kind in Upgrades.Kind.values():
			_rows.add_child(_new_row(kind))
	elif _tab == COLOR_TAB:
		for dye: Outfit.Dye in Outfit.Dye.values():
			_add_swatches(dye)
	elif _tab == WHEEL_TAB:
		for which in range(1, Wheels.SETS.size() + 1):
			_tiles.add_child(_new_tile(WHEEL_TAB, which))
	else:
		for thing: int in Outfit.for_sale(_tab as Outfit.Slot):
			_tiles.add_child(_new_tile(_tab as Outfit.Slot, thing))


## The first one is the color it came in.
func _add_swatches(dye: Outfit.Dye) -> void:
	var label := Label.new()
	label.text = Outfit.DYE_NAMES[dye]
	label.add_theme_font_size_override("font_size", 24)
	_rows.add_child(label)
	var grid := GridContainer.new()
	grid.columns = SWATCHES
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_rows.add_child(grid)
	var colors: Array[Color] = [Color.TRANSPARENT]
	colors.append_array(PLAIN)
	for tone in TONES:
		for i in SWATCHES:
			colors.append(Color.from_hsv(i / float(SWATCHES), tone.x, tone.y))
	for color in colors:
		var look := Outfit.with_dye(0, dye, color)
		var swatch := Button.new()
		swatch.custom_minimum_size = SWATCH
		swatch.set_meta("look", look)
		if color.a == 0.0:
			swatch.text = "X"
		swatch.mouse_entered.connect(swatch.grab_focus)
		swatch.focus_entered.connect(func() -> void:
			_tick.play()
			tried_on.emit(Outfit.with_dye(Wallet.look, dye, color)))
		swatch.pressed.connect(func() -> void:
			var new_look := Outfit.with_dye(Wallet.look, dye, color)
			Wallet.wear(new_look)
			chosen.emit(new_look)
			_mark_swatches(grid, dye, colors))
		grid.add_child(swatch)
	_mark_swatches(grid, dye, colors)


func _mark_swatches(grid: GridContainer, dye: Outfit.Dye, colors: Array[Color]) -> void:
	var mask := Outfit.with_dye(-1, dye, Color.TRANSPARENT)
	for i in colors.size():
		var swatch: Button = grid.get_child(i)
		var is_chosen: bool = Wallet.look & ~mask == swatch.get_meta("look")
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = colors[i] if colors[i].a > 0.0 else Color(0.16, 0.17, 0.2)
			box.set_corner_radius_all(8)
			box.set_border_width_all(4 if is_chosen or state == "focus" else 0)
			box.border_color = Color.WHITE if state == "focus" else BOUGHT
			box.draw_center = state != "focus"
			swatch.add_theme_stylebox_override(state, box)


## Wheels and karts are sold just like clothes.
func _name_of(tab: int, thing: int) -> String:
	if tab == KART_TAB:
		return Showroom.owned_name(thing)
	return Wheels.owned_name(thing) if tab == WHEEL_TAB else Outfit.thing_name(tab as Outfit.Slot, thing)


func _price_of(tab: int, thing: int) -> int:
	if tab == KART_TAB:
		return Showroom.PRICES[thing - 1]
	return Wheels.price(thing) if tab == WHEEL_TAB else Outfit.price(tab as Outfit.Slot, thing)


func _is_on(tab: int, thing: int) -> bool:
	if tab == KART_TAB:
		return Showroom.ridden(Wallet.look) == thing
	return (Wheels.on(Wallet.look) if tab == WHEEL_TAB else Outfit.worn(Wallet.look, tab as Outfit.Slot)) == thing


func _look_with(tab: int, thing: int) -> int:
	if tab == KART_TAB:
		return Showroom.with(Wallet.look, thing)
	return Wheels.with(Wallet.look, thing) if tab == WHEEL_TAB else Outfit.with(Wallet.look, tab as Outfit.Slot, thing)


func _new_tile(tab: int, thing: int) -> Button:
	var tile := Button.new()
	tile.custom_minimum_size = KART_TILE if tab == KART_TAB else TILE
	var thing_name := _name_of(tab, thing)
	var is_worn := _is_on(tab, thing)
	var picture := TextureRect.new()
	picture.texture = Showroom.icon(thing) if tab == KART_TAB else Wheels.icon(thing) if tab == WHEEL_TAB else Outfit.icon(tab as Outfit.Slot, thing)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	picture.offset_bottom = -30.0
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(picture)
	if tab == KART_TAB:
		tile.add_child(_new_kart_name(thing))
		picture.offset_top = 48.0
	var cost := _price_of(tab, thing)
	tile.add_child(_new_tag(("On" if tab == WHEEL_TAB else "Yours" if tab == KART_TAB else "Wearing") if is_worn else "Owned" if thing_name in Wallet.owned else str(cost), cost, is_worn or thing_name in Wallet.owned))
	tile.focus_entered.connect(func() -> void:
		_tick.play()
		if thing != _just_off:
			_just_off = 0
			tried_on.emit(_look_with(tab, thing))
		if tab == WHEEL_TAB:
			wheels_shown.emit(thing)
		elif tab == KART_TAB:
			kart_shown.emit(thing))
	tile.mouse_entered.connect(tile.grab_focus)
	tile.pressed.connect(_on_tile.bind(tab, thing, tile))
	return tile


func _new_kart_name(which: int) -> Label:
	var label := Label.new()
	label.text = "%s\n%s" % [Showroom.karts()[which - 1].display_name, Showroom.DOES[which - 1]]
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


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


func _on_tile(tab: int, thing: int, tile: Button) -> void:
	_just_off = 0
	var thing_name := _name_of(tab, thing)
	if thing_name not in Wallet.owned:
		if not Wallet.spend(_price_of(tab, thing)):
			_refuse(tile)
			return
		Wallet.owned[thing_name] = true
		_buy.play()
	elif _is_on(tab, thing):
		_just_off = thing
		thing = Outfit.NOTHING
	_choose(_look_with(tab, thing), tile)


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
