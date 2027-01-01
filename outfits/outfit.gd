class_name Outfit
## Everything a dummy can wear, and how to put it on. What someone wears is one
## number, with 4 bits for each slot, 2 for each kart upgrade and then 13 for each
## color.

enum Slot { HAT, HAIR, EYES, MOUTH, WHISKERS, JACKET }
enum Dye { BODY, HAIR }

const SLOT_NAMES: Array[String] = ["Hats", "Hair", "Eyes", "Mouths", "Whiskers", "Jackets"]
## Name of the file in this folder, and the price. Only add to the end of a row,
## or everybody's clothes change. At most 15 in each.
const THINGS := [
	[["cap", 60], ["party", 80], ["beanie", 100], ["cone", 120], ["chef", 150], ["cowboy", 200], ["pan", 200], ["top_hat", 250], ["viking", 300], ["santa", 300], ["duck", 400], ["halo", 600], ["crown", 1000], ["steel_helmet", 250]],
	[["bowl", 60], ["bun", 80], ["spikes", 100], ["ponytail", 120], ["pigtails", 120], ["mohawk", 180], ["mullet", 200], ["clown", 220], ["pompadour", 280], ["afro", 350]],
	[["sleepy", 50], ["angry", 80], ["buttons", 100], ["lashes", 120], ["googly", 150], ["crossed", 180], ["shades", 250], ["cyclops", 300], ["hearts", 350], ["monocle", 400], ["stars", 500]],
	[["smile", 40], ["frown", 40], ["gasp", 60], ["tongue", 100], ["buck", 120], ["lips", 150], ["grin", 180], ["fangs", 220], ["gum", 250], ["stitches", 250], ["gold", 700]],
	[["pencil", 60], ["goatee", 80], ["walrus", 120], ["handlebar", 180], ["beard", 250], ["wizard", 400]],
	[["hivis", 80], ["denim", 150], ["lab", 180], ["hawaiian", 220], ["puffer", 260], ["leather", 350], ["cape", 400], ["tuxedo", 600]],
]
## No longer for sale. Whoever has one gets the money back.
const GONE: Array[String] = ["halo"]
## Hair that would stick right through a hat is tucked away under it.
const TUCKED := {"steel_helmet": ["bun", "spikes", "mohawk", "pompadour", "afro"]}
const DYE_NAMES: Array[String] = ["Body", "Hair"]
const DYES_FROM_BIT := 32
const DYE_BITS := 13
const BITS := 4
const NOTHING := 0
## Bare eyes and mouths make way for these.
const HIDES := {Slot.EYES: ["EyeL", "EyeR"], Slot.MOUTH: ["Mouth"]}
const SLEEVES := {"ArmL": "arm", "ArmR": "arm", "ForearmL": "forearm", "ForearmR": "forearm"}
const FOLDER := "res://outfits/"


## What is worn in a slot, counting from 1. 0 is nothing.
static func worn(look: int, slot: Slot) -> int:
	return look >> (slot * BITS) & 15


static func with(look: int, slot: Slot, thing: int) -> int:
	return look & ~(15 << (slot * BITS)) | thing << (slot * BITS)


## What can be bought in a slot, by number.
static func for_sale(slot: Slot) -> Array:
	return range(1, THINGS[slot].size() + 1).filter(func(thing: int) -> bool: return thing_name(slot, thing) not in GONE)


## The color picked for the body or the hair, or the one given if none was.
static func dyed(look: int, dye: Dye, otherwise: Color) -> Color:
	var number := look >> (DYES_FROM_BIT + dye * DYE_BITS) & 8191
	if number == 0:
		return otherwise
	number -= 1
	return Color((number >> 8 & 15) / 15.0, (number >> 4 & 15) / 15.0, (number & 15) / 15.0)


## With alpha 0, it goes back to normal.
static func with_dye(look: int, dye: Dye, color: Color) -> int:
	var shift := DYES_FROM_BIT + dye * DYE_BITS
	var number := (roundi(color.r * 15.0) << 8 | roundi(color.g * 15.0) << 4 | roundi(color.b * 15.0)) + 1 if color.a > 0.0 else 0
	return look & ~(8191 << shift) | number << shift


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
			look = with(look, slot, for_sale(slot)[random_numbers.randi_range(0, for_sale(slot).size() - 1)])
	return look


static func _is_tucked(look: int, hair: int) -> bool:
	var hat := worn(look, Slot.HAT)
	return hat > NOTHING and hat <= THINGS[Slot.HAT].size() and thing_name(Slot.HAIR, hair) in TUCKED.get(thing_name(Slot.HAT, hat), [])


## What is worn on each part of the body, as pairs of the slot and the mesh's
## file. See DummySkin.
static func clothes(look: int) -> Dictionary:
	var parts := {}
	for slot: Slot in Slot.values():
		var thing := worn(look, slot)
		if thing == NOTHING or thing > THINGS[slot].size() or thing_name(slot, thing) in GONE or slot == Slot.HAIR and _is_tucked(look, thing):
			continue
		var file := FOLDER + thing_name(slot, thing)
		parts.get_or_add("Torso" if slot == Slot.JACKET else "Head", []).append([slot, file + ".res"])
		if slot == Slot.JACKET:
			for part: String in SLEEVES:
				var sleeve: String = "%s_%s.res" % [file, SLEEVES[part]]
				if ResourceLoader.exists(sleeve):
					parts.get_or_add(part, []).append([slot, sleeve])
	return parts
