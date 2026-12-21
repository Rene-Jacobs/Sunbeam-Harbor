## Continuous story traversal. Use with --headless --fixed-fps 60.
## The driver sends the actual movement vector and key events. It never sets
## position, velocity, view, progress, puzzle state, or the player's inventory.
extends SceneTree

var game
var player
var meters := 0.0
var peak_step := 0.0
var ticks := 0
var failed := false

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	if failed:
		return
	print("OK   " if ok else "FAIL ",label,"  ",player.position,"  ",game.mode)
	if not ok:
		failed = true
		quit(1)

func press(key: Key) -> void:
	if failed:
		return
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._unhandled_input(event)

func walk(x: float, z: float) -> void:
	if failed:
		return
	var target := Vector3(x,0,z)
	var original: Vector3 = player.position
	var time_limit := 150 + ceili(original.distance_to(target)*20)
	var braking := 0
	for frame in time_limit:
		var before: Vector3 = player.position
		var delta := target-before
		delta.y = 0
		if delta.length() < .24 or braking:
			player.steer = Vector2.ZERO
			braking += 1
		else:
			# Closing the ending card points the camera back toward the harbor.
			var local := delta.normalized().rotated(Vector3.UP,-player.yaw)
			player.steer = Vector2(local.x,local.z)
		await physics_frame
		var step := before.distance_to(player.position)
		ticks += 1
		peak_step = maxf(step,peak_step)
		meters += step
		if step>.14 or game.retry>0.0 or game.mode!="play":
			verify(false,"Unexpected move or mode on the way to %s"%target)
			return
		if braking>=10:
			return
	verify(false,"Stuck walking from %s toward %s"%[original,target])

func run() -> void:
	game = load("res://main.gd").new()
	game.testing_path = ProjectSettings.globalize_path("user://fixtures/world/route-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	game.muted = true
	root.add_child(game)
	preload("res://../tests/with_explorer.gd").select(game)
	player = game.player
	for i in 8:
		await physics_frame
	press(KEY_ENTER)
	await physics_frame
	verify(game.mode=="play" and player.position.distance_to(game.START)<.2 and not game.d.meet,"Fresh start")

	await walk(1.2,11.2)
	press(KEY_E)
	verify(game.d.meet and game.mode=="talk","Pip")
	press(KEY_E)
	await walk(-8,13)
	verify(0 in game.d.found,"Cottage gear")
	await walk(8,8)
	verify(1 in game.d.found,"Slide gear")
	await walk(-3.7,.1)
	press(KEY_E)
	verify(game.mode=="activity" and game.quiz.q.level==3 and game.quiz.q.skill=="gear","Open the press at Level 3")
	press(KEY_E)
	verify(game.d.gears==0 and game.d.daily.count==0,"No click-through")
	solve()
	verify(game.mode=="play" and game.d.gears==0 and game.d.chapter.press,"Await press")
	press(KEY_E)
	verify(game.d.gears==2 and game.toys.lanterns[0].visible,"Motor")

	await walk(12,19)
	press(KEY_E)
	verify(game.mode=="activity" and game.quiz.q.skill=="balance","Fruit market")
	solve()
	verify(game.d.chapter.lever and game.d.apples==0 and game.mode=="play","Lever is ready")
	press(KEY_E)
	verify(game.d.apples==3 and game.mode=="play","Balance the baskets")
	await walk(-4,22)
	verify(2 in game.d.ducks,"Market duck")
	await walk(-5,13.3)
	await walk(-18,13.3)
	await walk(-18,4)
	await walk(-19,4)
	verify(0 in game.d.ducks,"Cottage duck")
	await walk(-19,.85)
	await walk(16,.85)
	await walk(16,3)
	verify(1 in game.d.ducks,"Slide duck")
	verify(game.powered() and game.mode=="play" and game.d.daily.count==2,"Reunion and all signals with no duck problem")
	for lamp in game.toys.lanterns: verify(lamp.visible,"Visible signal")
	await walk(17.7,4.5)
	await walk(17.7,13.8)
	await walk(20,16)
	press(KEY_E)
	verify(game.mode=="play","Duck friends without math")
	await walk(0,13.3)
	await walk(0,-3.2)
	verify(game.on_bridge(),"Bridge entrance")
	for row in 3:
		var x := (int(game.bridge_question.answer)-1)*1.97
		await walk(x,player.position.z)
		await walk(x,-5.97-row*4.0)
		verify(game.d.rows==row,"No accidental bridge answer")
		press(KEY_E)
		for frame in 18: await physics_frame
		verify(game.d.rows==row+1,"Crossed row %d"%(row+1))
	await walk(0,-17.2)
	await walk(-2.3,-18.95)
	press(KEY_E)
	verify(game.d.chapter.handle==1,"Pick up winding handle")
	await walk(0,-20.6)
	press(KEY_E)
	verify(game.d.chapter.handle==2 and game.harbor.key.visible,"Fit handle")
	press(KEY_E)
	verify(game.mode=="activity" and game.quiz.q.skill=="sequence","Tower")
	solve()
	verify(game.d.chapter.handle==3 and not game.d.lit,"Turn is physical")
	press(KEY_E)
	verify(game.d.daily.count==6 and game.record.learn.events().size()==6 and game.d.settings.goal==15 and not game.d.daily.celebrated,"Exactly six required questions")
	verify(game.toys.festival.visible,"Giant duck")
	verify(game.d.lit and game.mode=="finish","Restored beacon")
	press(KEY_E)

	await walk(0,13.3)
	await walk(-12,13.3)
	await walk(-12,7.9)
	verify(game.inside,"Cottage interior")
	await walk(-13.8,6.3)
	press(KEY_E)
	verify(game.d.lamp and game.props.lamp.visible and not game.record.failed,"Placed and saved lamp")
	if not failed:
		var snapshot = load("res://progress.gd").new(game.record.directory).data
		verify(snapshot.lamp and snapshot.lit and snapshot.stars==game.d.stars,"Read completed scratch save")
	if not failed:
		print("PASS  %.1f m, %d physics steps, largest step %.3f m, %d stars"%[meters,ticks,peak_step,game.d.stars])
		print("Scratch save ",game.testing_path)
		quit()


func solve():
	var problem=game.quiz.q
	if problem.choices.is_empty():
		for digit in str(int(problem.answer)): press(KEY_0+int(digit))
	else: press(KEY_1+int(problem.answer))
	press(KEY_ENTER)
