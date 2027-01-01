class_name HordeLooks
## What each kind of attacker looks like: one mesh for the whole body, that
## horde.gdshader bends, so that all of a kind are drawn in one go.

enum Mode { WALK, SWING, FLY, THROWN, BURST, CARRY, AIM, SHIELD }

const SHADER := preload("res://fort/horde.gdshader")
const DUMMY := "res://dummies/dummy.tscn"
## In the order of the shader.
const PARTS: Array[String] = ["Hips", "Torso", "Head", "ArmL", "ForearmL", "ArmR", "ForearmR", "ThighL", "ShinL", "ThighR", "ShinR"]
const IN_SKIN := 32
const GLOWS := 64
## Fewer corners than people get, as there are so many of them.
const SIDES := 10
const RINGS := 5

const SKINS := {
	Horde.Kind.GRUNT: Color(0.86, 0.87, 0.9), Horde.Kind.TINY: Color(0.55, 0.9, 0.62), Horde.Kind.GIANT: Color(0.68, 0.72, 0.92),
	Horde.Kind.JET: Color(1.0, 0.62, 0.3), Horde.Kind.LID: Color(0.72, 0.66, 0.9), Horde.Kind.BOMBER: Color(1.0, 0.45, 0.4),
	Horde.Kind.MECH: Color(0.42, 0.45, 0.5),
}
const METAL := Color(0.2, 0.21, 0.24)
const DARK := Color(0.1, 0.1, 0.12)
const HAZARD := Color(1.0, 0.62, 0.05)
const RED := Color(0.85, 0.12, 0.08)
## Where the joints of a mech suit are. The one in it is a little above the middle.
const SUIT := {
	"Hips": Vector3(0, 1.75, 0), "Torso": Vector3(0, 2.0, 0), "Head": Vector3(0, 3.28, -0.05),
	"ArmL": Vector3(-1.2, 3.1, 0), "ForearmL": Vector3(-1.32, 2.25, 0), "ArmR": Vector3(1.2, 3.1, 0), "ForearmR": Vector3(1.32, 2.25, 0),
	"ThighL": Vector3(-0.55, 1.7, 0), "ShinL": Vector3(-0.55, 0.95, 0), "ThighR": Vector3(0.55, 1.7, 0), "ShinR": Vector3(0.55, 0.95, 0),
}
## Where rockets come out of its wrist, from its feet, when it aims.
const WRIST := Vector3(1.3, 3.05, -2.3)

static var _meshes := {}
## Of a dummy: its pieces by part, where its parts are and where they turn.
static var _pieces := {}
static var _middles := {}
static var _pivots := {}


static func mesh_of(kind: Horde.Kind) -> Mesh:
	if kind not in _meshes:
		_meshes[kind] = _build(kind)
	return _meshes[kind]


