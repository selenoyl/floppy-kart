class_name CardLooks
## Cards, coins and labels on the card tables.

const CARD := Vector2(0.17, 0.238)
const CARD_CELL := Vector2(1.0 / 13.0, 1.0 / 5.0)
const BACK := 52


static func new_coin() -> CylinderMesh:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.76, 0.2)
	gold.metallic = 0.5
	gold.roughness = 0.35
	var coin := CylinderMesh.new()
	coin.top_radius = 0.06
	coin.bottom_radius = 0.06
	coin.height = 1.0
	coin.radial_segments = 14
	coin.rings = 1
	coin.material = gold
	return coin


static func new_card(table: Node3D, at: Transform3D) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = CARD
	var face := StandardMaterial3D.new()
	face.albedo_texture = preload("res://poker/cards.png")
	face.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face.uv1_scale = Vector3(CARD_CELL.x, CARD_CELL.y, 1.0)
	# Any whiter and they glow.
	face.albedo_color = Color(0.56, 0.56, 0.55)
	face.roughness = 0.8
	sheet.material = face
	card.mesh = sheet
	card.transform = at
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.hide()
	table.add_child(card)
	return card


static func new_stack(table: Node3D, coin: Mesh, at: Vector3) -> MeshInstance3D:
	var stack := MeshInstance3D.new()
	stack.mesh = coin
	stack.position = at
	stack.hide()
	table.add_child(stack)
	return stack


static func new_label(table: Node3D, at: Vector3, size: int) -> Label3D:
	var label := Label3D.new()
	label.font = preload("res://menu/fonts/lilita_one.woff2")
	label.font_size = size
	label.outline_size = 10
	label.outline_modulate = Color(0.04, 0.045, 0.06, 0.9)
	label.pixel_size = 0.00125
	label.fixed_size = true
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	table.add_child(label)
	return label


static func cell_of(card: int) -> Vector2:
	return Vector2(card >> 2, card & 3)


static func turn_up(card: MeshInstance3D, what: Variant) -> void:
	card.visible = what != null
	if card.visible:
		var cell := cell_of(what)
		if what == BACK:
			cell = Vector2(0, 4)
		card.mesh.material.uv1_offset = Vector3(cell.x * CARD_CELL.x, cell.y * CARD_CELL.y, 0.0)


static func pile(stack: MeshInstance3D, table_top: float, coins: int) -> void:
	stack.visible = coins > 0
	if coins > 0:
		var high := 0.02 + 0.022 * sqrt(coins)
		stack.scale.y = high
		stack.position.y = table_top + high / 2.0
