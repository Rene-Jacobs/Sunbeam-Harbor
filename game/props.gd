extends Node3D
## The cottage and the lookout slide. Built at world scale with feet at y=0.

# A single colored mesh per moving or hideable part keeps the draw count low.
# This small shape palette is also used for Pip.
class Paint:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func add_shape(mesh: PrimitiveMesh, at: Vector3, color: Color, transform := Basis.IDENTITY, bevel := 0.0) -> void:
		var data := mesh.get_mesh_arrays()
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var faces: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var base := points.size()
		var inside := Vector3.ZERO
		if bevel > 0:
			inside = Vector3.ONE * 0.5 - Vector3.ONE * bevel / transform.get_scale()
		var normal_transform := transform.inverse().transposed()
		var rotation := transform.orthonormalized()
		for i in vertices.size():
			var vert := vertices[i]
			if bevel > 0:
				# Collapse subdivided faces onto a rounded inner cuboid.
				var corner := vert.sign() * inside
				var n := ns[i]
				for axis in 3:
					if absf(vert[axis]) > 0.49:
						n[axis] = signf(vert[axis])
				var normal := rotation * n.normalized()
				points.push_back(at + transform * corner + normal * bevel)
				normals.push_back(normal)
			else:
				points.push_back(at + transform * vert)
				normals.push_back((normal_transform * ns[i]).normalized())
			colors.push_back(color)
		for index in faces:
			indices.push_back(base + index)

	func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
		var base := points.size()
		var normal := (b - a).cross(c - a).normalized()
		for v in [a, b, c, d]:
			points.push_back(v)
			normals.push_back(normal)
			colors.push_back(color)
		for i in [0, 2, 1, 0, 3, 2]:
			indices.push_back(base + i)

	func box(at: Vector3, size: Vector3, color: Color, roundness := 0.0, rotation := Vector3.ZERO) -> void:
		var shape := BoxMesh.new()
		if roundness > 0:
			shape.subdivide_width = 2
			shape.subdivide_depth = 2
			shape.subdivide_height = 2
			roundness = minf(roundness, size[size.min_axis_index()] * 0.49)
		add_shape(shape, at, color, Basis.from_euler(rotation) * Basis.from_scale(size), roundness)

	func ball(at: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO, segments := 14) -> void:
		var shape := SphereMesh.new()
		shape.radial_segments = segments
		shape.rings = maxi(4, segments / 2)
		add_shape(shape, at, color, Basis.from_euler(rotation) * Basis.from_scale(size))

	func rod(a: Vector3, b: Vector3, radius: float, color: Color, top := -1.0, sides := 12) -> void:
		var shape := CylinderMesh.new()
		shape.bottom_radius = radius
		shape.top_radius = radius if top < 0.0 else top
		shape.height = a.distance_to(b)
		shape.radial_segments = sides
		shape.rings = 0
		add_shape(shape, (a + b) * 0.5, color, Basis(Quaternion(Vector3.UP, (b - a).normalized())))

	func ring(at: Vector3, radius: float, thickness: float, color: Color, rotation := Vector3.ZERO, sides := 16) -> void:
		var shape := TorusMesh.new()
		shape.inner_radius = radius - thickness
		shape.outer_radius = radius + thickness
		shape.rings = sides
		shape.ring_segments = 6
		add_shape(shape, at, color, Basis.from_euler(rotation))

	func finish(parent: Node3D, label: String, light := 0.0) -> MeshInstance3D:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_INDEX] = indices
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.75
		if light > 0:
			mat.emission_enabled = true
			mat.emission = Color("ffaf38")
			mat.emission_energy_multiplier = light
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		mesh.surface_set_material(0, mat)
		var part := MeshInstance3D.new()
		part.name = label
		part.mesh = mesh
		parent.add_child(part)
		return part


const FOAM := Color("fff0d0")
const OAK := Color("b56436")
const HONEY := Color("e6964b")
const CEDAR := Color("7e422e")
const DEEP := Color("116974")
const SEA := Color("17b6af")
const SUN := Color("ffb411")
const LEMON := Color("ffe45a")
const RED := Color("e54637")
const CORAL := Color("ff6947")
const GRASS := Color("83bd35")
const LEAF := Color("399342")

var roof: MeshInstance3D
var lamp: Node3D
var walls := StaticBody3D.new()


func _ready() -> void:
	walls.name = "Solids"
	add_child(walls)
	_cottage()
	_furniture()
	_playground()
	set_lamp(false)


