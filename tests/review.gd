extends SceneTree
var game
var output=OS.get_environment("SUNBEAM_SHOTS")

func _initialize():
	run.call_deferred()

func shot(label):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var result=root.get_texture().get_image().save_png(output.path_join(label+".png"))
	if result!=OK: quit(1)

func run():
	if not output.is_absolute_path(): quit(1); return
	DirAccess.make_dir_recursive_absolute(output)
	game=load("res://main.gd").new()
	game.testing_path=ProjectSettings.globalize_path("user://fixtures/input/review-%d/"%Time.get_ticks_usec())
	game.muted=true
	root.add_child(game)
	await shot("01-startup")
	await shot("02-menu")
	game.action("start")
	await shot("06-harbor")
	game.show_mode("pause")
	game.ui.visible=false
	var p=game.player
	p.position=Vector3(0,.05,12.5)
	p.model.visible=true
	p.model.rotation.y=PI
	for pair in [["03-front",0.],["04-side",1.5708],["05-rear",PI]]:
		p.look(p.position+Vector3(0,1.16,2.12).rotated(Vector3.UP,pair[1]),p.position+Vector3.UP*.92)
		await shot(pair[0])
	game.ui.visible=true
	game.show_mode("play")
	p.position=game.PIP+Vector3(-1.25,.05,1.)
	p.model.rotation.y=-.68
	p.yaw=0.
	await shot("07-explore")
	game.action("use")
	if game.mode=="talk": await shot("08-dialogue")
	game.show_mode("play")
	game.action("atlas")
	await shot("09-map")
	game.show_mode("play")
	p.position=game.pets.CORNER+Vector3(0,.05,1.4)
	for i in 10: await physics_frame
	game.action("use")
	await shot("10-pets")
	game.show_mode("play")
	game.action("pause")
	game.action("parents")
	var board=game.ui.parent_page
	var gate=load("res://../tests/test_gate.gd").new()
	for i in 2:
		for digit in gate.code(0): board._command("digit/"+digit)
	if not board.unlocked: quit(1); return
	# Reproduce the event sequence in the synthetic CSV with live generated questions.
	var learn=game.record.learn
	var q=learn.get_question("more_addition","addition")
	learn.submit("more_addition",q.answer)
	q=learn.get_question("more_subtraction","subtraction")
	learn.submit("more_subtraction",0 if q.answer!=0 else 1)
	learn.submit("more_subtraction",q.answer)
	q=learn.get_question("more_addition","addition")
	learn.help("more_addition",1)
	learn.submit("more_addition",q.answer)
	board._command("tab/0")
	var expected={"first":3,"right":2,"independent":2,"solo":1,"attempts":4,"correct":3,"assisted":2,"help_first":1,"hints":1}
	for key in expected:
		if board.stats[key]!=expected[key]:
			printerr("Dashboard mismatch for ",key)
			quit(1)
			return
	if learn.events().size()!=5 or learn.export_csv().is_empty():
		quit(1)
		return
	print("Dashboard totals and synthetic export passed")
	await shot("12-dashboard")
	quit()
