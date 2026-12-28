class_name Crabs
extends SpaceHazard
## Crabs as big as a kart that go back and forth across the road, sideways.
## They don't like being driven into.

const REACH := 2.0
const PERIOD := 9.0
const LIFT := 6.5
const THROW := 9.0
const SHELL := Color(0.93, 0.3, 0.2)
const BELLY := Color(1.0, 0.68, 0.45)
const DARK := Color(0.06, 0.05, 0.06)
const HAPPENS := Items.Event.BONK

@export var road: TrackRoad
## How far along the road each one crosses.
@export var places: Array[float] = []
@export var widest := 9.0
## What getting hit by one adds to. See Feats.
@export var counts_as := "crabs"

var _crabs: Array[Node3D] = []
## When each last got somebody, for its claws.
var _snapped := {}


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [self]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in places.size():
		var crab := _new_one()
		crab.name = "Crab%d" % i
		add_child(crab)
		_crabs.append(crab)


func _new_one() -> Node3D:
	return new_crab()


## Looks towards -z.
static func new_crab() -> Node3D:
	var crab := Node3D.new()
	var parts := [
		[BayShapes.ball(1.0, 16), BayShapes.at(0, 0.95, 0, Vector3.ZERO, Vector3(1.25, 0.55, 0.9)), SHELL],
		[BayShapes.ball(1.0, 14), BayShapes.at(0, 0.82, -0.06, Vector3.ZERO, Vector3(1.12, 0.45, 0.84)), BELLY],
		[BayShapes.box(Vector3(0.5, 0.05, 0.08)), BayShapes.at(0, 0.88, -0.88), DARK],
	]
	for side: float in [-1.0, 1.0]:
		parts.append(BayShapes.stick(Vector3(side * 0.32, 1.25, -0.6), Vector3(side * 0.38, 1.78, -0.72), 0.07, SHELL))
		parts.append([BayShapes.ball(0.2), BayShapes.at(side * 0.38, 1.88, -0.74), Color(0.97, 0.96, 0.93)])
		parts.append([BayShapes.ball(0.11, 8), BayShapes.at(side * 0.38, 1.9, -0.89), DARK])
		for leg in 3:
			var z := -0.35 + leg * 0.45
			var knee := Vector3(side * 1.75, 0.95, z * 1.25)
			parts.append(BayShapes.stick(Vector3(side * 0.95, 0.75, z), knee, 0.1, SHELL))
			parts.append(BayShapes.stick(knee, Vector3(side * 2.05, 0.0, z * 1.45), 0.08, SHELL))
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = BayShapes.together(parts)
	crab.add_child(body)
	for side: float in [-1.0, 1.0]:
		var claw := MeshInstance3D.new()
		claw.name = "ClawL" if side < 0.0 else "ClawR"
		claw.position = Vector3(side * 0.95, 0.95, -0.5)
		claw.mesh = BayShapes.together([
			BayShapes.stick(Vector3.ZERO, Vector3(side * 0.45, 0.25, -0.75), 0.13, SHELL),
			[BayShapes.ball(0.42), BayShapes.at(side * 0.42, 0.38, -1.05, Vector3.ZERO, Vector3(0.8, 0.75, 1.1)), SHELL],
			[BayShapes.tube(0.0, 0.2, 0.75, 8), BayShapes.at(side * 0.24, 0.42, -1.62, Vector3(-90, side * 8, 0)), BELLY],
			[BayShapes.tube(0.0, 0.2, 0.75, 8), BayShapes.at(side * 0.62, 0.42, -1.6, Vector3(-90, side * -12, 0)), BELLY],
		])
		crab.add_child(claw)
	return crab


## Where one is: how far to the right of the middle, and which way it walks.
func _side(i: int, time: float) -> Vector2:
	var turn := fposmod(time / PERIOD + i * 0.37, 1.0) * 2.0
	var share := turn if turn < 1.0 else 2.0 - turn
	return Vector2(lerpf(-widest, widest, smoothstep(0.0, 1.0, share)), 1.0 if turn < 1.0 else -1.0)


func _process(_delta: float) -> void:
	var time := _time_drawn()
	for i in _crabs.size():
		var place := road.place_on(places[i], _side(i, time).x)
		var step := time * 13.0 + i
		_crabs[i].global_transform = place.translated_local(Vector3(0, 0.07 * absf(sin(step)), 0)) * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.06 * sin(step)))
		var snap: float = clampf(1.0 - (time - _snapped.get(i, -9.0)) * 1.6, 0.0, 1.0)
		for side: String in ["L", "R"]:
			_crabs[i].get_node("Claw" + side).rotation.x = 0.15 + 0.14 * sin(time * 3.0 + i + (1.5 if side == "L" else 0.0)) + 0.9 * snap


func _hurt() -> void:
	for i in _crabs.size():
		var place := road.place_on(places[i], _side(i, _level.time).x, 0.8)
		var hit: Node3D = null
		for kart in _karts_to_hit():
			var gap := kart.global_position - place.origin
			if gap.length() < REACH:
				hit = kart
				_remember(kart)
				kart.dent(0.35)
				_level.items.shove(kart, gap.slide(Vector3.UP).normalized() * THROW + Vector3.UP * LIFT - kart.linear_velocity * 0.75)
				if kart.driver:
					get_tree().call_group("feats", "credit", kart.driver, counts_as)
		for dummy in _people_to_hit():
			var gap := dummy.torso.global_position - place.origin
			if gap.length() < REACH:
				hit = dummy
				_remember(dummy)
				dummy.knock_out(gap.slide(Vector3.UP).normalized() * THROW + Vector3.UP * LIFT)
		if hit:
			_snapped[i] = _level.time
			_level.items.happen(HAPPENS, place.origin + Vector3.UP)
