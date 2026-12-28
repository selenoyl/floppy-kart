extends SceneTree
## Finds writing that floats in front of something round, sticks out past what it is on, or is sunk into it.
## Run: godot --headless --path . -s tests/round_text_check.gd -- res://a.tscn
var _meshes := []
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var settings: GDScript = load("res://menu/settings.gd"); settings.keeps_changes = false; settings.robots = 0
	load("res://looks/welder.gd").is_off = true
	for path in OS.get_cmdline_user_args():
		var top: Node = load(path).instantiate(); _meshes.clear(); var labels := []
		# Some maps only build themselves once they are in the game.
		root.add_child(top); await physics_frame
		_walk(top, Transform3D.IDENTITY, labels, "")
		print("== ", path, ": ", labels.size(), " texts")
		for l in labels: _look(l)
		top.free()
	quit()
func _walk(n: Node, at: Transform3D, labels: Array, name_: String) -> void:
	for c in n.get_children():
		var t: Transform3D = at * c.transform if c is Node3D else at
		var p := name_ + "/" + c.name
		if c is CanvasLayer or c is CharacterBody3D: continue
		if c is Label3D: labels.append([c, t, p])
		elif c is MeshInstance3D and c.mesh and c.is_visible_in_tree():
			_meshes.append([c.mesh, t, t * c.mesh.get_aabb(), p, null])
		_walk(c, t, labels, p)
func _look(l: Array) -> void:
	var label: Label3D = l[0]; var t: Transform3D = l[1]
	if label.billboard != 0 or not label.visible or label.text.strip_edges() == "": return
	var font: Font = label.font if label.font else ThemeDB.fallback_font
	var wide := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, label.width if label.autowrap_mode else -1.0, label.font_size) * label.pixel_size * 0.96
	wide.y *= 0.6
	var box := AABB(Vector3(-wide.x / 2.0 + label.offset.x * label.pixel_size, -wide.y / 2.0 + label.offset.y * label.pixel_size, 0.0), Vector3(wide.x, wide.y, 0.001)); var size := box.size * t.basis.get_scale()
	var back := -t.basis.z.normalized(); var reach := maxf(size.x, 0.4) * 0.6
	var near := _meshes.filter(func(m): return m[2].grow(0.3).intersects((t * box).grow(reach)))
	var depths := []; var off := 0
	for i in 9:
		for j in 3:
			@warning_ignore("integer_division")
			var from: Vector3 = t * (box.position + box.size * Vector3((i + 0.5) / 9.0, (j + 0.5) / 3.0, 0.5)) - back * 0.02
			var best := INF
			for m in near:
				if m[4] == null: m[4] = m[0].generate_triangle_mesh()
				var inv: Transform3D = m[1].affine_inverse()
				if m[4] == null: continue
				var hit: Dictionary = m[4].intersect_ray(inv * from, (inv.basis * back).normalized())
				if hit: best = minf(best, (m[1] * hit.position).distance_to(from) - 0.02)
			if best < reach: depths.append(best)
			else: off += 1
	if depths.is_empty(): print("   FREE    ", l[2], " '", label.text.left(30).c_escape(), "'"); return
	if depths.min() < 0.001: print("   SUNK    ", l[2], " '", label.text.left(30).c_escape(), "' by %.3f" % -depths.min())
	var spread: float = depths.max() - depths.min()
	if spread > size.x * 0.05 and spread > 0.03: print("   CURVED  ", l[2], " '", label.text.left(30).c_escape(), "' wide %.2f gaps %.2f to %.2f, off %d/27" % [size.x, depths.min(), depths.max(), off])
	elif off > 2: print("   STICKSOUT ", l[2], " '", label.text.left(30).c_escape(), "' wide %.2f off %d/27" % [size.x, off])
	elif depths.min() > size.x * 0.05 and depths.min() > 0.06: print("   FLOATS  ", l[2], " '", label.text.left(30).c_escape(), "' gap %.2f" % depths.min())
