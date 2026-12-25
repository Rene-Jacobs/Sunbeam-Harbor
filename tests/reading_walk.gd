extends "res://../tests/outing_routes.gd"
## Walk the real collision map. Stage only the job id and step so all three
## valid stops, including distractors, can be approached in one continuous run.
var t
var targets=0

func approach(point:Vector3,action:String):
	if not passed:return
	var p=g.player
	p.face(point)
	for i in 600:
		var v=(point-p.position).slide(Vector3.UP)
		if v.length()<1.17:
			p.steer=Vector2.ZERO
			await wait(12)
			near(action)
			targets+=1
			return
		var local=v.normalized().rotated(Vector3.UP,-p.yaw)
		p.steer=Vector2(local.x,local.z)
		ticks+=1
		await physics_frame
	p.steer=Vector2.ZERO
	print("FAIL stop ",action," at ",p.position," toward ",point)
	passed=false

func activity(k:int,step:int):
	g.route="read"
	t.R.start(t.r,k)
	t.job.id=0
	t.job.step=step
	t.sync()
	g.show_mode("play")
	await wait(5)

func site(i:int):
	await approach(t.stops()[i],"read_place"+str(i))

func run():
	seed(337)
	g=load("res://main.gd").new()
	g.testing_path=ProjectSettings.globalize_path("user://fixtures/reading-walk-%d/"%Time.get_ticks_usec())
	g.muted=true
	root.add_child(g)
	await wait()
	g.action("start")
	t=g.reading
	await wait()
	for i in 4:
		var b=t.World.BOARDS[i]
		var lane=3.8 if i==1 else b.x
		await walk(lane,13.55)
		if i==1:await walk(lane,8)
		await approach(b,"read_board"+str(i))
		if i==1:await walk(lane,8)
		await walk(lane,13.55)
	await activity(0,0)
	await site(0)
	await activity(0,1)
	for i in 3:
		var lane=[-6.,6.,-20.][i]
		await walk(lane,13.55)
		if i!=2:await walk(lane,23.5)
		await site(i)
		if i!=2:await walk(lane,23.5)
		await walk(lane,13.55)
	await activity(1,0)
	await site(0)
	await activity(1,1)
	for i in 3:
		var lane=maxf(-17.72,t.World.FOOD[i].x)
		await walk(lane,13.65)
		await site(i)
		await walk(lane,13.65)
	await activity(3,0)
	await site(0)
	await activity(3,2)
	for i in 3:
		var lane=t.World.TOOLS[i].x
		await walk(lane,13.55)
		await site(i)
		await walk(lane,13.55)
	await activity(2,0)
	await site(0)
	await activity(2,1)
	await walk(25.7,11.1)
	for i in 3:
		var z=t.World.BEACH[i].z
		await walk(25.7,z)
		await site(i)
		await walk(25.7,z)
	print("Walked ",targets," story targets via ",count," waypoints in ",ticks," steps, pass ",passed)
	quit(int(not passed or targets!=20))