func cutaway(on: bool) -> void:
	roof.visible = not on


func set_lamp(on: bool) -> void:
	lamp.visible = on


func _solid(at: Vector3, size: Vector3, tilt := 0.0) -> void:
	var blocker := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	blocker.shape = shape
	blocker.position = at
	blocker.rotation.x = tilt
	walls.add_child(blocker)


func _window(p: Paint, at: Vector3, normal: Vector3, radius: float) -> void:
	var right := Vector3.UP.cross(normal)
	var turn := Vector3(PI / 2, atan2(normal.x, normal.z), 0)
	p.rod(at, at + normal * 0.08, radius, Color("ffda70"), -1, 24)
	p.ring(at + normal * 0.09, radius, 0.095, FOAM, turn, 24)
	for axis in [right, Vector3.UP]:
		p.rod(at - axis * radius + normal * 0.11, at + axis * radius + normal * 0.11, 0.05, HONEY)


func _flowers(p: Paint, at: Vector3) -> void:
	p.box(at, Vector3(1.58, 0.35, 0.52), OAK, 0.045)
	p.box(at + Vector3.UP * 0.15, Vector3(1.69, 0.11, 0.61), HONEY, 0.035)
	for j in 5:
		var stem := at + Vector3((j - 2) * 0.29, 0.36 + 0.1 * (j % 2), 0.10)
		p.ball(stem - Vector3.UP * 0.14, Vector3(0.51, 0.31, 0.43), LEAF if j % 2 else GRASS, Vector3(0, 0, j), 8)
		for k in 5:
			var petal := Vector3.UP.rotated(Vector3.BACK, k * TAU / 5) * 0.11
			p.ball(stem + petal, Vector3(0.16, 0.16, 0.12), FOAM if j % 2 else LEMON, Vector3.ZERO, 8)
		p.ball(stem + Vector3.BACK * 0.06, Vector3.ONE * 0.14, SUN, Vector3.ZERO, 8)


func _arch(p: Paint) -> void:
	var center := Vector3(-12, 2.4, 11.525)
	var back := Vector3.FORWARD * 0.53
	var inner := center + Vector3.RIGHT * 1.655
	var outer := center + Vector3.RIGHT * 1.945
	var edge := center + Vector3.RIGHT * 1.8 + Vector3.FORWARD * 0.11
	for i in range(1, 25):
		var angle := i * PI / 24
		var offset := Vector3(cos(angle), sin(angle), 0)
		var next_inner := center + offset * Vector3(1.655, 0.975, 0)
		var next_outer := center + offset * Vector3(1.945, 1.265, 0)
		var next_edge := center + offset * Vector3(1.8, 1.12, 0) + Vector3.FORWARD * 0.11
		p.panel(inner, outer, next_outer, next_inner, FOAM)
		p.panel(inner + back, next_inner + back, next_outer + back, outer + back, FOAM)
		p.panel(inner, next_inner, next_inner + back, inner + back, FOAM)
		p.panel(outer, outer + back, next_outer + back, next_outer, FOAM)
		var top := Vector3(edge.x, 3.64, edge.z)
		var next_top := Vector3(next_edge.x, 3.64, edge.z)
		p.panel(edge, top, next_top, next_edge, SEA)
		var wall := Vector3.FORWARD * 0.31
		p.panel(edge + wall, next_edge + wall, next_top + wall, top + wall, SEA)
		inner = next_inner
		outer = next_outer
		edge = next_edge


