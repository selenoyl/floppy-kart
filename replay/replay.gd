class_name Replay
extends CanvasLayer
## Shows the hardest hit of the race again, slowly, before the results. The real
## karts and dummies hide meanwhile, and copies of what they look like do it all
## over.

const NEARBY := 80.0
## The camera stands still while the action is this close to where the hit was,
## and goes along when it is further away.
const ROOM := 6.0
## Once to see it, and once more to decide whether to save it.
const TIMES := 2
## How fast it goes: up to the hit, through it, and after it.
const BEFORE := 0.9
const DURING := 0.3
const AFTER := 0.75
const SLOW_FROM := 0.35
const SLOW_TO := 0.95
const SIZE := Vector2i(960, 540)
const RATE := 25
const QUALITY := 0.82
const FOV := 52.0
const FOLDER := "Floppy Kart"

class Ghost:
	var actor: ReplayRecorder.Actor
	var things: Array[Node3D] = []

var track: RaceTrack
var clip: ReplayRecorder.Clip

var _ghosts: Array[Ghost] = []
var _hidden: Array[Node] = []
var _camera := Camera3D.new()
var _camera_before: Camera3D
var _look := Vector3.ZERO
## Where the camera stands at the hit.
var _stand := Vector3.ZERO
## Of the clip's events, the next one to show.
var _event := 0
var _victim: Ghost
## In steps, like the recording.
var _at := 0.0
var _has_hit := false
## The track's clock when this began, and how long ago that was.
var _time_before := 0.0
var _seconds := 0.0
var _skip := Button.new()
var _save := Button.new()
var _thump := AudioStreamPlayer.new()
var _view: SubViewport
var _film: Avi
var _path := ""
var _frames := 0
var _is_over := false
## How often it has been shown.
var _shown := 0


## How long it takes, in seconds.
static func seconds(of: ReplayRecorder.Clip) -> float:
	if of == null:
		return 0.0
	return TIMES * (((of.hit - of.from) * ReplayRecorder.STEP - SLOW_FROM) / BEFORE + (SLOW_FROM + SLOW_TO) / DURING + ((of.to - of.hit) * ReplayRecorder.STEP - SLOW_TO) / AFTER)


func _ready() -> void:
	layer = 7
	# Everything that moves by the track's clock has to see the time set here.
	process_priority = -50
	_time_before = track.time
	_at = clip.from
	for actor in clip.actors:
		_add_ghost(actor)
	for ghost in _ghosts:
		if ghost.actor.node == clip.victim:
			_victim = ghost
	_camera_before = get_viewport().get_camera_3d()
	_camera.fov = FOV
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	for screen: CanvasLayer in track.find_children("*", "CanvasLayer", true, false):
		if screen != self and screen.visible:
			_hidden.append(screen)
			screen.hide()
	_build_buttons()
	_pose()
	_choose_view()
	_aim(1.0)
	_camera.make_current()
	track.set_listening(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_buttons() -> void:
	var screen := Control.new()
	screen.theme = preload("res://menu/theme.tres")
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	var title := Label.new()
	StandingsPage.write(title, 40, LevelSelect.CREAM)
	# Every PC picks its own, and plenty of people look alike.
	var whose: Race.Racer = track.racer_of(clip.victim) if is_instance_valid(clip.victim) else null
	title.text = "Hardest hit: %s" % Leaderboard.name_of(whose, track.player) if whose else "Hardest hit"
	title.position = Vector2(40, 28)
	screen.add_child(title)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	screen.add_child(bar)
	_skip.text = "Skip"
	_skip.add_to_group(Gamepad.BACK)
	_skip.pressed.connect(stop)
	_save.text = "Save video"
	_save.pressed.connect(_start_film)
	for button: Button in [_save, _skip]:
		button.mouse_entered.connect(button.grab_focus)
		bar.add_child(button)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 32)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.grab_focus()
	_thump.stream = preload("res://sounds/crash.wav")
	_thump.pitch_scale = 0.5
	add_child(_thump)