static func _build(kind: Horde.Kind) -> Mesh:
	_study_dummy()
	var pile := DummySkin.Pile.new()
	var pivots := _pivots
	var middles := _middles
	if kind == Horde.Kind.MECH:
		pivots = SUIT
		middles = _build_suit(pile)
	else:
		for part in PARTS:
			for name: String in _pieces[part]:
				var place: Transform3D = Transform3D(Basis.IDENTITY, _middles[part])
				if kind == Horde.Kind.TINY and part == "Head":
					# Too big for the rest of it.
					place = Transform3D(Basis.from_scale(Vector3.ONE * 1.45), _pivots.Head) * Transform3D(Basis.IDENTITY, _middles.Head - _pivots.Head)
				_add(pile, _pieces[part][name], place, PARTS.find(part) + _extra(name))
	match kind:
		Horde.Kind.JET:
			_add_scene(pile, "res://items/jetpack.tscn", Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0.3)), "Torso")
			for side: float in [-1.0, 1.0]:
				_tube(pile, 0.07, 0.0, 0.5, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.13 * side, 0.42, 0.3)), HAZARD, "Torso", 8, GLOWS)
			# Goggles.
			_box(pile, Vector3(0.36, 0.12, 0.12), Vector3(0, 1.5, -0.15), DARK, "Head")
			_box(pile, Vector3(0.14, 0.085, 0.03), Vector3(-0.085, 1.5, -0.213), Color(0.45, 0.8, 0.95), "Head")
			_box(pile, Vector3(0.14, 0.085, 0.03), Vector3(0.085, 1.5, -0.213), Color(0.45, 0.8, 0.95), "Head")
		Horde.Kind.LID:
			# Held out in front by the arm that is bent for it.
			_add_scene(pile, "res://items/lid.tscn", Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, 0.15).scaled(Vector3.ONE * 1.35), Vector3(-0.12, 0.5, -0.06)), "ForearmL")
			_tube(pile, 0.24, 0.2, 0.13, Transform3D(Basis.IDENTITY, Vector3(0, 1.53, 0)), METAL, "Head", 10)
		Horde.Kind.BOMBER:
			var at := Vector3(0, 2.03, 0)
			_tube(pile, 0.27, 0.27, 0.62, Transform3D(Basis.IDENTITY, at), RED, "Torso", 12)
			for high: float in [-0.2, 0.2]:
				_tube(pile, 0.285, 0.285, 0.05, Transform3D(Basis.IDENTITY, at + Vector3.UP * high), DARK, "Torso", 12)
			_tube(pile, 0.02, 0.02, 0.24, Transform3D(Basis(Vector3.BACK, 0.4), at + Vector3(0.1, 0.4, 0)), Color(0.8, 0.7, 0.5), "Torso", 6)
			_tube(pile, 0.05, 0.0, 0.12, Transform3D(Basis.IDENTITY, at + Vector3(0.06, 0.55, 0)), HAZARD, "Torso", 6, GLOWS)
		Horde.Kind.GIANT:
			# A street sign, with the lump of concrete it stood in.
			var grip := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.215, 0.5, 0))
			_tube(pile, 0.022, 0.022, 1.25, grip * Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0)), Color(0.7, 0.72, 0.75), "ForearmR", 6)
			_tube(pile, 0.09, 0.11, 0.14, grip * Transform3D(Basis.IDENTITY, Vector3(0, -0.28, 0)), Color(0.55, 0.54, 0.5), "ForearmR", 7)
			var face := grip * Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, PI / 8.0), Vector3(0.0, 0.95, 0))
			_tube(pile, 0.25, 0.25, 0.022, face, Color(0.92, 0.92, 0.9), "ForearmR", 8)
			_tube(pile, 0.215, 0.215, 0.032, face, RED, "ForearmR", 8)
			_tube(pile, 0.235, 0.22, 0.1, Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0)), HAZARD, "Head", 12)
			_tube(pile, 0.27, 0.27, 0.025, Transform3D(Basis.IDENTITY, Vector3(0, 1.505, -0.03)), HAZARD, "Head", 12)
	return _finish(pile, pivots, middles, SKINS[kind], 0.2 if kind == Horde.Kind.MECH else 0.09)


## Painted in the color of its kind, and with lights for eyes: that is how to tell
## them from the good old ones.
static func _extra(name: String) -> int:
	return IN_SKIN if name.begins_with(DummySkin.PAINTED) else GLOWS if name.begins_with("Eye") else 0


static func _finish(pile: DummySkin.Pile, pivots: Dictionary, middles: Dictionary, skin: Color, thick: float) -> Mesh:
	var mesh := pile.to_mesh()
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("pivots", PackedVector3Array(PARTS.map(func(part: String) -> Vector3: return pivots[part])))
	paint.set_shader_parameter("middles", PackedVector3Array(PARTS.map(func(part: String) -> Vector3: return middles[part])))
	paint.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
	paint.set_shader_parameter("thick", thick)
	mesh.surface_set_material(0, paint)
	return mesh


## Takes one apart to see what it is made of.
static func _study_dummy() -> void:
	if _pieces:
		return
	var dummy: Node3D = load(DUMMY).instantiate()
	for joint: Node3D in dummy.get_node("Joints").get_children():
		_pivots[str(joint.name)] = joint.position
	_pivots.Hips = Vector3(0, 0.6, 0)
	for part in PARTS:
		var body: Node3D = dummy.get_node("Parts/" + part)
		_middles[part] = body.position
		for mesh in body.get_children():
			if mesh is MeshInstance3D:
				_thin_out(mesh)
		_pieces[part] = DummySkin._pieces_of(body)
	dummy.free()


static func _thin_out(mesh: MeshInstance3D) -> void:
	var own := mesh.get_active_material(0)
	var less := mesh.mesh.duplicate()
	if less is CapsuleMesh or less is CylinderMesh or less is SphereMesh:
		less.radial_segments = mini(less.radial_segments, SIDES)
		less.rings = mini(less.rings, RINGS if less is SphereMesh else 2)
	mesh.mesh = less
	mesh.material_override = own


