## Sunbeam Harbor, in metres. Main island surface and both bridge ends sit at y=0.
extends Node3D

const Batch = preload("res://harbor_mesh.gd")
const CREAM := Color("#fff4d6")
const CORAL := Color("#ef5339")
const RED := Color("#b83425")
const AQUA := Color("#13989a")
const GOLD := Color("#ffbe24")
const INK := Color("#33445a")
const BARK := Color("#975231")
const WOOD := Color("#be7942")
const GRASS := Color("#8bd04d")
const LIGHTHOUSE := Vector3(0, 0, -25)
const UP := Vector3.UP
const FRONT := Vector3.BACK
const EAST := Vector3.RIGHT

var mesh := Batch.new()
var terrain := StaticBody3D.new()
var rng := RandomNumberGenerator.new()
var beacon := Node3D.new()
var bulb := StandardMaterial3D.new()
var lanterns := StandardMaterial3D.new()
var key := Node3D.new()
var active := false

func _ready() -> void:
	rng.seed = 7731
	terrain.name = "Solid"
	add_child(terrain)
	_ocean()
	_island(Vector3(0,0,13), Vector2(27,17))
	_island(Vector3(0,0,-24), Vector2(9,8))
	_lighthouse()
	_skyline()
	_town()
	_garden()
	set_lit(active)

func set_lit(on: bool) -> void:
	active = on
	beacon.visible = on
	bulb.emission_enabled = on
	bulb.albedo_color = Color("#ffea94") if on else Color("#3b8ba3")
	lanterns.emission_enabled = on
	set_process(on)

func _process(delta: float) -> void:
	beacon.rotate_y(delta*0.75)
	key.rotate_object_local(EAST, delta*0.63)

func _shape(shape: Shape3D, p: Vector3) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = p
	terrain.add_child(collider)

