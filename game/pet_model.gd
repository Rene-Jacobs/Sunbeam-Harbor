extends Node3D
## One articulated body for the three harbor animals. Faces local +Z.
const Paint=preload("res://props.gd").Paint
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const WHITE=Color("fffbeb")
const INK=Color("242039")
const BLUSH=Color("ff9994")
const GOLD=Color("ffbf29")
const ROSE=Color("f36684")
const COLORMAP={
	"puppy":[Color("e49b54"),Color("965133"),Color("0bb7b5")],
	"kitten":[Color("ffb27a"),Color("cc603a"),Color("f55383")],
	"bunny":[Color("e9d7f0"),Color("cab7ed"),Color("8065e3")]
}
var kind=""
var head:MeshInstance3D
var eyes:MeshInstance3D
var ears=[]
var tail:MeshInstance3D
var paws=[]
var rig=Node3D.new()
var phase=0.
var coat
var shade
var scarf

func make(id:String):
	kind=id
	coat=COLORMAP[id][0]
	shade=COLORMAP[id][1]
	scarf=COLORMAP[id][2]
	add_child(rig)
	var body=Paint.new()
	body.ball(Vector3(0,.37,-.08),Vector3(.54,.54,.76),coat,Vector3.ZERO,20)
	body.ball(Vector3(0,.32,.139),Vector3(.42,.44,.41),WHITE)
	body.rod(Y*.395+Z*.17,Y*.512+Z*.19,.259,scarf,.227,22)
	body.ring(Y*.409+Z*.17,.253,.013,WHITE)
	body.ball(Vector3(0,.34,.43),Vector3(.114,.126,.034),GOLD)
	body.ball(Vector3(-.019,.357,.447),.03*Vector3.ONE,WHITE)
	body.finish(rig,"Vest")
	for s in [-1,1]:
		for side in [0,1]:
			var leg=Paint.new()
			leg.ball(Vector3(0,-.12,0),Vector3(.181,.28,.189),coat)
			leg.ball(Vector3(0,-.231,.027),Vector3(.202,.151,.247),WHITE)
			for j in [-1,1]:
				leg.ball(Vector3(.048*j,-.245,.107),Vector3(.077,.079,.086),WHITE)
			var foot=leg.finish(rig,"Paw")
			foot.position=Vector3(s*.163,.317,.204 if side else -.253)
			paws.append(foot)
	var fur=Paint.new()
	if kind=="bunny":
		fur.ball(Vector3(0,.075,-.081),Vector3(.28,.28,.28),WHITE)
	elif kind=="puppy":
		fur.ball(Vector3(0,.12,-.094),Vector3(.139,.361,.15),coat,-X*.69)
		fur.ball(Vector3(0,.26,-.192),Vector3(.142,.156,.151),WHITE)
	else:
		for i in 10:
			var t=i/9.
			var pos=Vector3(.19*t,.495*t,-.24*sin(t*2.55))
			fur.ball(pos,Vector3.ONE*.137,WHITE if i>7 else (shade if i in [2,3,6] else coat))
	tail=fur.finish(rig,"Tail")
	tail.position=Vector3(0,.367,-.349)
	face()

func face():
	var p=Paint.new()
	p.ball(Vector3.ZERO,Vector3(.811,.686,.654),coat,Vector3.ZERO,26)
	for s in [-1,1]:
		p.ball(Vector3(s*.187,-.081,.107),Vector3(.425,.382,.344),coat,Vector3.ZERO,18)
		p.ball(Vector3(s*.253,-.073,.256),Vector3(.092,.044,.025),BLUSH,Vector3(0,s*.55,0))
		if kind=="kitten":
			for j in 2:
				p.ball(Vector3(.32*s,.008+j*.034,.176),Vector3(.114,.039,.055),shade,Vector3(0,s*.66,s*.28))
				p.rod(Vector3(.20*s,-.129+.03*j,.257),Vector3(.405*s,-.16+.079*j,.275),.007,INK,.002,6)
			p.ball(Vector3(.091*s,.205,.244),Vector3(.057,.154,.05),shade,Vector3(-.59,.25*s,-.22*s))
		elif kind=="puppy":
			p.ball(Vector3(s*.159,.121,.277),Vector3(.081,.034,.022),shade,Vector3(0,s*.38,-s*.18))
		else:
			for j in 2:
				p.rod(Vector3(.177*s,-.12+j*.025,.267),Vector3(.291*s,-.135+j*.052,.251),.006,shade,.003,6)
	if kind=="puppy":
		p.ball(Vector3(0,.156,.277),Vector3(.123,.177,.061),WHITE,Vector3(-.48,0,0))
		p.ball(Vector3(0,-.133,.314),Vector3(.198,.147,.102),INK)
		p.ball(Vector3(0,-.197,.364),Vector3(.104,.114,.062),ROSE)
		p.ball(Vector3(0,-.199,.392),Vector3(.012,.067,.01),Color("d83e6a"))
	elif kind=="kitten":
		p.ball(Vector3(0,.213,.248),Vector3(.061,.193,.052),shade,Vector3(-.65,0,0))
		p.ball(Vector3(0,-.146,.316),Vector3(.102,.087,.071),INK)
		p.ball(Vector3(0,-.16,.35),Vector3(.064,.042,.012),ROSE)
	else:
		for s in [-1,1]: p.box(Vector3(s*.022,-.167,.358),Vector3(.044,.078,.03),Color.WHITE,.01)
	for s in [-1,1]:
		var muzzle=Vector3(s*.067,-.098,.313)
		if kind=="bunny": p.ball(muzzle-Y*.01,Vector3(.164,.137,.091),Color("c594b7"))
		p.ball(muzzle,Vector3(.18,.151,.12),WHITE,Vector3.ZERO,18)
		if kind=="puppy":
			for i in 2: p.ball(muzzle+Vector3(s*(.023+i*.023),-.006+i*.018,.055),Vector3.ONE*.012,shade)
	var snout=Vector3(0,-.061,.371)
	p.ball(snout,Vector3(.132,.091,.079) if kind=="puppy" else Vector3(.082,.059,.055),INK if kind=="puppy" else ROSE)
	p.ball(snout+Vector3(-.014,.013,.037 if kind=="puppy" else .026),Vector3(.024,.012,.007),Color("ffe0df"))
	head=p.finish(rig,"Smile")
	head.position=Vector3(0,.78,.197)
	for s in [-1,1]: ear(s)
	var e=Paint.new()
	for s in [-1,1]:
		var center=Vector3(.159*s,0,.295)
		var turn=Y*(.376*s)
		e.ball(center,Vector3(.123,.145,.063),INK,turn,18)
		e.ball(center+Vector3(.008*s,-.021,.017),Vector3(.089,.087,.043),Color("794b33") if kind=="puppy" else Color("24828a"),turn)
		e.ball(center+Vector3(.011*s,.009,.031),Vector3(.085,.107,.04),Color("181926"),turn)
		e.ball(center+Vector3(.01*s-.016,.029,.047),Vector3.ONE*.041,Color.WHITE)
		e.ball(center+Vector3(.01*s+.025,-.018,.047),Vector3.ONE*.016,Color.WHITE)
	eyes=e.finish(head,"Eyes")
	eyes.position.y=.029

