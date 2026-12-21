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
var pickup:=0.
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
	if value=="use": pickup=seconds
	elif value.is_empty(): pickup=0.
	reaction=value
	remaining=seconds
	idle=0.

var smile:Node3D
var attention:=0.
var thinking:=0.
var support:=0.
var surprise:=0.
var face_time:=0.
var last_mood:=""
var eye_height:=1.
var blink_at:=0.
var blink_count:=0
var scan:=0.
var flipper_plant:=0.
var glance:=0.

func pose(dt:float,speed:float,airborne:bool,seated:=false):
	clock+=dt
	var blend=1.-exp(-dt*14.)
	var target=clampf(speed/2.65,0.,1.)
	var run=smoothstep(4.3,7.1,speed)
	travel=lerpf(travel,target,blend)
	if airborne: land=0.
	elif jump>.65 and land==0.: land=1.
	else: land=move_toward(land,0.,dt*4.)
	jump=move_toward(jump,float(airborne),dt*9.)
	seat=move_toward(seat,float(seated),dt*10.)
	carry=move_toward(carry,float(carrying and not seated),dt*6.)
	remaining=maxf(0,remaining-dt)
	var event=reaction if remaining>0 else ""
	pickup=maxf(0.,pickup-dt)
	reach=lerpf(reach,float(pickup>0.),blend)
	cheer=lerpf(cheer,float(event=="delighted"),blend)
	var busy=target>.08 or airborne or seated or carrying or event!=""
	if busy:
		idle=0.
		gesture_weight=move_toward(gesture_weight,0.,dt*6.)
		if gesture_weight<=0.: gesture=-1.
	else:
		gesture_weight=move_toward(gesture_weight,1.,dt*5.)
		idle+=dt
		if idle>next_idle:
			signature()
			next_idle=10.+fmod(clock*2.67+kind*1.7,8.)
	if gesture>=0:
		gesture+=dt
		if gesture>=3.78: gesture=-1.
	var act=gesture_weight*smoothstep(0.,.49,gesture)*(1.-smoothstep(3.25,3.77,gesture))
	var early=act*(1.-smoothstep(1.16,1.83,gesture))
	var late=act*smoothstep(1.27,1.92,gesture)
	var prop=act if kind==1 else (late if kind in [2,3] else early)
	if kind in [1,2,3,5]: Kit.pose(self,prop)
	var moving=travel*(1.-jump)*(1.-seat)
	var length=lerpf(1.94,2.68,run)
	if kind==3: length*=1.09
	if kind==1: length*=.934
	if kind==4: length*=1.16
	stride=fposmod(stride+dt*speed*TAU/length*(1.-jump),TAU)
	var wave=sin(stride)*moving
	var breath=sin(clock*(2.27+kind*.15))
	var lift=sin(stride)*wave
	var study=prop if kind in [1,2,3,5] else 0.
	var squat=study if kind==1 else 0.
	var bounce=sin(PI*land)
	var delight=cheer*absf(sin(clock*6.))
	mood="determined" if moving>.32 else "neutral"
	if act>.05:
		mood="curious" if study>.15 or (kind==0 and late>.4) else "happy"
		if kind in [2,3] and study>.3: mood="thinking"
		if kind==4 and early>.2: mood="delighted"
		if kind==5 and late>.4: mood="delighted"
	if event: mood=event if event in Roster.EXPRESSIONS else "curious"
	if expression: mood=expression
	_face(dt,act)
	var startle=surprise*sin(PI*minf(face_time*2.2,1.))
	var sway=wave
	var nod=.085*support*sin(face_time*7.)+.068*late*sin(gesture*5.)*float(kind in [0,3])
	var lean=.10*attention+.16*thinking+.092*support
	var bob=lift*(.054 if kind==1 else (.012 if kind==3 else .024))
	pelvis.position.y=.035*delight-.048*bounce-.044*squat
	torso.position=Vector3(-sway*(.041 if kind==3 else .022),.532+.007*breath+bob+.022*startle,0)
	torso.rotation=Vector3(-(.08+.084*run)*moving-.135*study-.154*reach-.093*bounce-.39*lean+.09*startle-.085*seat,
		.107*wave+.125*turning,.034*sway-.107*turning+.19*tilt)
	gaze=lerpf(gaze,scan+turning*.27+.24*early*float(kind in [0,2])+.28*late*float(kind==0)+.16*study*float(kind==5),blend)
	look=lerpf(look,.245*study+.21*reach-.105*jump+.036*breath+.056*carry-.106*startle,blend)
	head.rotation=Vector3(-look+.094*moving+nod,gaze-.093*wave+.068*sin(clock*3.4)*study,.016*breath+tilt)
	if kind>=4:
		_fins(moving,wave,act,early,late,delight,prop)
		return
	tail.rotation=Vector3(-.238*moving-.69*seat+.085*wave,.63 if kind==0 else 0.,0.)
	if kind==2:
		tail.rotation.y=-.814+.197*sin(clock*2.44)+.124*early
		tail.rotation.x+=.109*sin(clock*2.44-.83)+.095*cheer
	tail.rotation.y+=.184*sin(stride-.58)*moving+.089*sin(clock*1.91)-.26*turning
	if pack:
		pack.rotation.x=-.047*wave-.061*jump+.025*breath
		pack.rotation.z=-.038*sway
	if scarf:
		scarf.rotation.z=.41+.145*wave+.06*breath+.145*turning
		scarf.rotation.x=.193*moving+.121*jump
	for i in 2:
		var s=2*i-1
		_step(i,length,moving,run,bounce,squat)
		arms[i].position.y=.388
		if i==1 and kind==0: arms[i].position.y+=.094*late
		if i==1 and kind==3: arms[i].position.y+=.068*early
		arms[i].rotation=Vector3(s*cos(stride)*moving*(.57+.21*run),0,s*(.61-.31*moving+.81*jump+.029*breath+.24*startle))
		elbows[i].rotation=Vector3(.108+.52*moving+.35*run+.25*jump+1.02*seat,0,0)
		var free=(1.-act)*(1.-carry)*(1.-moving)*(1.-seat)*(1.-jump)
		if i==1:
			_target(i,Vector3(.137,.478,-.26),thinking*free)
			_target(i,Vector3(.35,.538+.041*sin(face_time*6.),-.235),support*free)
		_target(i,Vector3(.244*s,.154,-.282),attention*.45*free)
		if kind==0 and i==1:
			_target(i,Vector3(.494+.098*sin(clock*11.),.643,-.121),early)
			_target(i,Vector3(.38,.829,-.139),late)
		if prop>.001 and kind in [1,2,3]:
			_target(i,Kit.hold(self,i),prop)
		if kind==3 and i==1: _target(i,Vector3(.311,.782,-.294),early)
		_target(i,Vector3(.186*s,.093,-.224),seat)
		_target(i,Vector3(.226*s,.119,-.32),reach)
		_target(i,Vector3(.524*s,.574+delight*.116,-.143),cheer)
		_target(i,parcel_grip(i),carry)

