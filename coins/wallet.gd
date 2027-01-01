class_name Wallet
## The player's coins and what they bought, kept in user://wallet.cfg.

const FILE := "user://wallet.cfg"

static var coins := 0
## Names of the clothes bought so far.
static var owned := {}
## What is worn, and the kart upgrades. See Outfit and Upgrades.
static var look := 0
## Guns and classes for the battles. See Arsenal.
static var kit := 0

static var _is_changed := false


static func load_saved() -> void:
	var file := ConfigFile.new()
	if not Settings.keeps_changes or file.load(FILE) != OK:
		return
	coins = maxi(int(file.get_value("wallet", "coins", 0)), 0)
	look = int(file.get_value("wallet", "look", 0))
	kit = int(file.get_value("wallet", "kit", 0)) & Arsenal.ALL
	owned.clear()
	for thing: String in file.get_value("wallet", "owned", []):
		owned[thing] = true
	_is_changed = false
	_take_back()


## Pays back what is no longer for sale.
static func _take_back() -> void:
	for slot: Outfit.Slot in Outfit.Slot.values():
		for thing in range(1, Outfit.THINGS[slot].size() + 1):
			var thing_name := Outfit.thing_name(slot, thing)
			if thing_name not in Outfit.GONE or thing_name not in owned:
				continue
			owned.erase(thing_name)
			if Outfit.worn(look, slot) == thing:
				look = Outfit.with(look, slot, Outfit.NOTHING)
			add(Outfit.price(slot, thing))
	save()


static func save() -> void:
	if not _is_changed or not Settings.keeps_changes:
		return
	var file := ConfigFile.new()
	file.set_value("wallet", "coins", coins)
	file.set_value("wallet", "look", look)
	file.set_value("wallet", "kit", kit)
	file.set_value("wallet", "owned", owned.keys())
	if Watchdog.save(file, FILE) == OK:
		_is_changed = false


## Takes coins away if there are fewer than 0.
static func add(amount: int) -> void:
	coins = maxi(coins + amount, 0)
	_is_changed = true


static func spend(amount: int) -> bool:
	if amount > coins:
		return false
	add(-amount)
	return true


static func equip(new_kit: int) -> void:
	kit = new_kit
	_is_changed = true


static func wear(new_look: int) -> void:
	look = new_look
	_is_changed = true
