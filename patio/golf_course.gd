class_name GolfCourse
## Builds the mini golf course out of what GolfHole knows, so that what players
## see is always what the balls roll on. All of it ends up in a few meshes.

const FELT := 0.03
const RAIL_HIGH := 0.13
const RAIL_WIDE := 0.11
## Low enough to walk over without a jump.
const RAIL_SOLID := 0.07
## Hilly felt is cut into squares of this size.
const FINE := 0.16
const WOOD := Color(0.4, 0.23, 0.11)
const WOODS: Array[Color] = [Color(0.4, 0.23, 0.11), Color(0.44, 0.26, 0.13), Color(0.36, 0.2, 0.1)]
const WHITE := Color(0.86, 0.84, 0.76)
const RED := Color(0.75, 0.08, 0.06)
const DARK := Color(0.015, 0.015, 0.015)
const YELLOW := Color(0.98, 0.72, 0.1)
const FLAG_HIGH := 1.05

const MILL_AT := Vector3(15.75, 0, 32.3)
const HUB := Vector3(16.62, 1.78, 32.3)
const BLADE := 1.66
const HEAD_AT := Vector3(-10.2, 1.28, 20.95)
const HEAD_SIZE := 1.25

## Corners of anything that isn't felt, in the paint that Welder uses.
class Timber:
	var pile := Welder.Pile.new()

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, rough := 0.7) -> void:
		var first := pile.spots.size()
		var out := (c - a).cross(b - a).normalized()
		for corner: Vector3 in [a, b, c, d]:
			pile.spots.append(corner)
			pile.normals.append(out)
			pile.colors.append(color)
			pile.gloss.append(Vector2(rough, 0.0))
			pile.glow.append(Vector2.ZERO)
		for i: int in [0, 1, 2, 0, 2, 3]:
			pile.order.append(first + i)

	func shape(mesh: PrimitiveMesh, at: Transform3D, color: Color, rough := 0.7) -> void:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = rough
		pile.add(mesh.get_mesh_arrays(), at, paint)

	func box(size: Vector3, at: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size
		shape(mesh, Transform3D(turn, at), color)

	func tube(bottom: float, top: float, high: float, at: Vector3, color: Color, turn := Basis.IDENTITY, sides := 12) -> void:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = bottom
		mesh.top_radius = top
		mesh.height = high
		mesh.radial_segments = sides
		mesh.rings = 0
		shape(mesh, Transform3D(turn, at), color)

	func ball(size: float, at: Vector3, color: Color, stretch := Vector3.ONE, sides := 20) -> void:
		var mesh := SphereMesh.new()
		mesh.radius = size
		mesh.height = size * 2.0
		mesh.radial_segments = sides
		@warning_ignore("integer_division")
		mesh.rings = sides / 2
		shape(mesh, Transform3D(Basis.from_scale(stretch), at), color, 0.5)

	func show_in(top: Node3D, name: String) -> MeshInstance3D:
		return GolfCourse.show_mesh(top, name, pile.to_mesh(Welder.paint()))


static func show_mesh(top: Node3D, name: String, mesh: Mesh) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.name = name
	shown.mesh = mesh
	top.add_child(shown)
	return shown


## Returns the windmill's blades, which are the only thing that moves.
static func build(top: Node3D, holes: Array[GolfHole]) -> Node3D:
	var solid := StaticBody3D.new()
	solid.name = "Solid"
	top.add_child(solid)
	var felt := Welder.Pile.new()
	var timber := Timber.new()
	for hole in holes:
		_lay_felt(hole, felt, solid)
		for line in hole.walls:
			_put_rail(hole, line, timber, solid)
		if hole.gate.is_empty():
			for block in hole.blocks:
				_put_block(block, timber, solid)
		_dress(hole, timber, top)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://patio/felt.gdshader")
	paint.set_shader_parameter("specks", preload("res://levels/noise.png"))
	show_mesh(top, "Felt", felt.to_mesh(paint)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_mill(timber, solid)
	_build_head(timber, solid)
	_build_bridge(holes[3], timber)
	timber.show_in(top, "Timber")
	return _build_blades(top)


static func _lay_felt(hole: GolfHole, felt: Welder.Pile, solid: StaticBody3D) -> void:
	var faces := PackedVector3Array()
	for rect in hole.rects:
		var cells := Vector2i.ONE
		# Bumpers across a corner of it, which cut that corner off.
		var cuts := hole.cuts(rect)
		if hole.humps or cuts:
			cells = Vector2i((rect.size / FINE).ceil())
		var first := felt.spots.size()
		for row in cells.y + 1:
			for column in cells.x + 1:
				var at := rect.position + rect.size * Vector2(column, row) / Vector2(cells)
				for cut in cuts:
					var out := (at - cut.origin).dot(cut.x)
					if out > 0.0:
						at -= cut.x * out
				var up := hole.slope(at) if hole.humps else Vector2.ZERO
				felt.spots.append(Vector3(at.x, hole.height(at) + FELT, at.y))
				felt.normals.append(Vector3(-up.x, 1.0, -up.y).normalized())
				felt.colors.append(hole.color)
				felt.gloss.append(Vector2.ZERO)
		for row in cells.y:
			for column in cells.x:
				var corner := first + row * (cells.x + 1) + column
				for i: int in [corner, corner + 1, corner + cells.x + 1, corner + 1, corner + cells.x + 2, corner + cells.x + 1]:
					felt.order.append(i)
					faces.append(felt.spots[i] - Vector3(0, FELT, 0))
	if hole.humps:
		var hills := ConcavePolygonShape3D.new()
		hills.set_faces(faces)
		hills.backface_collision = true
		_add_shape(solid, hills, Transform3D.IDENTITY)
	# A darker mat to start from, two finger widths thick.
	var side := hole.away.orthogonal().abs() * 1.3 + hole.away.abs() * 0.95
	var mat := Rect2(hole.tee - hole.away * 0.33 - side / 2.0, side)
	var start := felt.spots.size()
	for corner: Vector2 in [mat.position, Vector2(mat.end.x, mat.position.y), mat.end, Vector2(mat.position.x, mat.end.y)]:
		felt.spots.append(Vector3(corner.x, FELT + 0.008, corner.y))
		felt.normals.append(Vector3.UP)
		felt.colors.append(Color(0.05, 0.05, 0.055))
		felt.gloss.append(Vector2.ZERO)
	for i: int in [0, 1, 2, 0, 2, 3]:
		felt.order.append(start + i)


static func _add_shape(solid: StaticBody3D, shape: Shape3D, at: Transform3D) -> void:
	var there := CollisionShape3D.new()
	there.shape = shape
	there.transform = at
	solid.add_child(there)


static func _add_box(solid: StaticBody3D, size: Vector3, at: Vector3, turn := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_add_shape(solid, shape, Transform3D(Basis(Vector3.UP, turn), at))


## A bumper along each piece of the line, on the outside of it and up and down
## with the ground.
static func _put_rail(hole: GolfHole, line: PackedVector2Array, timber: Timber, solid: StaticBody3D) -> void:
	for i in line.size() - 1:
		var from := line[i]
		var to := line[i + 1]
		var way := from.direction_to(to)
		var side := way.orthogonal() * RAIL_WIDE
		if hole.has_on_it((from + to) / 2.0 + side * 0.5):
			side = -side
		# Outer corners overlap, so that they are closed on the outside too.
		if not hole.has_on_it(from + side * 0.5 - way * 0.05):
			from -= way * RAIL_WIDE * 0.999
		if not hole.has_on_it(to + side * 0.5 + way * 0.05):
			to += way * RAIL_WIDE * 0.999
		var pieces := maxi(1, ceili(from.distance_to(to) / 0.25)) if hole.humps else 1
		var color := WOODS[i % WOODS.size()]
		for j in pieces:
			var a := from.lerp(to, float(j) / pieces)
			var b := from.lerp(to, float(j + 1) / pieces)
			var corners: Array[Vector3] = []
			for point: Vector2 in [a, b, b + side, a + side]:
				# As high as the lane next to it, not as the hill beyond.
				var inner := point if point == a or point == b else point - side
				corners.append(Vector3(point.x, hole.height(inner) + RAIL_HIGH, point.y))
			_plank(timber, corners, color, j == 0, j == pieces - 1)
		if not hole.humps:
			var middle := (from + to + side) / 2.0
			_add_box(solid, Vector3(RAIL_WIDE, RAIL_SOLID, from.distance_to(to)), Vector3(middle.x, RAIL_SOLID / 2.0, middle.y), atan2(way.x, way.y))


## The top goes round these four corners, and the sides go down to the ground.
static func _plank(timber: Timber, top: Array[Vector3], color: Color, has_start := true, has_end := true) -> void:
	if (top[2] - top[0]).cross(top[1] - top[0]).y < 0.0:
		top.reverse()
	timber.quad(top[0], top[1], top[2], top[3], color)
	for i in 4:
		var a := top[i]
		var b := top[(i + 1) % 4]
		if i == 1 and not has_end or i == 3 and not has_start:
			continue
		timber.quad(Vector3(a.x, -0.1, a.z), Vector3(b.x, -0.1, b.z), b, a, color.darkened(0.12))


static func _put_block(block: PackedVector2Array, timber: Timber, solid: StaticBody3D) -> void:
	var top: Array[Vector3] = []
	var box := Rect2(block[0], Vector2.ZERO)
	for i in 4:
		top.append(Vector3(block[i].x, 0.26, block[i].y))
		box = box.expand(block[i])
	_plank(timber, top, RED)
	_add_box(solid, Vector3(box.size.x, 0.26, box.size.y), Vector3(box.get_center().x, 0.13, box.get_center().y))


## The cup, its flag, and a sign with the number by the tee.
static func _dress(hole: GolfHole, timber: Timber, top: Node3D) -> void:
	var at := Vector3(hole.cup.x, hole.height(hole.cup) + FELT, hole.cup.y)
	if hole.cup_radius == GolfHole.CUP:
		timber.tube(GolfHole.CUP + 0.025, GolfHole.CUP + 0.025, 0.012, at, WHITE, Basis.IDENTITY, 24)
		timber.tube(GolfHole.CUP, GolfHole.CUP, 0.006, at + Vector3.UP * 0.007, DARK, Basis.IDENTITY, 24)
		timber.tube(0.014, 0.014, FLAG_HIGH, at + Vector3.UP * FLAG_HIGH / 2.0, WHITE, Basis.IDENTITY, 6)
		var tip := at + Vector3(0.0, FLAG_HIGH, 0.0)
		var end := tip + Vector3(0.38, -0.13, 0.08)
		var low := tip + Vector3(0.0, -0.26, 0.0)
		for turned: bool in [false, true]:
			timber.quad(tip, low if turned else end, end if turned else low, end if turned else low, RED)
	var side := hole.away.orthogonal()
	if hole.has_on_it(hole.tee + side * 1.1):
		side = -side
	var post := hole.tee + side * 1.15 - hole.away * 0.5
	var foot := Vector3(post.x, 0, post.y)
	var turn := Basis.looking_at(Vector3(hole.away.x, 0, hole.away.y))
	timber.box(Vector3(0.07, 0.62, 0.07), foot + Vector3.UP * 0.31, WOOD)
	timber.box(Vector3(0.4, 0.34, 0.05), foot + Vector3.UP * 0.72, WHITE, turn)
	var words := Label3D.new()
	words.name = "Number%d" % (hole.number + 1)
	words.text = str(hole.number + 1)
	words.font = preload("res://menu/fonts/lilita_one.woff2")
	words.font_size = 72
	words.outline_size = 0
	words.pixel_size = 0.0036
	words.modulate = Color(0.1, 0.24, 0.12)
	words.double_sided = false
	words.visibility_range_end = 30.0
	words.transform = Transform3D(turn, foot + Vector3.UP * 0.72 + turn.z * 0.028)
	top.add_child(words)


## Beams under the edges of the bridge, and posts down into the pond.
static func _build_bridge(hole: GolfHole, timber: Timber) -> void:
	var deck := hole.rects[1]
	var pieces := 16
	for side: float in [deck.position.y - 0.05, deck.end.y + 0.05]:
		for i in pieces:
			var a := deck.position.x + deck.size.x * i / pieces
			var b := deck.position.x + deck.size.x * (i + 1) / pieces
			var middle := deck.get_center().y
			var high := [hole.height(Vector2(a, middle)), hole.height(Vector2(b, middle))]
			var corners: Array[Vector3] = [Vector3(a, high[0] + 0.02, side - 0.05), Vector3(b, high[1] + 0.02, side - 0.05), Vector3(b, high[1] + 0.02, side + 0.05), Vector3(a, high[0] + 0.02, side + 0.05)]
			timber.quad(corners[0], corners[1], corners[2], corners[3], WOOD)
			for flip: float in [-1.0, 1.0]:
				var out := Vector3(0, 0, side + flip * 0.05)
				var p := [Vector3(a, high[0] - 0.14, 0) + out, Vector3(b, high[1] - 0.14, 0) + out, Vector3(b, high[1] + 0.02, 0) + out, Vector3(a, high[0] + 0.02, 0) + out]
				if flip > 0.0:
					timber.quad(p[3], p[2], p[1], p[0], WOODS[1])
				else:
					timber.quad(p[0], p[1], p[2], p[3], WOODS[1])
		for x: float in [1.6, 3.1, 4.6]:
			timber.box(Vector3(0.12, 0.9, 0.12), Vector3(x, -0.35, side), WOODS[2])


static func _build_mill(timber: Timber, solid: StaticBody3D) -> void:
	var around := Basis(Vector3.UP, PI / 8.0)
	# The foot has the tunnel through it, the rest stands on top.
	for side: float in [-1.0, 1.0]:
		timber.box(Vector3(1.5, 0.52, 0.53), MILL_AT + Vector3(0, 0.26, side * 0.535), WHITE)
		_add_box(solid, Vector3(1.5, 0.6, 0.53), MILL_AT + Vector3(0, 0.3, side * 0.535))
		timber.box(Vector3(0.05, 0.56, 0.07), MILL_AT + Vector3(0.76, 0.28, side * 0.3), RED)
	timber.box(Vector3(0.05, 0.08, 0.67), MILL_AT + Vector3(0.76, 0.55, 0), RED)
	timber.box(Vector3(1.56, 0.1, 1.66), MILL_AT + Vector3(0, 0.57, 0), RED)
	timber.tube(0.8, 0.52, 1.5, MILL_AT + Vector3(0, 1.37, 0), WHITE, around, 8)
	timber.tube(0.66, 0.04, 0.6, MILL_AT + Vector3(0, 2.42, 0), RED, around, 8)
	timber.box(Vector3(0.06, 0.4, 0.3), MILL_AT + Vector3(0.7, 1.2, 0), Color(0.12, 0.25, 0.4))
	timber.tube(0.06, 0.06, 0.5, HUB - Vector3(0.24, 0, 0), WOOD, Basis(Vector3.BACK, PI / 2.0), 8)
	_add_box(solid, Vector3(1.3, 2.1, 1.3), MILL_AT + Vector3(0, 1.65, 0))


static func _build_blades(top: Node3D) -> Node3D:
	var timber := Timber.new()
	timber.tube(0.12, 0.12, 0.12, Vector3.ZERO, RED, Basis(Vector3.BACK, PI / 2.0))
	for i in GolfHole.BLADES:
		# The first one hangs down.
		var turn := Basis(Vector3.RIGHT, TAU * i / GolfHole.BLADES)
		timber.box(Vector3(0.05, BLADE, 0.05), turn * Vector3(0, -BLADE / 2.0, 0), WOOD, turn)
		timber.box(Vector3(0.025, BLADE * 0.7, 0.24), turn * Vector3(0.02, -BLADE * 0.65, 0.1), WHITE if i % 2 else RED, turn)
	var blades := timber.show_in(top, "Blades")
	blades.position = HUB
	return blades


## A giant dummy, up to its chin in the lawn.
static func _build_head(timber: Timber, solid: StaticBody3D) -> void:
	timber.ball(HEAD_SIZE, HEAD_AT, YELLOW, Vector3.ONE, 28)
	var face := Vector3(0, 0, HEAD_SIZE)
	for side: float in [-1.0, 1.0]:
		timber.ball(0.3, HEAD_AT + Vector3(side * HEAD_SIZE * 0.96, 0, 0), DARK, Vector3(0.6, 1, 1))
		for turn: float in [-PI / 4.0, PI / 4.0]:
			timber.box(Vector3(0.42, 0.1, 0.1), HEAD_AT + Vector3(side * 0.43, 0.32, HEAD_SIZE * 0.9), DARK, Basis(Vector3.UP, side * 0.35) * Basis(Vector3.BACK, turn))
		# Cheeks on both sides of the way in, and the lips.
		timber.box(Vector3(0.12, 0.62, 0.62), HEAD_AT + Vector3(side * 0.46, -0.83, HEAD_SIZE - 0.09), RED.lightened(0.12))
	timber.box(Vector3(1.04, 0.13, 0.62), HEAD_AT + Vector3(0, -0.5, HEAD_SIZE - 0.09), RED.lightened(0.12))
	timber.box(Vector3(0.82, 0.6, 0.05), HEAD_AT + Vector3(0, -0.8, HEAD_SIZE - 0.36), DARK)
	timber.box(Vector3(0.7, 0.13, 0.06), HEAD_AT + Vector3(0, -0.62, HEAD_SIZE + 0.2), WHITE)
	timber.tube(HEAD_SIZE * 0.93, HEAD_SIZE * 0.5, 0.5, HEAD_AT + Vector3(0, 0.95, 0), Color(0.1, 0.4, 0.22), Basis.IDENTITY, 24)
	timber.box(Vector3(1.5, 0.07, 0.9), HEAD_AT + Vector3(0, 0.72, face.z * 1.02), Color(0.1, 0.4, 0.22))
	var skull := SphereShape3D.new()
	skull.radius = HEAD_SIZE
	_add_shape(solid, skull, Transform3D(Basis.IDENTITY, HEAD_AT))


## What nobody has seen yet while they are still inside. See WarmUp.
static func hidden_looks() -> Array[Node3D]:
	var looks: Array[Node3D] = []
	for path: String in ["felt", "grounds", "dusk", "pond"]:
		var paint := ShaderMaterial.new()
		paint.shader = load("res://patio/%s.gdshader" % path)
		var plane := PlaneMesh.new()
		plane.material = paint
		var shown := MeshInstance3D.new()
		shown.mesh = plane
		looks.append(shown)
	var ball := MeshInstance3D.new()
	ball.mesh = PlaneMesh.new()
	ball.material_override = Golf.ball_paint()
	looks.append(ball)
	return looks
