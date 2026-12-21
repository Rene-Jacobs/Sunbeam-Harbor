extends Node3D
## Interactive pieces share the cottage's beveled primitive palette.
const Paint=preload("res://props.gd").Paint
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK=Color("134964")
const RED=Color("f85443")
const GOLD=Color("ffb216")
const GREEN=Color("55c53d")
const TEAL=Color("15b0a8")
const WHITE=Color("fff5db")
const OAK=Color("a35734")
const GEARS=[Vector3(-8,0,13),Vector3(8,0,8)]
const DUCKS=[Vector3(-19,0,4),Vector3(16,0,3),Vector3(-4,0,22)]
const SHELLS=[Vector3(-22,0,-.5),Vector3(6,0,-21),Vector3(-15,0,23),Vector3(19,0,19),Vector3(0,0,24),Vector3(20,0,6)]
const YARD=Vector3(-12,0,18)
const NEST=Vector3(20,0,16)
const MARKET=Vector3(12,0,21)
const MOTOR=Vector3(-3.7,0,-1.5)
const PALETTE=[RED,GOLD,TEAL,Color("b488fa"),Color("fc81ac")]
var gear_nodes:=[]
var duck_nodes:=[]
var pond_friend
var shell_nodes:=[]
var row_tiles:=[]
var lanterns:=[]
var wheels:=[]
var canopy:MeshInstance3D
var blocks=Node3D.new()
var fruit=Node3D.new()
var shine=Node3D.new()
var cursor=Node3D.new()
var festival=Node3D.new()
var font:=SystemFont.new()
var time:=0.0

func _ready():
	font.font_names=["Arial Rounded MT Bold","Segoe UI"]
	font.font_weight=800
	for n in [blocks,fruit,shine,cursor,festival]: add_child(n)
	for pos in GEARS:
		gear_nodes.append(gear(pos+Y,1.3))
	for pos in DUCKS: duck_nodes.append(duck(pos))
	for pos in SHELLS: shell_nodes.append(shell(pos))
	duck(NEST-X*.35+Z*.35)
	pond_friend=duck(NEST+X*.4+Z*.35)
	var p=Paint.new()
	p.rod(NEST,NEST+Y*.13,1.9,Color("47d5de"),1.85,32)
	p.ring(NEST+Y*.1,1.82,.1,WHITE,Vector3.ZERO,32)
	for i in 7:
		var pos=NEST+Vector3(cos(i*TAU/7),.22,sin(i*TAU/7))*1.67
		p.ball(pos,Vector3(.47,.62,.4),GREEN)
	p.finish(self,"Pond")
	bridge()
	machine()
	yard()
	stall()
	# The final surprise is a giant rubber duck that floats over the bay.
	var giant=duck(Vector3(8.5,4.6,-23.4))
	giant.reparent(festival)
	giant.scale=Vector3.ONE*4.4
	giant.rotation.y=-.42
	festival.visible=false

func solid(pos:Vector3,size:Vector3):
	var body=StaticBody3D.new()
	add_child(body)
	body.position=pos
	var hit=CollisionShape3D.new()
	var box=BoxShape3D.new()
	box.size=size
	hit.shape=box
	body.add_child(hit)

func label3(where:Node3D, caption:String, pos:Vector3, scale_px:float, flat:=false):
	var label=Label3D.new()
	label.font=font
	label.font_size=90
	label.pixel_size=scale_px
	label.text=caption
	label.modulate=WHITE
	label.outline_modulate=INK
	label.outline_size=20
	label.position=pos
	if flat: label.rotation.x=-PI/2
	else: label.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	where.add_child(label)
	return label

func gear(pos:Vector3,s:float):
	var p=Paint.new()
	p.ring(Vector3.ZERO,.285,.108,GOLD,X*PI/2)
	p.ball(Vector3.ZERO,Vector3(.47,.47,.22),Color("fff16a"))
	for i in 8:
		var a=i*TAU/8
		p.box(Vector3(cos(a),sin(a),0)*.395,Vector3(.18,.14,.14),GOLD,.028,Z*a)
	var n=p.finish(self,"SunGear",.12)
	n.position=pos
	n.scale=Vector3.ONE*s
	return n

func duck(pos:Vector3):
	var p=Paint.new()
	var down=Color("ffdb32")
	p.ball(Y*.35,Vector3(.71,.61,.85),down)
	p.ball(Y*.72+Z*.19,Vector3(.68,.66,.66),down)
	p.ball(Y*.68+Z*.505,Vector3(.38,.14,.26),Color("ff7622"))
	p.ball(Y*.55-Z*.32,Vector3(.25,.24,.26),down)
	for i in [-1,1]:
		var a=Y*.78+X*i*.156+Z*.455
		p.ball(a,Vector3(.081,.112,.08),INK)
		p.ball(a+Y*.02+Z*.033,.026*Vector3.ONE,WHITE)
		p.ball(Y*.39+X*i*.314,Vector3(.16,.32,.49),GOLD,X*-.3)
	p.ball(Y*1.019+Z*.12,Vector3(.124,.21,.19),GOLD,X*.5)
	var n=p.finish(self,"Duckling")
	n.position=pos
	return n

