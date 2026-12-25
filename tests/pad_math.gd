extends "res://../tests/pad_driver.gd"
## Run from an empty private profile at --fixed-fps 60. All optional missions
## and examples use D-pad and face buttons. Read answers only in the driver.
var seen_sizes={}
var visited={}
var nav_seen={}
var solved:=0

func navigation(label:String):
	# Check every currently visible action can be reached. This supplements
	# the physical button presses that follow and does not change selection.
	if label in nav_seen: return
	nav_seen[label]=true
	var seen={}
	var initial:String=g.pad.focus_id()
	var visible:Array=g.pad.ids()
	check(initial in visible,label+" first selection is visible")
	var todo=[initial]
	seen[initial]=true
	while not todo.is_empty():
		var here:String=todo.pop_front()
		for direction in NAV.values():
			var next:String=g.pad.neighbor(here,direction)
			if next.is_empty(): continue
			check(next in visible,label+" D-pad neighbor visible "+next)
			if next in seen: continue
			seen[next]=true
			todo.append(next)
	for id in visible:
		check(id in seen,label+" D-pad access to "+id+" from "+initial)

func board():
	if g.mode=="play": await tap(JOY_BUTTON_DPAD_UP)
	check(g.mode=="missions","Open Math via D-pad")
	navigation("Mission board")

func mission(skill:String):
	await board()
	await choose("q_choose_"+skill)
	check(g.mode=="activity" and g.quiz.q.skill==skill and not g.quiz.finished,"Open "+skill)
	check(g.quiz.pick==-1 and g.quiz.text.is_empty() and g.quiz.q.attempts==0,"No answer preselected")
	check(g.quiz.tier==0 and g.quiz.q.help==0 and not g.speech.busy() and not g.quiz.q.spoken.is_empty(),"Unassisted question "+skill)
	visited[skill]=true

func number_entry():
	var quiz=g.quiz
	var q=quiz.q
	var initial_events=g.record.learn.events().size()
	var old_pos=player.position
	var old_view=player.cam.global_transform
	axis(JOY_AXIS_RIGHT_X,.84)
	axis(JOY_AXIS_RIGHT_Y,.77)
	await wait(22)
	axis(JOY_AXIS_RIGHT_X,0.)
	axis(JOY_AXIS_RIGHT_Y,0.)
	check(player.cam.global_transform.is_equal_approx(old_view) and player.position==old_pos,"No camera or character drift during math")
	await tap(JOY_BUTTON_START,22)
	check(not quiz.finished and not q.attempts and g.d.daily.count==0,"No empty submission")
	navigation("Keypad")
	await focus("q_digit1")
	stick(Vector2.RIGHT)
	await wait(11)
	check(g.pad.focus_id()=="q_digit2" and quiz.text=="","One analog step with no confirmation")
	stick(Vector2.ZERO)
	await wait(6)
	axis(JOY_AXIS_TRIGGER_RIGHT,1.)
	await wait(15)
	axis(JOY_AXIS_TRIGGER_RIGHT,.82)
	await wait(7)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	check(quiz.text=="1","Held trigger increments once")
	axis(JOY_AXIS_TRIGGER_LEFT,.92)
	await wait(4)
	axis(JOY_AXIS_TRIGGER_LEFT,0.)
	check(quiz.text=="0","Trigger decrement")
	await tap(JOY_BUTTON_X)
	for n in 10:
		await choose("q_digit"+str(n))
		check(quiz.text==str(n),"Type digit "+str(n))
		await tap(JOY_BUTTON_X)
		check(quiz.text=="","X removes only that digit")
	await choose("q_digit4")
	await choose("q_digit9")
	await choose("q_digitErase")
	check(quiz.text=="4","On-screen erase")
	await choose("q_digitClear")
	check(quiz.text=="","Clear digits")
	await choose("q_increase")
	await choose("q_increase")
	await choose("q_decrease")
	check(quiz.text=="1","Quantity adjustment")
	await tap(JOY_BUTTON_Y)
	check(g.last_speech==q.spoken and quiz.text=="1","Repeat retains an edited answer")
	await tap(JOY_BUTTON_X)
	check(g.record.learn.events().size()==initial_events and not q.attempts,"Keypad navigation adds no attempts")

