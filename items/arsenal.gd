class_name Arsenal
## What people bought at the armory in the Break Room for the battles: better
## guns, more in their pockets, armor, and two more classes. All of it is packed in one
## number, which everyone sends to the host along with the class they chose.

## The classes, and what each takes along. The last two are for sale, and so are
## the mines.
const ROLE_NAMES: Array[String] = ["Rifleman", "Heavy", "Scout", "Ace", "Breacher"]
const ROLES: Array = [
	[Item.Kind.RIFLE, Item.Kind.GRENADE, Item.Kind.MINE], [Item.Kind.MACHINE_GUN, Item.Kind.BAZOOKA, Item.Kind.MINE], [Item.Kind.SNIPER, Item.Kind.DYNAMITE, Item.Kind.MINE],
	[Item.Kind.TENNIS, Item.Kind.BAZOOKA, Item.Kind.MINE], [Item.Kind.BLUNDERBUSS, Item.Kind.GRENADE, Item.Kind.MINE],
]

enum Track { MAGAZINE, LOADING, POWER }

## What fits in a magazine, how fast a new one goes in, and how hard it hits.
const TRACK_NAMES: Array[String] = ["Magazine", "Reload", "Power"]
const TRACK_DOES: Array[String] = ["Shots in each", "Seconds to reload", "Damage"]
const TRACK_PRICES := [[150, 400, 900], [150, 400, 900], [250, 600, 1200]]
const MOST := 3
## What each level adds, as a share of what the gun had.
const HOLDS_MORE := 0.2
const LOADS_FASTER := 0.13
const HITS_HARDER := 0.06
## Two hits with a sniper rifle are enough as it is, so for that one the bolt
## gets faster instead.
const BOLT := ["Bolt", "Seconds between shots"]
const BOLT_FASTER := 0.12

const GUNS: Array[Item.Kind] = [Item.Kind.RIFLE, Item.Kind.MACHINE_GUN, Item.Kind.SNIPER, Item.Kind.BLUNDERBUSS, Item.Kind.TENNIS]
const EXTRAS: Array[Item.Kind] = [Item.Kind.GRENADE, Item.Kind.BAZOOKA, Item.Kind.DYNAMITE, Item.Kind.MINE]
const EXTRA_DOES: Array[String] = ["To carry", "To carry", "To carry", "To carry"]
const EXTRA_PRICES := [[200, 450, 900], [250, 600, 1200], [200, 450, 900], [500, 600, 900]]
## They come back sooner as well.
const COMES_SOONER := 0.12
## Nobody has these until they buy them.
const LOCKED: Array[Item.Kind] = [Item.Kind.MINE]

const CLASS_PRICES: Array[int] = [0, 0, 0, 1000, 1500]
const FIRST_SOLD := 3

const BITS_A_GUN := 6
const EXTRAS_FROM := 30
const CLASSES_FROM := 38
const ARMOR_FROM := 40
const ALL := (1 << 42) - 1

## Plates against small arms. They do nothing for a head, or against snipers and
## anything bigger.
const ARMOR_PRICES: Array[int] = [300, 700, 1400]
const SOFTENS := 0.08

## What the bunker at Fort Scrap sells for scrap, until that match is over. It
## comes on top of everything else in the kit. Mines are kept where the others
## are, and the sentries belong to everybody.
enum Perk { AMMO, TRACERS, BOOM, ROCKETS, MINES, SENTRIES }
const PERKS_FROM := 42
const PERK_HOLDS := 0.25
const TRACERS_HIT := 0.15
const BIGGER_BOOM := 0.25
const ROCKETS_MORE := 2


static func _shift(kind: Item.Kind, track: Track) -> int:
	if kind in GUNS:
		return GUNS.find(kind) * BITS_A_GUN + track * 2
	return EXTRAS_FROM + EXTRAS.find(kind) * 2


## Of the things without tracks there is only one level.
static func level(kit: int, kind: Item.Kind, track := Track.MAGAZINE) -> int:
	return kit >> _shift(kind, track) & 3 if kind in GUNS or kind in EXTRAS else 0


static func with(kit: int, kind: Item.Kind, track: Track, new_level: int) -> int:
	var shift := _shift(kind, track)
	return kit & ~(3 << shift) | clampi(new_level, 0, MOST) << shift


static func price(kind: Item.Kind, track: Track, next_level: int) -> int:
	return (TRACK_PRICES[track] if kind in GUNS else EXTRA_PRICES[EXTRAS.find(kind)])[next_level - 1]


static func has_class(kit: int, role: int) -> bool:
	return role >= 0 and role < CLASS_PRICES.size() and (role < FIRST_SOLD or kit >> (CLASSES_FROM + role - FIRST_SOLD) & 1)