func shell(pos):
	var p=Paint.new()
	for i in range(-3,4):
		var a=i*.32
		p.ball(Vector3(sin(a),cos(a),0)*.28,Vector3(.18,.62,.22),Color("ff7ba9") if i%2 else Color("ffd0ad"),Z*-a)
	p.ball(Z*.11,Vector3(.26,.26,.24),WHITE)
	var n=p.finish(self,"Pearl",.1)
	n.position=pos+Y*.53
	return n

func machine():
	var p=Paint.new()
	p.box(MOTOR+Y*.81,Vector3(4,1.65,1),TEAL,.18)
	p.box(MOTOR+Y*.95+Z*.47,Vector3(3.72,.92,.18),INK,.09)
	p.box(MOTOR+Y*.2,Vector3(4.12,.32,1.1),OAK,.1)
	# A sealed press replaces the five countable sockets. Only a solved
	# commission opens its cover. The two pickups power it, not the answer.
	p.box(MOTOR+Y*.95+Z*.59,Vector3(3.49,.76,.1),OAK,.05)
	for i in [-1,1]:
		for j in 3:
			p.box(MOTOR+Y*(.75+.2*j)+X*i*1.06+Z*.66,Vector3(.95,.075,.04),GOLD,.02)
	wheels.append(gear(MOTOR+Y*.95+Z*.69,.86))
	for i in 3:
		var at=MOTOR+X*(i-1)*1.15+Y*1.73
		p.rod(at-Y*.16,at+Y*.05,.34,INK)
		var glass=Paint.new()
		glass.ball(Vector3.ZERO,Vector3(.62,.72,.62),Color("fff55d"))
		var light=glass.finish(self,"Signal",.32)
		light.position=at+Y*.28
		lanterns.append(light)
		p.ball(at+Y*.18,Vector3(.58,.53,.58),Color("648194"))
	p.finish(self,"GearBox")
	solid(MOTOR+Y*.8,Vector3(4,1.6,1))

func bridge():
	solid(Vector3(0,-.22,-10),Vector3(6,.44,12.05))
	var p=Paint.new()
	for i in 2:
		var side=1-2*i
		p.box(Vector3(side*3,-.09,-10),Vector3(.24,.36,12),WHITE,.05)
		for j in 4:
			var pos=Vector3(side*3.07,0,-4-j*4)
			p.rod(pos-Y*.66,pos+Y*.72,.17,OAK)
			p.rod(pos+Y*.5,pos+Y*.72,.19,WHITE)
			p.ball(pos+Y*.8,.35*Vector3.ONE,GOLD)
	for r in 3:
		p.box(Vector3(0,-.1,-4.18-r*4),Vector3(6,.22,.38),WHITE,.03)
		for j in 3:
			var pos=Vector3((j-1)*1.97,0,-6-r*4)
			var t=Paint.new()
			t.box(Vector3(0,-.14,0),Vector3(1.91,.36,3.53),Color("36dadd"),.095)
			t.box(Vector3(0,.03,0),Vector3(1.73,.047,3.24),Color("81f4ee"),.02)
			for k in [-1,1]:
				t.box(Vector3(k*.89,.066,0),Vector3(.047,.03,2.99),WHITE)
			var tile=t.finish(self,"SeaGlass")
			tile.position=pos
			var mat=StandardMaterial3D.new()
			mat.albedo_color=Color("52e2eb")
			mat.roughness=.15
			mat.metallic=.12
			tile.material_override=mat
			var number=label3(tile,"",Y*.12-Z*.42,.0048,true)
			row_tiles.append([tile,number])
	p.finish(self,"BridgeFrame")

func refresh_bridge(rows:int, choices:Array):
	# Color only past the checkpoint. No answer or selection is passed in.
	for i in row_tiles.size():
		var row:=int(i/3)
		var active:=row==rows and choices.size()==3
		var tile=row_tiles[i]
		tile[0].material_override.albedo_color=Color("8bf165") if row<rows else (Color("65e4f7") if active else Color("30adc2"))
		tile[1].text=str(choices[i%3]) if active else ""
		tile[1].pixel_size=minf(.0061,1.68/maxf(1.0,font.get_string_size(tile[1].text,HORIZONTAL_ALIGNMENT_LEFT,-1,90).x))