## Copies whatever can be seen of an actor, if it was near enough.
func _add_ghost(actor: ReplayRecorder.Actor) -> void:
	if not is_instance_valid(actor.node):
		return
	var was_seen := actor.node.visible
	var there := ReplayRecorder.place_at(actor.ring, actor.things.size(), 0, actor.turn, clip.hit).origin
	var middle := _victim_place(clip.hit)
	if there.distance_to(middle) < NEARBY:
		var ghost := Ghost.new()
		ghost.actor = actor
		for thing in actor.things:
			var copy := Node3D.new()
			copy.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(copy)
			for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
				if not _is_shown(mesh, thing):
					continue
				var twin := MeshInstance3D.new()
				twin.mesh = mesh.mesh
				twin.material_override = mesh.material_override
				for i in mini(mesh.get_surface_override_material_count(), twin.get_surface_override_material_count()):
					twin.set_surface_override_material(i, mesh.get_surface_override_material(i))
				twin.cast_shadow = mesh.cast_shadow
				twin.transform = thing.global_transform.affine_inverse() * mesh.global_transform
				copy.add_child(twin)
			ghost.things.append(copy)
		_ghosts.append(ghost)
	if was_seen:
		actor.node.hide()
		_hidden.append(actor.node)


## Parts of the body can be off by now, but they weren't then.
func _is_shown(mesh: Node3D, thing: Node3D) -> bool:
	var node := mesh
	while node != thing:
		if not node.visible:
			return false
		node = node.get_parent_node_3d()
		if node == null:
			return false
	return true


func _victim_place(step: float) -> Vector3:
	for actor in clip.actors:
		if is_instance_valid(actor.node) and actor.node == clip.victim:
			return ReplayRecorder.place_at(actor.ring, actor.things.size(), 1, actor.turn, clampf(step, clip.from + ReplayRecorder.EVERY, clip.to - ReplayRecorder.EVERY)).origin
	return Vector3.ZERO


func _pose() -> void:
	for ghost in _ghosts:
		var count := ghost.things.size()
		var step := clampf(_at, clip.from + ReplayRecorder.EVERY, clip.to - ReplayRecorder.EVERY)
		for i in count:
			ghost.things[i].global_transform = ReplayRecorder.place_at(ghost.actor.ring, count, i, ghost.actor.turn, step)


## From the side that sees most of it: what led up to it, the hit and the flight.
func _choose_view() -> void:
	var hit := _victim_place(clip.hit)
	var end := _victim_place(clip.hit + SLOW_TO / ReplayRecorder.STEP)
	var way := (end - hit).slide(Vector3.UP)
	way = way.normalized() if way.length() > 0.5 else Vector3.RIGHT
	var middle := hit.lerp(end, 0.35)
	var space := track.get_world_3d().direct_space_state
	var best := -INF
	for turn in 12:
		for up: float in [1.6, 3.4]:
			var from := middle + way.rotated(Vector3.UP, turn * TAU / 12.0) * 7.0 + Vector3.UP * up
			# Straight from the side is best.
			var score := absf(sin(turn * TAU / 12.0)) - up * 0.05
			for step: float in [clip.hit - 40.0, clip.hit - 15.0, clip.hit, clip.hit + 20.0, clip.hit + 50.0]:
				var ray := PhysicsRayQueryParameters3D.create(_victim_place(step) + Vector3.UP * 0.3, from, Dummy.WORLD)
				if space.intersect_ray(ray).is_empty():
					score += 1.5 if step == clip.hit else 0.8
			if score > best:
				best = score
				_stand = from
	_look = _victim_place(_at)
	_travel(1.0)


## Goes along, but never behind a wall.
func _travel(share: float) -> void:
	var gone := _victim_place(_at) - _victim_place(clip.hit)
	var from := _look + Vector3.UP * 0.6
	var to := _stand + gone - gone.limit_length(ROOM)
	var ray := PhysicsRayQueryParameters3D.create(from, to, Dummy.WORLD)
	var wall := track.get_world_3d().direct_space_state.intersect_ray(ray)
	if wall:
		to = from.lerp(wall.position, 0.9)
	_camera.global_position = _camera.global_position.lerp(to, share)


func _aim(share: float) -> void:
	_look = _look.lerp(_victim_place(_at), share)
	var away := _look - _camera.global_position
	if away.length() > 0.5 and absf(away.normalized().y) < 0.98:
		_camera.look_at(_look)
	_camera.fov = clampf(FOV * 8.0 / maxf(away.length(), 1.0), 24.0, FOV + 8.0)


