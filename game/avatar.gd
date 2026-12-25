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
var neck_height:=.792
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
var slope:=Vector2.ZERO
var paper:=false
var study_weight:=0.
var run_weight:=0.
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
var gesture_time:=-1.
var emphasis:=0.
var listening:=false
var attention_to_friend:=0.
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
	neck_height=head.position.y
	pose(0.,0.,false)

# A single rise, hold and release, driven only by a written turn.
func explain():
	gesture_time=0.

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
	run_weight=lerpf(run_weight,smoothstep(4.3,7.1,speed),blend)
	var run=run_weight
	study_weight=lerpf(study_weight,float(paper),blend)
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
	_advance(dt,speed,moving,run)
	if gesture_time>=0.:
		gesture_time+=dt
		if gesture_time>2.4:gesture_time=-1.
	emphasis=smoothstep(0.,.46,gesture_time)*(1.-smoothstep(1.2,2.4,gesture_time))
	attention_to_friend=move_toward(attention_to_friend,float(listening),dt*3.)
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
	var sway=body_shift+.22*turning*moving
	var nod=.111*support*sin(face_time*7.)*(1.-smoothstep(.51,1.39,face_time))+.068*late*sin(gesture*5.)*float(kind in [0,3])
	var lean=.10*attention+.16*thinking+.092*support
	var bob=(lift-.47*moving)*[.038,.057,.041,.046,.025,.033][kind]+settle
	if kind==3:bob-=.017*moving
	if kind==5:sway*=2.05
	pelvis.position.y=.035*delight-.048*bounce-.044*squat
	torso.position=Vector3(-sway*(.041 if kind==3 else .022),.532+.007*breath+bob+.022*startle,0)
	torso.rotation=Vector3(-([.096,.075,.141,.072,.08,.061][kind]+.078*run-.038*carry)*moving-.135*study-.154*reach-.093*bounce-.39*lean+.09*startle-.085*seat,
		.121*cos(stride)*moving*(1.-.69*carry)+.115*turning,.043*sway-.107*turning+.19*tilt)
	gaze=lerpf(gaze,scan+turning*.27+.24*early*float(kind in [0,2])+.28*late*float(kind==0)+.16*study*float(kind==5),blend)
	look=lerpf(look,.245*study+.21*reach-.105*jump+.036*breath+.056*carry+.174*study_weight-.106*startle,blend)
	head.rotation=Vector3(-look+.094*moving+nod+.085*emphasis*sin(gesture_time*4.4),gaze-.093*wave+.068*sin(clock*3.4)*study,.016*breath+tilt)
	head.position.y=neck_height-bob*.43
	head.rotation.y-=.071*cos(stride)*moving
	head.rotation.z-=.035*sway
	var listen=attention_to_friend*(1.-moving)
	head.rotation.x+=listen*(.059+.048*sin(clock*3.7)+.041*sin(clock*1.6))
	head.rotation.z+=listen*(.10 if kind==1 else -.044)
	head.rotation.y+=.093*listen+.066*thinking-.044*support
	var beat=emphasis*(1.-moving)
	head.rotation.x+=beat*[.088,.025,.051,.063,.055,.098][kind]
	head.rotation.z+=beat*[.022,.115,-.067,-.033,.078,-.091][kind]
	torso.rotation.z+=beat*(.024 if kind!=2 else .072)
	if kind==2:torso.rotation.x-=beat*.077
	if kind>=4:
		_fins(moving,wave,act,early,late,delight,prop)
		return
	tail.rotation=Vector3(-.238*moving-.69*seat+.085*wave,.63 if kind==0 else 0.,0.)
	if kind==2:
		tail.rotation.y=-.814+.197*sin(clock*2.44)+.124*early
		tail.rotation.x+=.109*sin(clock*2.44-.83)+.095*cheer
	tail.rotation.y+=.212*sin(stride-.84)*moving+.089*sin(clock*1.91)-.26*turning
	if pack:
		pack.rotation.x=-.042*sin(stride-.58)*moving-.061*jump+.025*breath
		pack.rotation.z=-.038*sway
	if scarf:
		scarf.rotation.z=.41+.145*wave+.06*breath+.145*turning
		scarf.rotation.x=.193*moving+.121*jump
	for i in 2:
		var s=2*i-1
		_step(i,moving,run,bounce,squat)
		arms[i].position.y=.388
		if i==1 and kind==0: arms[i].position.y+=.094*late
		if i==1 and kind==3: arms[i].position.y+=.068*early
		arms[i].rotation=Vector3(s*cos(stride-.16)*moving*(.55+.23*run),0,s*(.61-.31*moving+.81*jump+.029*breath+.24*startle))
		elbows[i].rotation=Vector3(.108+.52*moving+.35*run+.25*jump+1.02*seat,0,0)
		var free=(1.-act)*(1.-carry)*(1.-moving)*(1.-seat)*(1.-jump)
		if i==1:
			_target(i,Vector3(.137,.478,-.26),thinking*free)
			_target(i,Vector3(.35,.538+.041*sin(face_time*6.),-.235),support*free)
		_target(i,Vector3(.244*s,.154,-.282),attention*.54*free)
		if kind==0 and i==1:
			_target(i,Vector3(.494+.098*sin(clock*11.),.643,-.121),early)
			_target(i,Vector3(.38,.829,-.139),late)
		if prop>.001 and kind in [1,2,3]:
			_target(i,Kit.hold(self,i),prop)
		if kind==3 and i==1: _target(i,Vector3(.311,.782,-.294),early)
		_target(i,Vector3(.186*s,.093,-.224),seat)
		_target(i,Vector3(.226*s,.119,-.32),reach)
		_target(i,Vector3(.524*s,.574+delight*.116,-.143),cheer)
		if i==1:
			var hand=Vector3(.37,.43+.09*emphasis,-.29)
			if kind==0:hand=Vector3(.35,.51+.08*emphasis,-.43)
			if kind==1:hand=Vector3(.45+.068*sin(gesture_time*10.),.66,-.18)
			if kind==3:hand=hand.lerp(Vector3(.279,.737,-.29),smoothstep(.55,.97,sin(clock*2.6)))
			_target(i,hand,emphasis*free*.8)
		_target(i,parcel_grip(i),carry)