func _cottage() -> void:
	var p := Paint.new()
	var r := Paint.new()
	# The interior floor is flush with the path, without a stair or threshold.
	for j in 16:
		p.box(Vector3(-12, -0.035, 3 + j * 0.55), Vector3(8.8, 0.11, 0.548), [Color("eaa461"), Color("f5ba74"), Color("eca465")][j % 3], 0.014)
	# The lower walls remain while the upper walls and roof lift off together.
	for row in 7:
		var layer := p if row < 2 else r
		var paint := SEA if row % 2 else Color("23bfb2")
		var h := 0.26 + row * 0.52
		layer.box(Vector3(-12, h, 2.74), Vector3(8.9, 0.52, 0.34), paint, 0.025)
		for s in [-1, 1]:
			layer.box(Vector3(-12 + 4.28 * s, h, 7), Vector3(0.32, 0.52, 8.7), paint, 0.02)
			layer.box(Vector3(-12 + 3.11 * s, h, 11.26), Vector3(2.67, 0.52, 0.36), paint, 0.025)
	_solid(Vector3(-12, 1.3, 2.74), Vector3(8.9, 2.6, 0.34))
	for s in [-1, 1]:
		var x: float = -12 + 4.28 * s
		_solid(Vector3(x, 1.3, 7), Vector3(0.32, 2.6, 8.7))
		_solid(Vector3(-12 + 3.11 * s, 1.3, 11.26), Vector3(2.67, 2.6, 0.36))
		p.box(Vector3(x, 0.19, 7), Vector3(0.5, 0.38, 8.68), DEEP, 0.045)
		p.box(Vector3(-12 + 3.12 * s, 0.19, 11.26), Vector3(2.69, 0.38, 0.52), DEEP, 0.045)
		for z in [2.74, 11.26]:
			r.box(Vector3(x, 1.81, z), Vector3(0.48, 3.62, 0.5), FOAM, 0.05)
		var front: float = -12 + 3.1 * s
		_window(r, Vector3(front, 2.14, 11.43), Vector3.BACK, 0.66)
		_flowers(r, Vector3(front, 1.01, 11.65))
		for z in [5.1, 8.9]:
			_window(r, Vector3(x + 0.15 * s, 2, z), Vector3.RIGHT * s, 0.74)
		_window(r, Vector3(-12 + 2.25 * s, 2, 2.58), Vector3.FORWARD, 0.78)
		r.box(Vector3(-12 + 1.8 * s, 1.21, 11.26), Vector3(0.29, 2.42, 0.53), FOAM, 0.06)
	# Ivory archway and a striped tiled roof.
	_arch(r)
	for end in [2.74, 11.26]:
		for row in 9:
			r.box(Vector3(-12, 3.76 + row * 0.27, end), Vector3(8.6 - 0.96 * row, 0.28, 0.35), SEA)
		_window(r, Vector3(-12, 4.58, end + (0.17 if end > 7 else -0.17)), Vector3.BACK if end > 7 else Vector3.FORWARD, 0.57)
	for s in [-1, 1]:
		var tilt := Vector3(0, 0, -0.52 * s)
		var center := Vector3(-12 + 2.43 * s, 4.73, 7)
		r.box(center, Vector3(5.65, 0.32, 9.8), RED, 0.06, tilt)
		for z in [2.23, 11.77]:
			r.box(Vector3(center.x, 4.63, z), Vector3(5.65, 0.42, 0.4), FOAM, 0.065, tilt)
		for i in 6:
			for j in 10:
				var tile := Vector3(-12 + (0.45 + i * 0.803) * s, 6.05 - i * 0.458, 2.62 + j * 0.973)
				r.box(tile, Vector3(0.985, 0.23, 0.968), [RED, CORAL, Color("fa5437")][(j * 2 + i * 7 + i * j) % 3], 0.058, tilt + Vector3(0, 0, 0.055 * s))
	r.rod(Vector3(-12, 6.18, 2.12), Vector3(-12, 6.18, 11.88), 0.265, CORAL)
	r.box(Vector3(-14.7, 5.15, 4.2), Vector3(0.84, 2.05, 0.76), Color("cc6345"), 0.06)
	r.box(Vector3(-14.7, 6.18, 4.2), Vector3(1.05, 0.26, 0.97), FOAM, 0.04)
	r.box(Vector3(-14.7, 6.32, 4.2), Vector3(0.65, 0.04, 0.6), CEDAR)
	p.finish(self, "Cottage")
	roof = r.finish(self, "LiftOffRoof")


