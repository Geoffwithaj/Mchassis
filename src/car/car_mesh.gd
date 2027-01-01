class_name CarMesh
extends RefCounted

## Merges procedurally built car parts into one mesh with one material, so a wheel or a whole set of wings and mirrors
## costs a single draw call. Each part's material is written into its vertices for car_part.gdshader.

const PART_SHADER: Shader = preload("res://src/car/car_part.gdshader")


static func make_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PART_SHADER
	return mat


## Replaces every MeshInstance3D below root (except `skip`) with one merged mesh.
## Parts use a StandardMaterial3D override. Its metadata "shade" (0 dark to 1) and "dirt" (0 to 1) are optional.
static func merge(root: Node3D, mat: ShaderMaterial, skip: Node = null) -> void:
	var parts: Array = []
	_collect(root, Transform3D.IDENTITY, skip, parts)
	if parts.is_empty():
		return
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	for part in parts:
		var node: MeshInstance3D = part[0]
		var look: StandardMaterial3D = node.material_override
		var a: Array = node.mesh.get_mesh_arrays() if node.mesh is PrimitiveMesh else node.mesh.surface_get_arrays(0)
		var first: int = verts.size()
		var turn: Basis = part[1].basis.inverse().transposed() # Keeps normals square to stretched parts
		verts.append_array(part[1] * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for n in (a[Mesh.ARRAY_NORMAL] as PackedVector3Array):
			normals.append((turn * n).normalized())
		if a[Mesh.ARRAY_INDEX] != null:
			for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
				indices.append(first + i)
		else:
			for i in range(first, verts.size()):
				indices.append(i)
		var color: Color = look.albedo_color
		color.a = 1.0 if look.emission_enabled else 0.0
		var count: int = verts.size()
		colors.resize(count)
		uvs.resize(count)
		uv2s.resize(count)
		var finish := Vector2(1.0 - smoothstep(0.1, 0.9, look.roughness), look.metallic)
		var wear := Vector2(look.get_meta("shade", 1.0), look.get_meta("dirt", 0.5))
		for i in range(first, count):
			colors[i] = color
			uvs[i] = finish
			uv2s[i] = wear
		node.free()

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = indices
	var merged := MeshInstance3D.new()
	merged.mesh = ArrayMesh.new()
	merged.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	merged.material_override = mat
	merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(merged)


static func _collect(node: Node, xform: Transform3D, skip: Node, parts: Array) -> void:
	for child in node.get_children():
		if child == skip or not child is Node3D:
			continue
		if child is MeshInstance3D:
			parts.append([child, xform * child.transform])
		else:
			_collect(child, xform * child.transform, skip, parts)