func _pillar(p: Vector3, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.height = height
	shape.radius = radius
	_shape(shape,p+UP*(height*0.5))

func _wall(p: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_shape(shape,p)

func _shader(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type spatial;\n" + code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

# Two rounded shorelines, stylized moving foam and wind streaks, no reflections.
func _ocean() -> void:
	var mat := _shader("""
		render_mode unshaded;
		varying vec2 p;
		void vertex() {
			p = VERTEX.xz;
		}
		float shore(vec2 q, vec2 half_box) {
			vec2 d = abs(q) - half_box + vec2(5.);
			return length(max(d,vec2(0.))) + min(max(d.x,d.y),0.) - 5.;
		}
		void fragment() {
			float t = TIME * 1.6;
			float d = min(shore(p-vec2(0.,13.),vec2(27.,17.)),shore(p+vec2(0.,24.),vec2(9.,8.)));
			float bend = sin(p.x*.67+p.y*.35+t*.56)+sin(p.y*1.1-p.x*.32+t*.49);
			float wind = sin(p.x*1.3-p.y*2.2+t+bend) + sin(p.y*4.1+p.x*2.3-t*0.63);
			float line = sin(5.7*p.y+t+wind*.9) + sin(p.x*3.1+p.y*1.1+t*.54+bend*1.3);
			float foam = 1. - smoothstep(.78,.89,d+wind*.07+sin(t)*.1);
			float wave = smoothstep(1.81,1.95,line) * (1.-smoothstep(7.,40.,d));
			vec3 c = mix(vec3(.09,.83,.85),vec3(.09,.43,.83),smoothstep(0.,38.,d));
			c += vec3(.02,.03,.03)*(line+wind*.6)*(1.-smoothstep(8.,62.,d));
			c = mix(c,vec3(.92,1.,1.),foam+.54*wave);
			c = mix(c,vec3(.49,.78,.98),smoothstep(60.,180.,d));
			ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
		}""")
	mesh.quad(Vector3(-190,-0.55,190),Vector3(190,-0.55,190),
			Vector3(190,-0.55,-190),Vector3(-190,-0.55,-190),Color.WHITE)
	mesh.finish(self,"Tide",false,mat)

# Each grass top has a single continuous walkable surface. Paths are painted here
# so they cannot overlap, shimmer, or cast shadows on each other.
func _ground() -> ShaderMaterial:
	return _shader("""
		varying vec2 p;
		void vertex() {
			p = VERTEX.xz;
		}
		void fragment() {
			float x = p.x, z = p.y;
			float v = sin(x*3.9-z*3.2) * sin(z*4.3+x*2.1);
			float ripple = .13*v + .26*cos(x*1.4+z*1.3)+.16*sin(x*2.0-z*.96);
			float path = abs(x-sin(z*.45)*.55)-2.25;
			if(z>-10.) {
				path = min(path,max(abs(z-13.4+sin(x*.64)*.52)-1.47,abs(x)-21.));
				path = min(path,max(abs(z-22.5+sin(x*.48)*.3)-1.55,abs(x)-14.));
				path = min(path,max(abs(abs(x)-10.)-1.12,23.-z));
				path = min(path,length(p-vec2(0.,13.5))-4.4);
				path = min(path,21.9-abs(x)+cos(z*.54)*.7);
			} else {
				path = min(path,length(p+vec2(0.,25.))-4.);
			}
			float tint = .5 + .27*sin(x*.72+z*.41) + .16*cos(x*1.6-z*1.1) + .07*v;
			vec3 grass = mix(vec3(.35,.67,.21),vec3(.57,.78,.23),tint);
			vec3 sand = mix(vec3(.91,.64,.41),vec3(.99,.81,.58),tint);
			vec3 c = mix(sand,grass,smoothstep(-.04,.04,path+ripple));
			ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
			ROUGHNESS = .99;
		}""")

func _island(center: Vector3, half_size: Vector2) -> void:
	var edge := PackedVector3Array()
	var hull := PackedVector3Array()
	for corner in 4:
		var tx := half_size.x-5.
		var tz := half_size.y-5.
		var pivot := center + Vector3(tx if corner==3 or corner==0 else -tx, 0,
				tz if corner<2 else -tz)
		for i in 7:
			var theta := (corner+i/6.0) * PI/2
			var p := pivot + Vector3(cos(theta),0,sin(theta))*5.
			edge.append(p)
			hull.append(p)
			hull.append(p-UP)
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	_shape(shape,Vector3.ZERO)
	for i in edge.size():
		mesh.tri(center,edge[(i+1)%edge.size()],edge[i],GRASS)
	mesh.finish(self,"Island",false,_ground())
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i+1)%edge.size()]
		var offset := Vector3(b.z-a.z,0.,a.x-b.x).normalized()
		var before := edge[(i-1+edge.size())%edge.size()]
		var after := edge[(i+2)%edge.size()]
		var start := (offset + Vector3(a.z-before.z,0.,before.x-a.x).normalized()).normalized()
		var end := (offset + Vector3(after.z-b.z,0.,b.x-after.x).normalized()).normalized()
		var count := ceili(a.distance_to(b)/1.9)
		for j in count:
			var u := a.lerp(b,float(j)/count)
			var v := a.lerp(b,float(j+1)/count)
			var hue := Color("#e6a772") if absf(u.x)>20.0 else Color("#8c8a9d")
			var f := start.lerp(end,float(j)/count)
			var g := start.lerp(end,float(j+1)/count)
			mesh.quad(v, v+g*.14-UP*.18, u+f*.14-UP*.18, u,
					Color("#ffd08a") if absf(u.x)>20 else GRASS)
			mesh.quad(v+g*.14-UP*.18,v+g*.38-UP,u+f*.38-UP,
					u+f*.14-UP*.18,hue.lightened(rng.randf_range(0.,.22)))
			if rng.randf()<.57 and absf(u.x)>3.6:
				var r := rng.randf_range(.28,.93)
				mesh.oval(u+offset*.48-UP*.47,Vector3(r,r*.74,r*.84),hue,6,3)
	mesh.finish(self,"Shore",false)

# A leaning striped tower with a key, arched windows and a brass gallery.
func _lighthouse() -> void:
	var tower := Transform3D(Basis(FRONT,-0.092), LIGHTHOUSE-UP*.32)
	mesh.space = tower
	_pillar(LIGHTHOUSE,3.17,7.5)
	for k in 5:
		var bottom := 3.2-k*.225
		mesh.tube(UP*(k*1.67),bottom,bottom-.225,1.67,CORAL if k%2==0 else CREAM,32,Basis.IDENTITY,false)
	mesh.tube(Vector3.ZERO,3.28,3.26,.63,Color("#dfb693"),32)
	mesh.tube(UP*.6,3.28,3.2,.14,Color("#f8d3a2"),32)
	for angle in [0., PI/2, -PI/2, PI]:
		var side := tower*Transform3D(Basis(UP,angle),Vector3.ZERO)
		mesh.space = side*Transform3D(Basis(EAST,-.132),Vector3(0,.26,3.24))
		_arch(.94,1.42,.24,CREAM)
		mesh.space = mesh.space.translated_local(FRONT*.18)
		_arch(.71,1.44,.115,Color("#146779"))
		mesh.space = mesh.space.translated_local(FRONT*.105)
		_arch(.63,1.45,.07,AQUA)
		mesh.rod(Vector3(0,1.56,.06),Vector3(0,1.56,.122),.31,GOLD,20)
		mesh.rod(Vector3(0,1.56,.12),Vector3(0,1.56,.15),.21,INK,20)
		for h in [0.,PI/2]:
			mesh.box(Vector3(0,1.56,.15),Vector3(.47,.055,.057),GOLD,Basis(FRONT,h))
		mesh.oval(Vector3(-.45,.94,.14),Vector3.ONE*.115,GOLD,8,5)
		for j in 2:
			var y := 3.03+j*3.47
			var turn := -.22 if j==0 else .27
			mesh.space = side*Transform3D(Basis(UP,turn),Vector3.ZERO)
			mesh.space *= Transform3D(Basis(EAST,-.132),Vector3(0,y,3.16-y*.134))
			_arch(.455,.64,.15,INK)
			mesh.space = mesh.space.translated_local(FRONT*.14)
			_arch(.336,.62,.05,Color("#ffe58c"))
			mesh.box(Vector3(0,.47,.06),Vector3(.68,.074,.061),INK)
			mesh.box(Vector3(0,.46,.06),Vector3(.068,.95,.061),INK)
			mesh.box(Vector3(0,.02,.017),Vector3(1.,.12,.26),INK)
	mesh.space = tower
	mesh.tube(UP*8.18,2.08,2.6,.32,RED,28)
	mesh.tube(UP*8.5,2.6,2.6,.24,CORAL,28)
	mesh.tube(UP*8.74,1.76,1.76,.83,RED,24)
	mesh.tube(UP*9.54,1.82,1.82,.18,INK,24)
	mesh.tube(UP*11.05,1.8,1.83,.2,INK,24)
	for k in 20:
		var a := Vector3(cos(k*TAU/20),0,sin(k*TAU/20))
		var b := Vector3(cos((k+1)*TAU/20),0,sin((k+1)*TAU/20))
		mesh.rod(a*2.42+UP*8.7,a*2.42+UP*9.61,.062,INK)
		mesh.rod(a*2.42+UP*9.54,b*2.42+UP*9.54,.084,INK)
		if k%2==0:
			mesh.rod(a*1.63+UP*9.63,a*1.63+UP*11.15,.088,INK)
	mesh.tube(UP*11.15,2.04,2.04,.21,RED,20)
	mesh.tube(UP*11.36,2.04,.29,1.09,CORAL,20)
	mesh.oval(UP*12.57,Vector3.ONE*.31,GOLD,10,6)
	mesh.rod(Vector3(2.28,5,0),Vector3(2.76,5,0),.82,INK,20)
	mesh.rod(Vector3(2.72,5,0),Vector3(4.53,5,0),.4,GOLD,20)
	for k in 8:
		var p := Vector3(2.77,5.+.66*cos(TAU*k/8),.66*sin(TAU*k/8))
		mesh.rod(p,p+EAST*.06,.064,Color("#e8b255"))
	mesh.finish(self,"WindupLighthouse")

	# Winding key can turn independently about the horizontal brass axle.
	add_child(key)
	key.name = "WindingKey"
	key.transform = tower.translated_local(Vector3(4.95,5,0))
	mesh.oval(Vector3.ZERO,Vector3(.73,.57,.45),GOLD,12,6)
	for s in [-1,1]:
		_key_loop(Vector3(0,s*.94,0))
	mesh.finish(key,"KeyLoops")
	mesh.space = tower
	mesh.tube(UP*9.6,1.58,1.58,1.57,Color.WHITE,24)
	bulb.emission = Color("#ffb743")
	bulb.emission_energy_multiplier = .85
	mesh.finish(self,"Lamp",false,bulb)
	add_child(beacon)
	beacon.name = "LighthouseBeam"
	beacon.transform = tower.translated_local(UP*10.4)
	var glow := _shader("""
		render_mode unshaded, cull_back, depth_draw_never;
		varying float radius;
		void vertex(){radius=length(VERTEX.xz);}
		void fragment(){
			ALBEDO=vec3(1.,.96,.65);
			ALPHA=.53*(1.-smoothstep(1.,32.,radius));
		}""")
	mesh.tube(EAST*1.6,.55,4.,31.,Color.WHITE,20,Basis(FRONT,-PI/2),false)
	mesh.finish(beacon,"Sunshine",false,glow)

# Beveled brass annulus, wound about local Z.
func _key_loop(center: Vector3) -> void:
	for k in 28:
		var a := Vector3(cos(TAU*k/28),sin(TAU*k/28),0)
		var b := Vector3(cos(TAU*(k+1)/28),sin(TAU*(k+1)/28),0)
		for j in 10:
			var u := TAU*j/10
			var v := TAU*(j+1)/10
			var x := .79+.35*cos(u)
			var y := .79+.35*cos(v)
			var p := center+FRONT*.31*sin(u)
			var q := center+FRONT*.31*sin(v)
			mesh.quad(p+a*x,p+b*x,q+b*y,q+a*y,GOLD)

func _arch(r: float, height: float, depth: float, color: Color) -> void:
	mesh.box(Vector3(0,height*.5,depth*.5),Vector3(r*2,height,depth),color)
	mesh.rod(UP*height,UP*height+FRONT*depth,r,color,24)

# Low-contrast silhouettes keep the play area legible. Paint distant light
# and haze per vertex so the peaks don't need distant realtime shadows.
func _distance_material() -> ShaderMaterial:
	return _shader("""
		render_mode unshaded;
		varying vec3 paint;
		void vertex(){
			float light = dot(NORMAL, vec3(-.32,.78,.53));
			vec3 shade = mix(vec3(.73,.83,.99),vec3(1.),smoothstep(-.84,.58,light));
			vec3 c = mix(COLOR.rgb*shade,vec3(.56,.82,1.),.12);
			paint = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
		}
		void fragment(){ALBEDO=paint;}
	""")

func _peak(base: Vector3, size: float) -> void:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var lean := Vector3(rng.randf_range(-.3,.3),0,rng.randf_range(-.31,.31))
	for k in 9:
		var a := Vector3(cos(k*TAU/9),0,sin(k*TAU/9))
		low.append(base+a*size*rng.randf_range(.71,1.04))
		high.append(base+(lean+a*rng.randf_range(.09,.22)+UP*rng.randf_range(.8,.95))*size)
	for k in 9:
		var j := (k+1)%9
		var v := 1. if k%2==0 else .8
		var a := low[k].lerp(high[k],.57*v)
		var b := low[j].lerp(high[j],.57*(1. if j%2==0 else .8))
		var c := low[k].lerp(high[k],.86*v)
		var d := low[j].lerp(high[j],.86*(1. if j%2==0 else .8))
		var stone := Color("#8a99c0") if k%3!=0 else Color("#b9b0c3")
		mesh.quad(low[k],a,b,low[j],stone if k%3 else Color("#4199a9"))
		mesh.quad(a,c,d,b,Color("#449c9d") if k%3!=2 else stone)
		mesh.quad(c,high[k],high[j],d,Color("#5ebca2"))
		mesh.tri(base+(lean+UP)*size,high[j],high[k],Color("#99df9b"))

func _skyline() -> void:
	for angle in [-2.83,-1.72,-.95,-.45,.59,1.42,2.39]:
		var center := Vector3(sin(angle),0,-cos(angle))*rng.randf_range(79.,111.)
		var size := rng.randf_range(9.,15.)
		_peak(center-UP,size)
		for j in 8:
			var drift := Vector3(cos(angle),0,sin(angle)) * (.79+rng.randf()*.61)
			var base := center+drift*(1. if j%2 else -1.)*size
			_peak(base-UP,size*rng.randf_range(.16,.61))
	var haze := _distance_material()
	mesh.finish(self,"DistantIsles",false,haze)
	# Small sailboats help convey the scale of the ocean.
	for p in [Vector3(-31,-.69,-32), Vector3(36,-.69,-9), Vector3(-43,-.69,21)]:
		mesh.tube(p,1.1,1.63,.84,CORAL,9)
		mesh.tube(p+UP*.80,1.62,1.67,.17,CREAM,9)
		mesh.rod(p,p+UP*4.87,.074,BARK)
		for s in [-1.,1.]:
			var a: Vector3 = p+Vector3(.09*s,1.17,0.)
			var b: Vector3 = a+Vector3(1.6*s,.1,0.)
			var c: Vector3 = a+UP*(3.60 if s<0 else 2.96)
			mesh.tri(a,b,c,CREAM if s<0 else GOLD)
			mesh.tri(c,b,a,CREAM if s<0 else GOLD)
	mesh.finish(self,"Boats",false)
	for j in 16:
		var theta := TAU*(j+.5)/16.
		var center := Vector3(sin(theta)*114.,rng.randf_range(12.,36.),-cos(theta)*114.)
		var side := Vector3(cos(theta),0,sin(theta))
		var size := rng.randf_range(4.,8.4)
		for k in [-2.,-1.,0.,1.,2.]:
			var w: float = (1.-absf(k)*.25)*size
			var p: Vector3 = center+side*size*k*.85+UP*w*.4
			mesh.oval(p,Vector3(w*1.39,w*.74,w*1.28),Color("#fffafa"),8,4)
	mesh.finish(self,"CottonClouds",false,haze)


# Three distinct shop fronts facing the village square.
func _town() -> void:
	_shop(-10.,3.45,Color("#4cc4b7"),CORAL,0)
	_shop(0.,4.25,Color("#ffce67"),Color("#137899"),1)
	_shop(10.,3.68,Color("#f2857f"),Color("#457ecc"),2)
	# Festival pennants strung between the eaves.
	for k in [-1.,1.]:
		var tip := Vector3(k*2.65,4.46,24.58)
		for j in 12:
			var t := (j+1.)/12.
			var p := Vector3(k*(2.65+4.7*t),4.46-.68*t-.72*sin(t*PI),24.58)
			mesh.rod(tip,p,.024,BARK,5)
			if j%2==0:
				var color: Color = [CREAM,GOLD,AQUA,CORAL][j/2%4]
				var v := (tip+p)*.5-UP*.48+FRONT*.09
				mesh.tri(tip,p,v,color)
				mesh.tri(tip,v,p,color)
			tip = p
	mesh.finish(self,"MarketStreet")
	# Bring all six storefront lanterns to life with a single emissive material.
	for x in [-10.,0.,10.]:
		for s in [-1.,1.]:
			mesh.tube(Vector3(x+s*3.34,1.61,24.59),.138,.182,.33,CREAM,6)
	lanterns.albedo_color = Color("#ffd795")
	lanterns.emission = Color("#ffc74c")
	lanterns.emission_energy_multiplier = .8
	mesh.finish(self,"MarketLights",false,lanterns)
	for s in [-1,1]:
		_palm(Vector3(24.*s,0.,19.9),.93)
		_palm(Vector3(21.5*s,0.,3.),1.08)
		_palm(Vector3(24.*s,0.,.9),.72)
		_parasol(Vector3(23.*s,0.,8.9),CORAL if s<0 else AQUA)
		_parasol(Vector3(22.*s,0.,24.7),GOLD if s<0 else CORAL)
	mesh.finish(self,"Beach")

func _shop(x: float, height: float, color: Color, accent: Color, symbol: int) -> void:
	var p := Vector3(x,0.,27.12)
	_wall(p+UP*height*.5,Vector3(7.,height,4.15))
	mesh.space = Transform3D(Basis(UP,PI),p)
	mesh.box(UP*height*.5,Vector3(7.,height,4.15),color)
	mesh.box(UP*.22,Vector3(7.1,.5,4.24),CREAM)
	mesh.box(UP*height,Vector3(7.28,.25,4.4),CREAM)
	# Pitched roofs and a little cupola clock above the awning.
	for z in [-2.07,2.07]:
		var apex := Vector3(0.,height+2.1,z)
		var right := Vector3(3.5,height,z)
		var left := Vector3(-3.5,height,z)
		mesh.tri(left,right,apex,color)
		mesh.tri(left,apex,right,color)
	for side in [-1.,1.]:
		var slope := Basis(FRONT,-side*.54)
		mesh.box(Vector3(side*1.91,height+1.,0),Vector3(4.64,.29,5.17),accent,slope)
		mesh.box(Vector3(side*1.91,height+.94,2.6),Vector3(4.7,.23,.15),CREAM,slope)
		for j in 6:
			var at := Vector3(side*(.32+j*.63),height+2.32-(.32+j*.63)*.6,0)
			mesh.box(at,Vector3(.8,.09,5.13),accent.lightened(.06*(j%2)),slope)
		mesh.box(Vector3(side*3.36,height*.5,2.113),Vector3(.22,height,.17),CREAM)
		var lantern := Vector3(side*3.34,1.61,2.53)
		mesh.rod(lantern+UP*.57,lantern+UP*.57-FRONT*.42,.047,INK)
		mesh.rod(lantern+UP*.57,lantern+UP*.37,.042,INK)
		mesh.tube(lantern+UP*.33,.234,.064,.157,INK,6)
		mesh.tube(lantern-UP*.11,.055,.178,.11,INK,6)
		for k in 6:
			var f := Vector3(cos(TAU*k/6),0,sin(TAU*k/6))
			mesh.rod(lantern+f*.138,lantern+f*.182+UP*.33,.023,INK,4)
		mesh.box(Vector3(side*2.03,1.5,2.131),Vector3(1.88,1.78,.2),CREAM)
		mesh.box(Vector3(side*2.03,1.5,2.229),Vector3(1.64,1.56,.11),Color("#6adce1"))
		mesh.box(Vector3(side*2.03,1.5,2.299),Vector3(.11,1.61,.09),CREAM)
		mesh.box(Vector3(side*2.03,1.80,2.299),Vector3(1.76,.09,.09),CREAM)
		mesh.box(Vector3(side*2.03,.67,2.35),Vector3(2.04,.16,.54),WOOD)
		for n in [-1.,0.,1.]:
			mesh.oval(Vector3(side*2.03+n*.5,.87,2.39),Vector3(.33,.22,.24),GRASS.darkened(.13),7,3)
			mesh.oval(Vector3(side*2.03+n*.5,1.,2.48),Vector3.ONE*.143,GOLD if n==0 else CREAM,6,3)
	mesh.rod(Vector3(0,height+2.22,-2.61),Vector3(0,height+2.22,2.61),.16,accent)
	mesh.box(Vector3(-2.05,height+1.27,-.8),Vector3(.79,1.72,.79),color)
	mesh.box(Vector3(-2.05,height+2.04,-.8),Vector3(.98,.25,.98),CREAM)
	for j in 13:
		var stripe := accent if j%2==0 else CREAM
		mesh.box(Vector3((j-6)*.5,2.89,2.54),Vector3(.5,.095,1.16),stripe,Basis(EAST,.42))
		mesh.box(Vector3((j-6)*.5,2.55,3.063),Vector3(.5,.21,.086),stripe)
		mesh.rod(Vector3((j-6)*.5,2.466,3.027),Vector3((j-6)*.5,2.466,3.103),.249,stripe,12)
	mesh.box(Vector3(0.,1.16,2.12),Vector3(1.57,2.32,.22),CREAM)
	mesh.box(Vector3(0.,1.1,2.244),Vector3(1.32,2.2,.11),accent)
	mesh.box(Vector3(0.,1.51,2.32),Vector3(.88,.76,.045),Color("#ffde82"))
	mesh.oval(Vector3(.48,.91,2.37),Vector3.ONE*.093,GOLD,8)
	# Signs use a sun, clock and heart instead of written words.
	var sign_at := Vector3(0.,height+.72,2.1)
	mesh.rod(sign_at,sign_at+FRONT*.16,.75,accent,24)
	mesh.rod(sign_at,sign_at+FRONT*.21,.63,CREAM,24)
	sign_at.z += .24
	if symbol==1:
		for i in 12:
			var v := Vector3(cos(TAU*i/12),sin(TAU*i/12),0.)
			mesh.rod(sign_at+v*.5,sign_at+v*.56,.035,INK)
		mesh.rod(sign_at,sign_at+Vector3(-.19,.22,0.),.056,INK)
		mesh.rod(sign_at,sign_at+Vector3(.29,.3,0.),.041,INK)
		mesh.oval(sign_at,Vector3.ONE*.094,CORAL)
	elif symbol==0:
		mesh.rod(sign_at,sign_at+FRONT*.1,.28,GOLD,16)
		for i in 8:
			var v := Vector3(cos(TAU*i/8),sin(TAU*i/8),0.)
			mesh.rod(sign_at+v*.35,sign_at+v*.49,.051,GOLD)
	else:
		for s in [-1.,1.]:
			mesh.oval(sign_at+EAST*s*.183+UP*.11,Vector3(.265,.265,.1),CORAL,12,6)
		mesh.box(sign_at-UP*.075,Vector3(.52,.52,.072),CORAL,Basis(FRONT,PI/4))
	mesh.space = Transform3D.IDENTITY

func _parasol(p: Vector3, color: Color) -> void:
	_pillar(p,.09,2.2)
	mesh.rod(p,p+UP*2.6,.071,WOOD)
	mesh.oval(p+UP*2.67,Vector3.ONE*.109,GOLD)
	for i in 12:
		var a := Vector3(cos(TAU*i/12),0,sin(TAU*i/12))
		var b := Vector3(cos(TAU*(i+1)/12),0,sin(TAU*(i+1)/12))
		var stripe := color if i%2==0 else CREAM
		mesh.tri(p+UP*2.65,p+UP*2.13+b*1.5,p+UP*2.13+a*1.5,stripe)
		mesh.tri(p+UP*2.65,p+UP*2.13+a*1.5,p+UP*2.13+b*1.5,stripe)
		mesh.quad(p+UP*2.+a*1.5,p+UP*2.13+a*1.5,p+UP*2.13+b*1.5,p+UP*2.+b*1.5,stripe)
	var mat := p+Vector3(.4,.016,-.35)
	mesh.box(mat,Vector3(1.09,.012,2.),CREAM)
	for i in [-.74,-.64,.64,.74]:
		mesh.box(mat+Vector3(0,.01,i),Vector3(1.09,.009,.08),color)

func _palm(p: Vector3, s: float) -> void:
	_pillar(p,.25,2.6*s)
	var pivot := p+Vector3(.05,1.6,0.)*s
	var top := p+Vector3(.62,3.25,0.)*s
	mesh.rod(p,pivot,.27*s,WOOD,8,.2*s)
	mesh.rod(pivot-UP*.13,top,.205*s,BARK,8,.12*s)
	for i in 9:
		var angle := TAU*i/9
		var f := Vector3(cos(angle),0,sin(angle))*s
		var right := Vector3(f.z,0,-f.x)
		var center := top+f*.93+UP*(.54*(i%2)+.17)*s
		var tip := top+f*2.47+UP*(1.01*(i%2)-.55)*s
		var leaf := Color("#3ba852") if i%2==0 else Color("#86c937")
		for sign_x in [-1.,1.]:
			var side: Vector3 = center+right*.44*sign_x-UP*.17*s
			mesh.tri(top,side,center,leaf)
			mesh.tri(top,center,side,leaf)
			mesh.tri(tip,side,center,leaf)
			mesh.tri(tip,center,side,leaf)
	for i in 3:
		mesh.oval(top+Vector3(cos(i*2.)*.22,-.16,sin(i*2.)*.22),Vector3.ONE*.23*s,WOOD,6,4)


func _garden() -> void:
	_tree(Vector3(-6,0,-23),.83)
	for s in [-1.,1.]:
		_rope_fence(Vector3(s*4.,0,-16.72),Vector3(s*7.,0,-18.45),2)
		_rope_fence(Vector3(s*7.,0,-18.45),Vector3(s*8.27,0,-24.),3)
		_blossoms(Vector3(s*3.32,0.,-18.11),CORAL,1.07)
		_blossoms(Vector3(s*2.51,0.,-20.94),CREAM,.82)
		_blossoms(Vector3(s*5.9,0.,-22.),GOLD,1.05)
	mesh.finish(self,"KeeperGarden")
	for s in [-1.,1.]:
		for p in [Vector3(6.9,0.,-.55),Vector3(16.8,0.,-1.73),Vector3(19.,0.,7.8),
				Vector3(19.4,0.,23.),Vector3(17.4,0.,27.6)]:
			_tree(Vector3(s*p.x,0,p.z),rng.randf_range(.82,1.21))
		_tree(Vector3(s*18.88,0.,11.54),.67)
		_rope_fence(Vector3(s*8.,0.,-3.2),Vector3(s*15.,0.,-3.2),4)
		for p in [Vector3(3.7,0,-2.7),Vector3(4.,0.,5.5),Vector3(5.3,0.,10.9),
				Vector3(2.6,0.,18.4),Vector3(19.,0.,10.7),Vector3(17.5,0.,19.1),
				Vector3(3.8,0.,20.),Vector3(14.,0.,24.),Vector3(16.,0.,-1.6),
				Vector3(7.4,0.,-1.73),Vector3(20.1,0.,4.)]:
			var color: Color = [CREAM,CORAL,GOLD][rng.randi_range(0,2)]
			_blossoms(Vector3(p.x*s,0,p.z),color,rng.randf_range(.65,1.09))
		mesh.finish(self,"Orchard")
	# Inlaid stones and little grass blades break up the long walks.
	for j in 42:
		var z := rng.randf_range(-3.6,24.)
		var p := Vector3(rng.randf_range(-1.3,1.3)+.55*sin(z*.45),0.,z)
		if j>=28:
			p.x = rng.randf_range(-18.,18.)
			p.z = 13.41-.52*sin(p.x*.64)+rng.randf_range(-.77,.77)
		if j<6:
			p.z = -16.44-.79*j
		var d := rng.randf_range(.073,.29)
		mesh.oval(p,Vector3(d,.031,d*.8),Color("#d99373").lightened(rng.randf_range(.05,.55)),6,3)
	for j in 124:
		var p := Vector3(rng.randf_range(-21.,21.),0.,rng.randf_range(-2.9,22.8))
		if absf(p.x)<3.4 or absf(p.z-13.4)<2.4 or (absf(p.x)>6.7 and absf(p.x)<17.5 and p.z>1.9):
			continue
		for n in 5:
			var h := rng.randf_range(.08,.27)
			var start := p+Vector3(rng.randf_range(-.33,.33),0.,rng.randf_range(-.33,.33))
			mesh.rod(start,start+Vector3(rng.randf_range(-.08,.08),h,.047),.053,
					Color("#b1d944") if n%2==0 else Color("#5ba33b"),4,0.)
	mesh.finish(self,"Pebbles",false)

func _tree(p: Vector3, s: float) -> void:
	_pillar(p,.43*s,3.7*s)
	var joint := p+Vector3(-.22,1.82,.01)*s
	var head := p+Vector3(.23,3.66,0.)*s
	mesh.rod(p,joint,.49*s,BARK,7,.35*s)
	mesh.rod(joint-UP*.19,head,.38*s,BARK,7,.21*s)
	for k in 5:
		var f := Vector3(cos(k*1.26),0.,sin(k*1.26))
		mesh.rod(p+UP*.7*s,p+f*.82*s,.27*s,BARK,6,.1*s)
		var branch := joint+f*1.49*s+UP*.94*s
		var end := branch+f*.38*s+UP*.98*s
		mesh.rod(joint+UP*.38*s,branch,.23*s,BARK,6,.171*s)
		mesh.rod(branch-UP*.08,end,.19*s,BARK,6,.084*s)
		var color: Color = [Color("#388d41"),Color("#62b831"),Color("#84c92a")][k%3]
		var r := rng.randf_range(1.03,1.45)*s
		mesh.oval(end,Vector3(r*1.21,r,r*1.16),color,7,4)
		mesh.oval(end+f*.91*s-UP*.37*s,Vector3(.61,.58,.54)*s,color.lightened(.09),6,4)
		if k%2==0:
			mesh.oval(end-UP*r*.69+f*.61*s,Vector3.ONE*.205*s,Color("#ff9632"),7,5)
	mesh.oval(head+UP*.85*s,Vector3(2.11,1.46,2.12)*s,Color("#7cc538"),9,5)

func _blossoms(p: Vector3, col: Color, s: float) -> void:
	for k in 5:
		var theta := TAU*k/5.
		var leaf := Vector3(cos(theta),0.,sin(theta))
		var spin := Basis(UP,-theta) * Basis(FRONT,.57)
		mesh.oval(p+leaf*.42*s+UP*.2*s,Vector3(.53,.23,.29)*s,
				Color("#429b35") if k%2==0 else Color("#70ba32"),6,3,spin)
	for k in 3:
		var theta := TAU*k/3.+1.5
		var f := Vector3(cos(theta),0.,sin(theta))
		var core := p+f*.32*s+UP*(.55+.14*(k%2))*s
		var basis := Basis(UP,PI*.5-theta)*Basis(EAST,-.71)
		for j in 5:
			var r := basis*Basis(FRONT,TAU*j/5.)
			mesh.oval(core+r.x*.161*s,Vector3(.174,.126,.085)*s,col,5,3,r)
		mesh.oval(core+basis.z*.081*s,Vector3(.107,.107,.081)*s,GOLD if col!=GOLD else Color("#b65619"),6,4,basis)

func _rope_fence(a: Vector3, b: Vector3, count: int) -> void:
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		mesh.box(p+UP*.47,Vector3(.22,1.,.22),WOOD)
		mesh.box(p+UP*.95,Vector3(.26,.13,.26),Color("#ebad6b"))
		if i<count:
			var q := a.lerp(b,float(i+1)/count)
			for h in [.43,.82]:
				var middle: Vector3 = (p+q)*.5+UP*(h-.15)
				mesh.rod(p+UP*h,middle,.051,Color("#db8a43"),6)
				mesh.rod(middle,q+UP*h,.051,Color("#db8a43"),6)