func yard():
	var p=Paint.new()
	p.box(YARD-Y*.06,Vector3(6.3,.21,6.3),OAK,.075)
	for i in 4:
		for j in 4:
			p.box(cell(i,j)+Y*.043,Vector3(1.44,.08,1.44),Color("ffc57a") if (i+j)%2 else Color("ffdfa0"),.038)
	p.finish(self,"Workbench")
	var frame=Paint.new()
	for i in [-1,1]:
		frame.box(X*i*.68,Vector3(.067,.113,1.42),WHITE,.02)
		frame.box(Z*i*.68,Vector3(1.42,.113,.067),WHITE,.02)
	frame.finish(cursor,"Outline",.18)
	cursor.visible=false

func cell(i:int,j:int):
	return YARD+Vector3((i-1.5)*1.5,0,(j-1.5)*1.5)

func rebuild(items:Dictionary):
	for n in blocks.get_children(): n.queue_free()
	var p=Paint.new()
	for k in items:
		var origin=cell(int(k[0]),int(k[1]))
		var h=0
		for idx in items[k]:
			var at=origin+Y*(.694+1.21*h)
			p.box(at,Vector3(1.43,1.21,1.43),PALETTE[int(idx)],.097)
			for dx in [-.35,.35]:
				for dz in [-.35,.35]:
					var point=at+Vector3(dx,.591,dz)
					p.rod(point,point+Y*.08,.19,PALETTE[int(idx)])
			h+=1
		if h:
			var b=StaticBody3D.new()
			var col=CollisionShape3D.new()
			col.shape=BoxShape3D.new()
			col.shape.size=Vector3(1.43,1.21*h,1.43)
			b.add_child(col)
			blocks.add_child(b)
			b.position=origin+Y*(.61*h)
	if not p.points.is_empty(): p.finish(blocks,"BlockTower")

func stall():
	var p=Paint.new()
	p.box(MARKET+Y*.54,Vector3(4.6,1.08,1.7),OAK,.14)
	for i in [-1,1]:
		p.box(MARKET+X*i*2.12+Y*1.93+Z*.65,Vector3(.16,3.69,.16),OAK,.033)
	var shade=Paint.new()
	for i in 11:
		shade.box(MARKET+Y*3.53+X*(i-5)*.46,Vector3(.468,.21,2.45),WHITE if i%2 else RED,.07,X*-.18)
		shade.ball(MARKET+Y*3.18+X*(i-5)*.46-Z*1.14,Vector3(.46,.53,.16),WHITE if i%2 else RED)
	canopy=shade.finish(self,"Canopy")
	p.box(MARKET+Y*1.08,Vector3(4.8,.16,1.87),Color("ffda91"),.07)
	p.rod(MARKET+Y*1.18,MARKET+Y*1.94,.085,INK)
	p.ball(MARKET+Y*1.98,.32*Vector3.ONE,GOLD)
	p.finish(self,"Market")
	solid(MARKET+Y*.53,Vector3(4.6,1.08,1.7))

func fill_scale(delivered:bool):
	# Closed baskets conceal the counts. The beam is level and never reacts
	# to input. The market opens its display after the last order is checked.
	if fruit.get_child_count() and fruit.get_meta("delivered",false)==delivered: return
	fruit.set_meta("delivered",delivered)
	for child in fruit.get_children(): child.queue_free()
	var p=Paint.new()
	p.rod(MARKET+Vector3(1.2,1.97,0),MARKET+Vector3(-1.2,1.97,0),.055,INK)
	for side in [-1,1]:
		var dest=MARKET+Vector3(side*1.1,1.97,0)
		p.box(dest,Vector3(1.76,.12,1.22),TEAL,.06)
		p.box(dest+Y*.32,Vector3(1.5,.59,1.04),OAK,.08)
		for height in [.14,.56]:
			p.box(dest+Y*height,Vector3(1.56,.085,1.1),GOLD,.04)
		if not delivered: p.box(dest+Y*.635,Vector3(1.63,.16,1.14),TEAL,.06)
		var logo=dest+Y*.35-Z*.55
		p.ball(logo,Vector3(.34,.31,.12),RED)
		p.ball(logo+Y*.17+X*.071,Vector3(.17,.064,.062),GREEN,Z*.45)
		if delivered:
			for j in 8:
				var at=dest+Vector3((j%4-1.5)*.355,.68,(j/4-.5)*.48)
				p.ball(at,Vector3(.35,.33,.35),RED if j%3 else GREEN)
				p.ball(at+Vector3(.05,.166,0),Vector3(.16,.048,.07),GREEN,Z*.47)
	p.finish(fruit,"FruitCrates")

func _process(delta):
	time+=delta
	festival.position.y=sin(time*1.8)*.28
	for n in gear_nodes+shell_nodes:
		n.rotation.y=time*1.8
		n.position.y=(1.03 if n in gear_nodes else .53)+sin(time*2+n.position.x)*.13
	for i in wheels.size(): wheels[i].rotation.z=time*(1 if i%2==0 else -1)*.48
	for i in duck_nodes.size(): duck_nodes[i].rotation.z=sin(time*3+i)*.13
