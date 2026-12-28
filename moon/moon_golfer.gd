class_name MoonGolfer
extends TreeAcorns
## Somebody had to be the second one to play golf on the moon. The balls come
## down on the road. Hits towards -z.

const SUIT := Color(0.9, 0.91, 0.94)
const TRIM := Color(0.98, 0.5, 0.12)
const DARK := Color(0.2, 0.21, 0.25)
const VISOR := Color(0.95, 0.68, 0.2)
const CHEST := Vector3(-2.1, 3.1, 0)
const BACKSWING := 2.3
const FOLLOW := 2.5

@export var ground: BayGround
@export var ball_material: Material

var _swing := Node3D.new()
var _ball := MeshInstance3D.new()


## See Welder.
func loose_parts() -> Array[Node3D]:
	return [$Thrower]


func _ready() -> void:
	super()
	_held = _ball
	var body := MeshInstance3D.new()
	body.name = "Body"
	var parts: Array = [
		[BayShapes.ball(1.0, 18), BayShapes.at(-2.7, 2.6, 0, Vector3.ZERO, Vector3(0.8, 1.05, 0.9)), SUIT],
		[BayShapes.box(Vector3(0.75, 1.5, 1.35)), BayShapes.at(-3.5, 2.9, 0), SUIT.darkened(0.12)],
		[BayShapes.box(Vector3(0.12, 0.45, 0.7)), BayShapes.at(-1.95, 2.75, 0), DARK],
		[BayShapes.ball(1.0, 20), BayShapes.at(-2.6, 4.2, 0, Vector3.ZERO, Vector3(0.86, 0.84, 0.86)), SUIT],
		[BayShapes.ball(1.0, 18), BayShapes.at(-2.3, 4.22, -0.06, Vector3.ZERO, Vector3(0.66, 0.58, 0.68)), VISOR],
		# A mat to stand on, and a tee.
		[BayShapes.box(Vector3(6.4, 0.5, 4.6)), BayShapes.at(-1.4, -0.12, 0), Color(0.2, 0.55, 0.27)],
		[BayShapes.box(Vector3(6.8, 1.8, 5.0)), BayShapes.at(-1.4, -0.85, 0), DARK],
		[BayShapes.tube(0.3, 0.1, 0.32, 12), BayShapes.at(0, 0.28, 0), TRIM],
		# The bag with the other clubs.
		[BayShapes.tube(0.6, 0.5, 2.6, 16), BayShapes.at(-3.6, 1.4, 1.75, Vector3(-9, 0, 0)), TRIM],
		[BayShapes.tube(0.64, 0.64, 0.2, 16), BayShapes.at(-3.6, 2.66, 1.55, Vector3(-9, 0, 0)), DARK],
	]
	for side: float in [-1.0, 1.0]:
		parts.append(BayShapes.stick(Vector3(-2.75, 2.0, side * 0.45), Vector3(-2.65, 0.45, side * 0.7), 0.36, SUIT, 14))
		parts.append([BayShapes.box(Vector3(1.0, 0.4, 0.62)), BayShapes.at(-2.45, 0.32, side * 0.72), DARK])
		parts.append([BayShapes.tube(0.41, 0.41, 0.2, 14), BayShapes.at(-2.68, 0.95, side * 0.62), TRIM])
	for i in 4:
		var foot := Vector3(-3.6 + (i % 2) * 0.35 - 0.17, 2.4, 1.5 + (i / 2) * 0.3 - 0.1)
		var top := foot + Vector3((i % 2) * 0.2 - 0.1, 1.3 + 0.18 * i, -0.2)
		parts.append(BayShapes.stick(foot, top, 0.05, SUIT))
		parts.append([BayShapes.box(Vector3(0.2, 0.3, 0.42)), Transform3D(Basis.IDENTITY, top), DARK])
	body.mesh = BayShapes.together(parts)
	$Thrower.add_child(body)
	# Both arms and the club go round together, from the chest.
	_swing.name = "Swing"
	_swing.position = CHEST
	$Thrower.add_child(_swing)
	var hands := Vector3(0.75, -1.05, 0)
	var head := Vector3(2.0, -2.35, 0.55)
	var club := MeshInstance3D.new()
	club.name = "Club"
	club.mesh = BayShapes.together([
		BayShapes.stick(Vector3(-0.55, 0.12, -0.75), hands, 0.24, SUIT, 12),
		BayShapes.stick(Vector3(-0.55, 0.12, 0.75), hands, 0.24, SUIT, 12),
		[BayShapes.ball(0.33, 12), Transform3D(Basis.IDENTITY, hands), DARK],
		BayShapes.stick(hands - (head - hands).normalized() * 0.5, head, 0.06, SUIT.darkened(0.3)),
		[BayShapes.box(Vector3(0.75, 0.45, 0.3)), Transform3D(Basis.IDENTITY, head), DARK],
	])
	_swing.add_child(club)
	_ball.name = "Ball"
	_ball.mesh = acorn_mesh
	_ball.position = Vector3(0, 0.42 + RADIUS, 0)
	$Thrower.add_child(_ball)
	# The one on the tee looks further off than it is.
	_ball.scale = Vector3.ONE * 0.75
	_ball.position.y = 0.42 + RADIUS * 0.75


## Rolls on over the ground, and into it before it is gone.
func _beside_road(at: Vector3, seconds: float) -> Vector3:
	var floor_ := ground.height(at.x, at.z)
	var sunk := smoothstep(0.5, 1.1, seconds) * RADIUS * 2.3
	return Vector3(at.x, maxf(at.y, floor_ + RADIUS) - sunk, at.z)


func _process(_delta: float) -> void:
	var time := level.drawn_time()
	var number := floori(time / EVERY)
	var since := time - number * EVERY
	var follows := 1.0 if posmod(number, REST) != REST - 1 else 0.0
	var is_next := posmod(number + 1, REST) != REST - 1
	var angle := follows * FOLLOW * smoothstep(0.0, 0.22, since) * (1.0 - smoothstep(0.5, 0.95, since))
	if is_next:
		angle -= BACKSWING * smoothstep(EVERY - 0.85, EVERY - 0.2, since) * (1.0 - smoothstep(EVERY - 0.12, EVERY, since))
	_swing.rotation.x = angle
	_ball.visible = since > 0.6 and is_next
