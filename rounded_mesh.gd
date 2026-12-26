extends RefCounted

# Rounded boxes with explicit smooth bevel normals and UVs on each face.
static var cache := {}

static func make(dimensions: Vector3, requested_radius: float) -> ArrayMesh:
	var radius := minf(requested_radius, dimensions[dimensions.min_axis_index()] * 0.45)
	var key := str(dimensions) + "/" + str(radius)
	if cache.has(key):
		return cache[key]
	var half := dimensions * 0.5
	var inner := half - Vector3.ONE * radius
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var faces := [
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP],
		[Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP],
		[Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
	]
	for face in faces:
		var normal: Vector3 = face[0]
		var u: Vector3 = face[1]
		var v: Vector3 = face[2]
		var hu := half.dot(u.abs())
		var hv := half.dot(v.abs())
		var hn := half.dot(normal.abs())
		var us := [-hu, -hu + radius * 0.30, -hu + radius * 0.65, -hu + radius, hu - radius, hu - radius * 0.65, hu - radius * 0.30, hu]
		var vs := [-hv, -hv + radius * 0.30, -hv + radius * 0.65, -hv + radius, hv - radius, hv - radius * 0.65, hv - radius * 0.30, hv]
		var start := vertices.size()
		for y in range(8):
			for x in range(8):
				var p: Vector3 = normal * hn + u * float(us[x]) + v * float(vs[y])
				var nearest := p.clamp(-inner, inner)
				var n := (p - nearest).normalized()
				vertices.append(nearest + n * radius)
				normals.append(n)
				uvs.append(Vector2((float(us[x]) + hu) / (2 * hu), (float(vs[y]) + hv) / (2 * hv)))
		for y in range(7):
			for x in range(7):
				var a := start + y * 8 + x
				indices.append_array(PackedInt32Array([a, a + 9, a + 1, a, a + 8, a + 9]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cache[key] = mesh
	return mesh
