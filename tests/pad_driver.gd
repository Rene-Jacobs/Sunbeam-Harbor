extends SceneTree
## Shared gamepad test driver. Only the connection is simulated through the test
## hook. Every press, release and analog sample enters the running game through
## its viewport. The routes read the same selection graph as the game, without
## setting focus, calling button callbacks, or modifying play or learning state.
const PAD = 7
const NAV = {
	JOY_BUTTON_DPAD_UP: Vector2.UP,
	JOY_BUTTON_DPAD_DOWN: Vector2.DOWN,
	JOY_BUTTON_DPAD_LEFT: Vector2.LEFT,
	JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT
}
var g
var player
var dir := ""
var checks := 0
var failed := 0
var meters := 0.0
var ticks := 0
var peak_step := 0.0
var pressed_count := 0

func _initialize():
	run.call_deferred()

func run():
	quit(1)

func wait(n:=5):
	for i in n: await physics_frame

func check(condition:bool, label:String):
	checks+=1
	if not condition:
		failed+=1
		print("FAIL ",("keypad navigation" if "digit/" in label else label)," mode=",g.mode," pos=",player.position)
		quit(1)

func done(label:String):
	print(label," ",checks," checks, ",failed," failures. ",pressed_count," gamepad presses.")
	quit(1 if failed else 0)

func launch(seed_value:=32):
	seed(seed_value)
	dir=ProjectSettings.globalize_path("user://fixtures/input/journey-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	g=load("res://main.gd").new()
	g.testing_path=dir
	g.muted=true
	root.add_child(g)
	preload("res://../tests/with_explorer.gd").select(g)
	player=g.player
	await wait(7)
	g.pad.sim_connect(PAD,"Xbox Wireless Controller")
	await wait(5)
	check(g.mode=="title" and g.record.directory.simplify_path().begins_with(dir.simplify_path()),"Fresh isolated profile")

func button_state(code:int,down:bool):
	var event=InputEventJoypadButton.new()
	event.device=PAD
	event.button_index=code
	event.pressed=down
	event.pressure=1. if down else 0.
	if down: pressed_count+=1
	root.push_input(event,true)

func axis(code:int,value:float):
	var event=InputEventJoypadMotion.new()
	event.device=PAD
	event.axis=code
	event.axis_value=value
	root.push_input(event,true)

func stick(v:Vector2):
	axis(JOY_AXIS_LEFT_X,v.x)
	axis(JOY_AXIS_LEFT_Y,v.y)

func tap(button:int,hold:=2,rest:=3):
	button_state(button,true)
	await wait(hold)
	button_state(button,false)
	await wait(rest)

func route(id:String)->Array:
	var start:String=g.pad.focus_id()
	if not start or start==id or id not in g.pad.ids(): return []
	var queue=[start]
	var paths={start:[]}
	while not queue.is_empty():
		var here:String=queue.pop_front()
		for code in NAV:
			var next:String=g.pad.neighbor(here,NAV[code])
			if next.is_empty() or next in paths: continue
			paths[next]=paths[here]+[code]
			if next==id: return paths[next]
			queue.append(next)
	return []

func focus(id:String):
	if g.pad.focus_id().is_empty() and g.mode!="play":
		await tap(JOY_BUTTON_DPAD_DOWN)
	var keys=route(id)
	for code in keys: await tap(code,1,2)
	check(g.pad.focus_id()==id and id in g.pad.ids(),"Reach "+id+" from D-pad, visible "+str(g.pad.ids()))

func choose(id:String,guard:=0):
	await focus(id)
	await wait(guard)
	await tap(JOY_BUTTON_A)

func walk(x:float,z:float):
	var target:=Vector3(x,0,z)
	var original:Vector3=player.position
	var frame_limit:=170+ceili(original.distance_to(target)*22)
	var stopped:=0
	for i in frame_limit:
		var before:Vector3=player.position
		var delta:=target-before
		delta.y=0
		var gap:=delta.length()
		if gap<.13 or stopped:
			if not stopped: stick(Vector2.ZERO)
			stopped+=1
		else:
			# Accelerate across open stretches. Ease off approaching a target
			# so the character has room to stop before interacting.
			var effort:=clampf(.30+.28*gap,.36,1.)
			var local:=delta.normalized().rotated(Vector3.UP,-player.yaw)
			stick(Vector2(local.x,local.z)*effort)
		await physics_frame
		var step:=before.distance_to(player.position)
		ticks+=1
		meters+=step
		peak_step=maxf(peak_step,step)
		if step>.15 or g.retry>0. or g.mode!="play":
			check(false,"Unexpected jump or interruption while walking toward "+str(target))
			return
		if stopped>=10:
			check(Vector2(player.position.x-x,player.position.z-z).length()<.45,"Reach "+str(target))
			return
	stick(Vector2.ZERO)
	check(false,"Stuck walking from %s to %s"%[original,target])
