extends Node3D
## A harbor otter. All dimensions are metres. Forward is -Z.
const Paint=preload("res://props.gd").Paint
const FUR=Color("995039")
const CREAM=Color("ffe4b1")
const INK=Color("20243a")
const BOOT=Color("29477b")
const SUN=Color("ffbb23")
const RED=Color("df4940")
const MILK=Color("fff9ed")
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
@export var coat_color:=Color("147ca7")
@export var hat_color:=SUN
var torso:=Node3D.new()
var head:=Node3D.new()
var eyes:=Node3D.new()
var tail:=Node3D.new()
var hips=[]
var knees=[]
var arms=[]
var elbows=[]
var clock:=0.
var stride:=0.
var travel:=0.
var jump:=0.

func joint(parent,node,at):
	parent.add_child(node)
	node.position=at
	return node

func _ready():
	joint(self,torso,Y*.52)
	joint(torso,head,Y*.795)
	joint(head,eyes,Y*.024)
	joint(torso,tail,Z*.134)
	_face()
	_coat()
	for side in [-1.,1.]: _limbs(side)
	pose(0.,0.,false)

func _face():
	var p=Paint.new()
	var e=Paint.new()
	p.ball(O,Vector3(.804,.69,.698),FUR,O,32)
	# Soft cheek mask and round velvet ears.
	for s in [-1.,1.]:
		p.ball(Vector3(.362*s,.139,0),Vector3(.196,.206,.146),FUR,O,20)
		p.ball(Vector3(.372*s,.14,-.039),Vector3(.13,.133,.095),Color("e99878"))
		p.ball(Vector3(.124*s,-.119,-.23),Vector3(.389,.308,.247),CREAM,O,24)
		p.ball(Vector3(.26*s,-.065,-.248),Vector3(.099,.052,.048),Color("ed9273"),Y*(-.6*s))
		var at=Vector3(.159*s,0,-.313)
		e.ball(at,Vector3(.102,.137,.068),INK,O,22)
		e.ball(at+Vector3(-.015,.026,-.03),Vector3.ONE*.036,MILK)
		e.ball(at+Vector3(.014,-.026,-.031),Vector3.ONE*.015,MILK)
		p.ball(Vector3(.163*s,.142,-.286),Vector3(.09,.025,.028),Color("542e29"),Z*.15*s)
		for i in 2:
			p.rod(Vector3(.193*s,-.118-i*.036,-.35),Vector3(.355*s,-.09-i*.077,-.337),.006,INK,.002)
		var prev=Vector3(0,-.124,-.354)
		for i in range(1,9):
			var v=Vector3(.093*s*i/8.,-.124-.023*sin(PI*i/8.),-.357)
			p.rod(prev,v,.007,INK)
			prev=v
	p.ball(-Y*.075-Z*.354,Vector3(.14,.093,.087),INK,O,22)
	p.ball(Vector3(-.024,-.058,-.393),Vector3(.033,.014,.009),MILK)
	p.rod(-Y*.09-Z*.355,-Y*.127-Z*.355,.007,INK)
	# Sou'wester with a nautical band and a compass badge.
	p.ball(Y*.248+Z*.04,Vector3(.986,.089,.91),hat_color,O,36)
	p.ball(Y*.29,Vector3(.71,.374,.652),hat_color,O,32)
	p.rod(Y*.276,Y*.343,.363,BOOT,.352,36)
	p.ball(Y*.321-Z*.36,Vector3(.132,.132,.041),MILK)
	p.ball(Y*.321-Z*.379,Vector3(.105,.105,.017),RED)
	p.box(Y*.321-Z*.39,Vector3(.022,.086,.01),MILK,.004,Z*-.54)
	p.finish(head,"Otter")
	e.finish(eyes,"Blink")