# Pose in rig space. Travel is -Z, so a planted foot moves toward +Z.
# The anchors only correct for acceleration and changes in heading. The
# underlying curve already cancels steady translation without feedback.
const PERIOD=[1.74,1.64,1.67,1.82,1.63,1.19]
const LIFT=[.127,.151,.142,.112]
var anchors=[Vector3.ZERO,Vector3.ZERO]
var planted=[false,false]
var sole_height=[0.,0.]
var last_root:=Vector3.ZERO
var translated:=false
var pace:=0.
var stride_length:=1.
var settle:=0.
var body_shift:=0.
var tucked:=0.

func _advance(dt:float,speed:float,moving:float,run:float):
	var point=global_position
	var step=point.distance_to(last_root)
	last_root=point
	translated=step>.00001 and step<.42
	var fraction=smoothstep(.0,4.25,speed)
	stride_length=PERIOD[kind]*lerpf(.46,1.,fraction)*(1.+.29*run)
	# Keep small inputs deliberate. A blocked capsule supplies no distance.
	var speed_weight=smoothstep(.025,.92,speed)
	var goal=speed_weight*(1.-jump)*(1.-seat)
	pace=lerpf(pace,goal,1.-exp(-dt*(29. if goal>pace else 17.)))
	if speed>.025 and jump<.7 and seat<.1:
		stride=fposmod(stride+dt*speed*TAU/stride_length*(1.-jump),TAU)
	var load=sin(stride)
	body_shift=lerpf(body_shift,load*pace,1.-exp(-dt*26.))
	settle=lerpf(settle,(goal-pace)*.033,1.-exp(-dt*19.))
	tucked=lerpf(tucked,float(carrying)*moving,1.-exp(-dt*10.))

func _pin(i:int,at:Vector3,contact:bool)->Vector3:
	if not contact or not translated or pace<.55:
		planted[i]=false
		return at
	if not planted[i]:
		anchors[i]=to_global(at)
		planted[i]=true
	var local=to_local(anchors[i])
	# Release an old footprint on tight pivots instead of crossing the legs.
	var delta=Vector3(local.x-at.x,0,local.z-at.z)
	if absf(delta.x)>.066 or absf(delta.z)>.074:
		anchors[i]=to_global(at)
		return at
	return at+delta

