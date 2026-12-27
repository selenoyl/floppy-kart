class_name Settings
## The player's settings, kept between games in user://settings.cfg.

const FILE := "user://settings.cfg"
## Read by Godot itself before anything else, see project_settings_override.
const DRIVER_FILE := "user://graphics.cfg"
const OLD_SHADERS := "user://shader_cache"
const MUSIC_BUS := &"Music"
const VOICE_BUS := &"Voices"
const MOST_ROBOTS := 19
const USUAL_ROBOTS := 7
const MOST_LAPS := 9
const USUAL_LAPS := 2
const LONGEST_NAME := 14

## What others see. Empty for plain "Player 2".
static var username := ""
static var mouse_speed := 1.0
## 0 is silent and 1 is full.
static var volume := 0.8
static var music := 0.5
## How loud the other players are.
static var voices := 1.0
static var voice_mode := VoiceChat.Mode.HOLD
## Its name, or "Default" for whichever one Windows uses.
static var microphone := "Default"
static var flip_look := false
static var rumbles := true
static var fullscreen := false
static var graphics := Graphics.Choice.AUTO
static var shows_fps := false
## The slightest bit, while the view turns.
static var motion_blur := true
## Windows only: draws with Direct3D instead of OpenGL, from the next start on.
## Some graphics cards freeze or crash with one but not the other.
static var direct3d := false
## How many AI racers join in.
static var robots := USUAL_ROBOTS
static var laps := USUAL_LAPS
## The house rule of the first race, as HouseRule.choices() gives them. Not kept.
static var first_rule := 0
## Whether maps can come with a house rule.
static var house_rules := true
## Which scene was behind the start menu last.
static var last_scene := -1
## Off in tests, so that they never change the player's own settings.
static var keeps_changes := true


static func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	username = clean_name(str(file.get_value("player", "name", "")))
	mouse_speed = clampf(float(file.get_value("look", "mouse_speed", 1.0)), 0.2, 3.0)
	flip_look = bool(file.get_value("look", "flip", false))
	rumbles = bool(file.get_value("look", "rumble", true))
	volume = clampf(float(file.get_value("sound", "volume", 0.8)), 0.0, 1.0)
	music = clampf(float(file.get_value("sound", "music", 0.5)), 0.0, 1.0)
	voices = clampf(float(file.get_value("voice", "volume", 1.0)), 0.0, 1.0)
	voice_mode = clampi(int(file.get_value("voice", "mode", VoiceChat.Mode.HOLD)), 0, VoiceChat.Mode.size() - 1) as VoiceChat.Mode
	microphone = str(file.get_value("voice", "microphone", "Default"))
	fullscreen = bool(file.get_value("screen", "fullscreen", false))
	graphics = clampi(int(file.get_value("screen", "graphics", Graphics.Choice.LOW if file.get_value("screen", "low_detail", false) else Graphics.Choice.AUTO)), 0, Graphics.Choice.size() - 1) as Graphics.Choice
	Graphics.auto_step = clampi(int(file.get_value("screen", "auto_step", -1)), -1, Graphics.HIGH)
	Graphics.auto_floor = clampi(int(file.get_value("screen", "auto_floor", Graphics.LOWEST)), Graphics.LOWEST, Graphics.HIGH)
	shows_fps = bool(file.get_value("screen", "fps", false))
	motion_blur = bool(file.get_value("screen", "motion_blur", true))
	direct3d = bool(file.get_value("screen", "direct3d", false))
	robots = clampi(int(file.get_value("race", "robots", USUAL_ROBOTS)), 0, MOST_ROBOTS)
	last_scene = int(file.get_value("menu", "scene", -1))
	house_rules = bool(file.get_value("race", "house_rules", true))
	laps = clampi(int(file.get_value("race", "laps", USUAL_LAPS)), 1, MOST_LAPS)


static func save() -> void:
	if not keeps_changes:
		return
	var file := ConfigFile.new()
	file.set_value("player", "name", username)
	file.set_value("look", "mouse_speed", mouse_speed)
	file.set_value("look", "flip", flip_look)
	file.set_value("look", "rumble", rumbles)
	file.set_value("sound", "volume", volume)
	file.set_value("sound", "music", music)
	file.set_value("voice", "volume", voices)
	file.set_value("voice", "mode", voice_mode)
	file.set_value("voice", "microphone", microphone)
	file.set_value("screen", "fullscreen", fullscreen)
	file.set_value("screen", "graphics", graphics)
	file.set_value("screen", "auto_step", Graphics.auto_step)
	file.set_value("screen", "auto_floor", Graphics.auto_floor)
	file.set_value("screen", "fps", shows_fps)
	file.set_value("screen", "motion_blur", motion_blur)
	file.set_value("screen", "direct3d", direct3d)
	file.set_value("menu", "scene", last_scene)
	file.set_value("race", "robots", robots)
	file.set_value("race", "laps", laps)
	file.set_value("race", "house_rules", house_rules)
	file.save(FILE)


## Short, on one line and without invisible characters.
static func clean_name(typed: String) -> String:
	return typed.strip_escapes().strip_edges().left(LONGEST_NAME).strip_edges()


static func apply_sound() -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	_apply_bus(MUSIC_BUS, music)
	_apply_bus(VOICE_BUS, voices)


static func _apply_bus(bus_name: StringName, loudness: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		bus = AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, bus_name)
	AudioServer.set_bus_volume_linear(bus, loudness)
	AudioServer.set_bus_mute(bus, loudness <= 0.0)


static func apply_screen() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


static func use_direct3d(on: bool) -> void:
	direct3d = on
	save()
	if not keeps_changes:
		return
	_write_driver()


static func _write_driver() -> void:
	var on := direct3d
	var file := ConfigFile.new()
	file.set_value("rendering", "gl_compatibility/driver.windows", "opengl3_angle" if on else "opengl3")
	# Direct3D takes seconds to prepare what OpenGL prepares at once, so that is
	# kept for the next time. With OpenGL that can crash, see below.
	file.set_value("rendering", "shader_compiler/shader_cache/enabled", on)
	file.save(DRIVER_FILE)


## Up to 0.34, Direct3D prepared everything anew each time. Returns whether the
## game has to start again to stop doing that.
static func keep_direct3d_shaders() -> bool:
	if not direct3d or not keeps_changes or not can_use_direct3d():
		return false
	var file := ConfigFile.new()
	if file.load(DRIVER_FILE) == OK and file.has_section_key("rendering", "shader_compiler/shader_cache/enabled"):
		return false
	_write_driver()
	# If it can't be written, starting again would never end.
	return file.load(DRIVER_FILE) == OK and file.has_section_key("rendering", "shader_compiler/shader_cache/enabled")


static func can_use_direct3d() -> bool:
	return OS.has_feature("windows")


## Versions up to 0.16 kept prepared shaders between games. Handing those back
## can crash the graphics driver, so with OpenGL nothing is kept any more.
static func forget_old_shaders() -> void:
	if keeps_changes and not direct3d and DirAccess.dir_exists_absolute(OLD_SHADERS):
		_remove(OLD_SHADERS)


static func _remove(folder: String) -> void:
	for inside in DirAccess.get_directories_at(folder):
		_remove(folder.path_join(inside))
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
