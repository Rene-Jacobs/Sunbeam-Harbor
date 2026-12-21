extends SceneTree
## Pet adoption, play, save and discovery regression. Disposable saves only.
var g
var faults:=0
var checks:=0
var shots:=false
const DOGS=["puppy","kitten","bunny"]
func _initialize():
	shots=DisplayServer.get_name()!="headless"
	run.call_deferred()
func valid(flag:bool,label:String):
	checks+=1
	if not flag:
		faults+=1
		print("FAIL ",label)
func load_game(path:String):
	if is_instance_valid(g):
		g.free()
		await process_frame
	g=load("res://main.gd").new()
	g.testing_path=path
	g.muted=true
	root.add_child(g)
	preload("res://../tests/with_explorer.gd").select(g)
	await wait(4)
	g.action("start")
	await wait(6)
func wait(n):
	for _i in n: await physics_frame
func shot(tag:String):
	if not shots: return
	await wait(2)
	await RenderingServer.frame_post_draw
	var path=ProjectSettings.globalize_path("user://fixtures/world/pets-"+tag+".png")
	valid(root.get_texture().get_image().save_png(path)==OK,"Wrote "+tag)
func click(p:Vector2):
	var motion=InputEventMouseMotion.new()
	motion.position=p
	root.push_input(motion,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=p
		root.push_input(e,true)
	await wait(3)
func go(p:Vector3):
	g.player.position=p+Vector3.UP*.025
	g.player.velocity=Vector3.ZERO
	await wait(7)
func run():
	seed(580)
	for k in 3:
		var kind=DOGS[k]
		var path=ProjectSettings.globalize_path("user://fixtures/world/pets-%d-%d/"%[OS.get_process_id(), Time.get_ticks_usec()])
		await load_game(path)
		valid(not g.d.pets.kind and g.d.coins==0,"Fresh profile "+kind)
		g.player.face(g.pets.CORNER)
		await wait(3)
		if k==0: await shot("start")
		await go(g.pets.CORNER+Vector3.BACK*1.62)
		valid(g.near_action()[0]=="pets_meet","World prompt "+kind)
		g.interact()
		valid(g.mode=="pets_meet","Pet corner "+kind)
		if k==0: await shot("meet")
		await click(g.player.cam.unproject_position(g.pets.companions[kind].position+Vector3.UP*.7))
		valid(g.mode=="pets_visit" and g.pets.selected==kind,"Visit "+kind)
		await shot("visit-"+kind)
		await click(Vector2(304,344))
		valid(g.pets.react=="pet","Stroke portrait directly")
		for game in ["pet","treat","toss"]:
			g.action("pets_"+game)
			await wait(16)
			valid(g.pets.react==game and g.pets.reaction>0 and not g.d.pets.kind and g.d.coins==0,"Free play "+kind+game)
			if k==1: await shot(game)
		g.action("pets_adopt")
		valid(g.mode=="pets_short" and not g.d.pets.kind and g.d.coins==0,"Shortage "+kind)
		if k==0: await shot("short")
		g.action("pets_mail")
		valid(g.mode=="play" and g.route=="mail","Mail offer")
		g.d.coins=20
		g.interact()
		g.action("pets_pick_"+kind)
		g.action("pets_adopt")
		g.action("pets_name_2")
		g.pets.key(KEY_ESCAPE)
		valid(g.mode=="play" and g.d.coins==20 and not g.d.pets.kind,"Cancel adoption")
		g.interact()
		g.action("pets_pick_"+kind)
		g.action("pets_adopt")
		g.action("pets_confirm")
		valid(g.mode=="pets_name" and g.d.coins==20,"Name required")
		for i in 6:
			await click(Vector2(818+(i%2)*262,287+(i/2)*80))
			g.action("pets_hear")
			valid(g.last_speech==g.pets.NAMES[i],"Name and repeat "+str(i))
		if k==2: await shot("name")
		await click(Vector2(882,539))
		g.action("pets_confirm")
		valid(g.d.coins==0 and g.mode=="play" and g.d.pets.kind==kind and g.d.pets.name=="Pipkin","Adopt once "+kind)
		valid(g.d.home.owned.get("bed")==1 and g.d.home.owned.get("toy")==1,"Bed and toy")
		await wait(9)
		g.action("pets_open")
		valid(g.mode=="pets_friend" and g.pets.selected==kind,"Open companion menu")
		if k==2: await shot("friend")
		g.action("pets_stay")
		var where=g.pets.friend.position
		await go(Vector3(2,0,7))
		valid(g.pets.friend.position==where and not g.d.pets.follow,"Stay")
		g.action("pets_open")
		g.action("pets_follow")
		await wait(13)
		valid(g.d.pets.follow and g.gap(g.pets.friend.position,g.player.position)<2,"Catch up")
		g.pets.friend.position=Vector3(-9.5,0,4.5)
		await go(Vector3(-6.2,0,4))
		await wait(64)
		valid(g.gap(g.pets.friend.position,g.player.position)<2,"Recover from blocked path")
		g.action("pets_open")
		g.action("pets_home")
		valid(g.route=="home" and not g.d.pets.follow and g.gap(g.pets.friend.position,g.pets.HOME)<1,"Call home")
		g.action("pets_open")
		g.action("pets_hunt")
		valid(g.route=="hunt" and g.d.pets.follow,"Start treasure hunt")
		g.d.pets.spot=k
		var point=g.pets.SPOTS[k]
		await go(point+Vector3(0,0,3))
		g.player.face(point)
		await wait(82)
		valid(g.pets.perked.visible and g.pets.sand.visible and g.pets.ready_to_dig,"Lead and reveal")
		if k==0: await shot("leading")
		await go(point+Vector3(0,0,1.08))
		valid(g.near_action()[0]=="pets_dig","Dig prompt "+kind)
		g.interact()
		g.action("pets_dig")
		valid(g.d.pets.digs==1 and g.d.home.owned.get("treasure")==1 and g.d.pets.spot!=k,"Single keepsake "+kind)
		if k==0:
			await wait(29)
			await shot("surprise")
		g.d.pets.spot=k+3
		point=g.pets.SPOTS[k+3]
		g.action("pets_open");g.action("pets_hunt")
		await go(point+Vector3.BACK*.72)
		await wait(92)
		valid(g.pets.ready_to_dig and g.near_action()[0]=="pets_dig","Secondary spot "+str(k+3))
		g.interact()
		valid(g.d.pets.digs==2 and g.d.home.owned.get("treasure")==2 and g.d.pets.spot!=k+3,"Replay finds new treasure")
		valid(g.d.daily.count==0 and g.record.learn.events().is_empty(),"No math "+kind)
		g.action("pause")
		await load_game(path)
		valid(g.d.pets.kind==kind and g.d.pets.name=="Pipkin" and g.d.pets.digs==2 and g.d.home.owned.get("treasure")==2 and g.d.pets.follow and g.d.coins==0,"Reopen "+kind)
		g.d.gears=2;g.d.apples=3;g.d.fed=2
		g.sync_world()
		await go(Vector3(0,0,-3.75))
		valid(g.on_bridge() and not g.pets.friend.visible and g.d.daily.count==0,"No pet clues on bridge")
		print("Checked ",kind)
	print("Pet regression ",checks," checks, ",faults," failures.")
	quit(faults)
