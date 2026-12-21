## Batch the town's static props into one indexed surface per neighborhood.
## Faces are specified with the right-hand rule, then wound clockwise for Godot.
extends RefCounted

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var space := Transform3D.IDENTITY

func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var i := vertices.size()
	var normal := space.basis * ((b-a).cross(c-a)).normalized()
	vertices.append(space*a)
	vertices.append(space*b)
	vertices.append(space*c)
	for j in 3:
		normals.append(normal)
		colors.append(col)
	indices.append(i)
	indices.append(i+2)
	indices.append(i+1)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var i := vertices.size()
	var normal := space.basis * ((c-a).cross(d-b)).normalized()
	vertices.append(space*a)
	vertices.append(space*b)
	vertices.append(space*c)
	vertices.append(space*d)
	for j in 4:
		normals.append(normal)
		colors.append(col)
	indices.append(i)
	indices.append(i+2)
	indices.append(i+1)
	indices.append(i)
	indices.append(i+3)
	indices.append(i+2)

func box(p: Vector3, size: Vector3, col: Color, basis := Basis.IDENTITY) -> void:
	for k in 3:
		var a := basis[k] * size[k] * 0.5
		var b := basis[(k+1)%3] * size[(k+1)%3] * 0.5
		var d := basis[(k+2)%3] * size[(k+2)%3] * 0.5
		quad(p+a-b-d, p+a+b-d, p+a+b+d, p+a-b+d, col)
		quad(p-a-b-d, p-a-b+d, p-a+b+d, p-a+b-d, col)

func tube(p: Vector3, r: float, top: float, height: float, col: Color,
		n := 10, basis := Basis.IDENTITY, caps := true) -> void:
	var h := basis.y * height
	var a := basis.x
	for i in n:
		var theta := TAU * (i+1) / n
		var b := basis.x*cos(theta) + basis.z*sin(theta)
		if top < 0.001:
			tri(p+r*a, p+h, p+r*b, col)
		else:
			quad(p+r*a, p+h+top*a, p+h+top*b, p+r*b, col)
			if caps:
				tri(p+h, p+h+top*b, p+h+top*a, col)
		if caps:
			tri(p, p+r*a, p+r*b, col)
		a = b

func rod(a: Vector3, b: Vector3, r: float, col: Color, n := 7, top := -1.0) -> void:
	var axis := (b-a).normalized()
	var side := Vector3.RIGHT if absf(axis.x)<0.9 else Vector3.BACK
	var back := side.cross(axis).normalized()
	tube(a, r, top if top >= 0.0 else r, a.distance_to(b), col, n,
			Basis(axis.cross(back),axis,back))

## Faceted ellipsoids for trees, boulders, and cloud puffs.
func oval(p: Vector3, r: Vector3, col: Color, n := 7, rings := 4, basis := Basis.IDENTITY) -> void:
	var axis := basis.y * r.y
	var prev := PackedVector3Array()
	for j in range(1, rings):
		var phi := PI * j / rings
		var ring := PackedVector3Array()
		for i in n:
			var theta := (i + 0.45*(j%2)) * TAU / n
			var offset := basis.x*r.x*cos(theta) + basis.z*r.z*sin(theta)
			ring.append(p - axis*cos(phi) + offset*sin(phi))
		for i in n:
			var k := (i+1)%n
			if j == 1:
				tri(p-axis, ring[i], ring[k], col)
			else:
				tri(prev[i], ring[i], ring[k], col)
				tri(prev[i], ring[k], prev[k], col)
			if j == rings-1:
				tri(p+axis, ring[k], ring[i], col)
		prev = ring

func finish(parent: Node3D, label: String, cast := true, mat: Material = null) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var obj := MeshInstance3D.new()
	obj.name = label
	obj.mesh = surface
	if not mat:
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 0.87
		mat = paint
	obj.material_override = mat
	if not cast:
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()
	space = Transform3D.IDENTITY
	return obj
