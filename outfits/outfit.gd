class_name Outfit
## Everything a dummy can wear, and how to put it on. What someone wears is one
## number, with 4 bits for each slot and then 2 for each kart upgrade.

enum Slot { HAT, HAIR, EYES, MOUTH, WHISKERS, JACKET }

const SLOT_NAMES: Array[String] = ["Hats", "Hair", "Eyes", "Mouths", "Whiskers", "Jackets"]
## Name of the file in this folder, and the price. Only add to the end of a row,
## or everybody's clothes change. At most 15 in each.
const THINGS := [
	[["cap", 60], ["party", 80], ["beanie", 100], ["cone", 120], ["chef", 150], ["cowboy", 200], ["pan", 200], ["top_hat", 250], ["viking", 300], ["santa", 300], ["duck", 400], ["halo", 600], ["crown", 1000]],
	[["bowl", 60], ["bun", 80], ["spikes", 100], ["ponytail", 120], ["pigtails", 120], ["mohawk", 180], ["mullet", 200], ["clown", 220], ["pompadour", 280], ["afro", 350]],
	[["sleepy", 50], ["angry", 80], ["buttons", 100], ["lashes", 120], ["googly", 150], ["crossed", 180], ["shades", 250], ["cyclops", 300], ["hearts", 350], ["monocle", 400], ["stars", 500]],
	[["smile", 40], ["frown", 40], ["gasp", 60], ["tongue", 100], ["buck", 120], ["lips", 150], ["grin", 180], ["fangs", 220], ["gum", 250], ["stitches", 250], ["gold", 700]],
	[["pencil", 60], ["goatee", 80], ["walrus", 120], ["handlebar", 180], ["beard", 250], ["wizard", 400]],
	[["hivis", 80], ["denim", 150], ["lab", 180], ["hawaiian", 220], ["puffer", 260], ["leather", 350], ["cape", 400], ["tuxedo", 600]],
]
const BITS := 4
const NOTHING := 0
## Bare eyes and mouths make way for these.
const HIDES := {Slot.EYES: ["EyeL", "EyeR"], Slot.MOUTH: ["Mouth"]}
const SLEEVES := {"ArmL": "arm", "ArmR": "arm", "ForearmL": "forearm", "ForearmR": "forearm"}
const FOLDER := "res://outfits/"
const NODE := "Worn%d"


## What is worn in a slot, counting from 1. 0 is nothing.
static func worn(look: int, slot: Slot) -> int:
	return look >> (slot * BITS) & 15


static func with(look: int, slot: Slot, thing: int) -> int:
	return look & ~(15 << (slot * BITS)) | thing << (slot * BITS)


static func thing_name(slot: Slot, thing: int) -> String:
	return THINGS[slot][thing - 1][0]


static func price(slot: Slot, thing: int) -> int:
	return THINGS[slot][thing - 1][1]


static func icon(slot: Slot, thing: int) -> Texture2D:
	return load("%sicons/%s.png" % [FOLDER, thing_name(slot, thing)])


## A few things picked at random, for those who can't shop.
static func random(chance: float, seed_number := randi()) -> int:
	var random_numbers := RandomNumberGenerator.new()
	random_numbers.seed = seed_number
	var look := 0
	for slot: Slot in Slot.values():
		# A big hat on big hair is too much.
		if slot == Slot.HAIR and worn(look, Slot.HAT):
			continue
		if random_numbers.randf() < chance:
			look = with(look, slot, random_numbers.randi_range(1, THINGS[slot].size()))
	return look


## Puts on whatever is in the look, and takes off everything else.
static func dress(dummy: Dummy, look: int) -> void:
	for slot: Slot in Slot.values():
		var thing := worn(look, slot)
		if thing > THINGS[slot].size():
			thing = NOTHING
		for bare: String in HIDES.get(slot, []):
			dummy.get_node("Parts/Head/" + bare).visible = thing == NOTHING
		var file := FOLDER + thing_name(slot, thing) if thing else ""
		if slot != Slot.JACKET:
			_put(dummy, "Head", slot, file)
			continue
		_put(dummy, "Torso", slot, file)
		for part: String in SLEEVES:
			var sleeve: String = "%s_%s" % [file, SLEEVES[part]]
			_put(dummy, part, slot, sleeve if file and ResourceLoader.exists(sleeve + ".res") else "")


static func _put(dummy: Dummy, part: String, slot: Slot, file: String) -> void:
	var place := dummy.get_node("Parts/" + part)
	var piece: MeshInstance3D = place.get_node_or_null(NODE % slot)
	if piece == null:
		if file == "":
			return
		piece = MeshInstance3D.new()
		piece.name = NODE % slot
		place.add_child(piece)
	piece.visible = file != ""
	piece.mesh = load(file + ".res") if file else null