func ear(sign_:int):
	var p=Paint.new()
	var base=Vector3(.203*sign_,.159,0)
	match kind:
		"puppy":
			base=Vector3(.309*sign_,.159,0)
			p.ball(Vector3(.095*sign_,-.117,0),Vector3(.218,.486,.284),shade,Z*(.288*sign_),20)
			p.ball(Vector3(.096*sign_,-.248,0),Vector3(.236,.268,.29),shade)
		"kitten":
			base=Vector3(.248*sign_,.18,0)
			p.rod(Vector3.ZERO,Y*.25,.162,coat,.034,16)
			p.ball(Y*.248,Vector3.ONE*.069,coat)
			p.rod(Vector3(0,.035,.064),Vector3(0,.215,.043),.101,BLUSH,.013,16)
		"bunny":
			base=Vector3(.134*sign_,.222,-.022)
			p.ball(Y*.222,Vector3(.212,.663,.165),coat,Vector3.ZERO,20)
			p.ball(Y*.247+Z*.04,Vector3(.119,.488,.091),BLUSH)
	var part=p.finish(head,"Ear")
	part.position=base
	ears.append(part)

func animate(t:float,delta:float,running:bool,action:String="",progress:float=0.):
	var active=not action.is_empty()
	var sniff=action=="sniff"
	var eat=action=="treat"
	var stroke=action=="pet"
	var wave=sin(PI*progress) if active else 0.
	var intensity=1.+wave*1.9
	if running: phase=fmod(phase+delta*15.,TAU)
	var step=sin(phase) if running else 0.
	var hop=.056*absf(step) if kind!="bunny" else .202*maxf(0,step)
	if active and not eat and not sniff:
		hop+=wave*absf(sin(progress*TAU*1.5))*(.215 if kind=="bunny" else .072)
	rig.position.y=hop
	rig.rotation.x=-.14*step if kind=="bunny" else -.027*step
	rig.rotation.z=.17*wave*sin(progress*TAU*1.3) if kind=="kitten" else 0.
	head.position.y=.78+.009*sin(t*3.8)-wave*(.11 if sniff or eat else 0.)
	head.rotation.z=.072*sin(t*1.58)+(.33*wave if stroke else .035*step)
	head.rotation.y=.126*sin(t*1.1)+.49*wave*sin(progress*TAU*1.4) if sniff else .10*sin(t*1.3)
	head.rotation.x=.05*sin(t*1.46)+(.61 if sniff else .31 if eat else -.166)*wave
	eyes.scale.y=.065 if stroke and wave>.4 else .072+.928*smoothstep(.025,.104,absf(fposmod(t,3.85)-1.91))
	for i in 2:
		var s=i*2-1
		var droop=.27 if kind=="bunny" else .331 if kind=="kitten" else .089
		ears[i].rotation.z=-s*(droop+.047*sin(t*2.6+i)+.095*step+.198*wave*sin(progress*TAU*2))
		ears[i].rotation.x=-.167*absf(step)+.05*sin(t*2.5+i)
	tail.rotation.z=(.86 if kind=="puppy" else .43)*sin(t*(8.1 if kind=="puppy" else 2.96))*minf(intensity,1.45)
	tail.rotation.x=.16*sin(t*4.8)
	for i in 4:
		var side=1. if i in [0,3] else -1.
		if kind=="bunny": side=1. if i%2 else -1.
		paws[i].rotation.x=side*step*.61
		if kind=="kitten" and i==3 and active and not sniff:
			paws[i].rotation.x-=wave*1.3