func _step(i:int,moving:float,run:float,bounce:float,squat:float):
	var s=2*i-1
	var phase=fposmod(stride/TAU+.25+.5*i,1.)
	var half=.193-.043*run
	var d=phase-.5
	var contact=absf(d)<=half
	var t=fposmod(d-half,1.)/(1.-2.*half)
	var sweep=0. if contact else sin(PI*t)
	var amount=pace*(1.-jump)*(1.-seat)
	var roll=amount*sweep*(-.229+.35*smoothstep(.18,.83,t))
	var z=stride_length*(d if contact else half*cos(PI*t))*amount
	var rise=(LIFT[kind]+.048*run)*amount*sweep*(1.11-.28*t)
	var width=.138*s
	var target=_pin(i,Vector3(width,.098+rise,z),contact)
	z=target.z
	var ground=clampf(-slope.x*target.x-slope.y*z,-.11,.11)
	var lift=rise+ground
	var compression=0. if not contact else sin(PI*(d+half)/(2.*half))
	var root=hips[i]
	# The hip follows the forward leg under the coat. The upper and lower
	# links retain their authored lengths and the knee points toward -Z.
	root.position.x=target.x
	root.position.z=z*.29
	var forward=root.position.z-z
	var reach_sq=.399*.399-forward*forward
	var weight=amount*(.009+.021*compression+(.009 if kind==3 else 0.))
	var height=minf(sqrt(maxf(.001,reach_sq))-.002*amount,.393-lift+ground-weight-.044*squat-.046*bounce)
	height=maxf(height,.12)
	var bend=acos(clampf((height*height+forward*forward-.22*.22-.179*.179)/(.44*.179),-1.,1.))
	var angle=atan2(forward,height)+atan2(.179*sin(bend),.22+.179*cos(bend))
	root.position.y=lerpf(.098+lift+height-pelvis.position.y,.491,maxf(jump,seat))
	root.rotation.x=lerpf(lerpf(angle,.31+.57*s,jump),1.49,seat)
	knees[i].rotation.x=lerpf(lerpf(-bend,-.67,jump),-1.38,seat)
	feet[i].rotation.x=lerpf(-angle+bend+roll+slope.y,0.,maxf(jump,seat))
	feet[i].rotation.z=-slope.x*(1.-jump)*(1.-seat)
	sole_height[i]=rise

func _boot(i:int,tread:float):
	var s=2*i-1
	var d=fposmod(stride/TAU+.25+.5*i,1.)-.5
	var half=.207
	var contact=absf(d)<=half
	var t=fposmod(d-half,1.)/(1.-2.*half)
	var lift=0. if contact else sin(PI*t)*pace
	var z=stride_length*(d if contact else half*cos(PI*t))*pace
	feet[i].position=_pin(i,Vector3(.148*s,.091+.076*maxf(0.,s*tread)+.082*lift,z-.058*s*tread),contact)
	feet[i].rotation.x=.18*maxf(0.,s*tread)+.146*lift*(t-.48)
	sole_height[i]=.082*lift

func parcel_center() -> Vector3:
	var at=Vector3(0,.098 if kind==4 else .132,-.506 if kind==4 else -.454)+Vector3(0,.067,.046)*study_weight
	# Ripple cradles the load against the bib to free the paddles.
	if kind==4:at=at.lerp(Vector3(0,.212,-.34),tucked)
	return at

