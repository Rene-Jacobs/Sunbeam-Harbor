## Send real viewport input to the parent menu from title and pause.
extends SceneTree
var gate = preload("res://../tests/test_gate.gd").new()
var game
var failed := 0

func _initialize():
	run.call_deferred()

func click(x,y):
	var p := Vector2(x,y)
	var motion:=InputEventMouseMotion.new()
	motion.position=p
	root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
	await process_frame

func key(code):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.pressed=down
		event.keycode=code
		root.push_input(event,true)
	await process_frame

func check(ok,label):
	if not ok: failed+=1
	print("OK " if ok else "FAIL ",label)

func run():
	game=load("res://main.gd").new()
	game.testing_path=ProjectSettings.globalize_path("user://fixtures/parent/parent-live-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	game.muted=true
	root.add_child(game)
	for i in 8: await physics_frame
	await click(1174,670)
	check(game.mode=="parents","Parent gate via title")
	if game.mode!="parents": quit(1); return
	for i in 2:
		for digit in gate.code(0): await key(KEY_KP_0+int(digit))
	check(game.ui.parent_page.unlocked,"Numpad unlock")
	await click(113,352)
	await click(1184,176)
	await click(1102,379)
	await click(114,456)
	await click(1170,178)
	await click(1170,269)
	await click(115,505)
	await click(665,177)
	await click(995,280)
	await key(KEY_ESCAPE)
	check(game.mode=="title","Escape returns to title")
	await key(KEY_ENTER)
	check(game.mode=="play" and game.d.settings.goal==16 and not game.d.settings.hints,"Game uses updated goal and hints")
	check(not game.d.settings.adaptive and game.d.settings.fixed_math,"Difficulty change")
	check(not game.d.settings.voice and not game.d.voice and is_equal_approx(game.sound.music_gain,.99),"Game uses voice and music level")
	await key(KEY_ESCAPE)
	await click(1174,670)
	check(game.mode=="parents" and not game.ui.parent_page.unlocked,"Fresh lock via pause")
	await key(KEY_ESCAPE)
	check(game.mode=="pause","Escape returns to pause")
	await key(KEY_ESCAPE)
	check(game.mode=="play","Game resumes")
	print("Integration failures ",failed)
	quit(failed)
