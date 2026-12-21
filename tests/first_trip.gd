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
	check(g.d.coins==0 and g.d.home.owned.rug==1 and g.d.home.owned.lamp==1,"Free kit")
	var last=-1
	for i in 2:
		await walk(5.8,13.4)
		await use("outing_mail")
		var n=g.d.outing.mail
		check(n>=0 and n!=last,"New recipient")
		last=n
		var p=g.outing.DOORS[n]
		if n==2:
			await walk(-20,13.55)
		elif n==0:
			await walk(-6.5,13.55)
			await walk(-6.5,23.5)
		else:
			await walk(6,23.5)
		await walk(p.x,p.z)
		await use("outing_door"+str(n))
		check(g.d.coins==(i+1)*10,"Payment")
		g.action("outing_door"+str(n))
		check(g.d.coins==(i+1)*10,"No second pay")
		if n==2: await walk(-20,13.55)
		else:
			await walk(signf(p.x)*6.5,23.5)
			await walk(signf(p.x)*6.5,13.55)
	await walk(-6,15.5)
	await use("pets_meet")
	for id in ["pets_pick_puppy","pets_adopt","pets_name_0","pets_confirm","pets_confirm"]: g.action(id)
	check(g.d.pets.kind=="puppy" and g.d.coins==0 and g.d.home.owned.has("bed") and g.d.home.owned.has("toy"),"Adopted")
	await walk(-6,13.45)
	await walk(-12,13.4)
	await walk(-12,8.7)
	check(g.inside,"Arrived home")
	g.action("pause");g.action("title")
	await launch()
	check(g.inside and g.d.pets.kind=="puppy" and g.d.coins==0 and g.d.outing.mail_done==2,"Resume")
	check(g.d.daily.count==0 and not g.record.learn.events(),"No math")
	done("Mail, pet, home and reload")
