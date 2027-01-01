class_name CityBattle
extends FlagBattle
## The battle for Wreckingham, from house to house. Each team has a yard at its
## own end of town.

var shell: CityShell
var map: CityMap


func _init() -> void:
	counts_as = "city_matches"
	wins_as = "city_wins"


func _enter_tree() -> void:
	super()
	shell = CityShell.new()
	add_child(shell)
	move_child(shell, 0)
	map = CityMap.new(shell)
	for spot: Array in shell.parking:
		_add_ride(spot[0], spot[1])
	_add_game(FlagMatch.new(CityShell.POSTS))
	_add_mines()


func home_of(team: int) -> Vector3:
	return Vector3(-118.0 if team == 0 else 118.0, 0, 0)


func post_name(which: int) -> String:
	return CityShell.POST_NAMES[which]


func chart() -> Texture2D:
	return preload("res://city/city_map.jpg")


func shown() -> Rect2:
	return CityShell.SHOWN


func is_road(x: float, z: float) -> bool:
	return CityShell.is_street(x, z)


func _new_brain() -> Node:
	return CityBrain.new()


func is_ground(what: Node) -> bool:
	return what == shell.ground


func ground_height(x: float, z: float) -> float:
	return CityShell.height(x, z)


func ground_color(x: float, z: float) -> Color:
	return Color(0.27, 0.25, 0.23) if CityShell.is_street(x, z) else Color(0.25, 0.21, 0.165)


func loose_parts() -> Array[Node3D]:
	return [mines]


func weld_cell() -> float:
	return 62.0


func spot(slot: int) -> Vector3:
	return start_of(slot % 2, FlagMatch.SHIP, slot)


## Around a flag, or in the yard.
func start_of(team: int, where: int, number: int) -> Vector3:
	if where == FlagMatch.SHIP:
		return shell.starts[team][number % shell.starts[team].size()]
	var turn := number * 2.4
	var at: Vector3 = CityShell.POSTS[where] + Vector3(cos(turn), 0, sin(turn)) * (6.0 + number % 3 * 2.0)
	return map.free_near(at) + Vector3.UP * 0.1


## Towards the middle of town.
func _facing(team: int, where: int, at: Vector3) -> float:
	if where == FlagMatch.SHIP:
		return -PI / 2.0 if team == 0 else PI / 2.0
	return atan2(at.x, at.z) if at.length() > 20.0 else -PI / 2.0 if team == 0 else PI / 2.0


func look_spots() -> Array[Vector3]:
	var found: Array[Vector3] = [Vector3(-110.0, 2.0, 0), Vector3(110.0, 2.0, 0)]
	for post in CityShell.POSTS:
		found.append(post + Vector3.UP * 3.0)
	return found


func coin_spots() -> Array:
	var found := []
	for i in 52:
		var at := Vector3(lerpf(-98.0, 98.0, i / 51.0), 0, 2.0 * sin(i * 0.9))
		if absf(at.x) < 11.0:
			at.z = 8.0 if at.x > 0.0 else -8.0
		at = map.free_near(at)
		found.append([at + Vector3.UP * 0.9, Coins.GOLD if i % 6 == 3 else Coins.SILVER])
	return found