static func _add(pile: DummySkin.Pile, piece: DummySkin.Pile, place: Transform3D, number: int) -> void:
	var moved := DummySkin.Pile.new()
	moved.spots = place * piece.spots
	moved.normals = Transform3D(place.basis.inverse().transposed().orthonormalized(), Vector3.ZERO) * piece.normals
	moved.colors = piece.colors
	moved.marks = piece.marks
	moved.order = piece.order
	moved.finish = piece.finish.duplicate()
	for i in moved.finish.size():
		moved.finish[i].y = number
	pile.add(moved)


static func _add_scene(pile: DummySkin.Pile, file: String, place: Transform3D, part: String) -> void:
	var scene: Node3D = load(file).instantiate()
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mesh.get_active_material(0) is BaseMaterial3D:
			_add(pile, DummySkin._piece(mesh), place, PARTS.find(part))
	scene.free()


static func _shape(pile: DummySkin.Pile, mesh: PrimitiveMesh, place: Transform3D, color: Color, part: String, more: int, metal := 0.2) -> void:
	var piece := DummySkin.Pile.new()
	DummySkin._shape(piece, mesh.get_mesh_arrays(), Transform3D.IDENTITY)
	piece.colors.resize(piece.spots.size())
	piece.colors.fill(Color(color, DummySkin.PLAIN))
	DummySkin._fill(piece, Vector2(metal, 0.0), Vector2(0.5, 0.0))
	_add(pile, piece, place, PARTS.find(part) + more)


static func _box(pile: DummySkin.Pile, size: Vector3, at: Vector3, color: Color, part: String, more := 0, turn := Basis.IDENTITY) -> void:
	var box := BoxMesh.new()
	box.size = size
	_shape(pile, box, Transform3D(turn, at), color, part, more)


static func _tube(pile: DummySkin.Pile, bottom: float, top: float, tall: float, place: Transform3D, color: Color, part: String, sides := 8, more := 0) -> void:
	var tube := CylinderMesh.new()
	tube.bottom_radius = bottom
	tube.top_radius = top
	tube.height = tall
	tube.radial_segments = sides
	tube.rings = 0
	_shape(pile, tube, place, color, part, more)


