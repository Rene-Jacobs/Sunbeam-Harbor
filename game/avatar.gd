extends Node3D
## Visual rig only. The capsule, interaction reach and game camera stay on Explorer.
const Roster=preload("res://roster.gd")
const Face=preload("res://explorer_face.gd")
const Outfit=preload("res://explorer_outfit.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var kind:=0
var fur:Color
var trim:Color
var pelvis:Node3D
var torso:Node3D
var head:Node3D
var tail:Node3D
var hat:Node3D
var scarf:Node3D
var pack:Node3D
var nose:Node3D
var mouth:Node3D
var eyes=[]
var lids=[]
var brows=[]
var ears=[]
var hips=[]
var knees=[]
var feet=[]
var arms=[]
var elbows=[]
var grips=[]
var clock:=0.
var stride:=0.
var travel:=0.
var jump:=0.
var colors:=[0,0]
var mood:="happy"
const Kit=preload("res://explorer_props.gd")
var kit:Node3D
var carrying:=false
var turning:=0.
var seat:=0.
var land:=0.
var carry:=0.
var reaction:=""
var remaining:=0.
var gesture:=-1.
var gesture_weight:=0.
var idle:=0.
var next_idle:=7.
var reach:=0.
var cheer:=0.
var gaze:=0.
var look:=0.
var expression:=""
var brow_base=[]
var eye_base=[]
var nose_base:Vector3
var open:=.95
var tilt:=0.
var arch:=0.
var focus:=0.
var wink:=0.

func joint(parent:Node3D,at:Vector3) -> Node3D:
	var node=Node3D.new()
	parent.add_child(node)
	node.position=at
	return node

func _ready():
	fur=Color(Roster.FUR[kind][colors[0]])
	trim=Color(Roster.ACCENT[kind][colors[1]])
	pelvis=joint(self,Vector3.ZERO)
	torso=joint(pelvis,Y*.532)
	head=joint(torso,Y*.792)
	tail=joint(torso,Z*.124)
	Face.new().build(self)
	Outfit.new().build(self)
	kit=Kit.build(self)
	pose(0.,0.,false)

func signature():
	gesture=0.
	idle=0.

func react(value:String,seconds:=1.6):
	reaction=value
	remaining=seconds
	idle=0.

func pose(dt:float,speed:float,airborne:bool,seated:=false):
	clock+=dt
	var blend=1.-exp(-dt*12.)
	var target=clampf(speed/2.8,0.,1.)
	var run=smoothstep(4.3,7.1,speed)
	travel=lerpf(travel,target,blend)
	if airborne: land=0.
	elif jump>.65: land=jump
	else: land=move_toward(land,0.,dt*4.)
	jump=move_toward(jump,float(airborne),dt*9.)
	seat=move_toward(seat,float(seated),dt*10.)
	carry=lerpf(carry,float(carrying and not seated),blend)
	remaining=maxf(0,remaining-dt)
	var event=reaction if remaining>0 else ""
	reach=lerpf(reach,float(event=="use"),blend)
	cheer=lerpf(cheer,float(event=="delighted"),blend)
	var busy=target>.08 or airborne or seated or carrying or event!=""
	if busy:
		idle=0.
		if gesture>=0: gesture_weight=move_toward(gesture_weight,0.,dt*5.)
		if gesture_weight<=0.: gesture=-1.
	else:
		gesture_weight=move_toward(gesture_weight,1.,dt*5.)
		idle+=dt
		if idle>next_idle:
			signature()
			next_idle=11.+fmod(clock*2.67+kind*1.7,6.)
	if gesture>=0:
		gesture+=dt
		if gesture>=3.78:
			gesture=-1.
	var act=gesture_weight*smoothstep(0.,.49,gesture)*(1.-smoothstep(3.25,3.77,gesture))
	var early=act*(1.-smoothstep(1.16,1.83,gesture))
	var late=act*smoothstep(1.27,1.92,gesture)
	var prop=act if kind==1 else (late if kind in [2,3] else early)
	if kind in [1,2,3,5]: Kit.pose(self,prop)
	var moving=travel*(1.-jump)*(1.-seat)
	var step_length=lerpf(1.82,2.51,run)
	if kind==3: step_length*=1.06
	stride=fposmod(stride+dt*speed*TAU/step_length,TAU)
	var wave=sin(stride)*moving
	var breath=sin(clock*2.75)
	var lift=pow(sin(stride),2)*moving
	var study=prop if kind in [1,2,3] else 0.
	var squat=study if kind==1 else 0.
	var bounce=sin(PI*clampf(land,0.,1.))
	var hop=lift*(.047 if kind==1 else .016)
	var delight=cheer*absf(sin(clock*6.))
	pelvis.position.y=.061*delight-.063*bounce-.054*squat
	torso.position=Vector3(0,.532+.006*breath+hop,0)
	torso.rotation=Vector3(-(.077+.084*run)*moving-.158*study-.104*reach-.103*bounce,
		.096*wave+.094*turning,.021*wave-.087*turning)
	gaze=lerpf(gaze,sin(clock*1.01)*.082+turning*.21+.27*early*float(kind in [0,2,5]),blend)
	look=lerpf(look,.242*study+.15*reach-.077*jump+.047*breath,blend)
	head.rotation=Vector3(-look+.105*moving,gaze-.089*wave+.097*sin(clock*4.)*study,.019*breath+tilt)
	mood="neutral" if not moving else "determined"
	if act>.05:
		mood="curious" if study>.15 or (kind==5 and early>.2) else "happy"
		if kind in [2,3] and study>.3: mood="thinking"
		if kind==4 and early>.2: mood="delighted"
	if event: mood=event if event in Roster.EXPRESSIONS else "curious"
	if expression: mood=expression
	_face(dt,act)
	if kind>=4:
		_fins(moving,wave,act,early,late,delight,prop)
		return
	tail.rotation=Vector3(-.29*moving-.72*seat,.64 if kind==0 else 0.,0.)
	if kind==2: tail.rotation.y=-.85+.17*sin(clock*3.)+.19*early
	tail.rotation.y+=.19*wave+.094*sin(clock*2.)
	if pack: pack.rotation.x=-.041*wave-.046*jump+.023*breath
	if scarf: scarf.rotation.z=.46+.12*wave+.052*breath
	for i in 2:
		var s=2*i-1
		# Match the foot's backward arc to the distance travelled per cycle.
		var push=maxf(0.,cos(stride)*s)*moving
		var bend=.12*moving+push*(.75+.38*run)+.5*bounce+squat*(.82+.119*s)
		var swing=(.72+.21*run)*wave*s+.51*bend+jump*(.31+.57*s)
		hips[i].rotation.x=lerpf(swing,1.49,seat)
		knees[i].rotation.x=lerpf(-bend-jump*.67,-1.38,seat)
		feet[i].rotation.x=lerpf(-swing+bend-.32*push,0.,maxf(seat,jump))
		# Lower the planted foot through the support interval without changing
		# the collision body. Ease the correction out through toe-off.
		var rise=.22*(1.-cos(swing))+.179*(1.-cos(swing-bend))
		hips[i].position.y=.491-rise*(1.-smoothstep(.25,.84,push))*moving*.75
		arms[i].position.y=.388
		if i==1 and kind==0: arms[i].position.y+=.094*late
		if i==1 and kind==3: arms[i].position.y+=.068*early
		arms[i].rotation=Vector3(-s*wave*(.59+.19*run),0,s*(.57-.28*moving+.81*jump+.029*breath))
		elbows[i].rotation=Vector3(.108+.52*moving+.35*run+.25*jump+.78*seat,0,0)
		_target(i,Vector3(.226*s,.119,-.32),reach)
		_target(i,Vector3(.278*s,.208,-.392),carry)
		if kind==0 and i==1:
			_target(i,Vector3(.516+.074*sin(clock*12.),.63,-.092),early)
			_target(i,Vector3(.394,.859,-.11),late)
		if kind==1:
			_target(i,kit.transform*(Vector3(-.468,-.13,-.03) if i==0 else Vector3.ZERO),prop)
		if kind in [2,3]:
			_target(i,Vector3(.254*s,.168,-.315),prop)
			if kind==3 and i==1: _target(i,Vector3(.31,.825,-.32),early)
		_target(i,Vector3(.524*s,.574+delight*.116,-.143),cheer)

# Two equal links bend out from the torso. Clamp to the reachable arc and
# retain the underlying walk pose while reaching, waving or picking up an item.
func _target(i:int,at:Vector3,weight:float):
	if weight<.001: return
	var arm=arms[i]
	var v=at-arm.position
	var dir=v.normalized()
	var pole=Vector3((2*i-1)*.7,-.8,.38).slide(dir).normalized()
	var first=dir*minf(.195,v.length()*.5)
	var upper=first+pole*sqrt(maxf(0.,.196*.196-first.length_squared()))
	var basis=Quaternion(Vector3.DOWN,upper.normalized())
	var lower=Quaternion(Vector3.DOWN,(v-upper).normalized())
	arm.quaternion=arm.quaternion.slerp(basis,weight)
	elbows[i].quaternion=elbows[i].quaternion.slerp(basis.inverse()*lower,weight)

func _fins(moving,wave,act,early,late,delight,prop):
	var seal=kind==4
	var clap=early*absf(sin(gesture*6.4))
	if seal:
		var glide=.5-.5*cos(stride)
		torso.position+=Vector3(.019*wave,.034*glide*moving+.036*act*absf(sin(clock*5.))+.381*seat,-.063*wave)
		torso.rotation.x-=.19*moving+.131*wave+.115*seat
		torso.rotation.z+=.065*wave+sin(clock*9.)*.086*(act+cheer)
		torso.rotation.y+=.1*wave
		head.rotation.x+=.15*moving
	for i in 2:
		var s=2*i-1
		var arm=arms[i]
		arm.rotation=Vector3((.38+.51*sin(stride))*moving+.11*reach,0,s*((.98 if seal else .73)-.41*moving+delight*.8+jump*.71+.049*sin(clock*2.)))
		var dest=Vector3(.21*s,.12,-.311)
		var weight=maxf(reach,carry)
		if seal:
			feet[i].rotation=Vector3(-.21*wave-.55*jump,1.16*s+.18*wave,.13*s*jump)
			feet[i].position.y=.069+.399*seat+.039*maxf(0,s*wave)
			arm.position=Vector3(.265*s,.181,0)
			if i==1:
				arm.position+=Vector3(.096,.121,-.101)*late
				head.rotation.z-=.143*late
			if act>.01:
				dest=Vector3((.029+.266*(1-clap))*s,.249,-.261)
				if i==1: dest=dest.lerp(Vector3(.476,.765,-.203),late)
				weight=maxf(weight,act)
		elif i==1:
			dest=kit.position.lerp(Vector3(.556,.421+.087*sin(clock*12.),-.115),late)
			weight=maxf(prop,late)
		if weight>.001:
			var aim=Quaternion(Vector3.DOWN,(dest-arm.position).normalized())
			arm.quaternion=arm.quaternion.slerp(aim,weight)

func _face(dt,act):
	if brow_base.is_empty():
		nose_base=nose.position
		for i in 2:
			brow_base.append(brows[i].position)
			eye_base.append(eyes[i].position)
	var f=1.-exp(-dt*14.)
	var joy=mood=="delighted"
	var puzzled=mood in ["curious","thinking","surprised"]
	var wide=mood=="surprised"
	var determined=mood=="determined"
	var arc=.021 if wide else (.012 if puzzled or mood=="encouraging" else 0.)
	var amount={"neutral":.09,"happy":.84,"delighted":1.07,"curious":.36,"thinking":.14,"surprised":.9,"determined":.21,"encouraging":.59}[mood]
	open=lerpf(open,amount,f)
	arch=lerpf(arch,arc,f)
	tilt=lerpf(tilt,(-.09 if mood=="thinking" else .15) if puzzled else (-.105 if mood=="encouraging" else .0),f)
	focus=lerpf(focus,.33 if determined else (-.14 if puzzled else .053),f)
	wink=lerpf(wink,float(joy),f)
	var blink=smoothstep(.013,.104,absf(fmod(clock+kind*.57,4.31)-3.71))
	for i in 2:
		var s=2*i-1
		eyes[i].visible=wink<.71
		lids[i].visible=not eyes[i].visible
		eyes[i].scale.y=maxf(.08,(1.-wink)*blink*(1.11 if wide else 1.))
		eyes[i].position=eye_base[i]+X*(.009*sin(clock*3.) if puzzled else .003*sin(clock*1.4))
		var lift=arch+(.019*act if kind==2 and i==0 else 0.)
		brows[i].position=brow_base[i]+Y*lift-Z*lift*.19
		brows[i].rotation.z=s*focus
		if ears:
			ears[i].rotation.z=-s*(.32+.097*travel+.041*sin(clock*3.+i)+tilt+.049*sin(stride)*travel)
			ears[i].rotation.x=.177*travel+.104*jump-.08*act
	nose.position=nose_base
	if kind==1: nose.position.y+=.006*sin(clock*17.)*maxf(.27,act)
	if hat:
		if kind==0:
			hat.rotation.z=-.102*act*smoothstep(1.45,2.47,gesture)
			hat.rotation.x=.088*act*smoothstep(1.45,2.47,gesture)
		if kind in [3,4]: hat.position.y=.018*sin(maxf(0.,gesture)*3.)*act
	mouth.scale.y=maxf(.05,open)
	mouth.scale.x=lerpf(mouth.scale.x,.61 if wide or puzzled else 1.,f)
	mouth.position.y=-.105-.043*open
	mouth.visible=kind==5 or open>.16
	if kind==5:
		mouth.scale.y=maxf(.28,open)
		mouth.scale.x=maxf(.83,mouth.scale.x)

func sit(dt:float):
	pose(dt,0.,false,true)
