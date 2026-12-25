extends SceneTree
## Isolated rigs and a real capsule against a wall. No story or save manager.
const Rig=preload("res://avatar.gd")
var failed=0
var checks=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		if failed<12:print("FAIL ",label)
		failed+=1

func _initialize():run.call_deferred()

func point(a,i):
	return a.arms[i].to_global(Vector3.DOWN*.46) if a.kind==4 else a.feet[i].global_position

func cycle(k,speed,fps,loaded):
	var rig=Rig.new()
	rig.kind=k
	root.add_child(rig)
	var dt=1./fps
	var prev=[Vector3.ZERO,Vector3.ZERO]
	var contact=[false,false]
	var slip=0.
	var steps=0
	var lift=0.
	var bend=0.
	var depth=10.
	var swing=0.
	var opposed=0
	var forward=0
	rig.carrying=loaded
	for j in 3*fps:
		rig.position.z-=speed*dt
		rig.pose(dt,speed,false)
		if j<fps:continue
		if k<4:
			bend=minf(bend,rig.knees[0].rotation.x)
			check(rig.knees[0].rotation.x<=0. and rig.knees[1].rotation.x<=0.,"Knee direction")
			if (rig.feet[0].global_position.z-rig.feet[1].global_position.z)*(rig.arms[0].rotation.x-rig.arms[1].rotation.x)>0.:opposed+=1
		for i in 2:
			var p=point(rig,i)
			var height=p.y-(.042 if k==4 else (.091 if k==5 else .098))
			lift=maxf(lift,height)
			depth=minf(depth,height)
			var on_ground=absf(height)<.002
			if contact[i] and on_ground:
				steps+=1
				slip+=p.distance_to(prev[i])
			if height>.05 and p.z<prev[i].z-.004:forward+=1
			contact[i]=on_ground
			prev[i]=p
			check(p.x*(2*i-1)>.05,"Do not cross")
			if k<4:
				swing=maxf(swing,absf(p.z-rig.position.z))
				var toe=rig.feet[i].to_global(Vector3(0,-.091,-.211))
				var heel=rig.feet[i].to_global(Vector3(0,-.091,.128))
				check(minf(toe.y,heel.y)>=-.001,"Sole clearance")
	var label="%d / %.2f / %d / %s"%[k,speed,fps,loaded]
	check(steps>=fps/3,"Sustained contact "+label)
	check(slip/maxi(1,steps)<.005,"Planted displacement "+label)
	check(depth>-.006 and lift>(.14 if k==4 else .07),"Ground and lift "+label)
	check(forward>fps/2,"Recovery toward -Z "+label)
	if k<4:
		check(bend<-.85 and swing>.1,"Flex and reach "+label)
		if not loaded:check(opposed>fps,"Opposed arm swing "+label)
	if k==4:check(rig.hips.is_empty() and rig.torso.rotation.x<-.42,"Flipper propulsion "+label)
	if loaded:check(rig.carry>.99,"Sustained grip")
	var end=rig.stride
	var length=rig.stride_length
	var head_y=rig.head.position.y
	check(absf(head_y-rig.neck_height)<.04,"Neck stays attached")
	for j in fps:rig.pose(dt,0.,false)
	check(rig.stride==end and rig.pace<.001 and rig.travel<.001,"No idle stepping")
	check(absf(rig.feet[0].position.y-rig.feet[1].position.y)<.003,"Settle")
	rig.free()
	return [end,length]

func wall():
	for y in [0,1]:
		var box=StaticBody3D.new()
		var col=CollisionShape3D.new()
		col.shape=BoxShape3D.new()
		col.shape.size=Vector3(20,.2,20) if y==0 else Vector3(20,2,.25)
		box.add_child(col)
		box.position=Vector3(0,-.1,0) if y==0 else Vector3(0,1,0)
		root.add_child(box)
	var player=preload("res://explorer.gd").new()
	root.add_child(player)
	for id in Rig.Roster.IDS:
		player.wear({"id":id,"colors":{}})
		player.position=Vector3(0,.01,2)
		player.velocity=Vector3.ZERO
		player.yaw=0
		player.steer=Vector2.UP
		var phase=0.
		for i in 96:
			await physics_frame
			player.walk(1./60.)
			if i==60:phase=player.model.stride
		check(player.position.z<.55 and player.position.z>.45 and absf(player.model.stride-phase)<.001 and player.model.pace<.01,"Blocked "+id)
		for v in [Vector2.RIGHT,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
			player.steer=v
			for j in 17:
				await physics_frame
				var old=player.model.rotation.y
				player.walk(1./60.)
				check(absf(angle_difference(old,player.model.rotation.y))<.25,"Bounded turn")
				check(player.model.head.global_transform.is_finite(),"Stable head")
		check(Vector3.FORWARD.rotated(Vector3.UP,player.model.rotation.y).dot(Vector3.BACK)>.97,"Facing after turn")

func run():
	for k in 6:
		var walk=cycle(k,4.25,60,false)
		for fps in [30,120]:
			var sample=cycle(k,4.25,fps,false)
			check(absf(angle_difference(walk[0],sample[0]))<.002,"Distance phase at "+str(fps))
		var slow=cycle(k,1.5,60,false)
		var fast=cycle(k,7.25,60,false)
		check(slow[1]<walk[1] and walk[1]<fast[1],"Stride scaling")
		var carry=cycle(k,4.25,60,true)
		check(absf(angle_difference(walk[0],carry[0]))<.001,"Carry preserves phase")
	await wall()
	print("Gait ",checks," checks, ",failed," failures")
	quit(int(failed>0))
