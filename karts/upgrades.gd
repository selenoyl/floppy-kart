class_name Upgrades
## Things bolted onto whatever kart a dummy drives. They share the number that
## says what the dummy wears, so everyone in the race knows about them.

enum Kind { ENGINE, TYRES, BOOST, BUMPER }

const NAMES: Array[String] = ["Engine", "Tyres", "Boosters", "Bumpers"]
const DOES: Array[String] = ["Faster", "Grips and turns better", "Boosts last longer", "Wheels stay on longer"]
## The price of each level.
const PRICES: Array[int] = [150, 400, 900]
const MOST := 3
const FROM_BIT := 24
## What each level adds, as a share of what the kart had.
const TOP_SPEED := 0.025
const ACCELERATION := 0.07
const TURNING := 0.04
const GRIP := 0.06
const BOOST_TIME := 0.12
const TOUGHNESS := 0.2


static func level(look: int, kind: Kind) -> int:
	return look >> (FROM_BIT + kind * 2) & 3


static func with(look: int, kind: Kind, new_level: int) -> int:
	var shift := FROM_BIT + kind * 2
	return look & ~(3 << shift) | new_level << shift
