extends "res://../tests/pad_driver.gd"
const Rig=preload("res://avatar.gd")
const Kit=preload("res://explorer_props.gd")
const STEP=1./60.

func run():
	await launch(302)
	for kind in 6:
		var a=Rig.new()
		a.kind=kind
		root.add_child(a)
		expressions(a)
		gestures(a)
		if kind<5: motion(a)
		a.free()
	g.action("start")
	player.position=g.outing.MAIL
	g.action("use")
	await wait(22)
	for id in Rig.Roster.IDS:
		g.action("pause")
		g.action("explorers")
		g.action("pick/"+id)
		g.action("choose")
		g.action("close")
		await wait(26)
		var a=player.model
		check(a.carry>.99 and g.outing.parcel.visible,"Holding "+id)
		var local=a.torso.to_local(g.outing.parcel.global_position)
		check(local.distance_to(a.parcel_center())<.025,"Parcel tracks chest")
		for i in 2:
			check(grip_gap(a,i,a.parcel_grip(i))<.055,"Parcel contact "+id)
	player.position=g.outing.DOORS[g.d.outing.mail]
	g.action("use")
	await wait(30)
	check(g.d.outing.mail<0 and player.model.carry==0.,"Delivery releases both flippers")
	done("Motion")

func grip_gap(a,i,point):
	return a.torso.to_local(a.grips[i].global_position).distance_to(point)

func expressions(a):
	var poses=[]
	for mood in Rig.Roster.EXPRESSIONS:
		a.expression=mood
		a.clock=.37
		for j in 30: a.pose(STEP,0.,false)
		check(a.mood==mood and a.nose.global_transform.is_finite(),"Expression "+mood)
		var sample=Vector4(a.open,a.tilt,a.focus,a.mouth.scale.x)
		for prior in poses: check(sample.distance_to(prior)>.061,"Distinct expression "+mood)
		poses.append(sample)
	a.expression=""
	var blink=false
	var awake=false
	for j in 480:
		a.pose(STEP,0.,false)
		if a.eyes[0].scale.y<.16: blink=true
		if blink and a.eyes[0].scale.y>.9: awake=true
	check(awake,"Blink and recover")

func gestures(a):
	a.signature()
	for j in 144:
		a.pose(STEP,0.,false)
		if j==54 and a.kind==5:
			check(a.kit.visible and grip_gap(a,1,a.kit.position)<.051,"Pip holds wrench")
			check(absf(a.feet[0].position.y-a.feet[1].position.y)>.002,"Pip shifts weight")
	if a.kind in [1,2,3]:
		for i in 2:
			var gap=grip_gap(a,i,Kit.hold(a,i))
			check(gap<.054,"Kit %d contact %.3f"%[a.kind,gap])
	a.react("use",.5)
	for j in 14: a.pose(STEP,0.,false)
	check(not a.kit.visible and a.reach>.88 and a.gesture<0,"Interrupt and stow")
	a.react("",0.)
	for j in 35: a.pose(STEP,0.,false)
	check(a.reach<.01,"Release")

func motion(a):
	var low=10.
	var high=-10.
	var planted=0
	var peak=0.
	a.signature()
	for j in 33: a.pose(STEP,0.,false)
	for j in 144:
		a.turning=sin(j*.067)
		a.pose(STEP,4.25,false)
		check(a.torso.global_transform.is_finite(),"Finite turn")
		if j<30: continue
		if a.kind==4:
			var tip=a.arms[0].to_global(Vector3.DOWN*.46)
			low=minf(low,tip.y)
			high=maxf(high,tip.y)
			if a.flipper_plant>.95 and absf(tip.y-.035)<.047: planted+=1
			peak=maxf(peak,absf(a.torso.rotation.x))
		else:
			for foot in a.feet:
				if absf(foot.global_position.y-.092)<.009: planted+=1
	if a.kind==4:
		print("Seal tips %.3f .. %.3f, planted %d, pitch %.3f"%[low,high,planted,peak])
		check(planted>16 and low>-.02 and high>.15 and peak>.65,"Brace, push, recover")
	else: check(planted>70,"Ground contact")
	for j in 30: a.pose(STEP,0.,false)
	check(a.travel<.01 and absf(a.torso.rotation.x)<.02 and absf(a.torso.scale.y-1.)<.01,"Stop upright")
	for j in 24: a.pose(STEP,4.25,true)
	check(a.jump==1.,"Take off")
	for j in 36: a.pose(STEP,0.,false)
	check(a.jump==0. and a.land==0.,"Recover landing")
