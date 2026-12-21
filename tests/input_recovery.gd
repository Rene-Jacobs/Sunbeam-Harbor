extends "res://../tests/pad_driver.gd"
## Emulated devices use the same native-event router as physical controllers.
## All files stay under this unique project-local folder.
var p
const A=JOY_BUTTON_A
const B=JOY_BUTTON_B
const Y=JOY_BUTTON_Y
const MENU=JOY_BUTTON_START

func key(k):
	for state in [true,false]:
		var e=InputEventKey.new()
		e.keycode=k
		e.pressed=state
		root.push_input(e,true)
	await wait(4)

func pointer(delta):
	var e=InputEventMouseMotion.new()
	e.relative=delta
	e.position=Vector2(150,360)
	root.push_input(e,true)
	await wait(2)

func click(where):
	var m=InputEventMouseMotion.new()
	m.position=where
	root.push_input(m,true)
	for state in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=where
		e.pressed=state
		root.push_input(e,true)
	await wait(6)

func launch_test(cold):
	g=load("res://main.gd").new()
	g.testing_path=dir
	g.muted=true
	if cold:g.pad.devices[PAD]="Xbox Wireless Controller"
	root.add_child(g)
	p=g.pad
	player=g.player
	await wait(8)

func speed(value):
	player.position=Vector3(0,.03,16.)
	player.velocity=Vector3.ZERO
	player.yaw=0
	stick(Vector2.UP*value)
	await wait(16)
	var amount=Vector2(player.velocity.x,player.velocity.z).length()
	stick(Vector2.ZERO)
	await wait(16)
	return amount