# During contact the ankle travels backwards at ground speed. Recover above
# the ground on the return arc. All changes are below the collision root.
func _step(i:int,length:float,moving:float,run:float,bounce:float,squat:float):
	var phase=fposmod(stride/TAU+.25+.5*i,1.)
	var support_time=.462-.105*run
	var distance=phase-.5
	var half=support_time*.5
	var swing_t=fposmod(phase-.5-half,1.)/(1.-support_time)
	var airborne=absf(distance)>half
	var lift=sin(PI*swing_t) if airborne else 0.
	var z=length*(half*cos(PI*swing_t) if airborne else distance)
	var plant=1.-smoothstep(.0,.6,lift)
	var bend=.145*moving+lift*moving*(.85+.43*run)+.64*bounce+squat*(.84+.09*(2*i-1))
	var swing=asin(clampf(z/.399,-.72,.72))*moving+.46*bend+jump*(.31+.57*(2*i-1))
	hips[i].rotation.x=lerpf(swing,1.49,seat)
	knees[i].rotation.x=lerpf(-bend-jump*.67,-1.38,seat)
	feet[i].rotation.x=lerpf(-swing+bend-.2*lift*moving,0.,maxf(seat,jump))
	var rise=.22*(1.-cos(swing))+.179*(1.-cos(swing-bend))
	hips[i].position.y=.491-(rise*plant-.038*lift*moving+pelvis.position.y)*(1.-maxf(jump,seat))

