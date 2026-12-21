extends SceneTree
## Live Godot camera and UI. Locations staged for cuts in the highlight reel.
var g
var film=false
var failures=0
func _initialize():
	film=OS.get_environment("SUNBEAM_CAPTURE_MOVIE")=="1"
	run.call_deferred()

func frames(n):
	for i in n: await process_frame

func shot(name,seconds=1.35):
	if film:
		await frames(roundi(seconds*24))
	else:
		await frames(4)
		await RenderingServer.frame_post_draw
		var path=OS.get_environment("SUNBEAM_SHOTS").path_join(name+".png")
		if root.get_texture().get_image().save_png(path)!=OK: failures+=1
	print(name," ",g.mode," ",g.near_action()[0]," coins=",g.d.coins)

func scene(p,yaw=0.,pitch=.38,front=false):
	g.player.position=p+Vector3.UP*.05
	g.player.velocity=Vector3.ZERO
	g.player.steer=Vector2.ZERO
	g.player.pitch=pitch
	g.player.yaw=yaw
	g.player.model.rotation.y=yaw+PI*int(front)
	g.player.distance=g.player.zoom
	g.show_mode("play")
	await frames(4)

func run():
	var output=OS.get_environment("SUNBEAM_SHOTS")
	if not output.is_absolute_path(): quit(1); return
	DirAccess.make_dir_recursive_absolute(output)
	seed(33)
	g=load("res://main.gd").new()
	g.testing_path=ProjectSettings.globalize_path("user://fixtures/world/views-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	g.muted=true
	root.add_child(g)
	g.sound.music=film
	g.sound.fx=film
	await frames(8)
	await shot("00-Title",1.4)
	g.action("start")
	await shot("01-Welcome",1.4)
	g.action("atlas");await shot("02-Map",1.15)
	g.action("go_mail")
	g.first_steps=false
	await scene(Vector3(4.85,0,17.6),-.16,.36)
	g.player.steer=Vector2.UP
	await frames(20 if film else 21)
	g.player.steer=Vector2.ZERO
	await frames(4)
	if g.near_action()[0]!="outing_mail": await scene(Vector3(5.12,0,14.33),-.21,.42)
	g.action("use")
	await shot("03-Parcel",1.85)
	var door=g.outing.DOORS[g.d.outing.mail]
	await scene(door+Vector3(-.64,0,-.69),PI+.36,.59)
	g.action("use")
	await frames(9)
	await shot("04-Delivery",1.43)
	await scene(g.outing.PICNIC+Vector3(.96,0,1.18),.06,.73)
	g.action("use")
	await shot("05-Picnic-trail",1.1)
	for i in 3:
		var item=g.outing.target("picnic")[1]
		await scene(item+Vector3(.95,0,.94),-.37,.72)
		if i==1: await shot("06-Runaway-lemonade",1.1)
		g.action("use")
	await scene(g.outing.PICNIC+Vector3(1.26,0,1.26),.06,.84)
	g.action("use")
	await frames(6)
	await shot("07-Duck-picnic",1.8)
	await scene(g.pets.CORNER+Vector3(0,0,1.87))
	g.action("use")
	await shot("08-Pet-corner",1.6)
	g.action("pets_pick_kitten")
	g.action("pets_toss")
	await frames(6)
	await shot("09-Fetch",1.89)
	g.action("pets_adopt")
	g.action("pets_name_1")
	await shot("10-Adopt",1.38)
	g.action("pets_confirm")
	if not g.d.pets.kind:
		print("FAIL Adoption")
		quit(1);return
	g.action("pets_open");g.action("pets_pet")
	await frames(11)
	await shot("11-Coco",1.54)
	g.action("pets_hunt")
	var secret=g.pets.SPOTS[g.d.pets.spot]
	await scene(secret+Vector3(-1.38,0,.70),.05,.64)
	await frames(43)
	await shot("12-Treasure",1.18)
	g.action("use")
	await frames(9)
	await shot("13-Discovery",1.0)
	await scene(g.outing.BEACH-Vector3.RIGHT*1.12,-1.18,.4)
	g.action("use")
	for i in 3:
		var spot=g.outing.target("beach")[1]
		await scene(spot+Vector3(-.81,0,1.02),-.6,.62)
		g.action("use")
		if i==1:
			await frames(9)
			await shot("14-Beachcomber",1.17)
	await scene(g.outing.BEACH-Vector3.RIGHT*1.12,-1.18,.4)
	g.action("use");await shot("15-Keepsakes",1.28)
	g.action("outing_frame")
	await scene(Vector3(.75,0,22.04),PI,.34)
	g.action("use");g.action("home_item/daisy")
	await shot("16-Shop",1.33)
	g.action("home_buy")
	g.action("home_exit")
	await scene(Vector3(-12,0,9.65),0.,.57)
	g.action("home_edit")
	g.action("home_item/rug")
	g.action("home_color")
	await shot("17-Decorate",1.12)
	g.action("home_place")
	for pair in [["bed",3],["toy",4],["daisy",2],["treasure",1],["shell_frame",13]]:
		g.action("home_item/"+pair[0])
		g.action("home_spot/"+str(pair[1]))
		g.action("home_place")
		if film: await frames(9)
	await shot("18-Cottage",1.58)
	g.action("home_exit")
	g.route="home"
	await scene(Vector3(-12.12,0,8.4),.1,.51,true)
	await frames(26)
	await shot("19-Home-friends",1.6)
	if g.d.daily.count or not g.d.home.placed.has_all(["bed","toy","daisy","treasure","shell_frame","rug"]):
		print("FAIL free play ",g.d.home)
		failures+=1
	if film:
		# Let the final marimba notes finish before closing the recording.
		g.sound.music=false
		await frames(42)
	else:
		g.d.gears=2;g.d.apples=3;g.d.fed=2;g.d.meet=true;g.d.found=[0,1];g.d.ducks=[0,1,2]
		g.route="story";g.sync_world()
		await scene(Vector3(0,0,-3.42),0.,.63)
		await shot("20-Bridge")
		g.d.rows=3;g.sync_world()
		await scene(Vector3(-1.04,0,-17.98),.28,.36)
		await shot("21-Winding-handle")
		g.action("use")
		await scene(g.DOOR+Vector3(.51,0,.4),.08,.27)
		g.action("use");g.action("use")
		await shot("22-Pattern")
		if g.mode=="activity":
			var q=g.quiz.q
			for k in str(q.answer):g.action("q_digit"+k)
			g.action("q_check")
			g.action("use")
			await frames(17)
			await shot("23-Finale")
	print("Visual checks complete, failures ",failures)
	quit(failures)
