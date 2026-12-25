extends "res://../tests/soak.gd"
## A separate reading endurance loop. Stage endpoints for repetition.
func run():
	seed(126)
	var start=Engine.get_physics_frames()
	for cycle in 10:
		await launch()
		g.muted=false
		g.d.settings.voice=true
		g.d.voice_volume=80
		g.action("pause")
		g.action("explorers")
		g.action("pick/"+["rudder","figby","bloomie","slyder","ripple"][cycle%5])
		g.action("gesture")
		check(not g.speech.busy(),"Silent selection")
		await wait(150)
		g.action("choose")
		g.action("close")
		g.session.enabled=true
		var t=g.reading
		t.r.level=1
		g.action("read_open")
		g.action("read_start0")
		await go(t.BASES[0]+Vector3.BACK)
		await use("read_place0")
		for _n in 3:
			g.action("read_read")
			await wait(5)
		await wait(80)
		g.action("read_explore")
		var answer=t.answer()
		var bad=(answer+1)%3
		await go(t.stops()[bad]+Vector3.BACK)
		await wait(35)
		await use("read_place"+str(bad))
		g.action("read_help")
		g.action("read_more")
		g.action("read_first")
		g.action("read_word")
		await wait(70)
		g.action("read_explore")
		await go(t.stops()[answer]+Vector3.BACK)
		await use("read_place"+str(answer))
		await wait(145)
		check(g.mode=="read_reward","Resolved delivery")
		g.action("read_hub")
		g.action("read_start4")
		g.action("read_read")
		await wait(110)
		g.action("read_kite0")
		await wait(90)
		g.action("read_exit")
		g.action("pause")
		g.action("parents")
		var panel=g.ui.parent_page
		panel._unlock()
		panel._command("tab/9")
		panel._command("literacy/3")
		check(g.session.export(g.record.directory)!="","Export")
		panel._command("back")
		g.action("close")
		await go(Vector3(0.,0.,15.))
		for n in 10200:
			g.player.steer=Vector2.UP.rotated(n*.043)
			if n%900==0:
				g.action("bag")
				g.action("close")
			await physics_frame
		g.player.steer=Vector2.ZERO
		g.save()
		check(t.r.done[0]==cycle+1 and t.r.done[4]==cycle+1,"Saved totals")
		check(not g.speech.missing and not g.speech.failures and not g.record.failed,"Playback and save")
		print("Loop ",cycle+1," elapsed ",(Engine.get_physics_frames()-start)/60.," memory ",OS.get_static_memory_usage()," speech ",g.speech.played)
	var seconds=(Engine.get_physics_frames()-start)/60.
	check(seconds>=1800.,"Duration")
	await launch()
	check(g.reading.r.done==[10,0,0,0,10],"Saved completions after reload")
	done("Reading endurance")
