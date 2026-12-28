class_name BigWave
extends SpaceHazard
## Every so often a big one rolls up the beach and right over the road. Whoever
## is there gets carried inland.

const PERIOD := 23.0
## The first one waits until the start of the race has gone by.
const FIRST := 12.0
const TRAVEL := 6.5
const FAR := 236.0
const NEAR := 140.0
const GROWN := 200.0
const SINKS_FROM := 153.0
const HALF_WIDTH := 62.0
const TAPER := 22.0
const HEIGHT := 3.4
## Seen from the side, from its back over the top to the foot of its front: how
## far behind the front, and how high.
const OUTLINE: Array[Vector2] = [Vector2(10, -0.6), Vector2(7, 0.06), Vector2(4.6, 0.28), Vector2(2.6, 0.62), Vector2(1.0, 0.93), Vector2(-0.4, 1.0), Vector2(-1.3, 0.9), Vector2(-1.5, 0.74), Vector2(-0.9, 0.6), Vector2(-0.35, 0.36), Vector2(-0.3, 0.14), Vector2(-0.9, -0.3)]
const PUSH := Vector3(0.0, 6.5, -16.0)
const WARNING := 4.0

@export var ground: BayGround
## Lamps that blink when one is on its way.
@export var lamps: Array[MeshInstance3D] = []

var _wave := MeshInstance3D.new()
var _spray: CPUParticles3D
var _roar := AudioStreamPlayer3D.new()
var _was_coming := false


## See Welder.
func loose_parts() -> Array[Node3D]:
	var parts: Array[Node3D] = [_wave]
	parts.append_array(lamps)
	return parts


func _ready() -> void:
	_wave.name = "Wave"
	_wave.mesh = _new_mesh()
	_wave.material_override = ShaderMaterial.new()
	_wave.material_override.shader = preload("res://tropics/wave.gdshader")
	_wave.material_override.set_shader_parameter("noise", preload("res://levels/noise.png"))
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wave.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_wave)
	_spray = $Spray
	_roar.stream = preload("res://sounds/splash.wav")
	_roar.volume_db = 8.0
	_roar.unit_size = 40.0
	_roar.max_distance = 260.0
	_roar.pitch_scale = 0.55
	add_child(_roar)


static func _new_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var steps := 34
	for i in steps + 1:
		var x := lerpf(-HALF_WIDTH, HALF_WIDTH, float(i) / steps)
		var tall := HEIGHT * smoothstep(0.0, 1.0, (HALF_WIDTH - absf(x)) / TAPER)
		for j in OUTLINE.size():
			# A little ragged, and further behind towards the ends.
			var back := 0.5 * sin(x * 0.21) + 0.3 * sin(x * 0.47 + 1.0) + 5.0 * (1.0 - smoothstep(0.0, 1.0, (HALF_WIDTH - absf(x)) / TAPER))
			tool.set_uv(Vector2(x, j / (OUTLINE.size() - 1.0)))
			tool.add_vertex(Vector3(x, OUTLINE[j].y * tall - 0.35, OUTLINE[j].x + back))
	var row := OUTLINE.size()
	for i in steps:
		for j in row - 1:
			var a := i * row + j
			for corner: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


## How long the last one has been on its way, below 0 before it sets off.
static func since(time: float) -> float:
	return fposmod(time - FIRST, PERIOD) if time >= FIRST else time - FIRST


## Where its front is.
static func front(time: float) -> float:
	return lerpf(FAR, NEAR, since(time) / TRAVEL)


## 0 when there is none, 1 when it is as tall as it gets.
static func size_at(time: float) -> float:
	var passed := since(time)
	if passed < 0.0 or passed > TRAVEL:
		return 0.0
	var z := front(time)
	return smoothstep(FAR, GROWN, z) * smoothstep(NEAR, SINKS_FROM, z)


func _process(_delta: float) -> void:
	var time := _time_drawn()
	var size := size_at(time)
	var z := front(time)
	_wave.visible = size > 0.01
	if _wave.visible:
		var level_there := maxf(0.0, ground.height(global_position.x, z - 0.6))
		_wave.position = Vector3(0.0, level_there, z - global_position.z)
		_wave.scale = Vector3(1.0, maxf(size, 0.02), 1.0)
		_spray.position = _wave.position + Vector3.UP * HEIGHT * size
	_spray.emitting = size > 0.5
	if _wave.visible and not _was_coming:
		_roar.play()
	_was_coming = _wave.visible
	_roar.position = Vector3(0.0, 1.0, z - global_position.z)
	var passed := since(time)
	var is_due := passed > PERIOD - WARNING or passed < 0.0 and passed > -WARNING or passed >= 0.0 and passed < TRAVEL * 0.8
	for lamp in lamps:
		lamp.visible = is_due and fposmod(time, 0.5) < 0.28


func _hurt() -> void:
	var size := size_at(_level.time)
	if size < 0.35:
		return
	var z := front(_level.time)
	for kart in _karts_to_hit():
		if _is_in(kart.global_position, z):
			_remember(kart)
			_level.items.happen(Items.Event.SPLASH, kart.global_position + Vector3.UP, get_tree().get_nodes_in_group("karts").find(kart))
			_level.items.shove(kart, PUSH * size - kart.linear_velocity * 0.45)
			if kart.driver:
				get_tree().call_group("feats", "credit", kart.driver, "waves")
	for dummy in _people_to_hit():
		if _is_in(dummy.torso.global_position, z):
			_remember(dummy)
			dummy.knock_out(PUSH * size * 1.1)
	for prop: RigidBody3D in get_tree().get_nodes_in_group("props"):
		if _is_in(prop.global_position, z):
			prop.sleeping = false
			prop.linear_velocity = PUSH * size


func _is_in(at: Vector3, z: float) -> bool:
	return absf(at.x - global_position.x) < HALF_WIDTH - TAPER * 0.4 and at.z > z - 2.0 and at.z < z + 5.0 and at.y < 5.5
