extends "res://../tests/reading_walk.gd"
## No teleports, chosen card IDs, score injection or answer selection panels.
func meet(i:int):
	await site(i)
	await wait(20)
	if not passed:return
	g.action("use")
	await wait(21)

func door(i:int):
	var lane=[-6.,6.,-20.][i]
	await walk(lane,13.55)
	if i!=2:await walk(lane,23.5)
	await meet(i)
	if not passed:return
	if g.mode=="read_note":g.action("read_explore")
	elif g.mode=="read_reward":g.action("read_exit")
	if i!=2:await walk(lane,23.5)
	await walk(lane,13.55)

func run():
	seed(727)
	g=load("res://main.gd").new()
	g.testing_path=ProjectSettings.globalize_path("user://fixtures/walkthrough-%d/"%Time.get_ticks_usec())
	g.muted=true
	root.add_child(g)
	await wait()
	g.action("start")
	t=g.reading
	g.session.enabled=true
	for k in [0,1,3,2]:
		if not passed:break
		g.action("read_open")
		g.action("read_start"+str(k))
		await walk(t.BASES[k].x,13.55)
		await meet(0)
		if g.mode!="read_note" or t.heading!=-1:
			passed=false
			break
		g.action("read_explore")
		await walk(t.BASES[k].x,13.55)
		if k==0:
			await door((t.answer()+1)%3)
			if t.job.tries!=1:passed=false
		if k in [0,3]:await door(t.answer())
		if not passed:break
		if k in [1,3]:
			var i=t.answer()
			var lane=maxf(-17.72,t.stops()[i].x)
			await walk(lane,13.55)
			await meet(i)
			await walk(lane,13.55)
			await walk(t.BASES[k].x,13.55)
			await meet(0)
		if k==2:
			await walk(25.7,11.1)
			for step in 2:
				var i=t.answer()
				var z=t.World.BEACH[i].z
				await walk(25.7,z)
				await meet(i)
				if step==0:g.action("read_explore")
				if step==0:await walk(25.7,z)
		if k!=0:g.action("read_exit")
		if t.r.done[k]!=1:passed=false
		print("Route ",k," done ",t.r.done,"  ",g.mode,"  ",g.player.position)
	var s=t.R.summary(t.r)
	passed=passed and s.misses==1 and s.retries==1 and s.solo_correct==5 and g.d.coins==40
	print("Physical adventures targets ",targets," steps ",ticks," pass ",passed," ",s)
	quit(int(not passed))
