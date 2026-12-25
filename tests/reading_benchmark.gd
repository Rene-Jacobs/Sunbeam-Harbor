extends SceneTree
## Use the same driver on both revisions for the shared scenes.
var g
var reading=false
var boundaries=0
var spoken=false
var last=-1
var fail=0
var R

func _initialize():run.call_deferred()

func measure(label:String,move:=false):
	for i in 40:await process_frame
	var sample=[]
	var start=Time.get_ticks_usec()
	var prev=start
	for i in 210:
		if move:g.player.steer=Vector2.UP.rotated(i*TAU/210)
		if label=="RapidTurns":g.player.steer=[Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN][(i/18)%4]
		if label=="Narration":
			if i==0:
				var request=Time.get_ticks_usec()
				g.action("read_read")
				print("Request to play ms ",(Time.get_ticks_usec()-request)*.001," output latency ms ",AudioServer.get_output_latency()*1000.)
			if g.speech.playing:spoken=true
			if g.reading.spoken_word>=0 and last!=g.reading.spoken_word:
				boundaries+=1
				last=g.reading.spoken_word
		await process_frame
		var now=Time.get_ticks_usec()
		sample.append((now-prev)*.001)
		prev=now
	g.player.steer=Vector2.ZERO
	sample.sort()
	var low_ms=(sample[207]+sample[208]+sample[209])/3.
	print("OUTLIERS ",label," max ",sample[-1]," stalls ",210-sample.bsearch(100.,false)," ",210-sample.bsearch(250.,false)," ",210-sample.bsearch(1000.,false))
	print("PACING ",label," median ",(sample[104]+sample[105])*.5," low ",1000./low_ms)
	print("TAIL ",label," ",sample[207]," peak bytes ",OS.get_static_memory_peak_usage()," slice ",g.speech.current.get("size",0))
	print("MEASURE ",label," %.2f fps %.2f ms p95 %d draws %d primitives %.2f MiB static %.2f MiB video"%[210.*1e6/(prev-start),sample[199],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.])

func io():
	var p=load("res://progress.gd")
	for action in ["Save","Load"]:
		var times=[]
		for i in 30:
			var start=Time.get_ticks_usec()
			if action=="Save":g.record.save()
			else:
				var test=p.new(g.record.directory,true)
				if not test.slot:fail+=1
			times.append((Time.get_ticks_usec()-start)*.001)
		times.sort()
		print("IO ",action," %.3f ms median %.3f ms p95"%[times[15],times[28]])

func run():
	var boot=Time.get_ticks_usec()
	g=load("res://main.gd").new()
	g.testing_path=ProjectSettings.globalize_path("user://fixtures/perf-%d/"%Time.get_ticks_usec())
	g.muted=true
	root.add_child(g)
	await process_frame
	print("First frame ms ",(Time.get_ticks_usec()-boot)*.001)
	reading="reading" in g
	print("Canvas ",root.size," cap ",Engine.max_fps," quality ",g.d.quality," new ",reading)
	g.action("start")
	g.first_steps=false
	g.player.position=Vector3(0,.05,15.)
	g.player.yaw=0
	g.player.pitch=.34
	g.show_mode("play")
	await measure("Square")
	g.player.position=Vector3(-2.,.05,10.)
	await measure("Walking",true)
	await measure("RapidTurns",true)
	g.player.position=g.outing.MAIL
	g.action("use")
	await measure("Carrying",true)
	if not g.outing.parcel.visible or g.player.model.carry<.95:fail+=1
	g.player.position=g.outing.DOORS[g.d.outing.mail]
	g.action("use")
	g.player.position=Vector3(-2.,.05,10.)
	g.action("bag")
	await measure("Bag")
	g.action("close")
	io()
	if reading:
		R=g.reading
		g.action("read_open")
		await measure("Storybook")
		R.r.level=5
		g.action("read_start3")
		R.job.id=19
		g.player.position=g.PIP+Vector3.BACK*1.6
		await process_frame
		g.action("use")
		await measure("Case")
		g.muted=false
		g.d.settings.voice=true
		await measure("Narration")
		print("Offline voice present ",not g.voice.is_empty()," speaking ",spoken," word updates ",boundaries)
		if not spoken or g.last_speech!=R.passage() or R.job.reads!=1:fail+=1
		g.action("read_go2")
		for i in 16:await process_frame
		print("Interrupted ",not g.speech.playing)
		if g.speech.playing:fail+=1
		g.muted=true
		g.player.position=R.O.DOORS[2]+Vector3.RIGHT*1.35
		await measure("Witness")
		g.action("use")
		await measure("Clue")
		g.action("read_go1")
		g.player.position=R.World.TOOLS[1]+Vector3.LEFT*1.22
		await measure("Tools")
		g.action("use")
		g.player.position=g.PIP+Vector3.BACK*1.6
		for i in 27:await process_frame
		g.action("use")
		if g.mode!="read_reward":fail+=1
		await measure("Reward")
		g.action("read_album")
		await measure("Collection")
		print("After adventure")
		io()
	g.action("read_exit")
	g.player.wear({"id":"ripple","colors":{}})
	await measure("Ripple",true)
	g.muted=false
	g.talk("Want a fresh glass bridge puzzle?\nYour lamp and stars are safe.\nMy boots are waterproof. I hope.")
	await measure("Conversation")
	g.show_mode("play")
	g.action("pause")
	g.action("parents")
	var panel=g.ui.parent_page
	panel._unlock()
	panel._command("tab/9")
	panel._command("literacy/3")
	await measure("Reporting")
	panel._command("back")
	g.show_mode("play")
	g.action("read_open")
	g.action("read_start4")
	await measure("Kites")
	g.action("read_exit")
	g.quiz.open("practice","addition")
	g.action("q_hear")
	await measure("MathAudio")
	g.action("q_exit")
	for n in 4:await measure("Roam"+str(n),true)
	# Timed separately from the rendered frames. Warm both loaded and
	# ordinary production poses and take the median of repeated batches.
	for kind in 6:
		var rig=preload("res://avatar.gd").new()
		rig.kind=kind
		root.add_child(rig)
		for load_object in [false,true]:
			rig.carrying=load_object
			var costs=[]
			for j in 11:
				var before=Time.get_ticks_usec()
				for i in 120:
					rig.position.z-=4.25/60.
					rig.pose(1./60.,4.25,false)
				costs.append((Time.get_ticks_usec()-before)/120.)
			costs.sort()
			print("POSE ",kind," ",load_object," ",costs[5])
		rig.free()
	print("Performance failures ",fail)
	quit(fail)