func _coat():
	var p=Paint.new()
	p.ball(Y*.217,Vector3(.551,.672,.426),coat_color,O,24)
	p.rod(Y*.047,Y*.15,.263,coat_color,.269,24)
	p.ball(Y*.129,Vector3(.554,.068,.45),MILK,O,24)
	p.ball(Y*.48,Vector3(.548,.159,.484),RED,O,24)
	p.ball(Vector3(.101,.435,-.224),Vector3(.13,.119,.106),RED)
	p.box(Vector3(.172,.353,-.226),Vector3(.101,.195,.055),RED,.025,Z*.44)
	for i in 3: p.ball(Vector3(0,.342-i*.084,-.21),Vector3.ONE*.043,SUN)
	p.box(Y*.25+Z*.19,Vector3(.37,.393,.194),BOOT,.076)
	p.box(Y*.326+Z*.277,Vector3(.368,.196,.093),hat_color,.045)
	p.box(Y*.236+Z*.323,Vector3(.068,.11,.028),RED,.012)
	p.finish(torso,"Jacket")
	var t=Paint.new()
	t.ball(Vector3(0,-.15,.153),Vector3(.159,.189,.49),FUR,X*.72)
	t.finish(tail,"Rudder")

func _limbs(s):
	var hip=joint(self,Node3D.new(),Vector3(.119*s,.48,0))
	var knee=joint(hip,Node3D.new(),-Y*.205)
	var arm=joint(torso,Node3D.new(),Vector3(.247*s,.389,0))
	var elbow=joint(arm,Node3D.new(),-Y*.20)
	hips.append(hip)
	knees.append(knee)
	arms.append(arm)
	elbows.append(elbow)
	var p=Paint.new()
	p.ball(-Y*.09,Vector3(.216,.348,.224),BOOT)
	p.finish(hip,"Trousers")
	p=Paint.new()
	p.rod(-Y*.22,Y*.048,.095,hat_color,.105)
	p.rod(Y*.012,Y*.055,.113,BOOT)
	p.box(-Y*.19-Z*.047,Vector3(.211,.158,.317),hat_color,.073)
	p.box(-Y*.248-Z*.047,Vector3(.221,.053,.321),BOOT,.024)
	p.finish(knee,"Welly")
	p=Paint.new()
	p.ball(-Y*.092,Vector3(.181,.328,.186),coat_color)
	p.finish(arm,"Sleeve")
	p=Paint.new()
	p.rod(-Y*.146,Y*.043,.084,coat_color,.079)
	p.rod(-Y*.157,-Y*.112,.089,MILK)
	p.ball(-Y*.216,Vector3(.159,.195,.166),FUR)
	p.ball(-Y*.207-Z*.066-X*s*.028,Vector3.ONE*.084,FUR)
	p.finish(elbow,"Paw")

func pose(dt:float,speed:float,airborne:bool):
	clock+=dt
	travel=move_toward(travel,clampf(speed/3.,0.,1.),dt*8)
	jump=move_toward(jump,float(airborne),dt*10)
	stride=fmod(stride+dt*(6.+speed*1.24)*travel,TAU)
	var weight=travel*(1.-jump)
	var wave=sin(stride)*weight
	torso.position.y=.52+.006*sin(clock*2.8)+.032*weight*pow(cos(stride),2)
	torso.rotation=Vector3(-.09*travel,.12*wave,.026*wave)
	head.rotation=Vector3(.07*travel,.072*sin(clock*1.4)-.09*wave,.024*cos(clock*1.8))
	eyes.scale.y=.08+.92*smoothstep(.01,.104,absf(fmod(clock,4.3)-3.7))
	tail.rotation=Vector3(-.28*travel,.26*wave+.16*sin(clock*2.),0)
	for i in 2:
		var s=2*i-1
		var bend=(1.-s*cos(stride))*.37*weight
		hips[i].rotation.x=.78*wave*s-.42*bend-jump*(.45+.36*s)
		knees[i].rotation.x=bend+.58*jump
		arms[i].rotation=Vector3(-wave*s*.69,0,s*(.256+jump*.94+.03*sin(clock*2.8)))
		elbows[i].rotation.x=.16+.64*travel+.21*jump

func sit(dt:float):
	pose(dt,0,false)
	tail.rotation.x=-.67
	for i in 2:
		hips[i].rotation.x=1.49
		knees[i].rotation.x=-1.38
		elbows[i].rotation.x=.916
