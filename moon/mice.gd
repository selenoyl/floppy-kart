class_name Mice
extends Crabs
## Mice as big as a kart, in and out of the walls of the cheese mine.

const FUR := Color(0.86, 0.8, 0.76)
const PINK := Color(1.0, 0.6, 0.6)

@export var hole_material: Material


func _ready() -> void:
	super()
	# What they come out of.
	var arch := BayShapes.together([
		[BayShapes.box(Vector3(2.9, 1.7, 0.1)), BayShapes.at(0, 0.6, 0), Color.BLACK],
		[BayShapes.tube(1.45, 1.45, 0.1, 20), BayShapes.at(0, 1.45, 0, Vector3(90, 0, 0)), Color.BLACK],
	])
	for along in places:
		for side: float in [-1.0, 1.0]:
			var hole := MeshInstance3D.new()
			hole.name = "Hole%d%s" % [along, "L" if side < 0.0 else "R"]
			hole.mesh = arch
			hole.material_override = hole_material
			var place := road.place_on(along, side * CheeseMine.WALL)
			hole.transform = global_transform.affine_inverse() * place * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
			hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(hole)


func _new_one() -> Node3D:
	return new_mouse()


## Looks towards -z.
static func new_mouse() -> Node3D:
	var mouse := Node3D.new()
	var parts: Array = [
		[BayShapes.ball(1.0, 16), BayShapes.at(0, 0.8, 0.25, Vector3.ZERO, Vector3(0.82, 0.78, 1.25)), FUR],
		[BayShapes.ball(1.0, 14), BayShapes.at(0, 0.62, 0.2, Vector3.ZERO, Vector3(0.7, 0.58, 1.12)), FUR.lightened(0.35)],
		[BayShapes.ball(1.0, 14), BayShapes.at(0, 0.98, -0.95, Vector3.ZERO, Vector3(0.58, 0.55, 0.68)), FUR],
		[BayShapes.ball(0.14, 8), BayShapes.at(0, 0.92, -1.66), PINK],
		[BayShapes.box(Vector3(0.2, 0.22, 0.06)), BayShapes.at(0, 0.6, -1.42, Vector3(20, 0, 0)), Color(0.96, 0.95, 0.9)],
	]
	for side: float in [-1.0, 1.0]:
		parts.append([BayShapes.tube(0.44, 0.44, 0.12, 14), BayShapes.at(side * 0.46, 1.52, -0.72, Vector3(80, side * 14, 0)), FUR])
		parts.append([BayShapes.tube(0.31, 0.31, 0.14, 12), BayShapes.at(side * 0.46, 1.52, -0.735, Vector3(80, side * 14, 0)), PINK])
		parts.append([BayShapes.ball(0.12, 8), BayShapes.at(side * 0.27, 1.18, -1.4), Color(0.04, 0.04, 0.05)])
		for z: float in [-0.45, 0.85]:
			parts.append([BayShapes.ball(1.0, 8), BayShapes.at(side * 0.5, 0.12, z, Vector3.ZERO, Vector3(0.17, 0.13, 0.32)), PINK])
		for i in 2:
			parts.append(BayShapes.stick(Vector3(side * 0.12, 0.88, -1.5), Vector3(side * 0.72, 0.8 + i * 0.2, -1.38), 0.018, Color(0.15, 0.15, 0.16), 4))
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = BayShapes.together(parts)
	mouse.add_child(body)
	var tail := MeshInstance3D.new()
	tail.name = "Tail"
	tail.position = Vector3(0, 0.62, 1.38)
	var bits := []
	var spots: Array[Vector3] = [Vector3.ZERO, Vector3(0, -0.1, 0.5), Vector3(0, 0.02, 1.0), Vector3(0, 0.3, 1.4), Vector3(0, 0.7, 1.6)]
	for i in 4:
		bits.append(BayShapes.stick(spots[i], spots[i + 1], 0.085 - i * 0.012, PINK))
		bits.append([BayShapes.ball(0.085 - i * 0.012, 8), Transform3D(Basis.IDENTITY, spots[i + 1]), PINK])
	tail.mesh = BayShapes.together(bits)
	mouse.add_child(tail)
	return mouse


func _process(_delta: float) -> void:
	var time := _time_drawn()
	for i in _crabs.size():
		var there := _side(i, time)
		var place := road.place_on(places[i], there.x)
		var step := time * 15.0 + i
		var way := Basis(Vector3.UP, -PI / 2.0 * there.y)
		_crabs[i].global_transform = place.translated_local(Vector3(0, 0.1 * absf(sin(step)), 0)) * Transform3D(way * Basis(Vector3.RIGHT, 0.07 * sin(step)), Vector3.ZERO)
		_crabs[i].get_node("Tail").rotation.y = 0.4 * sin(time * 6.0 + i)
