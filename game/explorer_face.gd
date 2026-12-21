extends RefCounted
## Local -Z is forward. Keep eye and expression pivots relative to the skull.
const P=preload("res://sculpt.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const INK=Color("151b36")
const WHITE=Color("fffdf5")
const CREAM=Color("ffe4be")
const HONEY=Color("ffc317")
const RED=Color("ee3831")
const BROWN=Color("64341f")
const BLUE=Color("193f89")
var a
var kind:int
var fur:Color

func build(rig) -> void:
	a=rig
	kind=a.kind
	fur=a.fur
	var p=P.new()
	p.loft([[-.272,0,0],[-.25,.17,.16],[-.203,.263,.233],[-.134,.318,.278],
		[-.047,.338,.299],[.061,.319,.291],[.17,.268,.252],[.255,.178,.18],[.293,.092,.086],[.304,0,0]],fur,40,4)
	match kind:
		0: _captain(p)
		1: _bunny(p)
		2: _fox(p)
		3: _bear(p)
		4: _seal(p)
		5: _puffin(p)
	p.finish(a.head,"Cheeks")
	_expression()

func _captain(p) -> void:
	# A single wide muzzle with two small lip pads.
	p.loft([[-.266,.01,.01,0,-.086],[-.24,.156,.115,0,-.094],[-.19,.246,.163,0,-.148],
		[-.108,.298,.16,0,-.17],[-.048,.273,.134,0,-.18],[-.019,.172,.08,0,-.215],[-.008,0,0,0,-.24]],CREAM,36)
	for s in [-1,1]:
		p.ball(Vector3(.306*s,.101,0),Vector3(.158,.17,.115),fur,O,22)
		p.ball(Vector3(.311*s,.101,-.034),Vector3(.104,.111,.066),Color("f39877"),O,20)
		for j in 2:
			p.line([Vector3(.186*s,-.096-.035*j,-.296),Vector3(.276*s,-.09-.044*j,-.307),
				Vector3(.373*s,-.102-.068*j,-.299)],.0065,INK,.64)
	_hat()

func _hat() -> void:
	var p=P.new()
	var sun=Color("ffcc0a")
	p.loft([[-.024,0,0],[-.025,.39,.34],[-.014,.424,.38],[.009,.423,.379],[.024,.38,.343],
		[.036,.315,.294],[.117,.277,.259],[.192,.185,.172],[.222,.1,.09],[.23,0,0]],sun,44)
	p.loft([[.019,.31,.29],[.026,.32,.3],[.097,.302,.28],[.101,.29,.27]],BLUE,44,2)
	var center=Y*.08-Z*.287
	p.ball(center,Vector3(.157,.157,.076),WHITE,O,24)
	p.ball(center-Z*.027,Vector3(.138,.138,.038),RED,O,24)
	p.box(center-Z*.046,Vector3(.027,.115,.01),WHITE,.005,Z*-.63)
	a.hat=p.finish(a.head,"CaptainHat")
	a.hat.position.y=.204

func _expression() -> void:
	for s in [-1,1]:
		var p=P.new()
		if kind==1:
			p.ball(O,Vector3(.136,.161,.054),WHITE,O,22)
			p.line([Vector3(-.056*s,.018,-.018),Y*.075-Z*.021,Vector3(.056*s,.042,-.017),Vector3(.079*s,.065,.006)],.009,INK,.65)
		p.ball(-Z*(.017 if kind==1 else 0.),Vector3(.091,.131,.055),INK,O,24)
		p.ball(-Y*.023-Z*(.031 if kind==1 else .014),Vector3(.069,.066,.023),Color("233761"),O,16)
		p.ball(Vector3(.012,.029,-.041 if kind==1 else -.024),Vector3.ONE*.034,WHITE)
		p.ball(Vector3(-.011,-.03,-.042 if kind==1 else -.025),Vector3.ONE*.012,WHITE,O,8)
		var eye=p.finish(a.head,"Eye")
		eye.position=Vector3(s*.144,.036,-.266)
		if kind==5: eye.position.z=-.319
		eye.rotation.y=-s*.37
		a.eyes.append(eye)
		p=P.new()
		p.line([-X*.048,Y*.023,X*.048],.011,INK)
		var lid=p.finish(a.head,"Joy")
		lid.position=eye.position-Z*.014
		lid.rotation.y=eye.rotation.y
		a.lids.append(lid)
		p=P.new()
		p.line([-X*.038,Y*.009,X*.038],.011,Color("562d23"),.78)
		var brow=p.finish(a.head,"Brow")
		brow.position=Vector3(s*.151,.145,-.227)
		brow.rotation.y=-s*.47
		if kind==5: brow.position.z=-.282
		if kind==3: brow.position=Vector3(.178*s,.18,-.193)
		if kind==2: brow.position=Vector3(.145*s,.113,-.279)
		if kind==4: brow.position.y=.129
		a.brows.append(brow)
	if kind==5:
		_bill()
		return
	var p=P.new()
	var ivory=[CREAM,fur,CREAM,CREAM,Color("fff4ea")][kind]
	for s in [-1,1]:
		p.ball(Vector3(.044*s,-.092,-.317),Vector3(.105,.069,.052),ivory,O,20)
		p.line([Vector3(0,-.103,-.344),Vector3(.03*s,-.122,-.345),Vector3(.078*s,-.118,-.339),Vector3(.099*s,-.1,-.321)],.0055,BROWN,.68)
	p.rod(-Y*.066-Z*.344,-Y*.107-Z*.344,.0045,BROWN)
	var smile=p.finish(a.head,"Smile")
	if kind in [1,3]: smile.scale.x=.81
	p=P.new()
	p.loft([[-.045,.001,.001],[-.03,.042,.033],[.002,.071,.048],[.028,.06,.039],[.044,0,0]],[INK,Color("f58076"),BROWN,Color("4f2b20"),INK][kind],26)
	p.ball(Y*.02+X*.012-Z*.043,Vector3(.033,.012,.009),WHITE)
	a.nose=p.finish(a.head,"Nose")
	if kind==1: a.nose.scale=Vector3(.65,.68,.68)
	if kind==2: a.nose.scale=Vector3(.78,.78,.8)
	a.nose.position=Vector3(0,-.05,-.339)
	p=P.new()
	p.ball(O,Vector3(.154,.147,.087),Color("511f27"),O,24)
	p.ball(Vector3(0,-.04,-.034),Vector3(.109,.061,.021),Color("ff7570"),O,20)
	if kind==2:
		for s in [-1,1]:
			p.rod(Vector3(.049*s,.008,-.033),Vector3(.049*s,.036,-.033),.004,WHITE,.013)
	a.mouth=p.finish(a.head,"Laugh")
	a.mouth.position=-Y*.147-Z*.298

func _bunny(p) -> void:
	a.head.position.y=.684
	a.head.scale=Vector3(.92,.91,.92)
	p.ball(Vector3(0,-.118,-.24),Vector3(.484,.252,.174),fur,O,32)
	for s in [-1,1]:
		var ear=P.new()
		if s>0:
			ear.ball(Y*.237,Vector3(.259,.628,.172),fur,O,32)
			ear.ball(Y*.232-Z*.03,Vector3(.169,.464,.132),Color("ff9383"),O,28)
		else:
			ear.sweep([O,Y*.198,Y*.329,Vector3(-.081,.323,-.066),Vector3(-.203,.179,-.175),Vector3(-.239,.138,-.2)],
				[Vector2(.067,.046),Vector2(.107,.072),Vector2(.11,.07),Vector2(.126,.081),Vector2(.093,.062),Vector2.ZERO],fur,26,5)
			ear.ball(Y*.17-Z*.041,Vector3(.14,.297,.081),Color("fc8b7c"),O,24)
		var part=ear.finish(a.head,"Ear")
		part.position=Vector3(.142*s,.184,.008)
		a.ears.append(part)

func _fox(p) -> void:
	a.head.scale=Vector3(1.065,.92,1.)
	a.head.position.y=.752
	p.loft([[-.267,0,0],[-.225,.221,.125,0,-.075],[-.131,.323,.198,0,-.122],
		[-.07,.313,.167,0,-.159],[-.025,.183,.106,0,-.217],[-.016,0,0,0,-.28]],CREAM,32)
	for s in [-1,1]:
		for j in 2:
			p.sweep([Vector3(.121*s,-.111-j*.037,-.171),Vector3(.254*s,-.106-j*.061,-.136),Vector3((.422-.033*j)*s,-.024-j*.102,-.098)],
				[Vector2(.084,.091),Vector2(.107,.091),Vector2.ZERO],CREAM,22,5)
		var ear=P.new()
		ear.loft([[-.043,.093,.07],[.056,.139,.085],[.162,.118,.066],[.251,.083,.047],[.329,.046,.026],[.377,0,0]],fur)
		for i in ear.points.size():
			if ear.points[i].y>.227: ear.colors[i]=BROWN
		ear.loft([[.012,0,0,0,-.071],[.085,.092,.023,0,-.067],[.174,.077,.027,0,-.053],[.28,.033,.015,0,-.039],[.321,0,0,0,-.026]],CREAM,20)
		var part=ear.finish(a.head,"Ear")
		part.position=Vector3(.193*s,.117,.036)
		a.ears.append(part)
	var band=P.new()
	band.loft([[.079,.308,.284],[.091,.332,.307],[.146,.315,.298],[.154,.311,.291],[.17,.312,.289],[.214,.271,.249],[.217,.165,.15]],a.trim,40,2)
	band.ball(X*.312+Y*.096,Vector3(.106,.12,.103),a.trim)
	for s in [-1,1]:
		band.ball(Vector3(.403,.091+s*.064,.041),Vector3(.193,.085,.09),a.trim,Z*.55*s,22)
	a.hat=band.finish(a.head,"KnottedBand")
	a.hat.rotation.z=-.051
	a.hat.position.y=.076
	a.hat.scale=Vector3(.946,.885,.924)

func _bear(p) -> void:
	a.head.scale=Vector3(1.19,1.16,1.1)
	a.head.position.y=.831
	for s in [-1,1]:
		p.ball(Vector3(.237*s,.216,.024),Vector3(.267,.256,.173),fur,O,28)
		p.ball(Vector3(.238*s,.216,-.019),Vector3(.162,.158,.113),Color("ffc581"),O,24)
	p.ball(-Y*.105-Z*.24,Vector3(.33,.278,.193),CREAM,O,30)
	var frame=P.new()
	for s in [-1,1]:
		frame.ring(Vector3(.157*s,.034,-.328),.111,.009,INK,X*PI*.5,40)
		frame.line([Vector3(.268*s,.035,-.328),Vector3(.302*s,.041,-.27),Vector3(.326*s,.061,-.032)],.008,INK)
		frame.ball(Vector3(.281*s,.04,-.328),Vector3.ONE*.032,INK)
	frame.line([Vector3(-.041,.041,-.325),Vector3(0,.06,-.337),Vector3(.041,.041,-.325)],.009,INK)
	a.hat=frame.finish(a.head,"Spectacles")

func _seal(p) -> void:
	a.head.position.y=.612
	a.head.scale=Vector3(1.18,1.2,1.13)
	p.ball(Vector3(0,-.144,-.2),Vector3(.462,.316,.264),Color("fff4ea"),O,32)
	var spot=Color("74758e")
	for v in [Vector3(0,.198,-.233),Vector3(-.054,.21,-.214),Vector3(.047,.235,-.19),Vector3(.019,.258,-.16)]:
		p.marking(v,.034,spot,40*33)
	for s in [-1,1]:
		for i in 3:
			p.line([Vector3(.139*s,-.076-i*.018,-.304),Vector3(.231*s,-.067-i*.038,-.31),
				Vector3((.322-.014*i)*s,-.085-i*.06,-.286)],.004,INK,.43)
		for v in [Vector3(.318,-.04,.074),Vector3(.278,-.085,.151),Vector3(.226,.012,.213),Vector3(.131,-.036,.259),Vector3(.05,.177,.222),Vector3(.181,.169,.17)]:
			p.marking(v*Vector3(s,1,1),.044,spot,40*33)
	_goggles(a.trim,Color("008b95"))

func _puffin(p) -> void:
	a.head.position.y=.578
	a.head.scale=Vector3(1.13,1.14,1.08)
	p.ball(-Y*.091-Z*.153,Vector3(.581,.375,.342),WHITE,O,32)
	for s in [-1,1]:
		p.ball(Vector3(.139*s,.002,-.194),Vector3(.316,.427,.277),WHITE,Z*s*.172,30)
		p.ball(Vector3(.222*s,-.063,-.303),Vector3(.082,.061,.019),Color("ffb7a7"),-Y*s*.44,18)
	_goggles(HONEY,Color("a85b2c"))

func _goggles(rim:Color,strap:Color) -> void:
	var p=P.new()
	var band=[]
	for i in 17:
		var angle=lerpf(-2.42,2.42,i/16.)
		band.append(Vector3(.328*sin(angle),.105-.083*cos(angle),.281*cos(angle)))
	p.line(band,.038,strap,1.,12)
	for s in [-1,1]:
		var at=Vector3(.127*s,.274,-.159)
		var axis=Vector3(.317*s,.685,-.661).normalized()
		p.rod(at-axis*.041,at+axis*.029,.12,rim,.118,32)
		p.ring(at+axis*.027,.103,.015,rim,Quaternion(Y,axis).get_euler(),32)
		p.rod(at+axis*.026,at+axis*.034,.094,Color("08cbed"),.091,32)
		p.ball(at+axis*.039+Y*.019+X*.016+Z*.019,Vector3(.078,.024,.023),Color("b9ffff"),Z*.32,16)
		p.box(Vector3(.32*s,.136,-.086),Vector3(.052,.099,.087),HONEY if kind==4 else Color("cdd6da"),.018,X*.62)
	p.rod(Vector3(-.038,.25,-.174),Vector3(.038,.25,-.174),.026,Color("ec7423"))
	a.hat=p.finish(a.head,"Goggles")

func _bill() -> void:
	var p=P.new()
	p.ball(O,Vector3(.218,.173,.133),Color("62232a"),O,24)
	p.ball(-Y*.047-Z*.054,Vector3(.136,.069,.051),Color("fa7674"))
	p.ball(-Y*.077-Z*.002,Vector3(.207,.068,.159),Color("fa671d"),O,24)
	a.mouth=p.finish(a.head,"LowerBill")
	a.mouth.position=Vector3(0,-.107,-.366)
	p=P.new()
	p.loft([[-.061,0,0],[-.045,.103,.109],[0,.126,.131],[.031,.12,.123],[.058,.106,.099],[.094,.07,.068],[.108,0,0]],Color("ff7518"),32,3)
	for i in p.points.size():
		if p.points[i].y>.01 and p.points[i].y<.046: p.colors[i]=HONEY
	a.nose=p.finish(a.head,"StripedBill")
	a.nose.position=Vector3(0,-.052,-.372)