func aids(demo:bool):
	var quiz=g.quiz
	var q=quiz.q
	var before=g.d.daily.count
	await tap(JOY_BUTTON_RIGHT_SHOULDER,18)
	check(quiz.tier==1 and not q.attempts and not g.speech.busy() and not q.hint.is_empty(),"One hint per held bumper")
	navigation("Hint")
	await choose("q_read_hint")
	check(g.last_speech==q.hint,"Listen to hint")
	if demo: await choose("q_tools")
	else: await tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(quiz.tier==2 and quiz.tally==0,"Open counting tools")
	navigation("Counting aids")
	await choose("q_tool_Frames")
	await choose("q_n1")
	check(quiz.tool=="Frames" and quiz.tally==1,"Ten-frame counter")
	if demo: await choose("q_tool_Tens")
	else: await tap(JOY_BUTTON_RIGHT_SHOULDER)
	await choose("q_n10")
	check(quiz.tool=="Tens" and quiz.tally==11,"Base-ten blocks")
	if demo: await choose("q_tool_Line")
	else: await tap(JOY_BUTTON_RIGHT_SHOULDER)
	await choose("q_n-1")
	check(quiz.tool=="Line" and quiz.tally==10,"Number line")
	await choose("q_n-10")
	check(quiz.tally==0 and q.attempts==0 and g.d.daily.count==before,"Move counters without a submission")
	if demo:
		await choose("q_demo",18)
		check(quiz.tier==3 and g.d.daily.count==before,"Demonstration by explicit request")
		navigation("Demo")
		await choose("q_hear")
		check(g.last_speech==quiz.readable(q.demo),"Replay demonstration")
		await choose("q_fresh")
		check(quiz.tier==0 and quiz.q.id!=q.id and quiz.q.skill==q.skill and quiz.q.attempts==0 and g.d.daily.count==before,"Fresh follow-up without score")
	else:
		await choose("q_hide")
		check(quiz.tier==0 and quiz.q.id==q.id and quiz.q.attempts==0,"Return from tools")

func solve(last:=true,via_start:=false):
	var quiz=g.quiz
	var q=quiz.q
	var before=g.d.daily.count
	var answers:int=q.choices.size()
	seen_sizes[answers]=true
	navigation("Answers "+str(answers))
	var attempts=q.attempts
	if not answers:
		for c in str(q.answer):
			await choose("q_digit"+c)
		check(quiz.text==str(q.answer) and quiz.pick==-1,"Enter number")
	else:
		# The first selection intentionally differs from the final choice.
		var other=(q.answer+1)%answers
		await choose("q_select"+str(other))
		check(quiz.pick==other and q.attempts==attempts,"Selection is editable")
		await choose("q_select"+str(q.answer))
		check(quiz.pick==q.answer and quiz.text=="","Change selection")
	check(g.d.daily.count==before and q.attempts==attempts,"No score before Check")
	if via_start:
		await wait(18)
		await tap(JOY_BUTTON_START,23)
	else:
		await focus("q_check")
		await wait(18)
		await tap(JOY_BUTTON_A,23)
	check(g.mode=="activity" and q.attempts==attempts+1 and quiz.finished==last,"One answer for held submit "+q.skill)
	check(g.d.daily.count==before+int(attempts==0),"First answer counted once")
	if not last:
		check(quiz.q.id!=q.id and not quiz.q.attempts and quiz.pick==-1 and quiz.text=="","Follow-up question protected")
	else: navigation("Reward")
	solved+=1

func deliberate_retry():
	var quiz=g.quiz
	var q=quiz.q
	var before=g.d.daily.count
	var wrong=int(q.answer)+1
	for c in str(wrong): await choose("q_digit"+c)
	await focus("q_check")
	await wait(18)
	await tap(JOY_BUTTON_A,55)
	check(q.attempts==1 and q.first_wrong and g.d.daily.count==before+1,"One deliberate incorrect answer even on long press")
	check(not quiz.finished and quiz.tier==0 and q.help==0 and quiz.text=="" and quiz.pick==-1,"No reveal or auto-selection on retry")

func leave():
	await tap(JOY_BUTTON_B)
	check(g.mode in ["play","missions"],"Leave mission reward")

func run():
	await launch(7331)
	await tap(JOY_BUTTON_A)
	check(g.mode=="play" and g.d.settings.goal==15 and not g.d.daily.count,"Fresh start")
	for skill in g.quiz.NAMES:
		await mission(skill)
		if skill=="gear":
			await number_entry()
			await aids(false)
		if skill=="missing_sub": await deliberate_retry()
		if skill=="wall": await aids(true)
		await solve(true,skill in ["duck","money"])
		print("Mission ",skill," answered.")
		if skill=="addition":
			# Two more rotations exercise both four-way choices and true/false.
			for size in [4,2]:
				await choose("q_again")
				check(g.quiz.q.choices.size()==size,"Addition variant "+str(size))
				await solve()
		await leave()
	check(visited.size()==14 and seen_sizes.has_all([0,2,3,4]),"All 14 missions and all answer formats")
	check(g.d.daily.celebrated and g.d.daily.count==16,"Continue after the optional goal")
	await board()
	await choose("q_mix")
	for i in 3:
		check(g.quiz.slot=="practice","Mixed mission")
		await solve(i==2)
	await leave()
	var attempts=0
	var wrong=0
	var hints=0
	var demos=0
	for e in g.record.learn.events():
		match e.kind:
			"attempt":
				attempts+=1
				if not e.correct: wrong+=1
			"hint": hints+=1
			"demo": demos+=1
	check(g.d.daily.count==solved and solved==19,"One count per distinct submission")
	check(attempts==20 and wrong==1 and hints==4 and demos==1,"Exact event history")
	check(g.d.coins==0 and g.d.stars==solved and not g.record.failed,"Practice stars and save")
	print("14 skills, 19 distinct answers, 1 intentional retry, 4 hint events, 1 demo.")
	done("Controller math")