## Esc skips it as well.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not _is_over:
		get_viewport().set_input_as_handled()
		stop()


func _process(delta: float) -> void:
	if _is_over:
		return
	_seconds += delta
	if not _camera.current:
		_camera.make_current()
	if _film:
		_film_step()
		return
	_go_on(minf(delta, 0.05))
	if get_viewport().gui_get_focus_owner() == null:
		_skip.grab_focus()


func _go_on(delta: float) -> void:
	var since := (_at - clip.hit) * ReplayRecorder.STEP
	_at += (BEFORE if since < -SLOW_FROM else DURING if since < SLOW_TO else AFTER) * delta / ReplayRecorder.STEP
	if since >= 0.0 and not _has_hit:
		_has_hit = true
		_thump.play()
	# Barrages would start firing again.
	if not track.has_node("Barrage"):
		track.time = clip.time + since - (Engine.get_physics_interpolation_fraction() - 1.0) * ReplayRecorder.STEP
	_pose()
	_show_events()
	_travel(1.0 - exp(-5.0 * delta))
	_aim(1.0 - exp(-7.0 * delta))
	if _at >= clip.to:
		_shown += 1
		if _film or _shown >= TIMES:
			stop()
		else:
			_rewind()


func _rewind() -> void:
	_at = clip.from
	_event = 0
	_look = _victim_place(_at)
	_has_hit = false
	_travel(1.0)


func _show_events() -> void:
	while _event < clip.events.size() and clip.events[_event][0] <= _at:
		var event := clip.events[_event]
		_event += 1
		if _victim_place(_at).distance_to(event[2]) < NEARBY:
			track.items.add_effect(event[1], event[2], event[3])


#region Saving

## Runs it from the start once more, and films every bit of it.
func _start_film() -> void:
	var folder := OS.get_system_dir(OS.SYSTEM_DIR_MOVIES)
	if folder == "" or not DirAccess.dir_exists_absolute(folder):
		folder = OS.get_user_data_dir()
	folder = folder.path_join(FOLDER)
	DirAccess.make_dir_recursive_absolute(folder)
	_path = folder.path_join("Hit %s.avi" % Time.get_datetime_string_from_system(false, true).replace(":", "."))
	_film = Avi.new()
	if not _film.open(_path, SIZE, RATE):
		_film = null
		_save.text = "Couldn't save"
		_save.disabled = true
		_skip.grab_focus()
		return
	_save.text = "Saving..."
	_save.disabled = true
	_skip.grab_focus()
	_view = SubViewport.new()
	_view.size = SIZE
	_view.world_3d = track.get_world_3d()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.msaa_3d = get_viewport().msaa_3d
	_view.positional_shadow_atlas_size = 1024
	add_child(_view)
	var twin := Camera3D.new()
	twin.name = "Camera"
	twin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(twin)
	twin.make_current()
	_rewind()
	_frames = 0


## Puts what was just drawn into the film.
func _film_step() -> void:
	if _frames > 0:
		_film.add(_view.get_texture().get_image().save_jpg_to_buffer(QUALITY))
		_go_on(1.0 / RATE)
	_frames += 1
	var twin: Camera3D = _view.get_node("Camera")
	twin.global_transform = _camera.global_transform
	twin.fov = _camera.fov


func _finish_film() -> void:
	var is_whole := _at >= clip.to
	_film.close()
	_film = null
	if is_whole:
		var is_with_videos := not _path.begins_with(OS.get_user_data_dir())
		Feats.announce("Video saved", "In your videos, under %s" % FOLDER if is_with_videos else "In the game's own folder")
	else:
		DirAccess.remove_absolute(_path)

#endregion


## Puts everything back the way it was.
func stop() -> void:
	if _is_over:
		return
	_is_over = true
	if _film:
		_finish_film()
	for thing: Variant in _hidden:
		if is_instance_valid(thing):
			thing.show()
	if not track.has_node("Barrage"):
		track.time = _time_before + _seconds
	if is_instance_valid(_camera_before):
		_camera_before.make_current()
	var after: RaceCamera = track.get_node_or_null("RaceCamera")
	if after and after.mode != RaceCamera.Mode.OFF:
		after.make_current()
	track.set_listening(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()


func _exit_tree() -> void:
	if _film:
		_finish_film()
