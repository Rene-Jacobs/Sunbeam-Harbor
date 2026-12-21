extends SceneTree
## Regression for keyboard state, shortcut handling and actual viewport clicks.
## Physical motion uses Godot's input event pipeline, never an OS-level keypress.
var g
var player
var checks:=0
var failed:=0

func _initialize():
	run.call_deferred()

func wait(n:=4):
	for i in n: await physics_frame

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",label," mode=",g.mode," position=",player.position)
		quit(1)

func key(code:int,down:bool,held:=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	e.shift_pressed=code==KEY_SHIFT and down or Input.is_key_pressed(KEY_SHIFT) and code!=KEY_SHIFT
	if held: Input.parse_input_event(e)
	else: root.push_input(e,true)

func press(code:int):
	key(code,true)
	await wait(1)
	key(code,false)
	await wait(3)

func pointer(pos:Vector2,index:=MOUSE_BUTTON_LEFT):
	var motion=InputEventMouseMotion.new()
	motion.position=pos
	motion.global_position=pos
	root.push_input(motion,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=index
		e.pressed=down
		e.position=pos
		e.global_position=pos
		root.push_input(e,true)
	await wait()

func click(id:String):
	for child in g.ui.base.get_children():
		if child is Button and child.get_meta("action","")==id and child.is_visible_in_tree() and not child.disabled:
			await pointer(child.get_global_rect().get_center())
			return
	check(false,"Missing button "+id)

func drag(mask:int,delta:Vector2):
	var e=InputEventMouseMotion.new()
	e.position=Vector2(646,359)
	e.relative=delta
	e.button_mask=mask
	root.push_input(e,true)
	await wait(2)

func stage(point:Vector3):
	check(g.mode=="play","Menus closed before staging location")
	player.position=point+Vector3.UP*.05
	player.velocity=Vector3.ZERO
	await wait(10)

func locomotion():
	await stage(Vector3(0,0,15))
	for code in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		var expected=Vector3.FORWARD
		if code in [KEY_A,KEY_LEFT]: expected=Vector3.LEFT
		if code in [KEY_D,KEY_RIGHT]: expected=Vector3.RIGHT
		if code in [KEY_S,KEY_DOWN]: expected=Vector3.BACK
		var name=OS.get_keycode_string(code)
		var from:Vector3=player.position
		key(code,true,true)
		await wait(14)
		var motion:Vector3=player.position-from
		check(Input.is_key_pressed(code) and motion.dot(expected.rotated(Vector3.UP,player.yaw))>.52,name+" moves in the expected direction")
		check(absf(Vector2(player.velocity.x,player.velocity.z).length()-4.25)<.05,name+" walking speed")
		key(code,false,true)
		await wait(11)
		check(not Input.is_key_pressed(code) and Vector2(player.velocity.x,player.velocity.z).length()<.08,name+" release stops motion")
	key(KEY_SHIFT,true,true)
	key(KEY_RIGHT,true,true)
	await wait(18)
	check(Vector2(player.velocity.x,player.velocity.z).length()>7.,"Shift plus arrow runs")
	key(KEY_RIGHT,false,true)
	key(KEY_SHIFT,false,true)
	await wait(14)
	await press(KEY_SPACE)
	check(player.velocity.y>4 and player.position.y>.18,"Space jumps")
	await wait(58)
	check(player.is_on_floor(),"Landing")
	var before=player.yaw
	key(KEY_Q,true,true)
	await wait(10)
	check(player.yaw>before+.2,"Q turns left")
	key(KEY_Q,false,true)
	await wait(2)
	before=player.yaw
	key(KEY_R,true,true)
	await wait(10)
	check(player.yaw<before-.2,"R turns right")
	key(KEY_R,false,true)
	await wait(2)

func camera():
	var yaw=player.yaw
	var pitch=player.pitch
	await drag(MOUSE_BUTTON_MASK_RIGHT,Vector2(53,22))
	check(player.yaw<yaw-.2 and player.pitch>pitch+.06,"Right drag rotates and tilts")
	await drag(MOUSE_BUTTON_MASK_LEFT,Vector2(-53,-22))
	check(is_equal_approx(player.yaw,yaw) and is_equal_approx(player.pitch,pitch),"Left drag rotates and tilts")
	var zoom=player.zoom
	await pointer(Vector2(620,358),MOUSE_BUTTON_WHEEL_UP)
	check(is_equal_approx(player.zoom,zoom-.5),"Wheel in")
	await pointer(Vector2(620,358),MOUSE_BUTTON_WHEEL_DOWN)
	check(is_equal_approx(player.zoom,zoom),"Wheel out")

func menus():
	await press(KEY_TAB)
	check(g.mode=="bag","Tab opens inventory")
	await press(KEY_TAB)
	check(g.mode=="play","Tab closes inventory")
	await press(KEY_M)
	check(g.mode=="atlas","M opens map")
	await press(KEY_M)
	check(g.mode=="play","M closes map")
	await click("atlas")
	await click("go_story")
	check(g.mode=="play" and g.route=="story","Map destination by mouse")
	await drag(MOUSE_BUTTON_MASK_LEFT,Vector2(76,13))
	await press(KEY_F)
	var delta=g.goal_pos()-player.position
	check(absf(angle_difference(player.yaw,atan2(-delta.x,-delta.z)))<.01,"F faces the next clue")
	await stage(g.PIP+Vector3.BACK*1.65)
	check("E" in g.ui.prompt.text and g.near_action()[0]=="pip","Keyboard interaction prompt")
	await press(KEY_E)
	check(g.mode=="talk" and g.d.meet,"E talks to Pip")
	await press(KEY_ENTER)
	check(g.mode=="play","Enter closes dialogue")
	await click("use")
	check(g.mode=="talk","Click interaction")
	await click("close")
	await press(KEY_ESCAPE)
	check(g.mode=="pause","Esc pauses")
	var position:Vector3=player.position
	key(KEY_A,true,true)
	await wait(14)
	key(KEY_A,false,true)
	await wait()
	check(player.position.is_equal_approx(position),"No movement in pause menu")
	await press(KEY_ESCAPE)
	check(g.mode=="play","Esc resumes")
	await click("pause")
	check(g.mode=="pause","Pause button")
	await click("close")
	check(g.mode=="play","Resume button")

func arithmetic():
	await press(KEY_P)
	check(g.mode=="missions","P opens math")
	await click("q_choose_sequence")
	var q=g.quiz.q
	check(g.mode=="activity" and q.choices.is_empty(),"Numeric mission")
	var camera_pose=player.cam.global_transform
	await drag(MOUSE_BUTTON_MASK_RIGHT,Vector2(86,-47))
	check(player.cam.global_transform.is_equal_approx(camera_pose),"No camera movement during a puzzle")
	await press(KEY_1)
	await click("q_digit2")
	check(g.quiz.text=="12","Combine number row and mouse keypad")
	await press(KEY_BACKSPACE)
	check(g.quiz.text=="1","Backspace removes the last digit")
	await press(KEY_KP_3)
	check(g.quiz.text=="13","Number pad keys")
	await click("q_digitErase")
	check(g.quiz.text=="1","On-screen erase")
	await press(KEY_DELETE)
	check(g.quiz.text=="","Delete clears entry")
	await click("q_increase")
	await press(KEY_UP)
	await press(KEY_LEFT)
	check(g.quiz.text=="1","Keyboard and mouse quantity adjustment")
	await click("q_digitClear")
	check(g.quiz.text=="" and not q.attempts and not g.d.daily.count,"Editing never submits")
	await click("q_check")
	check(not q.attempts,"Blank check ignored")
	for digit in str(q.answer): await press(KEY_0+int(digit))
	await press(KEY_KP_ENTER)
	check(g.quiz.finished and g.d.daily.count==1 and q.attempts==1,"Keyboard submission")
	await press(KEY_ESCAPE)
	await click("missions")
	await click("q_choose_bridge")
	q=g.quiz.q
	check(q.choices.size()==3,"Multiple choice in optional practice")
	await press(KEY_1)
	check(g.quiz.pick==0 and q.attempts==0,"Keyboard choice without submission")
	await click("q_select"+str(q.answer))
	check(g.quiz.pick==q.answer and q.attempts==0,"Mouse selection without submission")
	await click("q_check")
	check(g.quiz.finished and q.attempts==1 and g.d.daily.count==2,"Mouse submission")
	await click("q_exit")
	check(g.mode=="play" and g.record.learn.events().size()==2,"Learning events reflect explicit submissions only")

func yard():
	await stage(Vector3(-12,0,21.95))
	await press(KEY_E)
	check(g.mode=="build","Use yard")
	await press(KEY_RIGHT)
	await press(KEY_W)
	check(g.square==Vector2i(2,1),"Cursor by arrows and WASD")
	await click("color2")
	await press(KEY_E)
	check(g.d.blocks.get("21")==[2],"Build with E in a clicked color")
	await press(KEY_SPACE)
	check(g.d.blocks.get("21")==[2,2],"Space also places")
	await press(KEY_BACKSPACE)
	await press(KEY_DELETE)
	check(g.d.blocks.get("21")==[],"Backspace and Delete remove")
	var square:Vector3=g.toys.cell(1,2)
	await pointer(player.cam.unproject_position(square))
	check(g.square==Vector2i(1,2),"Left click targets a cell")
	await click("place")
	check(g.d.blocks.get("12")==[2],"Place by mouse")
	await pointer(player.cam.unproject_position(square+Vector3.UP*1.2),MOUSE_BUTTON_RIGHT)
	check(g.d.blocks.get("12")==[],"Right click removes the targeted block")
	await press(KEY_ESCAPE)
	check(g.mode=="play","Esc leaves construction")

func cottage():
	await stage(Vector3(-12,0,9.65))
	await press(KEY_C)
	check(g.mode=="home_decor","C opens room editor")
	await click("home_item/rug")
	await press(KEY_R)
	await press(KEY_C)
	await pointer(player.cam.unproject_position(g.home.SLOTS[10]))
	check(g.home.idx==10 and g.home.turn==1 and g.home.finish==1,"Pointer snap, rotate and color")
	await press(KEY_E)
	check(g.d.home.placed.rug==[10,1,1],"Keyboard placement")
	await press(KEY_Z)
	check(not g.d.home.placed.has("rug"),"Keyboard undo")
	await press(KEY_ESCAPE)
	check(g.mode=="play","Exit room editor")

func run():
	seed(205)
	g=load("res://main.gd").new()
	var trial=ProjectSettings.globalize_path("user://fixtures/input/keys-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	g.testing_path=trial
	g.muted=true
	root.add_child(g)
	preload("res://../tests/with_explorer.gd").select(g)
	player=g.player
	await wait(8)
	check(g.record.directory.simplify_path().begins_with(trial.simplify_path()) and g.mode=="title","Isolated launch")
	await click("settings")
	await click("fx")
	await click("music")
	check(g.mode=="settings" and not g.d.fx and not g.d.music,"Settings and audio by mouse")
	await click("back")
	await click("start")
	check(g.mode=="play" and not g.pad.controller,"Start via mouse")
	await locomotion()
	await camera()
	await menus()
	await arithmetic()
	await yard()
	await cottage()
	check(not g.pad.controller and g.d.daily.count==2,"No stray device switches or extra attempts")
	print("Keyboard and mouse ",checks," checks, ",failed," failures.")
	quit(1 if failed else 0)
