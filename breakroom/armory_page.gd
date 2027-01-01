class_name ArmoryPage
extends SalesPage
## The armory: better guns for the battles, landmines, armor, and two more classes. What
## the pointer is on lies on the workbench. See Arsenal.

## What to put on the workbench, and whether it is golden.
signal shown(kind: Item.Kind, is_golden: bool)
signal armor_shown

const EXTRAS_TAB := 5
const ARMOR_TAB := 6
const CLASSES_TAB := 7
const TAB_NAMES: Array[String] = ["Rifle", "Machine gun", "Sniper", "Blunderbuss", "Tennis gun", "Extras", "Armor", "Classes"]
const EXTRA_NAMES := {Item.Kind.GRENADE: "Grenades", Item.Kind.BAZOOKA: "Rockets", Item.Kind.DYNAMITE: "Dynamite", Item.Kind.MINE: "Landmines"}
## What a class is made of, in words.
const CLASS_DOES: Array[String] = ["Rifle and grenades", "Machine gun and bazooka", "Sniper rifle and dynamite", "Tennis gun and bazooka", "Blunderbuss and grenades"]

var _tab := 0
var _tabs: Array[Button] = []
var _rows := VBoxContainer.new()
var _note := Label.new()


func _ready() -> void:
	_add_sounds()
	faces_camera = false
	var column := _new_panel("Armory", PANEL_WIDTH)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	column.add_child(tabs)
	for i in TAB_NAMES.size():
		var tab := Button.new()
		tab.text = TAB_NAMES[i]
		tab.add_theme_font_size_override("font_size", 20)
		tab.pressed.connect(_open_tab.bind(i))
		tab.mouse_entered.connect(tab.grab_focus)
		tab.focus_entered.connect(_tick.play)
		tabs.add_child(tab)
		_tabs.append(tab)
	_rows.add_theme_constant_override("separation", 10)
	_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_rows)
	_note.add_theme_font_size_override("font_size", 20)
	_note.add_theme_constant_override("outline_size", 6)
	_note.add_theme_color_override("font_outline_color", Color(0.05, 0.055, 0.075))
	column.add_child(_note)
	column.add_child(_new_back_button())


func open() -> void:
	super()
	_open_tab(_tab)
	_tabs[_tab].grab_focus()


func close() -> void:
	if visible:
		Wallet.save()
		shown.emit(Item.Kind.NONE, false)
	super()


func _input(event: InputEvent) -> void:
	super(event)
	if visible and event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_open_tab(posmod(_tab + (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), _tabs.size()))
		_tabs[_tab].grab_focus()
		get_viewport().set_input_as_handled()


func _open_tab(which: int) -> void:
	_tab = which
	for i in _tabs.size():
		_tabs[i].theme_type_variation = "Chosen" if i == which else ""
		_tabs[i].modulate = Color.WHITE if i == which else Color(1, 1, 1, 0.65)
	_fill()
	if which == ARMOR_TAB:
		armor_shown.emit()
		return
	_show(Arsenal.GUNS[which] if which < EXTRAS_TAB else Arsenal.EXTRAS[-1] if which == EXTRAS_TAB else Arsenal.ROLES[-1][0])


func _show(kind: Item.Kind) -> void:
	shown.emit(kind, Arsenal.is_golden(kind, Wallet.kit))


func _fill() -> void:
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	_note.hide()
	if _tab < EXTRAS_TAB:
		var gun := Arsenal.GUNS[_tab]
		for track: Arsenal.Track in Arsenal.Track.values():
			_add_level(gun, track, Arsenal.track_name(gun, track), Arsenal.track_does(gun, track), _numbers(gun, track))
		if not Arsenal.is_golden(gun, Wallet.kit):
			_say("Max out all three and it turns to gold.")
	elif _tab == EXTRAS_TAB:
		for i in Arsenal.EXTRAS.size():
			var kind := Arsenal.EXTRAS[i]
			_add_level(kind, Arsenal.Track.MAGAZINE, EXTRA_NAMES[kind], Arsenal.EXTRA_DOES[i], _numbers(kind, Arsenal.Track.MAGAZINE))
	elif _tab == ARMOR_TAB:
		_add_armor()
		_say("No help against headshots, snipers and the big guns.")
	else:
		for role in Arsenal.ROLES.size():
			_add_class(role)