func _furniture() -> void:
	var p := Paint.new()
	# Braided rug and a sun pattern woven into its center.
	var center := Vector3(-12, 0.035, 7.7)
	p.rod(center, center + Vector3.UP * 0.016, 2.07, RED, -1, 32)
	for radius in [1.82, 1.93]:
		p.ring(center + Vector3.UP * 0.02, radius, 0.027, FOAM, Vector3.ZERO, 32)
	for i in 10:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10)
		p.ball(center + ray * 1.13 + Vector3.UP * 0.023, Vector3(0.59, 0.025, 0.24), SUN, Vector3.UP * (TAU * i / 10))
	p.rod(center, center + Vector3.UP * 0.04, 0.78, LEMON, -1, 32)
	# Bed, striped quilt, cushion and a low bedside cabinet.
	p.box(Vector3(-15.25, 0.26, 4.64), Vector3(1.64, 0.48, 2.85), OAK, 0.11)
	p.box(Vector3(-15.25, 0.99, 3.23), Vector3(1.72, 1.3, 0.25), HONEY, 0.1)
	p.box(Vector3(-15.25, 0.62, 4.69), Vector3(1.67, 0.36, 2.64), FOAM, 0.15)
	p.box(Vector3(-15.25, 0.91, 3.84), Vector3(1.36, 0.28, 0.69), Color("fff7ee"), 0.13, Vector3(0.1, 0, 0))
	p.box(Vector3(-15.25, 0.78, 5.25), Vector3(1.73, 0.25, 1.77), CORAL, 0.12)
	for z in [4.65, 5.49, 5.68]:
		p.box(Vector3(-15.25, 0.85, z), Vector3(1.68, 0.12, 0.12), LEMON, 0.045)
	_solid(Vector3(-15.25, 0.44, 4.64), Vector3(1.64, 0.89, 2.85))
	p.box(Vector3(-14, 0.41, 5), Vector3(0.88, 0.79, 0.89), OAK, 0.055)
	p.box(Vector3(-14, 0.84, 5), Vector3(1.02, 0.13, 1.02), HONEY, 0.047)
	for y in [0.28, 0.6]:
		p.box(Vector3(-14, y, 5.45), Vector3(0.72, 0.265, 0.07), HONEY, 0.02)
		p.ball(Vector3(-14, y, 5.53), Vector3.ONE * 0.113, SUN)
	_solid(Vector3(-14, 0.45, 5), Vector3(0.9, 0.9, 0.95))
	# Brass inlay shows where to set the lighthouse lamp.
	p.ring(Vector3(-14, 0.92, 5), 0.34, 0.023, LEMON)
	_lighthouse_lamp()
	# Two shelves of picture books. Leave the center of the room clear for play.
	p.box(Vector3(-9.55, 0.81, 3.04), Vector3(2.69, 1.56, 0.18), CEDAR)
	for s in [-1, 1]:
		p.box(Vector3(-9.55 + 1.3 * s, 0.82, 3.39), Vector3(0.14, 1.58, 0.86), OAK, 0.035)
	for y in [0.18, 0.88, 1.58]:
		p.box(Vector3(-9.55, y, 3.42), Vector3(2.79, 0.12, 0.92), HONEY, 0.035)
	for j in 2:
		for i in 11:
			var height := 0.39 + 0.045 * ((i * 3 + j) % 5)
			var spine := Vector3(-10.67 + i * 0.218, 0.24 + j * 0.7 + height * 0.5, 3.55)
			p.box(spine, Vector3(0.197, height, 0.51), [DEEP, GRASS, CORAL, SEA, SUN][(3 * i + j) % 5], 0.02)
			p.box(spine + Vector3(0, height * 0.22, 0.256), Vector3(0.16, 0.039, 0.01), FOAM)
	_solid(Vector3(-9.55, 0.82, 3.42), Vector3(2.79, 1.64, 0.92))
	# A cushioned reading nook.
	p.box(Vector3(-8.85, 0.34, 7.2), Vector3(1.48, 0.61, 2.27), DEEP, 0.19)
	p.box(Vector3(-8.28, 0.95, 7.2), Vector3(0.44, 1.25, 2.25), SEA, 0.18)
	p.box(Vector3(-9, 0.63, 7.2), Vector3(1.18, 0.27, 1.82), SEA, 0.12)
	for s in [-1, 1]:
		p.box(Vector3(-8.84, 0.8, 7.2 + 1.03 * s), Vector3(1.5, 0.46, 0.33), SEA, 0.16)
		p.box(Vector3(-8.73, 1.07, 7.2 + 0.49 * s), Vector3(0.33, 0.74, 0.74), SUN if s > 0 else FOAM, 0.16, Vector3(s * 0.25, 0, -0.32))
	_solid(Vector3(-8.85, 0.47, 7.2), Vector3(1.49, 0.93, 2.3))
	var pot := Vector3(-15.33, 0.01, 10.11)
	p.rod(pot, pot + Vector3.UP * 0.73, 0.34, CORAL, 0.49)
	p.ring(pot + Vector3.UP * 0.71, 0.48, 0.067, LEMON)
	for i in 7:
		var angle := TAU * i / 7
		var leaf := pot + Vector3.UP * (1.12 + 0.17 * (i % 2)) + Vector3.RIGHT.rotated(Vector3.UP, angle) * 0.32
		p.ball(leaf, Vector3(0.29, 1.18, 0.45), LEAF if i % 2 else GRASS, Vector3(0, angle, -0.59))
	_solid(pot + Vector3.UP * 0.42, Vector3(0.85, 0.84, 0.85))
	p.finish(self, "Home")


