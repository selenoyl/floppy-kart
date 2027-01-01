extends SceneTree
## What the counter under the gun says: what is left, out of the most there can
## be, in the same way on every map.
## Run: MAP=lab|island|snow|city|fort godot --headless --path . --fixed-fps 60 -s tests/ammo_test.gd

const MAPS := {
	lab = "res://levels/lab_track.tscn", island = "res://island/island_battle.tscn", snow = "res://snow/snow_battle.tscn",
	city = "res://city/city_battle.tscn", fort = "res://fort/fort_battle.tscn",
}

var _failures := 0
var _level: Node
var _me: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings: GDScript = load("res://menu/settings.gd")
	settings.keeps_changes = false
	settings.robots = 0
	load("res://coins/wallet.gd").kit = 0
	var map := OS.get_environment("MAP") if OS.has_environment("MAP") else "lab"
	_level = load(MAPS[map]).instantiate()
	root.add_child(_level)
	_me = _level.player
	await _frames(150)
	if map == "lab":
		await _on_a_track()
	else:
		await _in_a_battle()
	print("%d failure(s)" % _failures)
	quit(_failures)


func _on_a_track() -> void:
	var items: Node = _level.items
	_me.item = Item.Kind.BAZOOKA
	await _frames(4)
	_check("a launcher out of a crate is full", _says() == "5 / 5", _says())
	var said := []
	for i in 2:
		said.append(await _fire())
	_check("every rocket counts", said == ["4 / 5", "3 / 5"], str(said))
	# Another one while that lies about, out of reach.
	items._drop(_me)
	items._things.back().node.position += Vector3(30, 0, 0)
	await _frames(2)
	_me.item = Item.Kind.BAZOOKA
	await _frames(4)
	_check("another one is full", _says() == "5 / 5", _says())
	said = []
	for i in 5:
		said.append(await _fire())
	_check("down to the last one", said.slice(0, 4) == ["4 / 5", "3 / 5", "2 / 5", "1 / 5"] and _me.item == Item.Kind.NONE, str(said))
	_me.item = Item.Kind.BAZOOKA
	await _frames(4)
	_check("the next one is full again", _says() == "5 / 5", _says())
	_me.item = Item.Kind.RIFLE
	await _frames(4)
	_check("and so is a rifle", _says() == "60 / 60", _says())


func _in_a_battle() -> void:
	var items: Node = _level.items
	var match_: Node = _level.game
	match_.ask(Arsenal.ROLES.find_custom(func(things: Array) -> bool: return Item.Kind.BAZOOKA in things), 5, true)
	for i in 400:
		await physics_frame
		if _me.item != Item.Kind.NONE and match_.is_on():
			break
	await _frames(20)
	var magazine: int = Weapon.MAGAZINE[_me.item]
	_check("the gun in hand has a whole magazine", _says() == "%d / %d" % [magazine, magazine], _says())
	for tries in 3:
		if _me.item != Item.Kind.BAZOOKA:
			items.swap(_me)
			await _frames(4)
	var all := "%d / %d" % [Weapon.POUCH[Item.Kind.BAZOOKA], Weapon.POUCH[Item.Kind.BAZOOKA]]
	_check("the launcher is full", _says() == all, _says())
	_check("and not nearly out", _level._ammo_label.get_theme_color("font_color") == Color.WHITE)
	# Nothing comes back meanwhile.
	items._until_one_more[[_me, Item.Kind.BAZOOKA]] = 1000.0
	var said := []
	for i in 5:
		said.append(await _fire())
	_check("every rocket counts, and the most stays the same", said == ["4 / 5", "3 / 5", "2 / 5", "1 / 5", "0 / 5"], str(said))
	items._until_one_more[[_me, Item.Kind.BAZOOKA]] = 0.01
	await _frames(4)
	_check("one comes back", _says() == "1 / 5", _says())
	# With a better pouch.
	_me.kit = Arsenal.with(0, Item.Kind.BAZOOKA, Arsenal.Track.MAGAZINE, 2)
	items.fill(_me)
	await _frames(4)
	_check("upgrades count", _says() == "7 / 7", _says())


## What it says once the shot is gone and the next one is in.
func _fire() -> String:
	# Up into the sky, as rockets make a mess down here.
	_me.follows_aim = true
	_me.aim = Vector3(0, 1, -0.6).normalized()
	_level.items._shoot(_me)
	await _frames(4)
	var says := _says()
	for i in 400:
		if _level.items._reloads.get(_me, 0.0) <= 0.0 and not _me.is_loading:
			break
		await physics_frame
	# The same while loading as after it.
	return says if says == _says() or _me.item == Item.Kind.NONE else "%s then %s" % [says, _says()]


func _says() -> String:
	return "%s %s" % [_level._ammo_label.text, _level._spare_label.text] if _level._ammo_label.visible and _level._spare_label.visible else "nothing"


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame


func _check(what: String, is_right: bool, more := "") -> void:
	print("  %s  %s  %s" % ["ok " if is_right else "FAIL", what, more])
	_failures += int(not is_right)
