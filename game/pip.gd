extends Node3D
## Pip faces the local -Z axis. Animation leaves the gameplay transform alone.

const Paint = preload("res://props.gd").Paint
const NAVY := Color("23324c")
const INK := Color("12192a")
const FEATHERS := Color("344766")
const WHITE := Color("fff6e6")
const TANGERINE := Color("ff7134")
const RED := Color("ef482d")
const SUN := Color("ffbc0c")
const LEMON := Color("ffdc42")
const LEATHER := Color("994a29")
const SUEDE := Color("cc6932")
const DARK := Color("613325")
const BRASS := Color("ffa719")

var chest := Node3D.new()
var head: MeshInstance3D
var eyes: MeshInstance3D
var wings: Array[MeshInstance3D] = []
var time := 0.0


func _ready() -> void:
	chest.name = "Breathing"
	add_child(chest)
	_boots()
	_overalls()
	_face()
	_wing(-1)
	_wing(1)
	_process(0.0)


func _boots() -> void:
	var p := Paint.new()
	for s in [-1, 1]:
		var foot := Vector3(s * 0.168, 0, 0)
		p.rod(foot + Vector3.UP * 0.133, foot + Vector3.UP * 0.37, 0.074, INK)
		p.box(foot + Vector3(0, 0.027, -0.059), Vector3(0.265, 0.054, 0.385), DARK, 0.024)
		p.box(foot + Vector3(0, 0.11, -0.058), Vector3(0.269, 0.151, 0.39), SUN, 0.068)
		p.rod(foot + Vector3.UP * 0.105, foot + Vector3.UP * 0.261, 0.121, SUN, 0.13)
		p.ring(foot + Vector3.UP * 0.259, 0.123, 0.021, LEMON)
		p.rod(foot + Vector3.UP * 0.26, foot + Vector3.UP * 0.263, 0.11, DARK)
		p.ball(foot + Vector3(-0.047, 0.167, -0.214), Vector3(0.072, 0.024, 0.021), LEMON)
	p.finish(self, "BigRainBoots")


func _overalls() -> void:
	var p := Paint.new()
	p.ball(Vector3(0, 0.563, 0.021), Vector3(0.727, 0.659, 0.63), NAVY, Vector3.ZERO, 22)
	p.ball(Vector3(0, 0.515, -0.088), Vector3(0.651, 0.521, 0.497), WHITE, Vector3.ZERO, 22)
	p.ball(Vector3(0, 0.46, 0.295), Vector3(0.319, 0.135, 0.405), INK, Vector3(-0.25, 0, 0))
	# Leather cross-back suspenders and utility belt.
	p.rod(Vector3(0, 0.462, 0), Vector3(0, 0.532, 0), 0.353, LEATHER, 0.369, 24)
	for side in [-1, 1]:
		var bib := Vector3(side * 0.153, 0.53, -0.30)
		var buckle := Vector3(side * 0.176, 0.655, -0.24)
		var shoulder := Vector3(side * 0.237, 0.765, -0.08)
		var back := Vector3(side * 0.165, 0.688, 0.256)
		p.rod(bib, buckle, 0.038, SUEDE)
		p.rod(buckle, shoulder, 0.038, SUEDE)
		p.ball(buckle, Vector3.ONE * 0.078, BRASS)
		p.rod(shoulder, back, 0.038, LEATHER)
		p.rod(back, Vector3(-side * 0.105, 0.5, 0.322), 0.033, LEATHER)
	p.box(Vector3(0, 0.47, -0.31), Vector3(0.439, 0.213, 0.076), LEATHER, 0.037)
	for side in [-1, 1]:
		p.ball(Vector3(0.175 * side, 0.545, -0.354), Vector3.ONE * 0.033, BRASS)
		var pocket := Vector3(side * 0.098, 0.45, -0.359)
		p.box(pocket, Vector3(0.16, 0.152, 0.061), SUEDE, 0.028)
		p.box(pocket + Vector3.UP * 0.065, Vector3(0.174, 0.036, 0.07), Color("e5874d"), 0.012)
	# A short wrench and a carpenter's pencil poke out of the pockets.
	var metal := Color("7c97aa")
	p.rod(Vector3(-0.09, 0.515, -0.354), Vector3(-0.116, 0.599, -0.354), 0.022, metal)
	p.ball(Vector3(-0.116, 0.605, -0.353), Vector3(0.115, 0.061, 0.041), metal)
	for side in [-1, 1]:
		p.box(Vector3(-0.117 + side * 0.044, 0.633, -0.354), Vector3(0.028, 0.071, 0.039), metal, 0.011, Vector3(0, 0, -side * 0.14))
	p.rod(Vector3(0.092, 0.52, -0.351), Vector3(0.115, 0.6, -0.351), 0.018, SUN, -1, 7)
	p.rod(Vector3(0.115, 0.6, -0.351), Vector3(0.121, 0.625, -0.351), 0.018, RED)
	p.finish(chest, "ToolBelt")


