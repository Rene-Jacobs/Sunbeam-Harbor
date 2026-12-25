extends SceneTree
var g
var failures=0
var checks=0
func _initialize():run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		failures+=1

func wait(n:int):
	for i in n:await process_frame

func run():
	g=load("res://main.gd").new()
	g.testing_path=ProjectSettings.globalize_path("user://fixtures/voices-%d/"%Time.get_ticks_usec())
	root.add_child(g)
	var s=g.speech
	var t=g.reading
	g.d.settings.voice=true
	g.d.voice_volume=80
	check(not g.session.enabled,"no default logging")
	g.session.enabled=true
	var roles={}
	for key in s.index:
		var rec=s.index[key]
		roles[rec.role]=true
		s.bank.seek(int(rec.offset))
		var stream=AudioStreamOggVorbis.load_from_buffer(s.bank.get_buffer(int(rec.size)))
		check(stream and absf(stream.get_length()-rec.seconds)<.03,key)
	check(roles.keys()==["Narrator"],"one narrator")
	g.action("start")
	await wait(10)
	g.action("read_open")
	g.action("read_start0")
	g.player.position=t.BASES[0]+Vector3.BACK
	await wait(25)
	g.action("use")
	check(g.mode=="read_note" and s.played==0,"silent arrival")
	t.job.id=21
	t.screen("note")
	await wait(12)
	g.action("read_read")
	await wait(44)
	check(t.spoken_word>=0 and s.playing,"word active")
	g.action("read_hold")
	var pos=s.get_playback_position()
	var idx=t.spoken_word
	await wait(25)
	check(s.stream_paused and absf(s.get_playback_position()-pos)<.04 and t.spoken_word==idx,"hold")
	g.action("read_hold")
	# The audio mixer advances in real time, independently of render FPS.
	var deadline=Time.get_ticks_msec()+1500
	while t.spoken_word<=idx and Time.get_ticks_msec()<deadline:
		await process_frame
	check(s.playing and not s.stream_paused and t.spoken_word>idx and s.get_playback_position()>pos,"resume")
	g.action("read_stop")
	await wait(12)
	check(not s.busy() and t.spoken_word<0,"stop")
	g.action("read_more")
	g.action("read_first")
	g.action("read_forward")
	g.action("read_word")
	await wait(9)
	check(g.last_speech==t.parts()[1].trim_suffix(".") and s.playing,"single word")
	g.action("read_stop")
	await wait(8)
	t.word=t.parts().size()-1
	var bounds=t.sentence_bounds()
	g.action("read_sentence")
	await wait(15)
	check(bounds.x>0 and s.word_index>=bounds.x-1,"sentence start")
	g.action("read_exit")
	await create_timer(.50).timeout
	print("Restore at 500ms ",g.sound.duck," busy ",s.busy())
	check(not s.busy() and absf(g.sound.duck-1.)<.12,"screen cancellation and duck recovery")
	g.action("read_open")
	t.r.aloud=false
	var prior=t.job.reads
	g.action("read_read")
	check(not s.busy() and t.job.reads==prior,"audio permission")
	for i in 4:g.action("read_help")
	check(t.heading==t.answer() and g.mode=="play" and t.job.tries==0,"guided travel")
	var d=t.R.summary(t.r)
	check(d.recent_nav==1 and d.recent_word==1 and d.recent_read==2 and d.hints==3,"counts")
	var old=t.r.duplicate(true)
	var path=g.session.export(g.record.directory)
	check(path!="" and t.r==old,"separate export")
	var file=FileAccess.get_file_as_string(path.get_basename()+".json")
	check(not "Users" in file and not "user:" in file and not "player" in file,"anonymous")
	for i in 5:
		g.say("What is 8 plus 5?",true)
		await wait(4)
	g.speech.cancel()
	await wait(10)
	check(not s.busy() and s.failures==0 and s.missing==0 and g.session.counts.narration_repeat>=4,"interruptions")
	g.d.settings.voice=false
	g.say("Sun",true)
	check(not s.busy(),"master switch")
	g.d.settings.voice=true
	t.r.slow=true
	t.r.aloud=true
	t.r.highlight=false
	g.action("read_open")
	g.action("read_read")
	await wait(20)
	check(s.current.get("speed",0)==.82 and t.spoken_word<0 and g.sound.duck<.6,"native slower passage without highlight")
	check(absf(db_to_linear(s.volume_db)-.8)<.01,"narration gain")
	g.action("read_replay")
	await wait(17)
	check(s.playing and s.get_playback_position()<.6,"restart")
	g.action("read_exit")
	await wait(15)
	g.quiz.open("practice","addition")
	check(not s.busy(),"silent question")
	var question=g.quiz.q
	g.action("q_hear")
	await wait(9)
	check(g.last_speech==question.spoken and s.playing and not question.help and not question.attempts and g.session.counts.math_narration==1,"math audio is separate")
	g.action("voice_hold")
	check(s.stream_paused,"math pause")
	g.action("voice_hold")
	g.action("voice_stop")
	await wait(15)
	check(not s.busy(),"math stop")
	# A two-digit number spans two acoustic tokens. The glyph follows the
	# whole number, then crosses to the operator and final operand.
	t.r.highlight=true
	question.text="What number is missing?"
	question.math="24 + 7 = ?"
	question.spoken="What is 24 plus 7?"
	g.ui.render(g)
	g.action("q_hear")
	var seen=[]
	deadline=Time.get_ticks_msec()+6200
	while s.busy() and Time.get_ticks_msec()<deadline:
		await process_frame
		if g.quiz.marker.visible and not seen.has(g.quiz.marked):seen.append(g.quiz.marked)
	await wait(3)
	check(seen==[0,1,2] and not g.quiz.marker.visible,"Joined math highlights and clears "+str(seen))
	check(g.quiz.equation_map({"text":question.text,"math":"? = 8 + 4"})==[-1,-1,2,3,4],"Reversed result mapping")
	check(g.quiz.equation_map({"text":question.text,"math":"? - 3 = 5"})==[0,0,1,2,3,4],"Unknown operand mapping")
	var source=s.bank
	s.bank=null
	g.say("Sun",true)
	check(s.failures==1 and not s.busy() and g.notice.begins_with("Audio unavailable"),"missing bank")
	s.bank=source
	print("Audio checks ",checks," failures ",failures," highlight ",idx," sentence ",bounds)
	g.queue_free()
	await wait(8)
	quit(int(failures>0))