static func with_class(kit: int, role: int) -> int:
	return kit | 1 << (CLASSES_FROM + role - FIRST_SOLD)


static func armor(kit: int) -> int:
	return kit >> ARMOR_FROM & 3


static func with_armor(kit: int, new_level: int) -> int:
	return kit & ~(3 << ARMOR_FROM) | clampi(new_level, 0, MOST) << ARMOR_FROM


static func perk(kit: int, which: Perk) -> int:
	return level(kit, Item.Kind.MINE) if which == Perk.MINES else kit >> (PERKS_FROM + which * 2) & 3


static func with_perk(kit: int, which: Perk, new_level: int) -> int:
	if which == Perk.MINES:
		return with(kit, Item.Kind.MINE, Track.MAGAZINE, new_level)
	var shift := PERKS_FROM + which * 2
	return kit & ~(3 << shift) | clampi(new_level, 0, MOST) << shift


## How much of a small hit gets through.
static func gets_through(kit: int) -> float:
	return 1.0 - SOFTENS * armor(kit)


## What that class takes along.
static func things(role: int, kit: int) -> Array:
	var found: Array = ROLES[role].filter(func(kind: Item.Kind) -> bool: return kind not in LOCKED or level(kit, kind) > 0)
	if perk(kit, Perk.ROCKETS) and Item.Kind.BAZOOKA not in found:
		found.append(Item.Kind.BAZOOKA)
	return found


## Shots in one magazine.
static func magazine(kind: Item.Kind, kit: int) -> int:
	var most: int = Weapon.MAGAZINE.get(kind, 0)
	return ceili(most * (1.0 + HOLDS_MORE * level(kit, kind, Track.MAGAZINE) + PERK_HOLDS * perk(kit, Perk.AMMO)) - 0.01) if kind in GUNS else most


## And all together.
static func pouch(kind: Item.Kind, kit: int) -> int:
	var most: int = Weapon.POUCH.get(kind, 0)
	if kind in GUNS:
		return most / maxi(Weapon.MAGAZINE[kind], 1) * magazine(kind, kit)
	if kind in LOCKED:
		return level(kit, kind)
	return most + level(kit, kind) + (ROCKETS_MORE * perk(kit, Perk.ROCKETS) if kind == Item.Kind.BAZOOKA else perk(kit, Perk.AMMO))


static func loading_seconds(kind: Item.Kind, kit: int) -> float:
	return Weapon.MAGAZINE_SECONDS[kind] * (1.0 - LOADS_FASTER * level(kit, kind, Track.LOADING) if kind in GUNS else 1.0)


static func comes_back(kind: Item.Kind, kit: int) -> float:
	return Weapon.COMES_BACK[kind] * (1.0 - COMES_SOONER * level(kit, kind)) * (1.0 - COMES_SOONER * perk(kit, Perk.ROCKETS) if kind == Item.Kind.BAZOOKA else 1.0)


## How much harder one hits with it.
static func power(kind: Item.Kind, kit: int) -> float:
	if kind == Item.Kind.BAZOOKA:
		return 1.0 + BIGGER_BOOM * perk(kit, Perk.BOOM)
	if kind not in GUNS:
		return 1.0
	return (1.0 + (HITS_HARDER * level(kit, kind, Track.POWER) if kind != Item.Kind.SNIPER else 0.0)) * (1.0 + TRACERS_HIT * perk(kit, Perk.TRACERS))


## Seconds between two shots.
static func between(kind: Item.Kind, kit: int) -> float:
	return Weapon.RELOAD[kind] * (1.0 - BOLT_FASTER * level(kit, kind, Track.POWER) if kind == Item.Kind.SNIPER else 1.0)


static func track_name(kind: Item.Kind, track: Track) -> String:
	return BOLT[0] if kind == Item.Kind.SNIPER and track == Track.POWER else TRACK_NAMES[track]


static func track_does(kind: Item.Kind, track: Track) -> String:
	return BOLT[1] if kind == Item.Kind.SNIPER and track == Track.POWER else TRACK_DOES[track]


## A gun with nothing left to buy for it is golden.
static func is_golden(kind: Item.Kind, kit: int) -> bool:
	return kind in GUNS and Track.values().all(func(track: Track) -> bool: return level(kit, kind, track) == MOST)


## Only what others need to know: the levels of the gun of that class.
static func gun_levels(role: int, kit: int) -> int:
	return kit >> (GUNS.find(ROLES[role][0]) * BITS_A_GUN) & (1 << BITS_A_GUN) - 1


static func from_gun_levels(role: int, levels: int) -> int:
	return levels << (GUNS.find(ROLES[role][0]) * BITS_A_GUN)
