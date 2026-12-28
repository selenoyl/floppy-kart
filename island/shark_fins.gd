class_name SharkFins
extends Node3D
## Circles whoever has been swimming for too long, closer and closer.

const FAR := 6.0
const CLOSE := 1.2
const TURNS := 1.5

var battle: IslandBattle

var _fins := {}
var _swims_for := {}
var _mesh := PrismMesh.new()
var _paint := StandardMaterial3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mesh.size = Vector3(0.95, 0.75, 0.1)
	_mesh.left_to_right = 1.0
	_paint.albedo_color = Color(0.34, 0.4, 0.46)
	_paint.roughness = 0.5


## Every PC works out by itself who is in the water, and for how long.
func _process(delta: float) -> void:
	for there in battle.game.players:
		var dummy := there.dummy
		if not is_instance_valid(dummy):
			continue
		var at := dummy.torso.global_position
		var is_in := there.back_in < 0.0 and dummy.kart == null and at.y < 0.5 and IslandGround.height(at.x, at.z) < -1.2
		_swims_for[dummy] = _swims_for.get(dummy, 0.0) + delta if is_in else 0.0
		var left := inverse_lerp(IslandBattle.LOST_AFTER, IslandBattle.FIN_AFTER, _swims_for[dummy])
		if not is_in or left > 1.0:
			if dummy in _fins:
				_fins[dummy].queue_free()
				_fins.erase(dummy)
			continue
		if dummy not in _fins:
			var fin := MeshInstance3D.new()
			fin.mesh = _mesh
			fin.material_override = _paint
			add_child(fin)
			_fins[dummy] = fin
		var turn: float = _swims_for[dummy] * TURNS
		var reach := lerpf(CLOSE, FAR, clampf(left, 0.0, 1.0))
		_fins[dummy].global_transform = Transform3D(Basis(Vector3.UP, -turn - PI / 2.0), Vector3(at.x + cos(turn) * reach, 0.12 + 0.05 * sin(turn * 3.0), at.z + sin(turn) * reach))
	for dummy: Variant in _fins.keys():
		if not is_instance_valid(dummy):
			_fins[dummy].queue_free()
			_fins.erase(dummy)