func run():
	dir=ProjectSettings.globalize_path("user://fixtures/input/transition-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	await launch_test(false)
	check(not p.controller and not p.disconnected and not p.device_name,"No pad start")
	await key(KEY_ENTER)
	check(g.mode=="play","Start with keyboard")
	p.sim_connect(PAD,"Wireless Controller")
	await wait()
	check(not p.controller and p.family=="PlayStation" and p.text("x")=="Square","Plug while playing")
	axis(JOY_AXIS_LEFT_X,.09)
	axis(JOY_AXIS_RIGHT_Y,.11)
	await wait(20)
	check(not p.controller and absf(player.position.x)<.1,"Drift ignored")
	await tap(Y)
	check(p.controller and g.mode=="bag" and p.nav.ring.visible,"Take over with pad")
	await pointer(Vector2(2,3))
	check(p.controller,"Minor pointer movement ignored")
	await wait(15)
	await pointer(Vector2(38,2))
	check(not p.controller and not p.nav.ring.visible,"Deliberate pointer takeover")
	p.sim_disconnect(PAD)
	check(not p.disconnected and not paused,"Unused device unplugged")
	await key(KEY_TAB)
	check(g.mode=="play","Back from bag")
	p.sim_connect(PAD,"Nintendo Switch Pro Controller")
	await tap(JOY_BUTTON_DPAD_LEFT)
	check(p.controller and p.text("x")=="Y" and p.text("a")=="B","Nintendo face positions")
	p.sim_connect(42,"Generic USB Gamepad")
	p.sim_disconnect(42)
	check(not p.disconnected and p.active==PAD,"Second unused device removal")
	stick(Vector2(.88,.1))
	await wait(6)
	p.sim_disconnect(PAD)
	var saved_pos=player.position
	await wait(24)
	check(p.disconnected and paused and player.position==saved_pos and p.raw_left==Vector2.ZERO,"Unplug freezes play and clears holds")
	await key(KEY_ENTER)
	check(not p.disconnected and not paused and not p.controller and g.mode=="play","Keyboard resume")
	g.free()
	await process_frame
	await launch_test(true)
	check(p.controller and p.active==PAD and p.family=="Xbox" and p.focus_id()=="start","Boot with controller")
	await tap(A,19,3)
	check(g.mode=="play" and player.is_on_floor(),"Held accept does not jump")
	await tap(A)
	check(player.velocity.y>0,"Jump")
	await wait(56)
	var slow=await speed(.31)
	var medium=await speed(.68)
	var fast=await speed(1.)
	print("Speeds ",slow," ",medium," ",fast)
	check(slow>.3 and slow<2. and medium>3. and medium<5.5 and fast>6.8,"Analog speed curve")
	p.prefs.auto_run=false
	var normal=await speed(1.)
	await tap(JOY_BUTTON_LEFT_STICK)
	check(p.running and normal<5. and await speed(1.)>6.8,"Automatic run off and toggle on")
	await tap(JOY_BUTTON_LEFT_STICK)
	p.prefs.auto_run=true
	player.pitch=.36
	player.yaw=.24
	var yaw=player.yaw
	axis(JOY_AXIS_RIGHT_X,.16)
	axis(JOY_AXIS_RIGHT_Y,-.06)
	await wait(103)
	check(player.yaw==yaw and is_equal_approx(player.pitch,.36),"Right drift and standing still")
	axis(JOY_AXIS_RIGHT_X,.8)
	axis(JOY_AXIS_RIGHT_Y,.57)
	await wait(13)
	axis(JOY_AXIS_RIGHT_X,0)
	axis(JOY_AXIS_RIGHT_Y,0)
	check(player.yaw<yaw and player.pitch>.36,"Manual orbit while assisted")
	p.prefs.invert=true
	var old=player.pitch
	axis(JOY_AXIS_RIGHT_Y,.72)
	await wait(25)
	axis(JOY_AXIS_RIGHT_Y,0)
	check(player.pitch<old and player.pitch>=.09,"Invert, bounded pitch")
	p.prefs.invert=false
	p.prefs.assist=false
	var now=player.yaw
	stick(Vector2(.38,-.51))
	await wait(105)
	stick(Vector2.ZERO)
	await wait(12)
	check(is_equal_approx(now,player.yaw),"Manual mode stays put")
	await tap(JOY_BUTTON_RIGHT_STICK)
	await wait(94)
	check(absf(angle_difference(player.model.rotation.y,player.yaw))<.05,"Manual recenter")
	p.prefs.assist=true
	player.position=Vector3(0,.03,18)
	now=player.yaw
	stick(Vector2.LEFT*.72)
	await wait(12)
	check(is_equal_approx(player.yaw,now),"No forced side recenter")
	stick(Vector2(.4,-.62))
	await wait(20)
	stick(Vector2.ZERO)
	await wait(13)
	check(absf(player.yaw-now)>.03,"Gentle forward assistance")
	await tap(MENU)
	check(g.mode=="pause","Paused")
	var frozen=player.position
	stick(Vector2.DOWN)
	await wait(14)
	var first=p.focus_id()
	await wait(10)
	check(first==p.focus_id() and player.position==frozen,"Comfortable stick delay")
	await wait(14)
	check(first!=p.focus_id() and player.position==frozen,"Stick repeats after delay")
	stick(Vector2.ZERO)
	await wait()
	await tap(B)
	await tap(JOY_BUTTON_DPAD_UP)
	await choose("q_choose_addition")
	check(g.mode=="activity" and g.quiz.text=="","Begin blank")
	now=player.yaw
	var q=g.quiz.q.id
	await choose("q_digit3")
	await key(KEY_4)
	check(not p.controller and g.quiz.text=="34" and not p.nav.ring.visible,"Keyboard continues a pad entry")
	await click(Vector2(1170,613))
	check(g.quiz.text=="3","Mouse erase")
	await choose("q_digit5")
	check(p.controller and g.quiz.text=="35" and g.quiz.q.id==q,"Pad returns to the same answer")
	axis(JOY_AXIS_RIGHT_X,.94)
	await wait(18)
	axis(JOY_AXIS_RIGHT_X,0.)
	check(player.yaw==now,"Camera locked during math")
	await tap(JOY_BUTTON_BACK,51)
	check(p.quick_help and g.quiz.text=="35","Guide above incomplete question")
	await tap(B)
	var selected=p.focus_id()
	p.sim_disconnect(PAD)
	await wait()
	check(p.disconnected and g.mode=="activity" and g.quiz.text=="35" and p.focus_id()==selected,"Partial answer frozen")
	p.sim_connect(21,"Generic USB Gamepad")
	var accept=InputEventJoypadButton.new()
	accept.device=21
	accept.button_index=A
	accept.pressed=true
	root.push_input(accept,true)
	await wait(12)
	accept.pressed=false
	root.push_input(accept,true)
	check(p.active==21 and not p.disconnected and p.family=="Generic" and g.quiz.text=="35" and p.focus_id()==selected,"Resume with different device")
	p.sim_disconnect(21)
	await wait()
	await click(Vector2(615,467))
	check(not paused and not p.disconnected and g.quiz.text=="35","Click to resume")
	p.sim_connect(PAD,"DualSense Wireless Controller")
	await tap(JOY_BUTTON_X)
	check(g.quiz.text=="3" and g.quiz.q.id==q and p.text("view")=="Create","Reconnect and edit")
	check(not g.d.daily.count and g.record.learn.events().is_empty() and not g.quiz.q.attempts,"Switches never score")
	await tap(B)
	await tap(JOY_BUTTON_DPAD_UP)
	check(p.focus_id()=="q_choose_addition","Remember previous menu selection")
	await tap(B)
	await tap(MENU)
	await choose("settings")
	await choose("ctl_main")
	p.bindings.b="ls"
	p.bindings.ls="b"
	button_state(JOY_BUTTON_LEFT_STICK,true)
	button_state(JOY_BUTTON_RIGHT_STICK,true)
	await wait(128)
	button_state(JOY_BUTTON_LEFT_STICK,false)
	button_state(JOY_BUTTON_RIGHT_STICK,false)
	await wait()
	check(p.bindings.b=="b" and g.mode=="ctl_main","Restore after remapping stick clicks")
	done("Input recovery")
