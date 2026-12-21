extends SceneTree
var g
var checks:=0
var failed:=0
var dir:=""
func _initialize():
	dir=ProjectSettings.globalize_path("user://fixtures/world/qa-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	run.call_deferred()

func check(c:bool,what:String):
	checks+=1
	if not c:
		failed+=1
		print("FAIL ",what," mode=",g.mode, " pos=",g.player.position)

func wait(n:=5):
	for i in n: await physics_frame

func launch():
	if is_instance_valid(g):
		g.free()
		await process_frame
	g=load("res://main.gd").new()
	g.testing_path=dir
	g.muted=true
	root.add_child(g)
	preload("res://../tests/with_explorer.gd").select(g)
	await wait()
	check(g.record.directory.simplify_path().begins_with(dir.simplify_path()) and g.mode=="title","Title with isolated saves")
	g.action("start")
	await wait()

func walk(x,z):
	var pl=g.player
	var dest=Vector3(x,0,z)
	for i in 520:
		var dist=dest-pl.position
		dist.y=0
		if dist.length()<.26:
			pl.steer=Vector2.ZERO
			await wait(7)
			return
		var dir_local=dist.normalized().rotated(Vector3.UP,-pl.yaw)
		pl.steer=Vector2(dir_local.x,dir_local.z)
		await physics_frame
	pl.steer=Vector2.ZERO
	check(false,"Walk to "+str(dest))

func go(p):
	g.player.position=p+Vector3.UP*.02
	g.player.velocity=Vector3.ZERO
	g.show_mode("play")
	await wait(8)

func use(expected):
	check(g.near_action()[0]==expected, "Near "+expected+" saw "+str(g.near_action()))
	g.action("use")
	await wait(3)

func done(label):
	print(label," ",checks," checks, ",failed," failures.")
	quit(failed)

func run():
	seed(33)
	await launch()
	g.action("atlas");g.action("go_mail")
	check(g.d.daily.count==0 and g.route=="mail","Map directions")
	await walk(5.8,13.4)
	await use("outing_mail")
	var order=g.d.outing.mail
	print("Parcel #",order)
	g.action("pause");g.action("title")
	await launch()
	check(g.d.outing.mail==order and g.d.coins==0 and g.route=="mail","Parcel persisted mid-route")
	var door=g.outing.DOORS[order]
	if order==2: await walk(-20,13.55)
	elif order==0:
		await walk(-6.5,13.55)
		await walk(-6.5,23.5)
	else: await walk(6,23.5)
	await walk(door.x,door.z)
	await use("outing_door"+str(order))
	check(g.d.coins==10,"First payment")
	if order==2: await walk(-20,13.55)
	else:
		await walk(signf(door.x)*6.5,23.5)
		await walk(signf(door.x)*6.5,13.55)
	g.action("atlas");g.action("go_beach")
	await walk(21,13.4)
	await use("outing_beach")
	print("Beach #",g.d.outing.beach_spots)
	for i in 3:
		var point=g.outing.target("beach")[1]
		if i==0: await walk(20.63,5.5)
		if i==1:
			await walk(20.48,5.5)
			await walk(20.5,10.4)
			await walk(24.9,10.77)
		if i==2:
			await walk(25.6,13.8)
			await walk(25.6,point.z)
		await walk(point.x,point.z)
		await use("outing_take_beach")
	await walk(20.7,21.9)
	await walk(20.72,13.45)
	await use("outing_beach")
	g.action("outing_frame")
	g.action("outing_frame")
	check(g.d.coins==20 and g.d.home.owned.get("shell_frame")==1,"Two activities / one keepsake")
	g.guide("pets")
	await walk(-6,13.45)
	await walk(-6,15.5)
	await use("pets_meet")
	for cmd in ["pets_pick_kitten","pets_toss","pets_adopt","pets_name_1","pets_confirm","pets_confirm"]: g.action(cmd)
	check(g.d.pets.kind=="kitten" and g.d.pets.name=="Coco" and g.d.coins==0,"Single pet charge")
	g.action("pets_open");g.action("pets_hunt")
	var spot=g.d.pets.spot
	var treasure=g.pets.SPOTS[spot]
	print("Treasure #",spot)
	await walk(-6,13.4)
	match spot:
		0: await walk(-19.75,13.6)
		1: await walk(17.3,13.4)
		2: await walk(7.2,13.4)
		3:
			await walk(-18,13.4)
			await walk(-18,3.)
		4: await walk(-6.9,21.6)
		5:
			await walk(15.3,13.4)
			await walk(15.3,23.5)
	await walk(treasure.x,treasure.z)
	await wait(110)
	check(g.pets.ready_to_dig,"Pet found treasure")
	await use("pets_dig")
	check(g.d.home.owned.has("treasure") and g.d.pets.spot!=spot,"Found prize, new spot")
	if spot==3: await walk(-18,13.4)
	elif spot==4: await walk(-6.8,21.65);await walk(-6.8,13.4)
	else: await walk(treasure.x,13.4)
	await walk(-12,13.4)
	await walk(-12,8.7)
	check(g.inside,"Walked home")
	g.action("home_edit")
	for id in ["home_item/rug","home_color","home_rotate","home_spot/10","home_place","home_item/shell_frame","home_spot/13","home_place","home_item/bed","home_spot/3","home_place","home_item/treasure","home_place","home_exit"]:
		g.action(id)
	await wait()
	var room=g.d.home.duplicate(true)
	print("Room ",room.placed)
	check(room.placed.has_all(["lamp","rug","treasure","shell_frame","bed"]) and room.placed.rug==[10,1,1],"Home decorations and finish")
	g.record.learn.reset_skill("gear")
	g.record.learn.restore_defaults()
	g.action("pause");g.action("title")
	await launch()
	check(g.d.home==room and g.d.pets.name=="Coco" and is_instance_valid(g.pets.friend) and g.pets.friend.visible and g.d.pets.digs==1,"Pet and possessions after reload")
	check(g.inside and g.d.coins==0 and g.d.outing.mail_done==1 and g.d.outing.beach_done==1,"Home and balance after reload")
	check(g.d.daily.count==0 and g.record.learn.events().size()==0 and not g.d.pending and g.d.practice==0,"All play, zero math")
	done("Independent free-play adventure")