## A walking machine around a dummy, who can be seen in it from the front. Returns
## where the middle of each part is.
static func _build_suit(pile: DummySkin.Pile) -> Dictionary:
	# Whoever is in there, from the belt up.
	var sits := Vector3(0, 2.3, -0.02)
	var big := Basis.from_scale(Vector3.ONE * 1.12)
	for part: String in ["Torso", "Head", "ArmL", "ArmR", "ForearmL", "ForearmR"]:
		for name: String in _pieces[part]:
			var place := Transform3D(big, sits) * Transform3D(Basis.IDENTITY, _middles[part] - _pivots.Torso)
			if part.begins_with("Arm") or part.begins_with("Forearm"):
				# Hands on the levers.
				var side := -1.0 if part.ends_with("L") else 1.0
				var shoulder: Vector3 = _pivots["ArmL" if side < 0.0 else "ArmR"]
				var elbow: Vector3 = _pivots["ForearmL" if side < 0.0 else "ForearmR"]
				var turn := Transform3D(Basis(Vector3.RIGHT, 0.5), shoulder) * Transform3D(Basis.IDENTITY, -shoulder)
				if part.begins_with("Forearm"):
					turn = turn * Transform3D(Basis(Vector3.RIGHT, 1.0), elbow) * Transform3D(Basis.IDENTITY, -elbow)
				place = Transform3D(big, sits) * Transform3D(Basis.IDENTITY, -_pivots.Torso) * turn * Transform3D(Basis.IDENTITY, _middles[part])
			_add(pile, _in_white(_pieces[part][name], name), place, PARTS.find("Head" if part == "Head" else "Torso") + (GLOWS if name.begins_with("Eye") else 0))
	var skin := Color.WHITE
	# The tub they stand in, open at the front.
	_box(pile, Vector3(1.7, 0.35, 1.3), Vector3(0, 2.05, 0.05), skin, "Torso", IN_SKIN)
	_box(pile, Vector3(1.7, 1.75, 0.22), Vector3(0, 3.0, 0.62), skin, "Torso", IN_SKIN)
	for side: float in [-1.0, 1.0]:
		_box(pile, Vector3(0.2, 1.1, 1.1), Vector3(0.78 * side, 2.72, 0.0), skin, "Torso", IN_SKIN)
		_box(pile, Vector3(0.12, 0.85, 0.12), Vector3(0.78 * side, 3.55, -0.42), METAL, "Torso", 0, Basis(Vector3.RIGHT, -0.25))
		_box(pile, Vector3(0.3, 0.5, 0.35), Vector3(0.5 * side, 3.1, 0.88), METAL, "Torso")
		_tube(pile, 0.1, 0.13, 0.5, Transform3D(Basis.IDENTITY, Vector3(0.5 * side, 3.6, 0.9)), DARK, "Torso", 8)
		# Lamps.
		_box(pile, Vector3(0.22, 0.14, 0.06), Vector3(0.55 * side, 2.42, -0.64), RED, "Torso", GLOWS)
	_box(pile, Vector3(1.78, 0.14, 1.35), Vector3(0, 3.94, 0.12), skin, "Torso", IN_SKIN)
	_box(pile, Vector3(1.5, 0.42, 0.14), Vector3(0, 2.4, -0.55), skin, "Torso", IN_SKIN)
	for i in 4:
		_box(pile, Vector3(0.14, 0.43, 0.02), Vector3(-0.24 + i * 0.16, 2.4, -0.625), HAZARD if i % 2 == 0 else DARK, "Torso", 0)
	_box(pile, Vector3(1.0, 0.4, 0.7), Vector3(0, 1.78, 0.05), METAL, "Hips")
	for side: float in [-1.0, 1.0]:
		var left := "L" if side < 0.0 else "R"
		var x := 0.55 * side
		_tube(pile, 0.24, 0.24, 0.5, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, 1.7, 0)), DARK, "Thigh" + left, 10)
		_box(pile, Vector3(0.36, 0.8, 0.45), Vector3(x, 1.32, 0), skin, "Thigh" + left, IN_SKIN)
		_tube(pile, 0.19, 0.19, 0.48, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, 0.95, 0)), DARK, "Shin" + left, 10)
		_box(pile, Vector3(0.44, 0.7, 0.5), Vector3(x, 0.55, 0.02), skin, "Shin" + left, IN_SKIN)
		_box(pile, Vector3(0.58, 0.2, 1.0), Vector3(x, 0.1, -0.12), METAL, "Shin" + left)
		for toe: float in [-1.0, 1.0]:
			_box(pile, Vector3(0.2, 0.14, 0.28), Vector3(x + toe * 0.16, 0.07, -0.72), HAZARD, "Shin" + left)
		# An arm, with a fist and the rockets on its wrist.
		var arm := 1.2 * side
		var low := 1.32 * side
		_tube(pile, 0.34, 0.34, 0.5, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(arm - 0.06 * side, 3.1, 0)), skin, "Arm" + left, 12, IN_SKIN)
		_box(pile, Vector3(0.32, 0.8, 0.36), Vector3(arm + 0.06 * side, 2.68, 0), METAL, "Arm" + left)
		_tube(pile, 0.2, 0.2, 0.46, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(low, 2.25, 0)), DARK, "Forearm" + left, 10)
		_box(pile, Vector3(0.5, 0.95, 0.52), Vector3(low, 1.75, 0), skin, "Forearm" + left, IN_SKIN)
		for finger in 3:
			_box(pile, Vector3(0.13, 0.36, 0.16), Vector3(low + (finger - 1) * 0.17, 1.14, -0.12 if finger != 1 else 0.16), METAL, "Forearm" + left)
		_box(pile, Vector3(0.46, 0.7, 0.24), Vector3(low, 1.72, -0.38), METAL, "Forearm" + left)
		for tube in 4:
			var spot := Vector3(low + (-0.1 if tube % 2 else 0.1), 1.35, -0.33 if tube < 2 else -0.45)
			_tube(pile, 0.05, 0.05, 0.05, Transform3D(Basis.IDENTITY, spot), RED, "Forearm" + left, 8, GLOWS)
	return {
		"Hips": Vector3(0, 1.78, 0), "Torso": Vector3(0, 2.9, 0.1), "Head": Vector3(0, 3.5, -0.05),
		"ArmL": Vector3(-1.25, 2.75, 0), "ForearmL": Vector3(-1.32, 1.7, 0), "ArmR": Vector3(1.25, 2.75, 0), "ForearmR": Vector3(1.32, 1.7, 0),
		"ThighL": Vector3(-0.55, 1.35, 0), "ShinL": Vector3(-0.55, 0.45, 0), "ThighR": Vector3(0.55, 1.35, 0), "ShinR": Vector3(0.55, 0.45, 0),
	}


## The one in the suit is as white as the rest of them.
static func _in_white(piece: DummySkin.Pile, name: String) -> DummySkin.Pile:
	if not name.begins_with(DummySkin.PAINTED):
		return piece
	var white := DummySkin.Pile.new()
	white.add(piece)
	for i in white.colors.size():
		white.colors[i] = Color(SKINS[Horde.Kind.GRUNT], white.colors[i].a)
	return white
