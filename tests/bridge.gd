extends SceneTree
# Check entry, wrong steps, assistance, checkpoint, replay, and optional exit.
var g
var checks:=0
var failed:=0
var directory:=""
func _initialize():
	directory=ProjectSettings.globalize_path("user://fixtures/world/bridge-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	run.call_deferred()

func test(c:bool,name:String):
	checks+=1
	if not c:
		failed+=1
		print("FAIL ",name)
func wait(n:int):
	for i in n: await physics_frame

func load_game():
	if is_instance_valid(g):
		g.free()
		await process_frame
	g=load("res://main.gd").new()
	g.testing_path=directory
	g.muted=true
	root.add_child(g)
	preload("res://../tests/with_explorer.gd").select(g)
	await wait(6)
	g.action("start")
	await wait(4)
func lane(i):
	g.player.position=Vector3(1.97*(i-1),.18,-5.9-4*g.d.rows)
	g.player.velocity=Vector3.ZERO
	await wait(24)
	test(g.lane()==i,"Can stand in lane %d"%i)
func at_start():
	g.player.position=Vector3(0,.1,-3.38)
	g.player.velocity=Vector3.ZERO
	await wait(12)
	test(g.on_bridge() and g.bridge_hud,"Bridge is live")

func run():
	seed(125)
	await load_game()
	g.d.gears=2;g.d.apples=3;g.d.fed=2;g.d.meet=true
	g.sync_world()
	g.d.position=[20.,.02,-3.7]
	g.d.route="free"
	g.record.save()
	await load_game()
	await wait(6)
	test(abs(g.player.position.x-20.)<.2 and not g.on_bridge() and not g.d.pending.has("bridge"),"North shore save stays off the bridge")
	g.player.position=Vector3(-3.0,.05,-2.)
	await wait(7)
	test(not g.on_bridge() and not g.d.pending.has("bridge"),"Near press remains free play")
	await at_start()
	var q=g.bridge_question
	test(q.level==3 and q.cap==20 and q.attempts==0 and not g.speech.busy() and not q.spoken.is_empty(),"Opening level")
	var initial=q.id
	g.action("use")
	test(q.attempts==0,"No answer at entrance")
	for i in 3:
		await lane(i)
		var tile=g.toys.row_tiles[i]
		test(tile[0].material_override.albedo_color==g.toys.row_tiles[0][0].material_override.albedo_color,"Uniform path color")
		test(tile[1].text==q.choices[i],"HUD and path agree")
		g.player.jump=true
		await wait(6)
		g.action("use")
		test(q.attempts==0 and g.d.rows==0,"No jump or landing response")
		await wait(58)
	g.player.position=Vector3(0,.15,-9.7)
	await wait(4)
	test(g.d.rows==0 and g.player.position.z>=-6.68 and g.d.daily.count==0,"Walking past cannot clear the row")
	g.player.position=Vector3(4.4,-.66,-5.3)
	await wait(8)
	test(g.d.pending.bridge.id==initial and not g.d.daily.count and g.d.rows==0 and g.player.position.y>-.57,"Falling into the sea costs no attempt")
	await at_start()
	await lane((q.answer+1)%3)
	g.action("use")
	test(q.attempts==1 and g.retry>0 and not g.d.rows and g.d.daily.count==1,"Explicit wrong path")
	await wait(68)
	test(g.player.position.distance_to(g.checkpoint())<.24 and g.retry==0 and q.id==initial,"Quiet return with same problem")
	g.action("hear");g.action("tip");g.action("q_read_hint")
	test(g.last_speech==q.hint and g.quiz.tier==1,"Strategy")
	g.action("q_tools");g.action("q_n10");g.action("q_hide")
	test(g.mode=="play" and g.bridge_question.id==initial,"Return to bridge")
	await lane(q.answer)
	g.action("use")
	await wait(20)
	test(g.d.rows==1 and g.d.daily.count==1 and g.d.skills.bridge.window==[false],"Retry keeps wrong first and earns row")
	test(g.bridge_question.id!=initial and g.bridge_question.fingerprint!=q.fingerprint,"New round")
	var second=g.bridge_question.id
	g.action("atlas");g.action("go_home")
	test(g.mode=="play" and not g.on_bridge() and g.route=="home" and g.d.pending.bridge.id==second and g.d.rows==1,"Map exits interrupted crossing safely")
	g.route="story"
	g.player.position=g.checkpoint()
	await wait(9)
	g.action("pause");g.action("title")
	await load_game()
	test(g.d.rows==1 and g.bridge_question.id==second and g.d.daily.count==1,"Checkpoint and same new question survive launch")
	g.action("tip");g.action("q_tools");g.action("q_demo")
	test(g.quiz.tier==3 and g.d.daily.count==1 and not g.d.pending.has("bridge"),"Demo does not score")
	g.action("q_fresh")
	test(g.mode=="play" and g.bridge_question.id!=second and g.bridge_question.skill=="bridge","Fresh question after demo")
	for i in 2:
		await lane(g.bridge_question.answer)
		g.action("use");await wait(20)
	test(g.d.rows==3 and g.d.daily.count==3,"Finish")
	g.d.lamp=true;g.d.lit=true;g.sync_world()
	var stars=g.d.stars
	for i in 2:
		g.player.position=g.PIP+Vector3.BACK
		await wait(10)
		g.interact()
		test(g.mode=="talk" and g.offer,"Pip offers replay")
		g.action("replay")
		await at_start()
		test(g.bridge_question.id!=initial and g.d.rows==0 and g.d.lamp,"Fresh replay")
		initial=g.bridge_question.id
		g.action("skip_replay")
		test(g.d.rows==3 and g.d.lit and g.d.lamp and stars==g.d.stars and g.d.daily.count==3,"Can leave replay and keep exploration")
	print("Bridge: ",checks," checks / ",failed," failures.")
	quit(failed)