func _face() -> void:
	var p := Paint.new()
	p.ball(Vector3.ZERO, Vector3(0.692, 0.582, 0.591), NAVY, Vector3.ZERO, 24)
	p.ball(Vector3(0, -0.065, -0.126), Vector3(0.607, 0.401, 0.395), WHITE, Vector3.ZERO, 20)
	for s in [-1, 1]:
		p.ball(Vector3(0.128 * s, -0.017, -0.179), Vector3(0.362, 0.394, 0.294), WHITE, Vector3(0, -0.29 * s, 0.16 * s), 20)
		p.ball(Vector3(0.199 * s, -0.077, -0.313), Vector3(0.099, 0.049, 0.022), Color("ff997f"), Vector3(0, -s * 0.48, 0.07 * s))
	# The open smile sits between the two halves of the bill.
	p.ball(Vector3(0, -0.114, -0.369), Vector3(0.179, 0.105, 0.157), DARK, Vector3(-0.25, 0, 0))
	p.ball(Vector3(0, -0.139, -0.414), Vector3(0.101, 0.043, 0.086), Color("fa6b6c"))
	p.ball(Vector3(0, -0.164, -0.375), Vector3(0.16, 0.045, 0.195), TANGERINE, Vector3(-0.17, 0, 0))
	p.ball(Vector3(0, -0.054, -0.347), Vector3(0.239, 0.162, 0.235), TANGERINE)
	p.ball(Vector3(0, -0.06, -0.398), Vector3(0.209, 0.143, 0.197), SUN)
	p.ball(Vector3(0, -0.074, -0.439), Vector3(0.193, 0.12, 0.158), RED)
	_goggles(p)
	head = p.finish(chest, "GogglesAndSmile")
	head.position.y = 0.99
	var e := Paint.new()
	for s in [-1, 1]:
		var eye := Vector3(s * 0.143, 0, -0.334)
		e.ball(eye, Vector3(0.067, 0.094, 0.034), INK, Vector3(0, -s * 0.3, 0))
		e.ball(eye + Vector3(0.009, 0.017, -0.014), Vector3.ONE * 0.026, Color.WHITE)
	eyes = e.finish(head, "Eyes")
	eyes.position.y = 0.017


func _goggles(p: Paint) -> void:
	for s in [-1, 1]:
		# Straps run along the temples. The goggle lenses angle up and out.
		p.rod(Vector3(0.246 * s, 0.215, -0.124), Vector3(0.322 * s, 0.088, -0.019), 0.045, LEATHER)
		p.rod(Vector3(0.322 * s, 0.088, -0.019), Vector3(0.316 * s, 0.012, 0.083), 0.045, LEATHER)
		p.rod(Vector3(0.316 * s, 0.012, 0.083), Vector3(0.185 * s, 0.013, 0.233), 0.045, LEATHER)
		p.ball(Vector3(0.357 * s, 0.095, -0.025), Vector3.ONE * 0.043, BRASS)
		var rim := Vector3(s * 0.14, 0.224, -0.152)
		var axis := Vector3(s * 0.354, 0.567, -0.741).normalized()
		p.rod(rim - axis * 0.065, rim, 0.137, DARK, 0.13, 10)
		p.rod(rim, rim + axis * 0.044, 0.131, BRASS, 0.123, 10)
		p.rod(rim + axis * 0.044, rim + axis * 0.051, 0.092, Color("29bad2"), 0.088, 10)
		var gleam := rim + axis * 0.055
		p.ball(gleam + Vector3(0.018, 0.025, 0.022), Vector3(0.075, 0.023, 0.023), Color("bcfcff"), Vector3(0, -s * 0.37, 0.46))
	p.rod(Vector3(-0.186, 0.01, 0.23), Vector3(0.186, 0.01, 0.23), 0.048, LEATHER)
	p.rod(Vector3(-0.05, 0.23, -0.182), Vector3(0.05, 0.23, -0.182), 0.029, BRASS)


func _wing(side: int) -> void:
	var p := Paint.new()
	p.ball(Vector3(0.046 * side, -0.132, 0), Vector3(0.168, 0.364, 0.228), NAVY, Vector3(0, 0, side * 0.28))
	for j in 3:
		p.ball(Vector3(0.081 * side, -0.252 - (0.036 if j == 1 else 0), (j - 1) * 0.064), Vector3(0.12, 0.225, 0.088), FEATHERS, Vector3((1 - j) * 0.27, 0, side * 0.27))
	var arm := p.finish(chest, "RightWing" if side < 0 else "WavingWing")
	arm.position = Vector3(0.297 * side, 0.69, -0.013)
	wings.append(arm)


func _process(delta: float) -> void:
	time += delta
	var wave := 1.0 - smoothstep(0.63, 1.38, absf(fposmod(time + 3.0, 6.0) - 3.0))
	var breath := sin(time * 3.25)
	chest.position.y = 0.012 * breath
	head.rotation.z = 0.055 * sin(time * 1.75) - 0.09 * wave
	head.rotation.y = 0.135 * sin(time * 1.36)
	head.position.y = 0.99 + 0.006 * breath
	eyes.scale.y = 0.09 + 0.91 * smoothstep(0.016, 0.085, absf(fposmod(time, 3.85) - 1.91))
	wings[0].rotation.z = -0.18 + 0.08 * breath
	wings[1].rotation.z = 0.18 + wave * (1.75 + 0.32 * sin(time * 13.5))
	wings[1].rotation.x = 0.13 + 0.17 * wave
