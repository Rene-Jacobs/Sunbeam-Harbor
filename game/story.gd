extends Node3D
## Physical steps between puzzles. All lasting decisions are in the save.
const Paint=preload("res://props.gd").Paint
const HANDLE=Vector3(-2.3,0,-18.95)
const NAVY=Color("164465")
const SUN=Color("ffc23b")
const MILK=Color("fff6dd")
const CORAL=Color("ff6145")
const MINT=Color("69dec0")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var g
var grip
var mill
var crank
var perch
var turn
var fruits=[]
var cogs=[]
var flash=[]
var babies=[]
var timer:=0.
var event:=""
var origin:=Vector3.ZERO
var age:=0.

func pivot(pos,mirror):
	var p=Paint.new()
	p.rod(Vector3.ZERO,Y*.69,.073,NAVY)
	p.rod(-X*.25+Y*.71,X*.25+Y*.71,.12,CORAL)
	for side in [-1,1]: p.ball(X*side*.25+Y*.71,Vector3.ONE*.247,CORAL)
	p.ring(Y*.5,.08,.023,SUN)
	var n=p.finish(self,"Pull")
	n.position=pos
	n.rotation.x=mirror*.42
	return n

func setup(game):
	g=game
	var p=Paint.new()
	var market=g.toys.MARKET
	var motor=g.toys.MOTOR
	grip=pivot(market+Vector3(-1.9,1.13,-.88),-1)
	mill=pivot(motor+Vector3(1.74,1.63,.37),1)
	for lever in [grip,mill]:
		p.ball(lever.position,Vector3.ONE*.37,SUN)
	# A little trough along the counter catches the rolling apples.
	p.box(market+Vector3(0,1.17,-.81),Vector3(3.37,.1,.45),Color("a55129"),.045)
	for i in [-1,1]:
		p.box(market+Vector3(0,1.235,-.81+.22*i),Vector3(3.45,.09,.079),SUN,.035)
	for i in 5:
		var apple=Paint.new()
		apple.ball(Vector3.ZERO,Vector3(.38,.39,.36),CORAL if i%2 else Color("97da33"))
		apple.rod(Y*.15,Y*.25,.025,Color("70381a"))
		apple.ball(Y*.24+X*.065,Vector3(.17,.06,.09),Color("2dba59"),Z*.4)
		var a=apple.finish(self,"RollingApple")
		a.visible=false
		fruits.append(a)
	for i in 3:
		var cog=g.toys.gear(Vector3.ZERO,.58)
		cog.visible=false
		cogs.append(cog)
		var duck=g.toys.duck(Vector3.ZERO)
		duck.scale=Vector3.ONE*.71
		duck.visible=false
		babies.append(duck)
	p.finish(self,"HarborControls")
	p=Paint.new()
	p.rod(Vector3.ZERO,Y*.53,.38,Color("bb7048"),.29)
	p.rod(Y*.5,Y*.64,.45,MILK)
	p.rod(Y*.64,Y*.73,.44,MINT)
	perch=p.finish(self,"HandleStand")
	perch.position=HANDLE
	p=Paint.new()
	p.rod(-X*.39,X*.18,.095,SUN)
	p.ball(-X*.4,Vector3.ONE*.26,SUN)
	p.rod(X*.18,X*.18+Y*.44,.09,SUN)
	p.rod(X*.18+Y*.44,X*.18+Y*.44+Z*.35,.114,CORAL)
	p.ball(X*.18+Y*.44+Z*.36,Vector3.ONE*.23,CORAL)
	crank=p.finish(self,"BrassCrank",.23)
	turn=g.toys.label3(self,"Handle",HANDLE+Y*2.23,.005)
	for i in 18:
		p=Paint.new()
		p.box(Vector3.ZERO,Vector3(.097,.19,.057),[SUN,CORAL,MILK,MINT][i%4],.02)
		var bit=p.finish(self,"Confetti",.23)
		bit.visible=false
		flash.append(bit)
	sync()

func sync():
	var state=g.d.chapter.handle
	g.harbor.key.visible=state>=2 or g.d.lit
	perch.visible=state==0 and not g.d.lit
	turn.visible=perch.visible
	crank.visible=state!=1 and not g.d.lit
	if state>=2:
		crank.position=g.DOOR+Vector3(-1.24,1.28,-.94)
		crank.rotation=Vector3.ZERO
	grip.rotation.x=-1.87 if g.d.apples>=3 else -.42
	mill.rotation.x=1.93 if g.d.gears>=2 else .42

func burst(key,pos):
	event=key
	timer=2.6
	origin=pos

func tick(delta):
	age+=delta
	if perch.visible:
		crank.position=HANDLE+Y*(1.18+.1*sin(age*3))
		crank.rotation.y=sin(age*2)*.63
	if timer<=0: return
	timer=maxf(0.,timer-delta)
	var t=2.6-timer
	var show=timer>0 and g.mode in ["play","finish"]
	for i in flash.size():
		var k=fposmod(t*.85-i*.08,1.)
		var angle=i*2.4
		var bit=flash[i]
		bit.visible=show
		bit.position=origin+Vector3(cos(angle)*k*2.1,.5+sin(k*PI)*2.55,sin(angle)*k*1.9)
		bit.rotation=Vector3(angle,t*6,angle+t*5)
	if event=="press": mill.rotation.x=lerpf(.42,1.93,minf(t*3,1.))
	if event=="apples": grip.rotation.x=lerpf(-.42,-1.87,minf(t*3,1.))
	for i in 5:
		var f=clampf((t-.19*i)/1.5,0.,1.)
		var apple=fruits[i]
		apple.visible=show and event=="apples" and f>0 and f<1
		apple.position=origin+Vector3(1.43-f*2.9,1.405+.54*pow(1.-f,8),-.81)
		apple.rotation.z=f*14.
	for i in 3:
		var f=clampf((t-.24*i)/1.88,0.,1.)
		var cog=cogs[i]
		cog.visible=show and event=="press" and f>0 and f<1
		cog.position=origin+Vector3((i-1)*f*1.4,1.1+sin(f*PI)*1.8,.91)
		cog.rotation.z=t*5
		var duck=babies[i]
		duck.visible=show and event=="ducks" and f>0 and f<1
		duck.position=origin+Vector3((i-1)*.82,absf(sin(f*PI*4))*.21,f*2)
		duck.rotation.z=sin(t*12+i)*.2
		if event=="ducks":
			g.toys.duck_nodes[i].position.y=.1+absf(sin(f*TAU*2))*.52
	if event=="finale":
		g.harbor.key.rotate_object_local(Vector3.RIGHT,delta*maxf(0,5.-t*2.))