func _lighthouse_lamp() -> void:
	lamp = Node3D.new()
	lamp.name = "LighthouseLamp"
	add_child(lamp)
	lamp.position = Vector3(-14, 0.92, 5)
	var p := Paint.new()
	p.rod(Vector3.ZERO, Vector3.UP * 0.1, 0.35, DEEP, 0.33)
	for j in 3:
		p.rod(Vector3.UP * (0.1 + 0.16 * j), Vector3.UP * (0.26 + 0.16 * j), 0.28 - 0.04 * j, RED if j % 2 == 0 else FOAM, 0.24 - 0.04 * j)
	p.rod(Vector3.UP * 0.58, Vector3.UP * 0.65, 0.32, DEEP)
	p.rod(Vector3.UP * 1.03, Vector3.UP * 1.26, 0.39, CORAL, 0.04)
	p.ball(Vector3.UP * 1.28, Vector3.ONE * 0.14, SUN)
	for i in 4:
		var post := Vector3.RIGHT.rotated(Vector3.UP, (i + 0.5) * PI / 2) * 0.26
		p.rod(post + Vector3.UP * 0.63, post + Vector3.UP * 1.05, 0.034, OAK)
	p.finish(lamp, "Beacon")
	var glow := Paint.new()
	glow.rod(Vector3.UP * 0.65, Vector3.UP * 1.03, 0.24, LEMON)
	glow.finish(lamp, "Lantern", 1.1)
	var bulb := OmniLight3D.new()
	bulb.position = Vector3.UP * 0.86
	bulb.light_color = Color("ffb741")
	bulb.omni_range = 3.7
	bulb.light_energy = 1.2
	lamp.add_child(bulb)


func _playground() -> void:
	var p := Paint.new()
	# Four posts, a plank deck at y=2.4 and a striped lookout roof.
	for s in [-1, 1]:
		var x: float = 11.5 + s * 1.21
		for z in [3.98, 5.42]:
			p.box(Vector3(x, 2.39, z), Vector3(0.26, 4.78, 0.26), OAK, 0.035)
			for h in [0.24, 2.26, 4.5]:
				p.box(Vector3(x, h, z), Vector3(0.34, 0.28, 0.34), HONEY, 0.034)
				p.ball(Vector3(x, h, z + 0.17), Vector3.ONE * 0.1, CEDAR)
		for i in 4:
			var z := 4.16 + i * 0.35
			p.rod(Vector3(x, 2.35, z), Vector3(x, 3.32, z), 0.061, SEA)
		p.rod(Vector3(x, 3.32, 4), Vector3(x, 3.32, 5.44), 0.093, SUN)
		var lower := Vector3(11.5 + 0.83 * s, 0.02, 3.13)
		p.rod(lower, lower + Vector3(0, 2.76, 0.86), 0.112, HONEY)
		p.ball(lower + Vector3(0, 2.76, 0.86), Vector3.ONE * 0.26, SUN)
	for i in 6:
		p.box(Vector3(11.5, 2.26, 3.95 + 0.30 * i), Vector3(2.62, 0.28, 0.298), HONEY if i % 2 else OAK, 0.04)
		var y := (i + 1) * 0.357
		p.rod(Vector3(10.68, y, 3.13 + y * 0.31), Vector3(12.32, y, 3.13 + y * 0.31), 0.103, LEMON)
	_solid(Vector3(11.5, 1.2, 4.66), Vector3(2.66, 2.4, 1.86))
	var roof_center := Vector3(11.5, 4.62, 4.7)
	p.rod(roof_center, roof_center + Vector3.UP * 0.14, 1.98, OAK, 1.98, 8)
	for i in 3:
		p.rod(roof_center + Vector3.UP * (0.14 + 0.32 * i), roof_center + Vector3.UP * (0.46 + 0.32 * i), 2.04 - i * 0.64, CORAL if i % 2 == 0 else RED, 1.32 - i * 0.64, 8)
	p.rod(roof_center + Vector3.UP, roof_center + Vector3.UP * 1.98, 0.058, HONEY)
	p.ball(roof_center + Vector3.UP * 2.03, Vector3.ONE * 0.2, SUN)
	p.box(roof_center + Vector3(0.49, 1.63, 0), Vector3(0.99, 0.48, 0.08), SUN, 0.032)
	p.box(roof_center + Vector3(0.85, 1.52, 0.05), Vector3(0.41, 0.43, 0.08), LEMON, 0.032)
	_chute(p)
	p.finish(self, "SunshineSlide")
	_sandbox()