func parcel_grip(i:int) -> Vector3:
	if kind==4:return parcel_center()+Vector3((2*i-1)*.25,.036,.14-.095*study_weight)
	return parcel_center()+Vector3((2*i-1)*.248,.028,.125-.095*study_weight)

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
	var clap=maxf(early*absf(sin(gesture*6.4)),cheer*absf(sin(clock*6.6))*(1.-carry))
	var drive=pace*(1.-jump)*(1.-seat)
	var phase=stride/TAU
	var stance=.328-.07*run_weight
	var recover=clampf((phase-stance)/(1.-stance),0.,1.)
	var sweep=phase/stance if phase<stance else .5+.5*cos(PI*recover)
	var clear=sin(PI*recover)
	var stroke=stride_length*stance
	var tread=sin(clock*8.)*act
	var adjust=late*(1.-smoothstep(2.05,2.38,gesture))
	if seal:
		var stretch=drive*(.5-.5*cos(stride-1.4))
		torso.position+=Vector3(.029*wave,-.116*drive+.046*stretch+.03*act*absf(sin(clock*5.))+.381*seat,-.051*wave)
		torso.scale=Vector3(1.+.083*(drive-stretch),1.-.118*drive+.11*stretch,1.+.055*drive)
		torso.rotation.x-=.61*drive+.115*wave+.115*seat
		torso.rotation.z+=.084*wave+sin(clock*9.)*.094*(act+cheer)
		head.rotation.x+=.445*drive+.09*wave+.058*sin(clock*6.)*act
		flipper_plant=drive if phase<=stance else 0.
	else:
		torso.position.x+=.052*tread-.024*body_shift
		torso.rotation.z-=.114*tread-.072*body_shift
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
			feet[i].position=Vector3(s*.078,.073+.399*seat+.025*maxf(0.,s*wave),.124+.123*drive+.046*wave)
			arm.position=Vector3(.265*s,.181,0)
			if drive>.001:
				arm.position+=Vector3(.018*s,-.119,-.121+.121*sweep)*drive
				var contact=Vector3((.397+.147*clear)*s,.042+.168*clear,-.278+stroke*(sweep-.5)+.039*s*turning)
				contact=_pin(i,contact,phase<=stance)
				sole_height[i]=.168*clear
				contact.y+=clampf(-slope.x*contact.x-slope.y*contact.z,-.077,.077)
				var v=torso.transform.affine_inverse()*contact-arm.position
				arm.quaternion=arm.quaternion.slerp(Quaternion(Vector3.DOWN,v.normalized()),drive)
				arm.scale.y=lerpf(1.,clampf(v.length()/.46,.70,1.30),drive)
			if i==1:
				arm.position+=Vector3(.096,.121,-.101)*late
				head.rotation.z-=.143*late
			if act>.01:
				dest=Vector3((.029+.266*(1-clap))*s,.249,-.261)
				if i==1: dest=dest.lerp(Vector3(.476,.765,-.203),late)
				weight=maxf(weight,act)
			if carry>.001:
				dest=parcel_grip(i)
				weight=carry*(1.-drive)
				arm.scale.y=lerpf(arm.scale.y,.968,weight)
		else:
			_boot(i,tread)
			arm.position=Vector3(.234*s,.237,0)
			arm.rotation.x+=.33*s*cos(stride)*pace
			if i==1:
				dest=kit.position.lerp(Vector3(.552,.447+.107*sin(clock*11.),-.121),late)
				weight=maxf(prop,late)
			else:
				arm.position+=Vector3(-.049,.156,-.105)*adjust
				dest=Vector3(-.273,.82,-.224)
				weight=adjust
			if carry>.001:
				dest=parcel_grip(i)
				weight=carry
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
	var watch=sin(clock*.88+kind)*.094
	scan=lerpf(scan,watch*(1.-travel)+.132*thinking-.11*attention,f)
	glance=lerpf(glance,.014*thinking-.008*attention+.007*attention_to_friend+.004*sin(clock*1.6),f)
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
			var flex=sin(stride-.57-.32*i)*travel*.088+.043*sin(clock*2.7+i)
			ears[i].rotation.z=-s*(.315+.098*travel+flex+.55*tilt-.16*surprise+.1*thinking)
			ears[i].rotation.x=.243*travel+.148*jump-.106*act+flex*(1.84 if i==0 else .86)
	nose.position=nose_base
	if kind==1: nose.position.y+=.009*sin(clock*19.)*maxf(smoothstep(.48,.95,sin(clock*2.)),act)
	if hat:
		if kind==0:
			hat.rotation.z=-.024*body_shift-.102*act*smoothstep(1.45,2.47,gesture)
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