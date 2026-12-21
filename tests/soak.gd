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
	await wait()
	check(g.record.directory.simplify_path().begins_with(dir.simplify_path()) and g.mode=="title","Title with isolated saves")
	g.action("start")
	await wait()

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

# A deterministic soak with staged travel between landmarks.
# Run with --fixed-fps 60 --quit-after 125000 and an isolated user folder.
func run():
	seed(128)
	await launch()
	var start=Engine.get_physics_frames()
	var places=0
	for cycle in 10:
		for task in ["mail","picnic","beach"]:
			g.action("atlas");g.action("go_"+task)
			var o=g.outing
			await go(o.MAIL if task=="mail" else o.BASES[task])
			await use("outing_"+task)
			await wait(550)
			if task=="mail":
				var id=g.d.outing.mail
				await go(o.DOORS[id])
				await use("outing_door"+str(id))
			else:
				for i in 3:
					await go(o.target(task)[1])
					await use("outing_take_"+task)
					await wait(300)
				await go(o.BASES[task])
				await use("outing_"+task)
				if task=="beach": g.action("outing_frame" if cycle%2 else "outing_crown")
			await wait(1000)
			places+=1
			check(g.d.coins==places*10-(20 if cycle>0 else 0),"Payment "+task)
			check(g.mode=="play" and not g.d.pending,"Free play resumes")
		if cycle==0:
			await go(g.pets.CORNER)
			await use("pets_meet")
			for op in ["pets_pick_bunny","pets_adopt","pets_name_2","pets_confirm"]: g.action(op)
			check(g.d.pets.kind=="bunny","Bunny adoption")
		g.action("pets_open")
		g.action("pets_pet" if cycle%2 else "pets_toss")
		await wait(600)
		g.action("pets_exit")
		await go(Vector3(-12,0,9.65))
		g.action("home_edit")
		g.action("home_item/rug")
		g.action("home_color");g.action("home_rotate")
		await wait(600)
		g.action("home_place");g.action("home_exit")
		await wait(3200)
		check(g.mode=="play" and g.d.home.placed.has("rug"),"Home play")
		check(g.d.practice==0 and g.d.daily.count==0 and not g.d.pending,"Math free")
		print("Round ",cycle+1," outings ",places," coins ",g.d.coins," seconds ",(Engine.get_physics_frames()-start)/60.)
	var seconds=(Engine.get_physics_frames()-start)/60.
	check(seconds>1800.,"30+ minutes in engine")
	g.action("pause");g.action("title")
	await launch()
	check(g.d.outing.beach_done==10 and g.d.outing.mail_done==10 and g.d.outing.picnic_done==10,"Replays saved")
	check(g.d.coins==280 and g.d.home.owned.shell_frame==5 and g.d.home.owned.shell_crown==5,"Inventory after long play")
	check(g.record.learn.events().size()==0 and g.d.daily.count==0 and g.d.practice==0 and g.d.free>1790,"No learning attempts")
	done("Half-hour play soak")
