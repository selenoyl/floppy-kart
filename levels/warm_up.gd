class_name WarmUp
extends CanvasLayer
## Draws everything that can pop up in a race once, behind a loading screen.
## Graphics cards prepare each new look the first time it is drawn, which would
## otherwise freeze the race for a moment.

signal done

const FRAMES := 6
const AHEAD := 6.0

var level: Level

var _things := Node3D.new()


func _ready() -> void:
	layer = 100
	var cover := ColorRect.new()
	cover.color = Color(0.07, 0.08, 0.1)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	var label := Label.new()
	label.text = "Loading"
	label.add_theme_font_override("font", preload("res://menu/fonts/lilita_one.woff2"))
	label.add_theme_font_size_override("font_size", 42)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cover.add_child(label)
	level.add_child(_things)
	_gather()
	for i in FRAMES:
		_hold_in_view()
		await RenderingServer.frame_post_draw
	_things.queue_free()
	done.emit()
	queue_free()


func _hold_in_view() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		_things.global_transform = camera.global_transform.translated_local(Vector3.FORWARD * AHEAD)


func _gather() -> void:
	var effect := preload("res://items/effect.tscn").instantiate()
	effect.set_script(null)
	_things.add_child(effect)
	var stars := Dizzy.new_stars()
	for star in stars:
		_things.add_child(star)
	for model in Item.MODELS + [Item.PUDDLE, preload("res://items/rope.tscn"), preload("res://items/glove_rope.tscn")]:
		if model:
			_things.add_child(model.instantiate())
	var wheel := preload("res://karts/loose_wheel.tscn").instantiate()
	wheel.set_script(null)
	wheel.freeze = true
	_things.add_child(wheel)
	# Clothes all share one material.
	var hat := MeshInstance3D.new()
	hat.mesh = load("res://outfits/%s.res" % Outfit.thing_name(Outfit.Slot.HAT, 1).to_snake_case())
	_things.add_child(hat)
	var karts := get_tree().get_nodes_in_group("karts")
	if karts:
		_things.add_child(karts[0].get_node("Effects").duplicate(0))
		for stack in range(1, Kart.STACK_COLORS.size()):
			var halo: MeshInstance3D = karts[0].get_node("Halo").duplicate(0)
			halo.material_override = karts[0].glow_for(stack) if stack > 1 else null
			_things.add_child(halo)
	# What people hold, blow and wear on their faces.
	var worn: Node = level.player.get_node("Parts/Torso/ItemView").duplicate(0)
	_things.add_child(worn)
	for node: Node3D in worn.find_children("*", "Node3D", true, false):
		node.top_level = false
	for node: Node3D in _things.find_children("*", "Node3D", true, false):
		node.show()
		if node is CPUParticles3D:
			node.emitting = true
			if node.name == "Stars":
				node.mesh = StarMesh.small()
