class_name Settings
## The player's settings, kept between games in user://settings.cfg.

const FILE := "user://settings.cfg"

static var mouse_speed := 1.0
static var flip_look := false
static var fullscreen := false


static func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	mouse_speed = clampf(float(file.get_value("look", "mouse_speed", 1.0)), 0.2, 3.0)
	flip_look = bool(file.get_value("look", "flip", false))
	fullscreen = bool(file.get_value("screen", "fullscreen", false))


static func save() -> void:
	var file := ConfigFile.new()
	file.set_value("look", "mouse_speed", mouse_speed)
	file.set_value("look", "flip", flip_look)
	file.set_value("screen", "fullscreen", fullscreen)
	file.save(FILE)


static func apply_screen() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
