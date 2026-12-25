extends SceneTree
## Real viewport footage from a disposable session. Stage travel between shots.
const R=preload("res://roster.gd")
var g
var p
var folder=OS.get_environment("SUNBEAM_SHOTS")
var movie=false

func _initialize():
	run.call_deferred()

func wait(n:int):
	for i in (n if movie else mini(n,24)): await process_frame

func shot(tag):
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(tag+".png"))!=OK:
		quit(1)

func travel(direction:Vector2,frames:int,run:=false):
	var k=InputEventKey.new()
	k.keycode=KEY_SHIFT
	k.physical_keycode=KEY_SHIFT
	k.pressed=run
	Input.parse_input_event(k)
	p.steer=direction
	await wait(frames)
	p.steer=Vector2.ZERO
	k.pressed=false
	Input.parse_input_event(k)
	await wait(10)

func scene(at:Vector3,yaw:float,zoom:=3.47):
	p.position=at+Vector3.UP*.04
	p.velocity=Vector3.ZERO
	p.yaw=yaw
	p.pitch=.219 if zoom<4. else .36
	p.zoom=zoom
	p.model.rotation.y=yaw+PI-.39
	g.show_mode("play")
	g.notice_time=0
	g.ui.set_toast("")
	await wait(18)

func switch_to(id):
	g.action("pause")
	await wait(15)
	g.action("explorers")
	await wait(13)
	g.action("pick/"+id)
	g.action("gesture")
	await wait(68)
	await shot("intro-"+id)
	await wait(46)
	g.action("choose")
	g.action("close")
	await wait(6)

func steps(id):
	# Follow the regular camera on the long approach, then turn on the path.
	await scene(Vector3(.05,0,15.5),0.,5.55)
	await travel(Vector2.UP,70)
	await scene(Vector3(-3,0,5.5),0.,3.16)
	p.steer=Vector2.RIGHT
	await wait(21)
	await shot("stride-"+id)
	await wait(24)
	await travel(Vector2.LEFT,47)
	p.jump=true
	await travel(Vector2.RIGHT,26,true)
	await wait(16)

func close_up(id,at,yaw):
	await scene(at,yaw,3.06)
	await wait(34)
	p.model.signature()
	await wait(65)
	await shot("play-"+id)
	await wait(55)

func run():
	if not folder.is_absolute_path(): quit(1);return
	movie=OS.get_cmdline_user_args().has("movie")
	seed(410)
	g=load("res://main.gd").new()
	g.testing_path=ProjectSettings.globalize_path("user://fixtures/review-%d/"%Time.get_ticks_usec())
	g.muted=true
	root.add_child(g)
	p=g.player
	g.sound.music=movie
	g.sound.fx=movie
	await wait(42)
	await shot("title")
	g.action("explorers")
	await wait(29)
	await shot("choose")
	await wait(74)
	g.action("turn_left")
	await wait(23)
	g.action("turn_left")
	await wait(22)
	await shot("rotate")
	await wait(18)
	g.action("turn_right")
	g.action("turn_right")
	await wait(19)
	g.action("choose")
	g.action("start")
	g.first_steps=false
	g.ui.render(g)
	await close_up("rudder",Vector3(-1,0,14),0.)
	await steps("rudder")
	await scene(g.PIP+Vector3(-.92,0,1.64),-.32)
	p.model.rotation.y=-.51
	await wait(14)
	g.action("use")
	await wait(26)
	await shot("pip-talk")
	await wait(96)
	g.action("close")
	await switch_to("bloomie")
	await close_up("bloomie",Vector3(-1.1,0,8.1),.49)
	await steps("bloomie")
	await scene(g.pets.CORNER+Vector3(0,0,1.),0.,4.8)
	g.action("pets_meet")
	await wait(28)
	g.action("pets_pick_kitten")
	await wait(22)
	g.action("pets_toss")
	await wait(18)
	await shot("fetch")
	await wait(48)
	g.action("pets_treat")
	await wait(56)
	g.action("pets_exit")
	await switch_to("slyder")
	await close_up("slyder",Vector3(2,0,5),-.22)
	await steps("slyder")
	await scene(g.outing.MAIL+Vector3(0,0,.85),.35)
	g.action("use")
	await wait(36)
	await shot("parcel")
	await travel(Vector2.RIGHT,28)
	if g.d.outing.mail<0: quit(1);return
	await scene(g.outing.DOORS[g.d.outing.mail]+Vector3(0,0,-.54),PI-.4)
	await wait(14)
	g.action("use")
	await wait(28)
	await shot("reward")
	await wait(32)
	await switch_to("figby")
	await close_up("figby",Vector3(-2.4,0,8.6),.42)
	await steps("figby")
	g.quiz.open("more_addition","addition")
	await wait(28)
	g.quiz.text=str(int(g.quiz.q.answer)+1)
	g.quiz.pick=(int(g.quiz.q.answer)+1)%maxi(2,g.quiz.q.choices.size())
	g.quiz.submit()
	await wait(25)
	await shot("encourage")
	await wait(28)
	g.quiz.text=str(g.quiz.q.answer)
	g.quiz.pick=int(g.quiz.q.answer)
	g.quiz.submit()
	await wait(28)
	await shot("success")
	await wait(25)
	g.action("q_exit")
	await switch_to("ripple")
	await close_up("ripple",Vector3(4.4,0,9.1),-.29)
	await steps("ripple")
	await scene(Vector3(-3.2,0,5.3),0.,2.86)
	p.pitch=.27
	for i in 3:
		await travel(Vector2.RIGHT if i%2==0 else Vector2.LEFT,46)
	await scene(Vector3(-2.5,0,4.6),-.6,4.2)
	await travel(Vector2(.55,.83),49)
	await travel(Vector2(-.55,-.83),49)
	await scene(Vector3(0,0,5.4),0.,3.65)
	await travel(Vector2.DOWN,55)
	await wait(32)
	p.model.signature()
	await wait(108)
	g.action("pause")
	g.action("explorers")
	for i in 5:
		var id=R.IDS[i]
		g.action("pick/"+id)
		for j in 1+i%3: g.action("coat")
		g.action("accent")
		await wait(26)
		await shot("colors-"+id)
	g.action("choose")
	g.action("close")
	g.sound.music=false
	await wait(55)
	print("Explorer review complete ",root.size)
	quit()
