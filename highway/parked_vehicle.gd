class_name ParkedVehicle
extends StaticBody3D
## One of the cars or trucks from the traffic, having a rest.

@export var kind := HighwayTraffic.Kind.SEDAN
@export var paint := Color(0.5, 0.1, 0.08)
@export var words_row := 0
@export var words: Texture2D

static var _material: ShaderMaterial


func _ready() -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://highway/paint.gdshader")
		_material.set_shader_parameter("words", words)
	var size := HighwayTraffic.SIZES[kind]
	match kind:
		HighwayTraffic.Kind.SEMI:
			_add(VehicleShapes.cab(), HighwayTraffic.CAB_AT)
			_add(VehicleShapes.box_trailer(), HighwayTraffic.TRAILER_AT)
		HighwayTraffic.Kind.TANKER:
			_add(VehicleShapes.cab(), HighwayTraffic.CAB_AT)
			_add(VehicleShapes.tank_trailer(), HighwayTraffic.TRAILER_AT)
		HighwayTraffic.Kind.HATCH:
			_add(VehicleShapes.hatch(), 0.0)
		HighwayTraffic.Kind.PICKUP:
			_add(VehicleShapes.pickup(), 0.0)
		HighwayTraffic.Kind.VAN:
			_add(VehicleShapes.van(), 0.0)
		HighwayTraffic.Kind.BUS:
			_add(VehicleShapes.bus(), 0.0)
		_:
			_add(VehicleShapes.sedan(), 0.0)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(size.y * 2.0, size.z, size.x * 2.0)
	shape.position.y = size.z / 2.0
	add_child(shape)


func _add(mesh: Mesh, back: float) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	# White. Without them, corners lose their own colors.
	node.multimesh.use_colors = true
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = 1
	node.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	node.multimesh.set_instance_color(0, Color.WHITE)
	node.multimesh.set_instance_custom_data(0, Color(paint, words_row))
	node.material_override = _material
	node.position.z = back
	add_child(node)
