extends SceneTree
## Isolated replay and recovery checks for all harbor activities.
## .\tools\engine.ps1 --headless --fixed-fps 60 --quit-after 3900 --script ../tests/outings.gd
var g
var o
var d
var scratch:=""
var checks:=0
var failures:=0
var pictures=false

func _initialize():
	seed(191764)
	scratch=ProjectSettings.globalize_path("user://fixtures/world/outing-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	pictures=DisplayServer.get_name()!="headless"
	run.call_deferred()

func check(c,why):
	checks+=1
	if not c:
		failures+=1
		print("FAIL ",why)

func wait(n=1):
	for i in n: await physics_frame

func launch():
	if is_instance_valid(g):
		g.free()
		await process_frame
	g=load("res://main.gd").new()
	g.testing_path=scratch
	g.muted=true
	root.add_child(g)
	preload("res://../tests/with_explorer.gd").select(g)
	await wait(4)
	g.action("start")
	o=g.outing
	d=g.d.outing
	await wait(4)
	check(g.mode=="play","enter play")

func move(p,yaw=0.,pitch=.44):
	g.player.position=p+Vector3.UP*.03
	g.player.velocity=Vector3.ZERO
	g.player.yaw=yaw
	g.player.pitch=pitch
	g.player.model.rotation.y=yaw
	g.show_mode("play")
	await wait(7)

func use(id:String):
	check(g.near_action()[0]==id,"near "+id+" found "+str(g.near_action())+" at "+str(g.player.position))
	g.action("use")
	await wait(3)

func capture(label):
	if not pictures: return
	await wait(4)
	await RenderingServer.frame_post_draw
	var path=ProjectSettings.globalize_path("user://fixtures/world/outing-"+label+".png")
	check(root.get_texture().get_image().save_png(path)==OK,"image saved")

func complete_path(k,design="frame"):
	var old=g.d.coins
	for step in range(d[k],3):
		var pos=o.target(k)[1]
		if pictures and step==1:
			await move(pos+Vector3.BACK*1.72)
			await capture(k+"-item")
		await move(pos)
		await use("outing_take_"+k)
		check(d[k]==step+1,"pickup "+k+str(step))
		g.action("outing_take_"+k)
		check(d[k]==step+1 and g.d.coins==old,"Duplicate pickup ignored")
	await move(o.BASES[k])
	await use("outing_"+k)
	if k=="beach":
		check(g.mode=="outing_craft" and g.d.coins==old,"Craft by choice")
		await capture("craft")
		o.key(KEY_ESCAPE)
		check(g.mode=="play" and g.d.coins==old and d.beach==3,"Cancel craft and retain items")
		await use("outing_beach")
		g.action("outing_"+design)
		g.action("outing_"+design)
		check(g.d.home.owned["shell_"+design]>0,"Keepsake granted")
	else:
		await move(o.PICNIC+Vector3.BACK*2.4)
		await capture("picnic")
		await move(o.PICNIC+Vector3(.83,0,1.24),.06,.84)
		await capture("picnic-east")
		check(o.dishes.visible and o.hats[d.guest].visible,"Guest and food")
	check(d[k]==-1 and g.d.coins==old+10,"Complete "+k+" once")

func run():
	await launch()
	await move(o.MAIL)
	await capture("mail")
	await use("outing_mail")
	var first=d.mail
	check(first>=0 and g.d.coins==0,"First parcel")
	await capture("mail-tag")
	await use("outing_mail")
	check(g.mode=="outing_again","Existing parcel")
	g.action("outing_resume")
	check(first==d.mail and g.mode=="play" and g.d.coins==0,"Resume mail")
	await move(o.DOORS[(first+1)%3],PI)
	await use("outing_door"+str((first+1)%3))
	check(g.d.coins==0 and d.mail==first and o.SYMBOL[first] in g.notice and not g.speech.busy(),"Wrong doorstep keeps tag and gives clue")
	await move(o.PICNIC)
	await use("outing_picnic")
	check(d.picnic==0,"Start picnic")
	await move(o.target("picnic")[1])
	await use("outing_take_picnic")
	await move(o.BEACH)
	await use("outing_beach")
	check(d.beach==0,"Start shell hunt")
	await move(o.target("beach")[1])
	await use("outing_take_beach")
	var old=d.duplicate(true)
	g.action("pause")
	g.action("title")
	await launch()
	check(old==d and first==d.mail and d.picnic==1 and d.beach==1,"Resume three outings")
	check(g.d.coins==0,"Resuming costs nothing")
	for k in ["mail","picnic","beach"]:
		g.action("go_"+k)
		check(g.goal()==o.target(k) and g.mode=="play","Guide "+k)
	await move(o.DOORS[first],PI if first<2 else 1.57)
	await use("outing_door"+str(first))
	g.action("outing_door"+str(first))
	check(g.d.coins==10 and o.joy==first and d.mail==-1,"Recipient reacts, duplicate payout blocked")
	await capture("door")
	await move(o.BEACH+Vector3.BACK*1.2,-1.2,.58)
	await capture("stand")
	g.action("go_picnic")
	await complete_path("picnic")
	g.action("go_beach")
	await complete_path("beach")
	check(g.d.coins==30,"Three different activities")
	var guest=d.guest
	for k in ["mail","picnic","beach"]:
		await move(o.MAIL if k=="mail" else o.BASES[k])
		await use("outing_"+k)
		var initial=d.mail if k=="mail" else d[k+"_spots"].duplicate()
		if k=="mail": check(first!=initial,"Different mail route")
		else: check(initial!=old[k+"_spots"],"Changed replay spots "+k)
		await use("outing_"+k)
		check(g.mode=="outing_again","Restart offered "+k)
		g.action("outing_restart")
		check(g.mode=="play" and g.d.coins==30+["mail","picnic","beach"].find(k)*10,"Restart costs nothing "+k)
		check((initial!=d.mail if k=="mail" else initial!=d[k+"_spots"]),"Changed on restart "+k)
		if k=="mail":
			await move(o.DOORS[d.mail])
			await use("outing_door"+str(d.mail))
		else: await complete_path(k,"crown")
	check(g.d.coins==60 and guest!=d.guest,"Six completions with different picnic guest")
	await launch()
	check(g.d.coins==60 and d.mail_done==2 and d.picnic_done==2 and d.beach_done==2,"Counts restored")
	check(g.d.home.owned.shell_crown==1 and g.d.home.owned.shell_frame==1,"Both keepsakes saved")
	check(g.d.daily.count==0 and g.d.practice==0 and g.record.learn.events().is_empty(),"No math")
	# Confirm every possible destination can be physically interacted with.
	for i in o.DOORS.size():
		d.mail=i
		g.route="mail"
		o._sync_mail()
		await move(o.DOORS[i],PI if i<2 else PI/2)
		await capture("porch"+str(i))
		print("Porch ", i, " camera distance ",g.player.distance)
		check(g.player.distance>.985,"Doorstep camera avoids clipping")
		check(g.near_action()[0]=="outing_door"+str(i),"Reachable doorstep "+str(i))
	d.mail=-1
	for k in o.BASES:
		for i in o.STOPS[k].size():
			d[k]=0
			d[k+"_spots"]=[i,(i+1)%9,(i+2)%9]
			await move(o.target(k)[1])
			check(g.near_action()[0]=="outing_take_"+k,"Reachable "+k+str(i))
		d[k]=-1
	print("Outings ",checks," checks / ",failures," failures")
	quit(failures)
