class_name TrophyShelf
extends Node3D
## On the wall of the Break Room, with every Grand Prix trophy this player won.
## Everyone sees their own.

const MOST := 8
const WIDTH := 2.6
const SCALE := 0.52


func _ready() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.19, 0.1)
	_add_box(Vector3(WIDTH, 0.06, 0.34), Vector3(0, 0, 0.17), wood)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(0.06, 0.2, 0.24), Vector3(side * (WIDTH / 2.0 - 0.3), -0.13, 0.12), wood)
	var shown := mini(Trophies.won, MOST)
	for i in shown:
		var trophy := Trophy.new()
		trophy.scale = Vector3.ONE * SCALE
		trophy.position = Vector3((i - (shown - 1) / 2.0) * (WIDTH - 0.3) / MOST, 0.03, 0.18)
		add_child(trophy)
	var plate := Label3D.new()
	plate.text = "GRAND PRIX" + ("  x%d" % Trophies.won if Trophies.won > MOST else "")
	plate.font = preload("res://menu/fonts/lilita_one.woff2")
	plate.font_size = 48
	plate.pixel_size = 0.0022
	plate.modulate = Trophy.GOLD
	plate.outline_size = 0
	plate.position = Vector3(0, -0.1, 0.02)
	add_child(plate)


func _add_box(size: Vector3, at: Vector3, material: Material) -> void:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	(box.mesh as BoxMesh).size = size
	box.material_override = material
	box.position = at
	add_child(box)