func _say(text: String) -> void:
	_note.text = text
	_note.show()


## What it does now, and with the next level.
func _numbers(kind: Item.Kind, track: Arsenal.Track) -> String:
	var level := Arsenal.level(Wallet.kit, kind, track)
	var says := [_number(kind, track, level)]
	if level < Arsenal.MOST:
		says.append(_number(kind, track, level + 1))
	return ", next ".join(says)


func _number(kind: Item.Kind, track: Arsenal.Track, level: int) -> String:
	var kit := Arsenal.with(0, kind, track, level)
	if kind not in Arsenal.GUNS:
		return str(Arsenal.pouch(kind, kit))
	match track:
		Arsenal.Track.MAGAZINE:
			return str(Arsenal.magazine(kind, kit))
		Arsenal.Track.LOADING:
			return "%.1f s" % Arsenal.loading_seconds(kind, kit)
	if kind == Item.Kind.SNIPER:
		return "%.1f s" % Arsenal.between(kind, kit)
	return "%d%%" % roundi(Arsenal.power(kind, kit) * 100.0)


func _add_level(kind: Item.Kind, track: Arsenal.Track, title: String, does: String, numbers: String) -> void:
	var level := Arsenal.level(Wallet.kit, kind, track)
	var is_full := level >= Arsenal.MOST
	var cost := 0 if is_full else Arsenal.price(kind, track, level + 1)
	var row := _new_sale("%s   %d / %d\n%s: %s" % [title, level, Arsenal.MOST, does, numbers], "Best there is" if is_full else "", cost)
	row.focus_entered.connect(_show.bind(kind))
	row.pressed.connect(func() -> void:
		if is_full or not Wallet.spend(cost):
			_refuse(row)
			return
		_take(Arsenal.with(Wallet.kit, kind, track, level + 1), row)
		Feats.add("armory_buys")
		if kind == Item.Kind.MINE:
			Feats.add("mine_levels")
		if Arsenal.is_golden(kind, Wallet.kit):
			Feats.add("golden_guns"))
	_rows.add_child(row)


func _add_armor() -> void:
	var level := Arsenal.armor(Wallet.kit)
	var is_full := level >= Arsenal.MOST
	var cost := 0 if is_full else Arsenal.ARMOR_PRICES[level]
	var says := [level] if is_full else [level, level + 1]
	var numbers := ", next ".join(says.map(func(at: int) -> String: return "%d%%" % roundi(Arsenal.SOFTENS * at * 100.0)))
	var row := _new_sale("Armor plates   %d / %d\nSmall arms hurt less: %s" % [level, Arsenal.MOST, numbers], "Best there is" if is_full else "", cost)
	row.pressed.connect(func() -> void:
		if is_full or not Wallet.spend(cost):
			_refuse(row)
			return
		_take(Arsenal.with_armor(Wallet.kit, level + 1), row)
		Feats.add("armory_buys"))
	_rows.add_child(row)


func _add_class(role: int) -> void:
	var is_mine := Arsenal.has_class(Wallet.kit, role)
	var cost := Arsenal.CLASS_PRICES[role]
	var row := _new_sale("%s\n%s" % [Arsenal.ROLE_NAMES[role], CLASS_DOES[role]], "Owned" if is_mine else "", cost, 68.0)
	row.focus_entered.connect(_show.bind(Arsenal.ROLES[role][0]))
	row.pressed.connect(func() -> void:
		if is_mine:
			return
		if not Wallet.spend(cost):
			_refuse(row)
			return
		_take(Arsenal.with_class(Wallet.kit, role), row)
		Feats.add("armory_buys"))
	_rows.add_child(row)


func _take(kit: int, row: Button) -> void:
	_buy.play()
	Wallet.equip(kit)
	var place := row.get_index()
	_fill()
	_rows.get_child(place).grab_focus.call_deferred()
