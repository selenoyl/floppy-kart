class_name CarCarrier
extends AnimatableBody3D
## A truck for moving cars, with nothing on it and its ramp down. Whoever drives
## up the back leaves over the cab.

## The deck seen from the side, back to front, as metres forward and up.
const DECK: Array[Vector2] = [
	Vector2(-9.4, 0.04), Vector2(-1.6, 2.5), Vector2(3.2, 2.9), Vector2(6.4, 3.75), Vector2(8.9, 4.95),
]
const HALF_WIDTH := 1.55
const THICK := 0.22
const RAIL := 0.34
const STRIPE := Color(0.95, 0.62, 0.05)
const FRAME := Color(0.5, 0.06, 0.05)
const FLOOR := Color(0.2, 0.21, 0.23)

var paint: Material

var _shape := CollisionShape3D.new()
var _is_put_away := false


func _ready() -> void:
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.2
	var looks := MultiMeshInstance3D.new()
	looks.multimesh = MultiMesh.new()
	looks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	looks.multimesh.use_custom_data = true
	# White. Without them, corners lose their own colors.
	looks.multimesh.use_colors = true
	looks.multimesh.mesh = _mesh()
	looks.multimesh.instance_count = 1
	looks.multimesh.set_instance_color(0, Color.WHITE)
	looks.multimesh.set_instance_custom_data(0, Color(FRAME, 0.0))
	looks.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	looks.material_override = paint
	add_child(looks)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(_solid())
	shape.backface_collision = true
	_shape.shape = shape
	add_child(_shape)


## Meant for every step.
func go_to(place: Transform3D, is_hidden: bool) -> void:
	# Out of nowhere, so nothing should be seen sliding there.
	var is_new := place.origin.distance_to(global_position) > 5.0 or is_hidden != _is_put_away
	_is_put_away = is_hidden
	visible = not is_hidden
	_shape.disabled = is_hidden
	global_transform = place
	if is_new:
		reset_physics_interpolation()


func _at(spot: Vector2, side: float, up := 0.0) -> Vector3:
	return Vector3(side * HALF_WIDTH, spot.y + up, -spot.x)


## What karts can touch: the deck, a rail on both sides, and the sides and front
## below it.
func _solid() -> PackedVector3Array:
	var faces := PackedVector3Array()
	var add := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		faces.append_array([a, b, c, a, c, d])
	for i in DECK.size() - 1:
		var from := DECK[i]
		var to := DECK[i + 1]
		add.call(_at(from, -1.0), _at(to, -1.0), _at(to, 1.0), _at(from, 1.0))
		for side: float in [-1.0, 1.0]:
			add.call(Vector3(side * HALF_WIDTH, 0.0, -from.x), Vector3(side * HALF_WIDTH, 0.0, -to.x), _at(to, side, RAIL), _at(from, side, RAIL))
	var nose := DECK[-1]
	add.call(Vector3(-HALF_WIDTH, 0.0, -nose.x), Vector3(HALF_WIDTH, 0.0, -nose.x), _at(nose, 1.0), _at(nose, -1.0))
	return faces


func _mesh() -> Mesh:
	var it := VehicleShapes.new()
	for i in DECK.size() - 1:
		var from := DECK[i]
		var to := DECK[i + 1]
		_slab(it, from, to, -HALF_WIDTH, HALF_WIDTH, 0.0, -THICK, FLOOR)
		for side: float in [-1.0, 1.0]:
			_slab(it, from, to, side * HALF_WIDTH - 0.07, side * HALF_WIDTH + 0.07, RAIL, -THICK - 0.1, FRAME)
			# Two strips to aim for.
			_slab(it, from, to, side * 0.75 - 0.2, side * 0.75 + 0.2, 0.02, -0.05, STRIPE)
	# Legs below the deck, a bed between the wheels, and the cab under its nose.
	it._box(Vector3(0, 0.95, 0.4), Vector3(2.7, 0.3, 9.0), VehicleShapes.DARK)
	for along: float in [0.6, -1.6, -3.6]:
		for side: float in [-1.0, 1.0]:
			it._box(Vector3(side * 1.4, 1.75, along), Vector3(0.18, 2.0, 0.18), FRAME)
	it._box(Vector3(0, 0.75, -5.6), Vector3(1.2, 0.35, 6.0), VehicleShapes.DARK)
	it._box(Vector3(0, 1.9, -6.5), Vector3(2.4, 2.5, 2.3), FRAME, Vector2(0.97, 0.95))
	it._box(Vector3(0, 1.35, -8.0), Vector3(2.1, 1.25, 1.5), FRAME, Vector2(0.94, 0.95))
	it._windshield(Vector3(0, 2.5, -7.67), Vector2(2.0, 0.85), 0.04)
	it._box(Vector3(0, 0.66, -8.7), Vector3(2.5, 0.4, 0.3), VehicleShapes.CHROME)
	for side: float in [-1.0, 1.0]:
		it._box(Vector3(side * 1.2, 2.5, -6.7), Vector3(0.07, 0.7, 1.0), VehicleShapes.GLASS)
		it._box(Vector3(side * 0.8, 1.2, -8.76), Vector3(0.36, 0.28, 0.1), VehicleShapes.LAMP, Vector2.ONE, VehicleShapes.Part.HEADLIGHT)
		it._box(Vector3(side * 1.55, 0.75, 4.6), Vector3(0.14, 0.24, 0.3), VehicleShapes.RED_LAMP, Vector2.ONE, VehicleShapes.Part.TAIL_LIGHT)
		it._bar(Vector3(side * 1.3, 3.0, -6.3), Vector3(side * 1.5, 4.0, -7.4), 0.16, FRAME)
		for along: float in [-7.9, -4.4, 1.6, 2.8]:
			it._wheel(Vector3(side * 1.08, 0.5, along), 0.5, 0.36)
	return it._tool.commit()


## A plank that follows the deck, from this far left to this far right.
func _slab(it: VehicleShapes, from: Vector2, to: Vector2, left: float, right: float, top: float, low: float, color: Color) -> void:
	var spot := func(at: Vector2, x: float, up: float) -> Vector3:
		return Vector3(x, maxf(at.y + up, 0.01), -at.x)
	var middle: Vector3 = (spot.call(from, (left + right) / 2.0, (top + low) / 2.0) + spot.call(to, (left + right) / 2.0, (top + low) / 2.0)) / 2.0
	for corners: Array in [
		[[from, left, top], [to, left, top], [to, right, top], [from, right, top]], [[from, left, low], [to, left, low], [to, right, low], [from, right, low]],
		[[from, left, low], [from, left, top], [to, left, top], [to, left, low]], [[from, right, low], [from, right, top], [to, right, top], [to, right, low]],
		[[from, left, low], [from, left, top], [from, right, top], [from, right, low]], [[to, left, low], [to, left, top], [to, right, top], [to, right, low]],
	]:
		var spots: Array[Vector3] = []
		for corner: Array in corners:
			spots.append(spot.call(corner[0], corner[1], corner[2]))
		it._quad(spots, color, 0.6, VehicleShapes.Part.PLAIN, middle)
