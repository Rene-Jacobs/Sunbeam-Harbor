extends "res://../tests/reading_controls.gd"
## Interact through the viewport, with a controlled long passage and a fresh save.
func run():
	await launch(922)
	t=g.reading
	await tap(JOY_BUTTON_A)
	g.muted=false
	g.d.settings.voice=true
	g.d.voice_volume=80
	var s=g.speech
	check(not g.session.enabled,"Default privacy")
	g.session.enabled=true
	for route_id in 5:
		for id in C.count(route_id):
			var c=C.card(route_id,id)
			for part in (2 if c.next>=0 else 1):
				var owner=C.speaker(route_id,c,part)
				var keys=s.resolve(C.passage(route_id,c,part))
				check(keys.size()==1 and s.index[keys[0]].role=="Narrator" and owner==("Narrator" if part and route_id in [2,3] else c.owner),"Single recording and written attribution")
				if route_id==3:check(owner==("Pip" if part==0 else "Narrator"),"Case ownership")
	for role in g.dialogue.LINES:
		for event in g.dialogue.LINES[role]:
			var first=g.dialogue.pick(role,event)
			check(first!=g.dialogue.pick(role,event),"Variation "+role)
			for words in g.dialogue.LINES[role][event]:
				check(s.resolve(words).size()==1,"Recorded cue")
	check(s.resolve("An unknown missing phrase").is_empty(),"No fallback")
	g.talk("HIC! The lighthouse sneezed out two gears!\nOne flew to the cottage. One hit the slide.\nNow my slide QUACKS!")
	await wait(39)
	check(not s.played and g.pip.emphasis>.5 and g.response!="" and not g.responding,"Silent written turn")
	await key(KEY_R)
	check(g.responding and g.response!="" and not s.played,"Review explorer reply")
	await key(KEY_H)
	check(s.busy() and g.last_speech==g.response,"Read the reply")
	await key(KEY_R)
	await wait(18)
	check(not s.busy() and not g.responding and g.line.begins_with("HIC!"),"Return to Pip interrupts reply")
	await wait(151)
	check(g.pip.emphasis==0. and not s.busy(),"Gesture settles")
	g.action("close")
	g.action("read_open")
	t.r.level=5
	g.action("read_start3")
	t.job.id=19
	t.job.step=1
	t.screen("note")
	await wait(8)
	graph()
	check("read_choices" not in g.pad.ids() and "read_go0" not in g.pad.ids(),"Quiet default")
	g.action("read_read")
	await wait(24)
	check(s.role=="Narrator" and t.owner()=="Pip","Pip credited on mystery")
	var pos=t.book.body.get_global_rect().position+Vector2(53,14)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=pos
		e.button_index=1
		e.pressed=down
		root.push_input(e,true)
		await wait(5)
	await wait(7)
	check(t.channel=="word" and s.role=="Narrator" and t.job.tries==0,"Direct word")
	var old=t.word
	await key(KEY_BRACKETRIGHT)
	check(t.word==old+1,"Keyboard word")
	await tap(JOY_BUTTON_LEFT_SHOULDER)
	check(t.word==old,"Controller word")
	g.action("read_sentence")
	await wait(12)
	check(s.role=="Narrator" and t.job.reads==5,"Sentence resumes speaker")
	var end=t.sentence_bounds().y
	check(s.until>s.current.starts[end-1] and s.until<s.current.starts[end],"Sentence stops before next word")
	g.action("read_stop")
	g.action("read_more")
	await wait(9)
	graph()
	g.action("read_map")
	await wait(9)
	graph()
	check("read_choices" in g.pad.ids(),"Optional route assistance")
	g.action("read_exit")
	await wait(15)
	check(not s.busy(),"Leave mid case")
	var d=g.dialogue
	d.clock=150.
	check(not d.cue(g,"Rudder","coast",true),"Suppress objective interruption")
	g.guide("free")
	s.cancel()
	await wait(15)
	g.first_steps=false
	check(d.cue(g,"Rudder","coast",true),"Ambient observation")
	check(not d.cue(g,"Bloomie","square",true),"No overlap")
	s.cancel()
	await wait(12)
	check(not d.cue(g,"Bloomie","square",true),"Global cooldown")
	d.clock+=116.
	check(not d.cue(g,"Rudder","coast",true),"Event cooldown")
	t.r.chatter=false
	g.notice_time=0
	check(d.cue(g,"Bloomie","square",true) and R.valid(t.r) and not s.busy(),"Legacy preference cannot enable playback")
	check(g.caption_role=="Bloomie" and g.notice.begins_with("Bloomie") and g.player.model.gesture_time>=0,"Attributed silent gesture")
	check(g.ui.toast.get_global_rect().end.x<=1280 and g.ui.toast.get_global_rect().end.y<=720,"Comment in bounds")
	g.say("What number is missing?",true)
	check(s.busy(),"Narration survives")
	var session=g.session
	var counts=preload("res://reading_report.gd").new()
	check(counts.amount(1,"attempt")=="1 attempt" and counts.amount(2,"hint")=="2 hints","Report grammar")
	check(session.phrase(1,"activity")=="1 activity" and session.phrase(2,"activity")=="2 activities","Playtest grammar")
	check(counts.amount(1,"retry","retries")=="1 retry" and counts.amount(0,"retry","retries")=="0 retries","Irregular plurals")
	session.begin(3,true)
	for i in 3:
		session.decision(3,19,1)
		session.event("miss")
		session.event("reopen")
		session.event("hint")
	session.tick(91.,true)
	session.begin(4,false)
	session.finish(4)
	check(session.counts.unique_challenge==1 and session.counts.decision==3 and session.counts.switch==1,"Session counters")
	var path=session.export(g.record.directory)
	var data=JSON.parse_string(FileAccess.get_file_as_string(path.get_basename()+".json"))
	check(data.activities.has(C.TITLES[3]) and data.activities.has("Word Kites") and data.counts.has("three_misses"),"Readable report")
	check(not "Route 0" in FileAccess.get_file_as_string(path),"No internal routes")
	check(session.discard() and not FileAccess.file_exists(path) and not FileAccess.file_exists(path.get_basename()+".json"),"Delete own report pair")
	check(not s.missing and not s.failures,"Supported speech")
	var copy=load("res://progress.gd").new(g.record.directory,true)
	var saved=copy.data.reading
	check(C.speaker(3,C.card(3,saved.jobs[3].id),0)=="Pip","Owner from restored case")
	var csv=R.export_csv(t.r,g.record.directory)
	var file=FileAccess.open(csv,FileAccess.READ)
	var header=file.get_csv_line()
	check(header.has("recent_unique_challenges") and header.has("lifetime_attempts"),"CSV header")
	for e in t.r.events:
		var row=file.get_csv_line()
		check(row.size()==header.size() and row[1]==C.TITLES[e[1]],"Readable CSV")
	check(not s.request("No matching character recording"),"Missing recording")
	check(s.missing==1 and session.counts.missing_audio==1,"Missing counter")
	# The failed replacement must finish fading the interrupted line. Give the
	# audio mixer time to release its playback even under fixed-frame testing.
	await wait(12)
	check(not s.busy() and not s.fading and not s.current,"Missing line leaves the channel idle")
	var deadline=Time.get_ticks_msec()+150
	while Time.get_ticks_msec()<deadline:
		await process_frame
	done("Dialogue")