func parcel_center() -> Vector3:
	return Vector3(0,.098 if kind==4 else .132,-.506 if kind==4 else -.454)

func parcel_grip(i:int) -> Vector3:
	return parcel_center()+Vector3((2*i-1)*.26,.042,.146)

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

# The front flippers brace against the ground for the first part of each
# stroke. Keep the pelvis and rear flippers low while the chest rolls forward.
func _fins(moving,wave,act,early,late,delight,prop):
	var seal=kind==4
	var clap=early*absf(sin(gesture*6.4))
	var drive=moving*(1.-.72*carry)
	var phase=stride/TAU
	var push=smoothstep(0.,.34,phase)
	var recover=smoothstep(.34,1.,phase)
	var sweep=push-recover
	var clear=sin(PI*recover)
	var tread=sin(clock*8.)*act
	var adjust=late*(1.-smoothstep(2.05,2.38,gesture))
	if seal:
		var stretch=drive*(.5-.5*cos(stride-1.4))
		torso.position+=Vector3(.035*wave,-.124*drive+.042*stretch+.03*act*absf(sin(clock*5.))+.381*seat,-.051*wave)
		torso.scale=Vector3(1.+.083*(drive-stretch),1.-.118*drive+.11*stretch,1.+.055*drive)
		torso.rotation.x-=.61*drive+.115*wave+.115*seat
		torso.rotation.z+=.084*wave+sin(clock*9.)*.094*(act+cheer)
		head.rotation.x+=.445*drive+.09*wave+.058*sin(clock*6.)*act
		flipper_plant=drive*(1.-smoothstep(.0,.36,clear))
	else:
		torso.position.x+=.052*tread
		torso.rotation.z-=.114*tread
		head.rotation.z+=.078*tread
		head.rotation.y+=.18*prop
		head.rotation.x+=.206*adjust
	for i in 2:
		var s=2*i-1
		var arm=arms[i]
		arm.scale=Vector3.ONE
		arm.rotation=Vector3(.14*reach,0,s*((.98 if seal else .73)+delight*.8+jump*.71+.049*sin(clock*2.)+.29*attention))
		var dest=Vector3(.21*s,.12,-.311)
		var weight=reach
		if seal:
			feet[i].rotation=Vector3(-.086*wave-.48*jump,1.16*s+.18*wave-.71*s*drive-.18*turning,.075*s*jump)
			feet[i].position=Vector3(s*.078,.073+.399*seat+.039*maxf(0.,s*wave),.124+.123*drive+.046*wave)
			arm.position=Vector3(.265*s,.181,0)
			if drive>.001:
				arm.position+=Vector3(.018*s,-.119,-.105)*drive
				var contact=Vector3((.357+.149*clear)*s,.048+.18*clear,-.552+.536*sweep+.064*s*turning)
				var v=torso.transform.affine_inverse()*contact-arm.position
				arm.quaternion=arm.quaternion.slerp(Quaternion(Vector3.DOWN,v.normalized()),drive)
				arm.scale.y=lerpf(1.,clampf(v.length()/.46,.78,1.34),drive)
			if i==1:
				arm.position+=Vector3(.096,.121,-.101)*late
				head.rotation.z-=.143*late
			if act>.01:
				dest=Vector3((.029+.266*(1-clap))*s,.249,-.261)
				if i==1: dest=dest.lerp(Vector3(.476,.765,-.203),late)
				weight=maxf(weight,act)
			if carry>.001:
				dest=parcel_grip(i)
				weight=carry
				arm.scale.y=lerpf(arm.scale.y,.968,carry)
		else:
			feet[i].position=Vector3(.148*s,.091+.076*maxf(0.,s*tread),-.058*s*tread)
			feet[i].rotation.x=.18*maxf(0.,s*tread)
			arm.position=Vector3(.234*s,.237,0)
			if i==1:
				dest=kit.position.lerp(Vector3(.552,.447+.107*sin(clock*11.),-.121),late)
				weight=maxf(prop,late)
			else:
				arm.position+=Vector3(-.049,.156,-.105)*adjust
				dest=Vector3(-.273,.82,-.224)
				weight=adjust
		if weight>.001:
			var aim=Quaternion(Vector3.DOWN,(dest-arm.position).normalized())
			arm.quaternion=arm.quaternion.slerp(aim,weight)
		if support>.01 and i==1 and not carrying:
			arm.rotation.z=lerp_angle(arm.rotation.z,1.98,support*(1.-act))

