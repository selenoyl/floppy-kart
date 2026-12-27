extends SceneTree
## Writes every triangle of the maps given, for check.py. Takes the folder from OUT.
## godot --headless --path . -s tools/check_looks/dump.gd -- res://a.tscn
func _initialize(): go.call_deferred()
func go():
	var S=load("res://menu/settings.gd"); S.keeps_changes=false; S.robots=0
	for path in OS.get_cmdline_user_args():
		var w=load(path).instantiate(); var loose=w.get_script() and w is Node3D
		# Before anything is welded together, so that things still have names.
		load("res://looks/welder.gd").is_off=true
		root.add_child(w); await physics_frame
		var n:=path.get_file().get_basename(); var pts:=PackedVector3Array(); var ids:=PackedInt32Array(); var names:=[]
		var Dum=load("res://dummies/dummy.gd"); var Kart=load("res://karts/kart.gd")
		for m in w.find_children("*","MeshInstance3D",true,false):
			if m.mesh==null or not m.is_visible_in_tree() or m.has_meta("loose"): continue
			var up=m.get_parent(); var skip=false
			while up and up!=w: 
				if is_instance_of(up,Dum) or is_instance_of(up,Kart) or up is RigidBody3D or up is CharacterBody3D or str(up.name).contains("Coin"): skip=true; break
				up=up.get_parent()
			if skip or str(m.name).contains("Coin"): continue
			var t=m.global_transform
			for i in m.mesh.get_surface_count():
				if m.mesh is ArrayMesh and m.mesh.surface_get_primitive_type(i)!=3: continue
				var a=m.mesh.surface_get_arrays(i); var v:PackedVector3Array=a[0]; if v.is_empty(): continue
				var mat=m.get_active_material(i); var col="?"; var see=0; var two=0
				if mat is BaseMaterial3D: col=mat.albedo_color.to_html()+(str(mat.albedo_texture.get_rid().get_id()) if mat.albedo_texture else ""); see=int(mat.transparency!=0); two=int(mat.cull_mode!=0)
				elif mat is ShaderMaterial: col=str(mat.get_rid().get_id()); see=int("blend_" in mat.shader.code or "ALPHA" in mat.shader.code); two=int("cull_disabled" in mat.shader.code)
				var tv:PackedVector3Array=t*v; var p:PackedVector3Array
				if a[12]: p.resize(a[12].size()); var ix:PackedInt32Array=a[12]; for k in ix.size(): p[k]=tv[ix[k]]
				else: p=tv
				if t.basis.determinant()<0:
					for k in range(0,p.size(),3): var q=p[k]; p[k]=p[k+1]; p[k+1]=q
				pts.append_array(p); ids.append(p.size()/3); names.append([str(w.get_path_to(m)),col,see,two])
		var roads=[]
		for r in w.find_children("*","Path3D",true,false): roads.append([str(w.get_path_to(r)),Array(r.global_transform*r.curve.get_baked_points()).map(func(p): return [p.x,p.y,p.z])])
		var dir=OS.get_environment("OUT")+"/tris"; DirAccess.make_dir_recursive_absolute(dir)
		var f=FileAccess.open(dir+"/%s.bin"%n,FileAccess.WRITE); f.store_buffer(pts.to_byte_array()); f.close()
		f=FileAccess.open(dir+"/%s.json"%n,FileAccess.WRITE); f.store_string(JSON.stringify({"names":names,"counts":Array(ids),"roads":roads})); f.close()
		print(n," ",pts.size()/3," triangles, ",names.size()," parts, roads ",roads.map(func(r): return [r[0],r[1].size()])); w.free()
	quit()
