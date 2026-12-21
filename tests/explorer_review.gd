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

func show(id):
	g.action("pick/"+id)
	g.action("intro")
	await wait(83)

func travel(direction,frames,run:=false):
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
	await wait(9)

func scene(at,yaw):
	p.position=at+Vector3.UP*.04
	p.velocity=Vector3.ZERO
	p.yaw=yaw
	p.pitch=.219
	p.zoom=3.47
	p.model.rotation.y=yaw+PI-.39
	g.show_mode("play")
	g.notice_time=0
	g.ui.set_toast("")
	await wait(18)

func switch_to(id):
	g.action("pause")
	await wait(9)
	g.action("explorers")
	await wait(9)
	await show(id)
	g.action("choose")
	g.action("close")
	await wait(6)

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
	await wait(18)
	await shot("title")
	g.action("explorers")
	await wait(21)
	await shot("choose")
	g.action("turn_left")
	await wait(23)
	g.action("turn_left")
	await wait(19)
	await shot("rotate")
	g.action("gesture")
	await wait(85)
	g.action("choose")
	g.action("start")
	g.first_steps=false
	g.ui.render(g)
	await scene(Vector3(-1,0,14),0.)
	await shot("play-rudder")
	await scene(Vector3(-1,0,5.5),.08)
	await travel(Vector2.RIGHT,25)
	p.jump=true
	await travel(Vector2.LEFT,31,true)
	await wait(19)
	await scene(g.PIP+Vector3(-.92,0,1.64),-.32)
	p.model.rotation.y=-.51
	await wait(10)
	g.action("use")
	await wait(30)
	await shot("pip-talk")
	await wait(55)
	g.action("close")
	await switch_to("bloomie")
	await scene(Vector3(-1.1,0,8.1),.49)
	p.model.signature()
	await wait(65)
	await shot("play-bloomie")
	await travel(Vector2.RIGHT,28)
	await switch_to("slyder")
	await scene(g.outing.MAIL+Vector3(0,0,.85),.35)
	g.action("use")
	await wait(26)
	await shot("play-slyder")
	await travel(Vector2.RIGHT,22)
	if g.d.outing.mail>=0:
		await scene(g.outing.DOORS[g.d.outing.mail]+Vector3(0,0,-.54),PI-.4)
		g.action("use")
		await wait(35)
		await shot("reward")
	await switch_to("figby")
	await scene(Vector3(-2.4,0,8.6),.42)
	await shot("play-figby")
	g.quiz.open("more_addition","addition")
	await wait(13)
	g.quiz.text=str(int(g.quiz.q.answer)+1)
	g.quiz.pick=(int(g.quiz.q.answer)+1)%maxi(2,g.quiz.q.choices.size())
	g.quiz.submit()
	await wait(36)
	await shot("encourage")
	g.quiz.text=str(g.quiz.q.answer)
	g.quiz.pick=int(g.quiz.q.answer)
	g.quiz.submit()
	await wait(33)
	await shot("success")
	g.action("q_exit")
	await switch_to("ripple")
	await scene(Vector3(4.4,0,9.1),-.29)
	await shot("play-ripple")
	await scene(Vector3(2,0,4.9),-.1)
	await travel(Vector2.LEFT,33)
	p.jump=true
	await travel(Vector2.RIGHT,32,true)
	await wait(19)
	p.model.rotation.y=p.yaw+PI
	p.model.signature()
	await wait(65)
	g.action("pause")
	g.action("explorers")
	for i in 5:
		var id=R.IDS[i]
		g.action("pick/"+id)
		for j in 1+i%3: g.action("coat")
		g.action("accent")
		await wait(14)
		await shot("colors-"+id)
	g.action("choose")
	g.action("close")
	g.sound.music=false
	await wait(42)
	print("Explorer review complete ",root.size)
	quit()
