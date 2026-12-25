extends "res://../tests/soak.gd"
## Real elapsed time, no fixed frame rate. Drive only disposable profiles.
var before:=0
var start_clock:=0
var times=PackedFloat64Array()
var last_peak=0
var slice_max:=0.0
func _process(_dt):
	var now=Time.get_ticks_usec()
	if before>0:
		var ms=(now-before)*.001
		times.append(ms)
		slice_max=maxf(slice_max,ms)
		if ms>100.:
			print("HITCH ",(now-start_clock)*.000001," ",ms," ",g.mode if is_instance_valid(g) else "reload")
	before=now
	last_peak=maxi(last_peak,OS.get_static_memory_usage())
	return false

func run():
	seed(126)
	start_clock=Time.get_ticks_usec()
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
		if cycle==0:g.d.coins+=g.Economy.ADOPT # Fund adoption in this synthetic fixture.
		await go(g.pets.CORNER)
		if cycle==0:
			await use("pets_meet")
			for op in ["pets_pick_bunny","pets_adopt","pets_name_2","pets_confirm"]:g.action(op)
		g.action("pets_open")
		g.action("pets_pet" if cycle%2 else "pets_toss")
		await wait(120)
		g.action("pets_exit")
		check(g.d.pets.kind=="bunny","Pet")
		g.quiz.open("practice","addition")
		g.action("q_hear")
		await wait(140)
		g.quiz.text=str(g.quiz.q.answer)
		g.quiz.pick=g.quiz.q.answer
		g.quiz.submit()
		g.quiz.exit()
		check(g.mode=="play","Return after math")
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
		var n=0
		while Time.get_ticks_usec()-start_clock<181000000*(cycle+1):
			n+=1
			g.player.steer=Vector2.UP.rotated(n*.043)
			if n%900==0:
				g.action("bag")
				await wait(18)
				g.action("close")
			await physics_frame
		g.player.steer=Vector2.ZERO
		g.save()
		check(t.r.done[0]==cycle+1 and t.r.done[4]==cycle+1,"Saved totals")
		check(not g.speech.missing and not g.speech.failures and not g.record.failed,"Playback and save")
		print("Loop ",cycle+1," elapsed ",(Time.get_ticks_usec()-start_clock)*.000001," memory ",OS.get_static_memory_usage()," speech ",g.speech.played," frames ",times.size()," max ",slice_max," pet ",g.d.pets.kind," math ",g.d.daily.count)
		slice_max=0.
	var seconds=(Time.get_ticks_usec()-start_clock)*.000001
	check(seconds>=1800.,"Duration")
	await launch()
	check(g.reading.r.done==[10,0,0,0,10],"Saved completions after reload")
	var count=times.size()
	times.sort()
	print("REAL ",seconds," frames ",count," fps ",count/seconds," peak ",last_peak," p50 ",times[count/2]," p95 ",times[int(count*.95)]," p99 ",times[int(count*.99)]," max ",times[-1])
	for threshold in [100.,250.,1000.]:print("STALL ",threshold," ",count-times.bsearch(threshold,false))
	for portion in [.01,.001]:
		var slow=0.
		var num=ceili(portion*count)
		for index in num:slow+=times[-1-index]
		print("LOW ",portion," ",num*1000./slow)
	done("Real time endurance")
