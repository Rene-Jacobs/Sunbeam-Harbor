extends SceneTree
# Starting from the title walk to the western post hut, market porches, all
# picnic and shell activity positions. No teleports, no user data.
var g
var o
var count:=0
var ticks:=0
var passed:=true

func _initialize():
	run.call_deferred()

func wait(n=4):
	for i in n: await physics_frame

func walk(x,z):
	if not passed: return
	var p=g.player
	var target=Vector3(x,0,z)
	p.face(target)
	for i in 630:
		var delta=target-p.position
		delta.y=0.
		if delta.length()<.28:
			p.steer=Vector2.ZERO
			await wait(8)
			count+=1
			return
		var aim=delta.normalized().rotated(Vector3.UP,-p.yaw)
		p.steer=Vector2(aim.x,aim.z)
		ticks+=1
		await physics_frame
	p.steer=Vector2.ZERO
	print("FAIL ",p.position," toward ",target)
	passed=false

func near(id):
	if not passed: return
	if g.near_action()[0]!=id:
		print("FAIL ",g.player.position," toward ",id," got ",g.near_action())
		passed=false

func run():
	seed(38883)
	g=load("res://main.gd").new()
	g.testing_path=ProjectSettings.globalize_path("user://fixtures/world/outing-walk-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	g.muted=true
	root.add_child(g)
	preload("res://../tests/with_explorer.gd").select(g)
	await wait()
	g.action("start")
	await wait()
	o=g.outing
	await walk(o.MAIL.x,o.MAIL.z)
	near("outing_mail")
	g.action("use")
	for i in 3:
		g.d.outing.mail=i
		o._sync_mail()
		if i==2:
			await walk(-20,13.55)
		else:
			var lane=-6 if i==0 else 6
			await walk(lane,13.55)
			await walk(lane,23.5)
		await walk(o.DOORS[i].x,o.DOORS[i].z)
		near("outing_door"+str(i))
		if i<2:
			var lane=-6 if i==0 else 6
			await walk(lane,23.5)
			await walk(lane,13.55)
	g.action("use")
	await walk(-20,13.55)
	await walk(o.PICNIC.x,o.PICNIC.z)
	near("outing_picnic")
	g.action("use")
	for i in o.STOPS.picnic.size():
		var spot=o.STOPS.picnic[i]
		g.d.outing.picnic_spots=[i,(i+1)%9,(i+2)%9]
		o._sync_picnic()
		var mid=maxf(-17.72,spot.x)
		await walk(mid,13.65)
		await walk(spot.x,spot.z)
		near("outing_take_picnic")
		await walk(mid,13.65)
	await walk(o.BEACH.x,o.BEACH.z)
	near("outing_beach")
	g.action("use")
	for i in o.STOPS.beach.size():
		var spot=o.STOPS.beach[i]
		g.d.outing.beach_spots=[i,(i+1)%9,(i+2)%9]
		o._sync_beach()
		await walk(25.7,g.player.position.z if i>0 else 11.1)
		await walk(25.7,spot.z)
		await walk(spot.x,spot.z)
		near("outing_take_beach")
	if g.d.daily.count or g.d.practice>0:
		print("FAIL math event")
		passed=false
	print("Outing walk ","PASS " if passed else "FAIL ",count," waypoints, ",ticks," steps")
	quit(0 if passed else 1)
