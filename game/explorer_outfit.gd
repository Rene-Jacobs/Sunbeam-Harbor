extends RefCounted
const P=preload("res://sculpt.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const MILK=Color("fff8e9")
const BOOT=Color("233e81")
const SUN=Color("ffcb0d")
const COAT=Color("008dcb")
const LEATHER=Color("a55526")
const TAN=Color("ca783a")
const SOLE=Color("542d20")
const BRASS=Color("ffbc29")
var a
var kind:int
var fur:Color
var trim:Color

func build(rig) -> void:
	a=rig
	kind=a.kind
	fur=a.fur
	trim=a.trim
	var p=P.new()
	match kind:
		0: _captain(p)
		1: _naturalist(p)
		2,3: _jacket(p)
		4: _rescue(p)
		5: _mechanic(p)
	if kind in [1,2,3]:
		p.ball(Y*.45,Vector3(.31,.261,.274),fur,O,24)
	p.finish(a.torso,"Outfit")
	for s in [-1,1]:
		if kind<4: _limbs(s)
		else: _flippers(s)

func _captain(p) -> void:
	p.loft([[-.084,0,0],[-.04,.163,.126],[.052,.233,.178],[.26,.212,.164],
		[.421,.187,.136],[.506,.134,.12],[.52,0,0]],COAT)
	p.loft([[.023,.203,.159],[.036,.249,.19],[.122,.247,.189],[.134,.217,.168]],COAT)
	for i in 3:
		p.ball(Vector3(-.038,.169+i*.087,-.176+i*.009),Vector3(.053,.056,.04),SUN)
	p.loft([[.438,.161,.149],[.456,.218,.187],[.51,.224,.191],[.543,.202,.18],[.554,.165,.155]],trim)
	p.ball(Vector3(.049,.474,-.189),Vector3.ONE*.128,trim)
	var scarf=P.new()
	scarf.box(-Y*.082,Vector3(.114,.204,.043),trim,.022)
	a.scarf=scarf.finish(a.torso,"Scarf")
	a.scarf.position=Vector3(.063,.444,-.201)
	_pack(p)
	var t=P.new()
	t.sweep([O,Y*-.094+Z*.115,Y*-.214+Z*.31,Y*-.255+Z*.5,Y*-.227+Z*.665,Y*-.194+Z*.701],
		[Vector2(.086,.09),Vector2(.119,.116),Vector2(.113,.105),Vector2(.09,.088),Vector2(.048,.053),Vector2.ZERO],fur,24,5)
	t.finish(a.tail,"Rudder")

func _pack(p) -> void:
	for s in [-1,1]:
		p.line([Vector3(.18*s,.159,-.091),Vector3(.176*s,.43,-.1),Vector3(.156*s,.469,.033),Vector3(.166*s,.341,.183)],.031,LEATHER)
		p.line([Vector3(.172*s,.166,-.091),Vector3(.224*s,.113,.043),Vector3(.167*s,.127,.23)],.023,LEATHER)
	var b=P.new()
	b.box(O,Vector3(.397,.421,.202),LEATHER,.078)
	b.box(Y*.111+Z*.086,Vector3(.375,.194,.086),TAN,.043)
	b.box(Y*.034+Z*.133,Vector3(.065,.129,.029),LEATHER,.014)
	b.buckle(Y*.029+Z*.154,.083,.069,BRASS)
	b.line([Vector3(-.067,.197,0),Y*.262,Vector3(.067,.197,0)],.016,LEATHER)
	if kind==0:
		b.box(-Y*.109+Z*.109,Vector3(.301,.125,.077),TAN,.032)
		for s in [-1,1]:
			b.ball(Vector3(.095*s,-.099,.145),Vector3.ONE*.037,BRASS)
	a.pack=b.finish(a.torso,"LeatherPack")
	a.pack.position=Y*.218+Z*.217
	if kind==1:
		a.pack.scale=Vector3.ONE*.818
		a.pack.position.y=.237

func _limbs(s:int) -> void:
	var pants=[BOOT,Color("839546"),Color("d0a26a"),Color("63743a")][kind]
	var sleeve=[COAT,MILK,MILK,trim][kind]
	var shoe=[SUN,trim,Color("844327"),Color("7d452b")][kind]
	var sole=[BOOT,MILK,SOLE,SOLE][kind]
	var hip=a.joint(a.pelvis,Vector3(.138*s,.491,0))
	var knee=a.joint(hip,-Y*.22)
	var foot=a.joint(knee,-Y*.179)
	var arm=a.joint(a.torso,Vector3(.186*s,.388,0))
	var elbow=a.joint(arm,-Y*.196)
	a.hips.append(hip)
	a.knees.append(knee)
	a.feet.append(foot)
	a.arms.append(arm)
	a.elbows.append(elbow)
	var p=P.new()
	p.ball(-Y*.079,Vector3(.229,.368,.266),pants,O,20)
	p.rod(-Y*.214,-Y*.153,.114,pants.lightened(.07),.12,24)
	p.finish(hip,"TrouserLeg")
	p=P.new()
	p.ball(O,Vector3(.191,.17,.19),[BOOT,fur,fur,pants][kind],O,18)
	p.rod(-Y*.178,Y*.013,.091 if kind==1 else .105,[SUN,fur,fur,pants][kind],.1,22)
	if kind>=2:
		p.box(Vector3(s*.108,.066,.012),Vector3(.034,.107,.124),pants,.014)
		p.box(Vector3(s*.109,.114,.012),Vector3(.045,.039,.138),pants.lightened(.066),.015)
	if kind==3: p.rod(-Y*.121,-Y*.04,.117,pants.lightened(.14),.12,22)
	if kind==2: p.rod(-Y*.132,-Y*.068,.103,MILK,.099,22)
	p.finish(knee,"Boot")
	p=P.new()
	p.box(-Y*.064-Z*.042,Vector3(.253,.055,.347),sole,.027)
	p.ball(Y*.006-Z*.051,Vector3(.252,.212,.345),shoe,O,24)
	if kind:
		p.rod(O,Y*.099,.11,shoe,.106,22)
		if kind==1: p.ball(-Z*.178,Vector3(.203,.153,.108),MILK,O,20)
		for j in (1 if kind==3 else 3):
			var at=Vector3(0,.119-j*.012,-.129 if kind==3 else -.091-j*.033)
			p.line([at-X*.061-Y*.012,at,at+X*.061-Y*.012],.008 if kind!=3 else .014,MILK if kind==1 else BRASS)
	p.finish(foot,"Toe")
	p=P.new()
	p.ball(-Y*.083,Vector3(.188,.33,.196),sleeve,O,20)
	if kind in [1,2]: p.rod(-Y*.157,-Y*.1,.1,sleeve,.098,20)
	p.finish(arm,"Sleeve")
	p=P.new()
	if kind in [1,2]:
		p.ball(-Y*.038,Vector3(.157,.347,.164),fur,O,20)
	else:
		p.rod(-Y*.116,Y*.039,.096,sleeve,.089,20)
		p.rod(-Y*.139,-Y*.066,.101,MILK if kind==0 else trim.lightened(.12),.1,20)
	var paw=SOLE if kind==2 else fur
	var hand=-Y*.192
	p.ball(hand,Vector3(.174,.184,.155),paw,O,18)
	for j in [-1,0,1]:
		p.ball(hand+Vector3(j*.045,-.052+.011*abs(j),-.012),Vector3(.079,.108,.124),paw)
	p.ball(hand+X*s*.068-Z*.03,Vector3(.08,.117,.097),paw)
	if kind==0: p.ball(hand-Z*.077,Vector3(.078,.067,.019),Color("fc9b79"))
	p.finish(elbow,"Paw")
	a.grips.append(a.joint(elbow,hand))

func _naturalist(p):
	var green=Color("86994c")
	p.ball(Y*.273,Vector3(.407,.481,.327),MILK,O,28)
	p.loft([[-.06,0,0],[-.023,.193,.146],[.066,.234,.175],[.198,.19,.156],[.29,.179,.151],[.313,.142,.115]],green)
	p.box(Y*.205-Z*.146,Vector3(.226,.204,.061),green,.03)
	p.box(Y*.165-Z*.168,Vector3(.201,.142,.037),green.darkened(.08),.018)
	p.daisy(Y*.168-Z*.194,.064)
	for s in [-1,1]:
		p.box(Vector3(.109*s,.351,-.124),Vector3(.06,.204,.038),green,.018,X*.42)
		p.ball(Vector3(s*.116,.271,-.177),Vector3.ONE*.054,BRASS)
	_pack(p)
	var t=P.new()
	t.ball(Z*.095,Vector3.ONE*.194,MILK,O,22)
	for i in 7:
		t.ball(Z*.097+Y.rotated(Z,i*TAU/7)*.057,Vector3.ONE*.105,MILK)
	t.finish(a.tail,"CottonTail")
	a.tail.position.y=-.013

func _jacket(p):
	var fox=kind==2
	var cloth=Color("823149") if fox else trim
	var belt=LEATHER if fox else Color("48552e")
	var hem=cloth.lightened(.072)
	p.loft([[-.08,0,0],[-.03,.197,.153],[.062,.243,.181],[.211,.215,.17],[.397,.193,.143],[.485,.131,.129],[.5,0,0]],cloth)
	p.loft([[.005,.202,.153],[.016,.253,.19],[.078,.243,.185],[.091,.224,.176]],hem)
	p.box(Y*.24-Z*.155,Vector3(.153,.384,.066),MILK,.033,X*.084)
	p.box(Y*.053-Z*.182,Vector3(.17,.061,.029),belt,.014)
	p.buckle(Y*.056-Z*.204,.078,.051,BRASS if fox else belt)
	for s in [-1,1]:
		p.box(Vector3(.074*s,.206,-.183),Vector3(.059,.397,.042),hem,.02,Vector3(.091,0,-s*.063))
		p.box(Vector3(.081*s,.398,-.147),Vector3(.119,.098,.056),MILK,.016,Z*s*.55)
		p.line([Vector3(.085*s,.323,-.184),Vector3(.16*s,.428,-.102),Vector3(.17*s,.448,.038),Vector3(.084*s,.438,.124),Y*.439+Z*.139],.033,MILK if fox else hem)
		if fox:
			p.box(Vector3(.136*s,.212,-.138),Vector3(.103,.119,.048),cloth,.021,-Y*.57*s)
			p.ball(Vector3(.136*s,.228,-.17),Vector3.ONE*.021,BRASS)
		else:
			for i in 3:
				var at=Vector3(.078*s,.068+i*.089,-.209+i*.008)
				if s>0: p.ball(at,Vector3(.049,.049,.026),SOLE)
				else: p.box(at,Vector3(.028,.006,.007),LEATHER)
	var t=P.new()
	if fox:
		# The bag and the trailing brush sit on opposite sides.
		p.line([Vector3(.216,.039,-.124),Vector3(.038,.224,-.227),Vector3(-.156,.448,-.146),
			Vector3(-.167,.469,.061),Vector3(.028,.234,.197),Vector3(.214,.049,.13)],.029,LEATHER)
		p.box(Vector3(.221,.007,-.121),Vector3(.212,.226,.132),LEATHER,.049,Z*-.19)
		p.box(Vector3(.22,.055,-.175),Vector3(.218,.114,.055),TAN,.027,Z*-.19)
		p.buckle(Vector3(.213,.012,-.208),.065,.063,BRASS)
		t.sweep([O,Vector3(0,-.115,.23),Vector3(0,-.156,.464),Vector3(0,-.081,.651),Vector3(0,.143,.782),Vector3(0,.354,.753)],
			[Vector2(.071,.067),Vector2(.139,.142),Vector2(.207,.222),Vector2(.192,.211),Vector2(.129,.144),Vector2.ZERO],fur,32,6)
		for i in t.points.size():
			if i/32>=18+absi(i%8-4): t.colors[i]=MILK
	else:
		t.ball(Z*.071,Vector3.ONE*.159,fur,O,22)
	t.finish(a.tail,"Brush" if fox else "Tail")

func _rescue(p):
	var orange=Color("ff7612")
	var teal=Color("008a8b")
	p.loft([[-.538,0,0,0,.105],[-.464,.171,.16,0,.091],[-.284,.266,.227,0,.043],[-.087,.29,.234],[.19,.275,.217],[.338,.209,.193],[.367,0,0]],fur,34,4)
	for s in [-1,1]:
		for v in [Vector3(.234,-.294,.113),Vector3(.218,-.331,.023),Vector3(.17,-.37,.197)]:
			p.marking(v*Vector3(s,1,1),.045,Color("797990"),34*25)
	p.loft([[-.204,.241,.2],[-.191,.321,.263],[-.099,.326,.273],[.107,.307,.247],[.305,.234,.206],[.327,.199,.174]],orange,36)
	p.loft([[-.119,.329,.276],[-.111,.334,.281],[-.027,.331,.276],[-.021,.316,.262]],MILK,36,2)
	for s in [-1,1]:
		p.line([Vector3(0,.119,-.25),Vector3(.122*s,.228,-.193),Vector3(.263*s,.307,-.045),Vector3(.184*s,.324,.138),Y*.328+Z*.196],.034,teal)
		p.line([Vector3(.012*s,.111,-.247),Vector3(.078*s,.253,-.209),Vector3(.251*s,.329,-.044),Vector3(.17*s,.346,.144),Y*.341+Z*.208],.034,orange)
		p.box(Vector3(.176*s,.114,.197),Vector3(.075,.28,.04),teal,.018,Vector3(-.24,.4*s,0))
	p.box(-Y*.029-Z*.266,Vector3(.047,.306,.029),teal,.013,X*.08)
	p.box(-Y*.072-Z*.285,Vector3(.162,.104,.043),Color("283043"),.021)
	var at=Vector3(-.164,.112,-.214)
	p.ring(at,.067,.023,MILK,X*PI/2,24)
	for i in 4: p.ball(at+X.rotated(Z,PI*.5*i+.6)*.067,Vector3.ONE*.05,orange)

func _mechanic(p):
	p.loft([[-.243,0,0],[-.194,.224,.214],[-.084,.324,.291],[.107,.314,.273],[.251,.256,.23],[.326,.159,.147],[.34,0,0]],fur)
	p.ball(-Y*.005-Z*.106,Vector3(.57,.422,.458),MILK,O,32)
	p.ball(-Y*.126+Z*.304,Vector3(.177,.152,.273),fur,-X*.46,20)
	p.loft([[-.064,.317,.327],[-.053,.347,.34],[.038,.346,.336],[.053,.325,.31]],LEATHER,36)
	var metal=Color("c2cfdf")
	p.buckle(-Z*.348,.087,.075,metal,.012)
	for s in [-1,1]:
		p.line([Vector3(.124*s,.013,-.299),Vector3(.162*s,.188,-.222),Vector3(.191*s,.309,-.046),Vector3(.16*s,.256,.153),Vector3(.129*s,.041,.301)],.033,Color("ff7620"))
		p.buckle(Vector3(.158*s,.166,-.252),.078,.047,metal)
		p.box(Vector3(.161*s,-.051,-.289),Vector3(.173,.161,.104),TAN,.042,-Y*s*.39)
		p.ball(Vector3(.123*s,.002,-.348),Vector3.ONE*.029,metal)
		p.rod(Vector3(.146*s,0,-.306),Vector3(.183*s,.126,-.299),.021,SUN if s>0 else metal)
		if s<0:
			p.ring(Vector3(-.187,.128,-.297),.037,.014,metal,X*PI/2)
		var boot=X*s*.148-Y*.441
		p.box(boot-Y*.057-Z*.038,Vector3(.27,.067,.369),SOLE,.03)
		p.ball(boot+Y*.016-Z*.055,Vector3(.269,.195,.345),SUN,O,22)
		p.rod(boot,boot+Y*.232,.118,SUN,.117,22)
		p.rod(boot+Y*.163,boot+Y*.212,.128,SUN,.128,22)

func _flippers(s):
	var seal=kind==4
	var shoulder=a.joint(a.torso,Vector3(s*(.265 if seal else .234),.181 if seal else .237,0))
	a.arms.append(shoulder)
	var p=P.new()
	p.ball(-Y*.176,Vector3(.231,.498,.161),fur,O,28)
	if seal:
		for side in [-1,1]:
			for v in [Vector3(.046,-.196,.054),Vector3(-.034,-.164,.056),Vector3(-.024,-.264,.053),Vector3(.041,-.319,.034)]:
				p.ball(v*Vector3(s,1,side),Vector3(.056,.071,.055),Color("76768f"))
		var hind=a.joint(a.pelvis,Vector3(s*.078,.069,.124))
		var h=P.new()
		h.ball(Z*.15,Vector3(.264,.152,.523),fur,O,28)
		for v in [Vector3(.041,.059,.16),Vector3(.002,.043,.309),Vector3(-.046,.056,.227)]:
			h.ball(v,Vector3(.071,.035,.086),Color("72748e"))
		h.finish(hind,"HindFlipper")
		a.feet.append(hind)
	p.finish(shoulder,"ForeFlipper" if seal else "Wing")
	a.grips.append(a.joint(shoulder,-Y*.34))
