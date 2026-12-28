class_name Showroom
## Karts from a factory, for people with coins. Which one somebody rides shares
## the number that says what they wear.

const HOMEMADE := 0
const FILES: Array[String] = ["ohmy", "brickwell", "dentissimo"]
const DOES: Array[String] = ["Quick off the line", "Hard to push around", "The fastest there is"]
const PRICES: Array[int] = [5000, 10000, 15000]
const FROM_BIT := 62
const OWNED := "kart_%s"
## Of the AI racers, this share has one.
const CHANCE := 0.25


static var _karts: Array[KartStats] = []


## Not loaded in advance: scripts that need each other would go round in circles.
static func karts() -> Array[KartStats]:
	if _karts.is_empty():
		for file in FILES:
			_karts.append(load("res://karts/stats/%s.tres" % file))
	return _karts


static func ridden(look: int) -> int:
	return look >> FROM_BIT & 3


static func with(look: int, which: int) -> int:
	return look & ~(3 << FROM_BIT) | which << FROM_BIT


static func random() -> int:
	return randi_range(1, FILES.size()) if randf() < CHANCE else HOMEMADE


static func owned_name(which: int) -> String:
	return OWNED % FILES[which - 1]


static func is_owned_name(thing: String) -> bool:
	return thing.begins_with(OWNED.trim_suffix("%s"))


## Just to look at.
static func model(stats: KartStats) -> Node3D:
	var body: Node3D = stats.body_scene.instantiate()
	for solid: Node in body.get_children():
		if solid is CollisionShape3D:
			solid.free()
	var kart: Node = load("res://karts/kart.tscn").instantiate()
	for corner: String in ["FrontLeft", "FrontRight", "BackLeft", "BackRight"]:
		var wheel: Node3D = kart.get_node(corner + "/Visual").duplicate()
		wheel.position = kart.get_node(corner).position + Vector3(0, -0.36, 0)
		if stats.wheel_room:
			wheel.position.x += signf(wheel.position.x) * stats.wheel_room[0 if corner.begins_with("Front") else Wheels.SETS.size() + 1]
		body.add_child(wheel)
	for end: String in ["AxleFront", "AxleBack"]:
		var axle: Node3D = kart.get_node(end).duplicate()
		axle.position.y = kart.get_node("FrontLeft").position.y - 0.36
		body.add_child(axle)
	kart.free()
	return body


static func icon(which: int) -> Texture2D:
	return load("res://karts/showroom/%s.png" % FILES[which - 1])
