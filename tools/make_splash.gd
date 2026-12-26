extends SceneTree
## Draws the face on the loading screen and the picture shown while the game
## starts. Needs a window.
## Run: godot --path . -s tools/make_splash.gd


func _initialize() -> void:
	_make.call_deferred()


func _make() -> void:
	# Only the head from the icon, upright.
	var icon := FileAccess.get_file_as_string("res://tools/icon.svg")
	var head := icon.substr(icon.find("<g transform=")).replace("rotate(-9 128 130) translate(-19 -20) scale(1.15)", "translate(-19 -24) scale(1.15)")
	var face := Image.new()
	face.load_svg_from_string("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"14 14 228 228\" width=\"228\" height=\"228\">" + head, 192.0 / 228.0)
	face.save_png("res://menu/face.png")
	var view := SubViewport.new()
	view.size = Vector2i(760, 200)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var title := Title.new()
	title.position = Vector2(130, 34)
	view.add_child(title)
	var picture := TextureRect.new()
	picture.texture = ImageTexture.create_from_image(face)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2(2, 36)
	picture.size = Vector2(112, 112)
	view.add_child(picture)
	for i in 4:
		await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.get_region(image.get_used_rect()).save_png("res://menu/splash.png")
	quit()