func _face(dt,act):
	if brow_base.is_empty():
		nose_base=nose.position
		blink_at=2.8+kind*.39
		for i in 2:
			brow_base.append(brows[i].position)
			eye_base.append(eyes[i].position)
	if last_mood!=mood:
		last_mood=mood
		face_time=0.
	face_time+=dt
	if clock>blink_at+.14:
		blink_count+=1
		blink_at=clock+2.72+fmod(1.691*blink_count+kind*.613,2.79)
	var blink=smoothstep(.008,.106,absf(clock-blink_at))
	var f=1.-exp(-dt*14.)
	attention=lerpf(attention,float(mood=="curious"),f)
	thinking=lerpf(thinking,float(mood=="thinking"),f)
	support=lerpf(support,float(mood=="encouraging"),f)
	surprise=lerpf(surprise,float(mood=="surprised"),f)
	var determined=mood=="determined"
	var amount={"neutral":.09,"happy":.84,"delighted":1.07,"curious":.36,"thinking":.11,"surprised":.756,"determined":.218,"encouraging":.58}[mood]
	open=lerpf(open,amount,f)
	arch=lerpf(arch,-.014 if determined else .031*attention+.031*surprise+.012*support,f)
	tilt=lerpf(tilt,-.145*thinking+.193*attention-.083*support,f)
	focus=lerpf(focus,.46 if determined else (-.27*support-.11*attention+.06),f)
	wink=lerpf(wink,float(mood=="delighted"),f)
	var watch=sin(clock*.88+kind)*.122
	scan=lerpf(scan,watch*(1.-travel)+.132*thinking-.11*attention,f)
	glance=lerpf(glance,.014*thinking-.007*attention+.004*sin(clock*1.6),f)
	var height=1.+.157*surprise+.085*attention-.16*thinking-.15*support-(.16 if determined else 0.)
	eye_height=lerpf(eye_height,height,f)
	for i in 2:
		var s=2*i-1
		eyes[i].visible=wink<.71
		lids[i].visible=not eyes[i].visible
		eyes[i].scale.y=maxf(.08,eye_height*(1.-wink)*blink)
		eyes[i].scale.x=1.+.17*surprise+.055*attention
		eyes[i].position=eye_base[i]+Vector3(glance,.011*thinking-.006*support,.41*s*glance)
		var lift=arch+(.026*act if kind==2 and i==0 else 0.)+thinking*(.011-.024*s)
		if kind in [2,4]: lift=minf(lift,.021)
		brows[i].position=brow_base[i]+Y*lift+Z*lift*.485
		brows[i].rotation.z=s*focus-.32*thinking
		if ears:
			var flex=sin(stride-.59*i)*travel*.101+.043*sin(clock*2.7+i)
			ears[i].rotation.z=-s*(.315+.098*travel+flex+.55*tilt-.16*surprise+.1*thinking)
			ears[i].rotation.x=.243*travel+.148*jump-.106*act+flex*(1.84 if i==0 else .86)
	nose.position=nose_base
	if kind==1: nose.position.y+=.009*sin(clock*19.)*maxf(smoothstep(.48,.95,sin(clock*2.)),act)
	if hat:
		if kind==0:
			hat.rotation.z=-.102*act*smoothstep(1.45,2.47,gesture)
			hat.rotation.x=.088*act*smoothstep(1.45,2.47,gesture)
		if kind in [3,4,5]: hat.position.y=.018*sin(maxf(0.,gesture)*3.)*act
	if smile:
		smile.visible=surprise<.62
		smile.rotation.z=.103*thinking+(.129*act if kind==2 else 0.)
		smile.scale.y=1.+.09*support
	mouth.scale.y=maxf(.05,open)
	mouth.scale.x=lerpf(mouth.scale.x,1.+.24*support-.302*surprise-.32*attention,f)
	mouth.position.y=-.105-.043*open-.009*surprise
	mouth.visible=kind==5 or open>.16
	if kind==5:
		mouth.scale.y=maxf(.28,open)
		mouth.scale.x=maxf(.83,mouth.scale.x)

func sit(dt:float):
	pose(dt,0.,false,true)
