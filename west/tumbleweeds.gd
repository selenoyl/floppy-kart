extends MultiMeshInstance3D
## They blow across the desert and hop over the road. Only for show.

const SPAN := Vector2(620.0, 500.0)
const WIND := Vector2(6.5, 2.2)
const HOP := 1.3

@export var ground := -0.4
@export var radius := 0.75

var _time := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3(-320, -2, -280), Vector3(640, 12, 560))


func _process(delta: float) -> void:
	_time += delta
	for i in multimesh.instance_count:
		var pace := 0.75 + 0.5 * fposmod(i * 0.618, 1.0)
		var x := fposmod(i * 97.3 + _time * WIND.x * pace, SPAN.x) - SPAN.x / 2.0
		var z := fposmod(i * 61.7 + _time * WIND.y * pace + sin(_time * 0.3 + i) * 4.0, SPAN.y) - SPAN.y / 2.0
		var hop := absf(sin(_time * 1.9 * pace + i * 2.0))
		var turn := Basis(Vector3(WIND.y, 0, -WIND.x).normalized(), _time * WIND.x * pace / radius + i)
		multimesh.set_instance_transform(i, Transform3D(turn, Vector3(x, ground + radius + hop * HOP, z)))
