class_name Trophies
## The cups this player has won, kept in user://trophies.cfg.

const FILE := "user://trophies.cfg"

static var won := 0


static func load_saved() -> void:
	var file := ConfigFile.new()
	if Settings.keeps_changes and file.load(FILE) == OK:
		won = maxi(int(file.get_value("trophies", "won", 0)), 0)


static func win() -> void:
	won += 1
	if not Settings.keeps_changes:
		return
	var file := ConfigFile.new()
	file.set_value("trophies", "won", won)
	file.save(FILE)