func _chute(p: Paint) -> void:
	# Match the rider exactly along a cosine ramp, flat at both ends.
	var start := Vector3(11.5, 2.4, 5.6)
	for j in range(1, 21):
		var t := j / 20.0
		var end := Vector3(11.5, 0.1 + 1.15 * (1 + cos(PI * t)), 5.6 + 5 * t)
		var midpoint := (start + end) * 0.5
		var angle := atan2(start.y - end.y, end.z - start.z)
		var rot := Vector3.RIGHT * angle
		var length := start.distance_to(end)
		var floor_point := midpoint - Vector3.UP.rotated(Vector3.RIGHT, angle) * 0.092
		p.box(floor_point, Vector3(1.98, 0.19, length + 0.02), SUN, 0.0, rot)
		for side in [-1, 1]:
			var edge := Vector3(0.98 * side, 0.14, 0)
			p.box(midpoint + edge, Vector3(0.17, 0.57, length + 0.045), SUN, 0.0, rot)
			edge.y = 0.4
			p.rod(start + edge, end + edge, 0.115, LEMON)
			p.ball(end + edge, Vector3.ONE * 0.233, LEMON, Vector3.ZERO, 8)
		if j % 4 == 0:
			var t0 := (j - 4) / 20.0
			var prev_y := 0.1 + 1.15 * (1 + cos(PI * t0))
			var slope := atan2(prev_y - end.y, 1.0)
			var thick := 0.18
			var middle := Vector3(11.5, (prev_y + end.y) * 0.5, end.z - 0.5)
			_solid(middle - Vector3.UP.rotated(Vector3.RIGHT, slope) * thick / 2, Vector3(2.13, thick, 1.0 / cos(slope)), slope)
		start = end
	for side in [-1, 1]:
		var x: float = 11.5 + side * 0.88
		p.rod(Vector3(x, 0, 8.1), Vector3(x, 1.12, 8.1), 0.11, OAK)
		_solid(Vector3(x, 0.59, 8.1), Vector3(0.22, 1.18, 0.22))


func _sandbox() -> void:
	var p := Paint.new()
	p.box(Vector3(15.3, 0.02, 7.56), Vector3(2.93, 0.16, 3.91), Color("f6cf85"), 0.053)
	for s in [-1, 1]:
		p.box(Vector3(15.3 + 1.41 * s, 0.15, 7.56), Vector3(0.23, 0.33, 4.04), HONEY, 0.062)
		p.box(Vector3(15.3, 0.15, 7.56 + 1.89 * s), Vector3(2.71, 0.33, 0.23), HONEY, 0.062)
		for k in [-1, 1]:
			p.box(Vector3(15.3 + 1.22 * s, 0.33, 7.56 + 1.69 * k), Vector3(0.66, 0.12, 0.69), SEA if s == k else RED, 0.042)
	_solid(Vector3(15.3, 0.1, 7.56), Vector3(3.05, 0.22, 4))
	var castle := Vector3(15.31, 0.09, 7.08)
	var sand := Color("e9ac57")
	p.box(castle + Vector3.UP * 0.3, Vector3(1.23, 0.6, 0.73), sand, 0.055)
	for j in 3:
		var perch := castle + Vector3.RIGHT * ((j - 1) * 0.61)
		var height := 1.23 if j == 1 else 0.83
		p.rod(perch, perch + Vector3.UP * height, 0.342, sand, 0.238, 10)
		p.rod(perch + Vector3.UP * height, perch + Vector3.UP * (height + 0.34), 0.295, CORAL, 0.016, 10)
	p.rod(castle + Vector3(0, 0.39, 0.36), castle + Vector3(0, 0.39, 0.395), 0.19, OAK)
	p.box(castle + Vector3(0, 0.194, 0.38), Vector3(0.38, 0.391, 0.035), OAK)
	_solid(castle + Vector3.UP * 0.46, Vector3(1.7, 0.92, 0.8))
	var bucket := Vector3(14.88, 0.11, 8.31)
	p.rod(bucket, bucket + Vector3.UP * 0.39, 0.205, SEA, 0.28)
	p.ring(bucket + Vector3.UP * 0.39, 0.28, 0.042, LEMON)
	p.ring(bucket + Vector3.UP * 0.39, 0.255, 0.024, DEEP, Vector3(PI / 2, 0, 0))
	p.finish(self, "Sandcastle")
