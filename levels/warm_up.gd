class_name WarmUp
extends Node
## Draws everything that can pop up in a race once, behind the loading screen.
## Graphics cards prepare each new look the first time it is drawn, which would
## otherwise freeze the race for a moment.

signal done
## How far along it is, from 0 to 1.
signal moved(share: float)

## Draws the level by itself first, then a few more things at a time.
const FRAMES := 4
const AT_ONCE := 5
const AHEAD := 6.0
## The same thing is a new look under another kind of light, so everything is
## drawn with each mix of these.
const MIXES: Array = [[], ["lamp"], ["spot"], ["lamp", "spot"]]

var level: Level

var _things := Node3D.new()


func _ready() -> void:
	level.add_child(_things)
	_gather()
	var waiting := _things.get_children()
	var lights := {"lamp": OmniLight3D.new(), "spot": SpotLight3D.new()}
	for light: Light3D in lights.values():
		_things.add_child(light)
		light.position = Vector3(0, 1, AHEAD - 1.0)
	lights.lamp.omni_range = AHEAD * 3.0
	lights.spot.spot_range = AHEAD * 3.0
	lights.spot.spot_angle = 80.0
	var rounds := ceili(waiting.size() / float(AT_ONCE))
	var steps := FRAMES + rounds * MIXES.size()
	for i in FRAMES:
		_set_shown(waiting, [])
		await _draw((i + 1.0) / steps)
	# Only the level's lamps and spots, as those come and go with the place.
	var others: Array = level.find_children("*", "OmniLight3D", true, false) + level.find_children("*", "SpotLight3D", true, false)
	others = others.filter(func(light: Light3D) -> bool: return light.visible and light not in lights.values())
	for light: Light3D in others:
		light.hide()
	for i in MIXES.size():
		for kind: String in lights:
			lights[kind].visible = kind in MIXES[i]
		for j in rounds:
			_set_shown(waiting, waiting.slice(j * AT_ONCE, (j + 1) * AT_ONCE))
			await _draw((FRAMES + i * rounds + j + 1.0) / steps)
	for light: Light3D in others:
		light.show()
	_things.queue_free()
	done.emit()
	queue_free()


func _set_shown(things: Array, shown: Array) -> void:
	for thing: Node3D in things:
		thing.visible = thing in shown


func _draw(share: float) -> void:
	_hold_in_view()
	await RenderingServer.frame_post_draw
	moved.emit(share)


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
	for model in Item.MODELS + [Item.PUDDLE, preload("res://items/rope.tscn"), preload("res://items/glove_rope.tscn"), preload("res://items/glue_rope.tscn"), preload("res://levels/road_chicken.tscn")]:
		if model:
			_things.add_child(model.instantiate())
	var wheel := preload("res://karts/loose_wheel.tscn").instantiate()
	wheel.set_script(null)
	wheel.freeze = true
	_things.add_child(wheel)
	if level.has_node("Spray"):
		_things.add_child(level.get_node("Spray").duplicate(0))
	if level is WestTrack:
		for look: Node3D in level.get_node("Bridge").hidden_looks():
			_things.add_child(look)
	if level is GolfTrack:
		_things.add_child(BallRain.new_balls(1))
	# Clothes all share one material, and jackets another.
	var hat := MeshInstance3D.new()
	hat.mesh = load("res://outfits/%s.res" % Outfit.thing_name(Outfit.Slot.HAT, 1).to_snake_case())
	_things.add_child(hat)
	var jacket := hat.duplicate() as MeshInstance3D
	jacket.material_override = preload("res://outfits/jacket.tres")
	_things.add_child(jacket)
	var karts := get_tree().get_nodes_in_group("karts")
	if karts:
		_things.add_child(karts[0].get_node("Effects").duplicate(0))
		for stack in range(1, Kart.STACK_COLORS.size()):
			var halo: MeshInstance3D = karts[0].get_node("Halo").duplicate(0)
			halo.material_override = karts[0].glow_for(stack) if stack > 1 else null
			_things.add_child(halo)
	# Bodies and karts, which drive from one light into the next.
	for thing: Node3D in [level.player] + karts.slice(0, 1):
		for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			var copy := MeshInstance3D.new()
			copy.mesh = mesh.mesh
			copy.material_override = mesh.material_override
			for i in mesh.get_surface_override_material_count():
				copy.set_surface_override_material(i, mesh.get_surface_override_material(i))
			_things.add_child(copy)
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
