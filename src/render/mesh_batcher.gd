class_name MeshBatcher
extends RefCounted

## Merges procedurally built parts into one mesh per material, so a car or venue made of
## dozens of small boxes costs a handful of draw calls instead of one (or more) per box.


## Replaces every MeshInstance3D below root (except inside `skip`) with merged meshes parented to root.
## Parts must use material_override and must not need to move independently afterwards.
static func merge_children(root: Node3D, skip: Node = null) -> void:
	var parts: Dictionary = {} # Material -> Array of [MeshInstance3D, Transform3D relative to root]
	_collect(root, Transform3D.IDENTITY, skip, parts)

	for mat in parts:
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for part in parts[mat]:
			_append(part[0].mesh, part[1], verts, normals, uvs, indices)
			part[0].free()

		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var merged := MeshInstance3D.new()
		merged.mesh = mesh
		merged.material_override = mat
		root.add_child(merged)


static func _collect(node: Node, xform: Transform3D, skip: Node, parts: Dictionary) -> void:
	for child in node.get_children():
		if child == skip or not child is Node3D:
			continue
		var child_xform: Transform3D = xform * child.transform
		if child is MeshInstance3D:
			if not parts.has(child.material_override):
				parts[child.material_override] = []
			parts[child.material_override].append([child, child_xform])
		else:
			_collect(child, child_xform, skip, parts)


static func _append(
	mesh: Mesh,
	xform: Transform3D,
	verts: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array
) -> void:
	var a: Array = mesh.get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(0)
	var src_verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var first: int = verts.size()
	verts.append_array(xform * src_verts)
	normals.append_array(Transform3D(xform.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	if a[Mesh.ARRAY_TEX_UV] != null:
		uvs.append_array(a[Mesh.ARRAY_TEX_UV])
	else:
		uvs.resize(verts.size())
	if a[Mesh.ARRAY_INDEX] != null:
		for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			indices.append(first + i)
	else:
		for i in range(src_verts.size()):
			indices.append(first + i)
