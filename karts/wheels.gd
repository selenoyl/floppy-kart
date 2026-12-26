class_name Wheels
## Sets of wheels for whatever kart a dummy drives, just for looks. Big ones do
## lift the kart. They share the number that says what the dummy wears.

const ORDINARY := 0
const ORDINARY_RADIUS := 0.28
const ORDINARY_WIDTH := 0.2
## Name of the file in karts/wheels, price, radius and width. Only add to the
## end, or everybody's wheels change. At most 15.
const SETS := [
	["casters", 80, 0.19, 0.12], ["whitewalls", 120, 0.28, 0.2], ["donuts", 200, 0.31, 0.2], ["wagon", 240, 0.38, 0.1],
	["pizzas", 280, 0.34, 0.1], ["records", 300, 0.32, 0.06], ["melons", 320, 0.3, 0.2], ["beach_balls", 350, 0.33, 0.5],
	["cheese", 380, 0.3, 0.22], ["cogs", 450, 0.33, 0.16], ["monsters", 700, 0.46, 0.3], ["gold", 1200, 0.32, 0.18],
]
const FROM_BIT := 58
## Other things have some of the same names.
const OWNED := "wheels_%s"
## Of the AI racers, this share has something special.
const CHANCE := 0.5


static func on(look: int) -> int:
	var which := look >> FROM_BIT & 15
	return which if which <= SETS.size() else ORDINARY


static func with(look: int, which: int) -> int:
	return look & ~(15 << FROM_BIT) | which << FROM_BIT


static func random() -> int:
	return randi_range(1, SETS.size()) if randf() < CHANCE else ORDINARY


static func radius(which: int) -> float:
	return SETS[which - 1][2] if which else ORDINARY_RADIUS


static func width(which: int) -> float:
	return SETS[which - 1][3] if which else ORDINARY_WIDTH


static func price(which: int) -> int:
	return SETS[which - 1][1]


static func owned_name(which: int) -> String:
	return OWNED % SETS[which - 1][0]


static func is_owned_name(thing: String) -> bool:
	return thing.begins_with(OWNED.trim_suffix("%s"))


static func mesh(which: int) -> Mesh:
	return load("res://karts/wheels/%s.res" % SETS[which - 1][0])


static func icon(which: int) -> Texture2D:
	return load("res://karts/wheels/%s.png" % SETS[which - 1][0])


static var _ordinary: Mesh


## Changes the Tire and the Hub in this for another set. The ordinary ones are
## shown as one mesh too, because there are four on every kart.
static func put_on(wheel: Node3D, which: int) -> void:
	var tire: MeshInstance3D = wheel.get_node("Tire")
	var hub: MeshInstance3D = wheel.get_node("Hub")
	tire.hide()
	hub.hide()
	if _ordinary == null:
		_ordinary = Welder.merge([tire, hub])
	var special: MeshInstance3D = wheel.get_node_or_null("Special")
	if special == null:
		special = MeshInstance3D.new()
		special.name = "Special"
		wheel.add_child(special)
	special.mesh = mesh(which) if which else _ordinary
