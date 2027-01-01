extends SceneTree
## Nothing on the menu pages may hang over the edge of the screen or lie on
## top of its neighbor, whichever map is picked.
##
##     godot --headless --fixed-fps 60 --path . -s tests/menu_fit_test.gd

const SIZE := Vector2(1280, 720)

var _bad := 0
var _looked := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = settings.MOST_ROBOTS
	load("res://feats/feats.gd").counts = {"races": 2.0, "trained": 1.0}
	root.size = Vector2i(SIZE)
	var game: Node = load("res://menu/game.tscn").instantiate()
	root.add_child(game)
	var menu: Node = game.get_node("StartMenu")
	await _frames(40)
	_look("main page", menu.get_node("Screen"))
	menu.get_node("%PlayAlone").pressed.emit()
	await _frames(20)
	var where: Node = menu._where
	for i in where._maps.size():
		await _frames(40)
		_look("picking %s" % load("res://menu/tracks.gd").name_of(where._which), menu.get_node("Screen/Where"))
		menu.get_node("%WhereRight").pressed.emit()
	var wallet: GDScript = load("res://coins/wallet.gd")
	var armory: CanvasLayer = load("res://breakroom/armory_page.gd").new()
	root.add_child(armory)
	menu.hide()
	for kit: int in [0, (1 << 40) - 1]:
		wallet.kit = kit
		armory.open()
		for tab in armory.TAB_NAMES.size():
			armory._open_tab(tab)
			await _frames(3)
			_look("armory, %s, %s" % [armory.TAB_NAMES[tab], "all of it" if kit else "nothing yet"], armory.get_node("Screen"))
	print("%d things looked at, %d failure(s)" % [_looked, _bad])
	quit(mini(_bad, 1))


## Everything to press or read, except for the pictures that come and go.
func _look(page: String, from: Node) -> void:
	var all := from.find_children("*", "Button", true, false) + from.find_children("*", "Label", true, false)
	var shown: Array[Control] = []
	for thing: Control in all:
		if thing.is_visible_in_tree() and not thing.get("text").is_empty() and thing.clip_contents == false:
			shown.append(thing)
	var bad := []
	for thing in shown:
		_looked += 1
		var box := thing.get_global_rect()
		if thing is Label and thing.autowrap_mode == TextServer.AUTOWRAP_OFF and thing.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			# The writing, not the room it has.
			var wide := minf(thing.get_minimum_size().x * thing.get_global_transform().get_scale().x, box.size.x)
			box = Rect2(box.get_center().x - wide / 2.0, box.position.y, wide, box.size.y)
		if not Rect2(Vector2.ZERO, SIZE).grow(1.0).encloses(box) and not thing.find_parent("Cards"):
			bad.append("%s \"%s\" hangs over the edge: %s" % [thing.name, thing.get("text"), box])
		if thing is Label and thing.autowrap_mode == TextServer.AUTOWRAP_OFF and thing.get_minimum_size().x > thing.size.x + 1.0:
			bad.append("%s \"%s\" is wider than its place" % [thing.name, thing.text])
	var buttons := shown.filter(func(thing: Control) -> bool: return thing is Button)
	for i in buttons.size():
		for k in range(i + 1, buttons.size()):
			var both: Rect2 = buttons[i].get_global_rect().intersection(buttons[k].get_global_rect())
			if both.size.x > 2.0 and both.size.y > 2.0:
				bad.append("\"%s\" lies on \"%s\"" % [buttons[i].text, buttons[k].text])
	_bad += bad.size()
	print("%s  %s" % ["FAIL" if bad else "ok  ", page])
	for what: String in bad:
		print("      ", what)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
