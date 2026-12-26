extends SceneTree
# rock.bin from minerock.py -> mine/rock.scn. args: path of rock.bin
func _initialize():
	var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ); var top=StaticBody3D.new(); top.name="Rock"
	var look=load("res://mine/rock.tres"); var tris=0
	for i in f.get_32():
		var n=f.get_32(); var m=f.get_32(); var a=[]; a.resize(Mesh.ARRAY_MAX)
		var v=f.get_buffer(n*12).to_float32_array(); var p=PackedVector3Array(); p.resize(n)
		for j in n: p[j]=Vector3(v[j*3],v[j*3+1],v[j*3+2])
		var c=f.get_buffer(n*4); var col=PackedColorArray(); col.resize(n)
		for j in n: col[j]=Color8(c[j*4],c[j*4+1],c[j*4+2],c[j*4+3])
		var o=f.get_buffer(n*4).to_float32_array(); var uv=PackedVector2Array(); uv.resize(n)
		for j in n: uv[j]=Vector2(o[j],0)
		var t=f.get_buffer(m*4).to_int32_array(); tris+=m/3
		a[Mesh.ARRAY_VERTEX]=p; a[Mesh.ARRAY_COLOR]=col; a[Mesh.ARRAY_TEX_UV]=uv; a[Mesh.ARRAY_INDEX]=t
		var mesh=ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); mesh.surface_set_material(0,look)
		var node=MeshInstance3D.new(); node.name="Piece%d"%i; node.mesh=mesh; node.cast_shadow=0; top.add_child(node); node.owner=top
		var s=CollisionShape3D.new(); s.name="Shape%d"%i; s.shape=mesh.create_trimesh_shape(); s.shape.backface_collision=true; top.add_child(s); s.owner=top
	var out=PackedScene.new(); out.pack(top); print("saved ",ResourceSaver.save(out,"res://mine/rock.scn",ResourceSaver.FLAG_COMPRESS)," triangles ",tris); quit()
