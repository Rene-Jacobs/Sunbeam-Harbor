extends RefCounted
## Hand props live on the torso. The rig aims both wrists at their moving grips.
const P=preload("res://sculpt.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const GOLD=Color("ffc02b")
const METAL=Color("a4bed4")
const LEATHER=Color("98512f")

static func build(rig):
	var pivot=rig.joint(rig.torso,O)
	pivot.name="FieldKit"
	match rig.kind:
		1:
			var glass=P.new()
			glass.rod(-Y*.104,Y*.101,.025,LEATHER)
			glass.ring(Y*.201,.111,.014,GOLD,X*PI/2,32)
			glass.line([Vector3(.016,.27,0),Vector3(.044,.255,0),Vector3(.061,.234,0)],.009,Color("b8fcff"))
			glass.finish(pivot,"Loupe")
			var flower=P.new()
			flower.rod(Vector3(-.468,-.186,-.03),Vector3(-.466,.028,-.065),.008,Color("4b942e"))
			flower.daisy(Vector3(-.466,.028,-.065),.078)
			flower.finish(pivot,"Daisy")
		2,3:
			var book=rig.kind==3
			for s in [-1,1]:
				var page=P.new()
				var at=X*s*.131
				page.box(at,Vector3(.266,.328,.024),Color("bd3734") if book else Color("ffd48e"),.011)
				if book:
					page.box(at+Z*.023,Vector3(.245,.309,.031),Color("fff4c9"),.013)
					page.rod(-Y*.159,Y*.159,.024,Color("c32f28"))
					page.star(at-Z*.019,.085,GOLD)
					for edge in [-1,1]:
						page.box(Vector3(.232*s,.138*edge,-.014),Vector3(.056,.046,.011),GOLD,.005)
				else:
					page.ball(at+Y*.053-Z*.012,Vector3(.15,.092,.014),Color("81a858"),Z*.39)
					for i in 6:
						page.box(Vector3(s*(.019+i*.032),-.064+.029*sin(i*1.4),-.014),Vector3(.019,.009,.007),LEATHER,.003)
					for j in [-1,1]: page.box(at-Z*.022,Vector3(.014,.084,.009),Color("db3826"),.004,Z*j*.78)
				page.finish(pivot,"Page")
		5:
			var w=P.new()
			w.rod(-Y*.118,Y*.133,.026,METAL)
			w.ring(-Y*.128,.036,.013,METAL,X*PI/2)
			w.ball(Y*.131,Vector3(.145,.086,.051),METAL)
			for s in [-1,1]:
				w.box(Vector3(.056*s,.18,0),Vector3(.034,.091,.046),METAL,.015,Z*-.168*s)
			w.finish(pivot,"Spanner")
	pivot.hide()
	return pivot

static func pose(a,open:float):
	var kit=a.kit
	kit.visible=open>.02
	if not kit.visible: return
	kit.scale=Vector3.ONE*maxf(open,.01)
	if a.kind==1:
		kit.position=Vector3(.159,.129+.068*open,-.36)
		kit.rotation.z=.258+.073*sin(a.clock*3.)
	elif a.kind==5:
		kit.position=Vector3(.429,.244+.111*open,-.265)
		kit.rotation.z=-.26+.14*sin(a.clock*4.)
	else:
		kit.position=Vector3(0,.051+.139*open,-.382)
		kit.rotation.x=-.294
		for i in 2:
			kit.get_child(i).rotation.y=(1-2*i)*lerpf(1.45,.25,open)
