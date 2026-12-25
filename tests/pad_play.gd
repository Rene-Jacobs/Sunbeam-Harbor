extends "res://../tests/pad_driver.gd"
## Exercise actual controller input for the harbor's free-play routes.
## Stage long trips between venues. The approach to mail and the yard cursor
## use stick events. Every purchase, reward, selection and edit is pad input.
const A=JOY_BUTTON_A
const B=JOY_BUTTON_B
const X=JOY_BUTTON_X
const Y=JOY_BUTTON_Y
const LB=JOY_BUTTON_LEFT_SHOULDER
const RB=JOY_BUTTON_RIGHT_SHOULDER
const RT=JOY_AXIS_TRIGGER_RIGHT
const LT=JOY_AXIS_TRIGGER_LEFT

func scene(point:Vector3):
	check(g.mode=="play","No menu left open before moving")
	player.position=point+Vector3.UP*.06
	player.velocity=Vector3.ZERO
	await wait(10)

func use(id:String):
	check(g.mode=="play" and g.near_action()[0]==id,"Interact with "+id+" instead of "+str(g.near_action()))
	await tap(X,2,7)

func go(id:String):
	await tap(JOY_BUTTON_BACK,3,6)
	check(g.mode=="atlas","View opens map")
	await choose("go_"+id)
	check(g.mode=="play" and g.route==id,"Map leads to "+id)

func held_trigger(which:int):
	# Repeated axis samples while held should still produce exactly one action.
	for i in 29:
		axis(which,.93 if i%2==0 else .99)
		await wait(1)
	axis(which,0.)
	await wait(7)

func reconnect():
	var mode=g.mode
	var chosen=g.pad.focus_id()
	var pos=player.position
	var wallet=g.d.coins
	g.pad.sim_disconnect(PAD)
	await wait()
	check(g.pad.disconnected and g.mode==mode,"Disconnect pauses over "+mode)
	g.pad.sim_connect(PAD,"Xbox Wireless Controller")
	await wait()
	await tap(A,2,9)
	check(not g.pad.disconnected and g.mode==mode and player.position.is_equal_approx(pos),"Resume the same screen")
	check(g.pad.focus_id()==chosen and g.d.coins==wallet,"Resume keeps selection and never spends coins")

func mail(first:=false):
	var before=g.d.coins
	if first:
		await go("mail")
		await walk(g.outing.MAIL.x,g.outing.MAIL.z)
	else: await scene(g.outing.MAIL)
	await use("outing_mail")
	var door=g.d.outing.mail
	check(door>=0 and door<3,"Collect a parcel")
	if first:
		await use("outing_mail")
		check(g.mode=="outing_again","Resume or restart an outing")
		await choose("outing_resume")
		await scene(g.outing.DOORS[(door+1)%3])
		await use("outing_door"+str((door+1)%3))
		check(g.d.outing.mail==door and g.d.coins==before,"Wrong doorstep keeps parcel, no reward")
	await scene(g.outing.DOORS[door])
	await use("outing_door"+str(door))
	check(g.d.coins==before+10 and g.d.outing.mail==-1,"Complete mail once")

func trail(key:String):
	var before=g.d.coins
	await go(key)
	await scene(g.outing.BASES[key])
	await use("outing_"+key)
	check(g.d.outing[key]==0,"Started "+key)
	for i in 3:
		await scene(g.outing.target(key)[1])
		await use("outing_take_"+key)
		check(g.d.outing[key]==i+1 and g.d.coins==before,"Found "+key+" item "+str(i))
	await scene(g.outing.BASES[key])
	await use("outing_"+key)
	if key=="beach":
		check(g.mode=="outing_craft","Craft choices")
		await tap(B)
		check(g.mode=="play" and g.d.outing.beach==3 and g.d.coins==before,"Keep finds after cancel")
		await use("outing_beach")
		await focus("outing_crown")
		await choose("outing_frame")
		check(g.d.home.owned.get("shell_frame")==1,"Choose keepsake")
	else:
		check(g.outing.dishes.visible and g.outing.party_time>0,"Guest arrived at the picnic")
	check(g.d.outing[key]==-1 and g.d.coins==before+10,"Finish "+key+" once")

func open_pet():
	await tap(JOY_BUTTON_DPAD_DOWN)
	check(g.mode=="pets_friend","Open the buddy menu")

func adopt():
	await go("pets")
	await scene(g.pets.CORNER)
	await use("pets_meet")
	check(g.mode=="pets_meet","Meet three friends")
	for kind in ["puppy","bunny","kitten"]:
		await choose("pets_pick_"+kind)
		check(g.mode=="pets_visit" and g.pets.selected==kind,"Meet "+kind)
		await choose("pets_toss")
		check(g.pets.react=="toss","Toss a toy before adoption")
		if kind!="kitten": await choose("pets_back")
	var before=g.d.coins
	await choose("pets_adopt",21)
	check(g.mode=="pets_name" and not g.d.pets.kind,"Ask for a name before charging")
	var heard_before=g.last_speech
	await choose("pets_name_1")
	check(g.last_speech==heard_before and g.pets.speech=="Coco" and not g.speech.busy(),"Name selection only updates the label")
	await choose("pets_hear")
	check(g.pets.chosen==1 and g.last_speech=="Coco" and g.d.coins==before,"Listen to a name")
	await focus("pets_confirm")
	await wait(22)
	await tap(A,27,7)
	check(g.mode=="play" and g.d.coins==before-20,"One adoption charge even when held")
	check(g.d.pets.kind=="kitten" and g.d.pets.name=="Coco" and g.d.home.owned.has_all(["bed","toy"]),"Kitten, name and starter items")
	await scene(Vector3(0,0,15.3))
	await wait(80)
	check(g.near_action()[0]=="pets_open" and g.ui.prompt.visible,"Nearby companion appears as an interaction")
	await use("pets_open")
	for cmd in ["pet","treat","toss"]:
		await choose("pets_"+cmd)
		check(g.pets.react==cmd and g.pets.reaction>0,"Companion "+cmd)
	await choose("pets_stay")
	check(not g.d.pets.follow and g.mode=="play","Stay here")
	await open_pet()
	await choose("pets_follow")
	check(g.d.pets.follow,"Call pet")
	await open_pet()
	await choose("pets_home")
	check(g.route=="home" and not g.d.pets.follow,"Send pet home")
	await open_pet()
	await choose("pets_hunt")
	check(g.route=="hunt" and g.d.pets.follow,"Sniff out treasure")
	await scene(g.pets.SPOTS[g.d.pets.spot]+Vector3.BACK*.72)
	await wait(114)
	check(g.pets.ready_to_dig,"Found a scent")
	await use("pets_dig")
	check(g.d.home.owned.has("treasure") and g.d.pets.digs==1,"Recover treasure")
	await open_pet()
	await choose("pets_home")

func buy(id:String,with_cancel:=false):
	var before=g.d.coins
	await choose("home_item/"+id)
	check(g.home.selected==id and g.d.coins==before and g.home.preview.visible,"Preview "+id)
	if with_cancel:
		await choose("home_color")
		await choose("home_rotate")
		check(g.home.turn==1 and g.home.finish==1,"Preview color and rotation")
		await choose("home_buy",21)
		check("pad_buy" in g.pad.ids() and g.pad.focus_id()!="pad_buy" and g.d.coins==before,"Review starts on safe option")
		await focus("pad_buy")
		await reconnect()
		await tap(B)
		check(g.mode=="home_store" and not g.d.home.owned.has(id) and g.d.coins==before and "pad_buy" not in g.pad.ids(),"Cancel purchase")
	await choose("home_buy",21)
	await focus("pad_buy")
	await wait(22)
	await tap(A,26,6)
	check(g.mode=="home_store" and g.d.home.owned.get(id)==1 and g.d.coins==before-g.Economy.PRICES[id],"Buy "+id+" once")
	check("home_buy" not in g.pad.ids(),"Owned item cannot be bought twice")

func shopping():
	await go("shop")
	await scene(Vector3(0,0,22.45))
	await use("home_shop")
	check(g.mode=="home_store" and g.home.page==0,"Enter the shop")
	await tap(RB)
	check(g.home.page==1,"Next page")
	await choose("home_item/bubble_machine")
	check(g.home.selected=="bubble_machine" and "home_mail" in g.pad.ids() and g.d.coins==30,"Insufficient coins directs to mail")
	await tap(LB)
	check(g.home.page==0,"Previous page")
	await buy("stool",true)
	await tap(RB)
	await buy("toy_box")
	await tap(B)
	check(g.mode=="play" and g.d.coins==0,"Exit store after furniture and pet shopping")

func orbit():
	var before=player.cam.global_position
	var start=g.square
	var pos=g.home.idx
	axis(JOY_AXIS_RIGHT_X,.72)
	await wait(9)
	axis(JOY_AXIS_RIGHT_X,0.)
	await wait(2)
	check(before.distance_to(player.cam.global_position)>.09 and g.square==start and g.home.idx==pos,"Right stick orbits without changing selected spot")
	await tap(JOY_BUTTON_RIGHT_STICK)
	check(before.distance_to(player.cam.global_position)<.01,"Reset room or yard camera")

func decorate():
	await go("home")
	await scene(Vector3(-12,0,9.65))
	await use("home_edit")
	check(g.mode=="home_decor","Open cottage editor")
	await choose("home_item/rug")
	await orbit()
	var start=g.home.idx
	stick(Vector2.RIGHT)
	await wait(12)
	stick(Vector2.ZERO)
	await wait()
	check(g.home.idx!=start and g.home.idx in [10,11,12],"Left stick moves the preview in safe snaps")
	await tap(RB)
	await tap(X)
	var position=[g.home.idx,g.home.turn,g.home.finish]
	check(position[1]==1 and position[2]==1 and g.home.preview.visible,"Bumper rotates and X recolors")
	await reconnect()
	check([g.home.idx,g.home.turn,g.home.finish]==position and g.home.preview.visible and not g.d.home.placed.has("rug"),"Disconnect leaves preview intact")
	await held_trigger(RT)
	check(g.d.home.placed.get("rug")==position and g.home.undo_stack.size()==1,"Place once with held trigger")
	await tap(Y)
	check(g.pad.focus_id().begins_with("home_item/"),"Y returns to owned furniture")
	await focus("home_item/rug")
	await tap(X)
	check(g.home.selected=="rug","Pick up a placed rug with X")
	await tap(LB)
	await tap(B)
	check(g.mode=="home_decor" and not g.home.selected and g.d.home.placed.get("rug")==position,"Cancel move leaves original in place")
	await choose("home_item/rug")
	await held_trigger(LT)
	check(not g.d.home.placed.has("rug") and g.d.home.owned.rug==1 and g.home.undo_stack.size()==2,"Store in box once")
	await choose("home_undo")
	check(g.d.home.placed.get("rug")==position,"Undo storage")
	for item in ["bed","stool","toy_box","shell_frame","treasure"]:
		await choose("home_item/"+item)
		check(g.home.selected==item and g.home.can_place(item,g.home.idx),"Valid preview for "+item)
		await choose("home_place")
		check(g.d.home.placed.has(item) and g.home.pieces.has(item),"Place "+item)
	await tap(B)
	check(g.mode=="play" and g.inside,"Return to cottage")

func build_yard():
	await scene(Vector3(-12,0,21.95))
	await use("yard")
	check(g.mode=="build","Enter block yard")
	await orbit()
	await tap(Y)
	await focus("wall")
	await tap(B)
	check(g.mode=="build" and not g.pad.build_options and not g.d.pending,"Leave options without opening a puzzle")
	var start=g.square
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check(g.square==start+Vector2i.RIGHT,"Fine placement via D-pad")
	stick(Vector2.UP)
	await wait(10)
	stick(Vector2.ZERO)
	await wait()
	check(g.square==start+Vector2i.RIGHT+Vector2i.UP,"Left stick moves one cell")
	await tap(RB)
	await tap(RB)
	await tap(LB)
	check(g.paint==1,"Cycle colors in both directions")
	var cell="%d%d"%[g.square.x,g.square.y]
	await held_trigger(RT)
	check(g.d.blocks.get(cell)==[1],"Held trigger adds one block")
	await held_trigger(RT)
	check(g.d.blocks.get(cell)==[1,1],"Separate trigger press builds a second block")
	await held_trigger(LT)
	check(g.d.blocks.get(cell)==[1],"Held trigger removes one block")
	await tap(B)
	check(g.mode=="play","Leave block yard")

func run():
	await launch(33)
	await tap(A,23,5)
	check(g.mode=="play" and player.position.y<.25,"Play, no jump on held accept")
	await tap(Y)
	check(g.mode=="bag","Inventory shortcut")
	await tap(B)
	check(g.mode=="play","Close inventory")
	await tap(JOY_BUTTON_START)
	check(g.mode=="pause","Pause game")
	await tap(A)
	check(g.mode=="play","Resume")
	await mail(true)
	await trail("picnic")
	await trail("beach")
	for i in 2: await mail()
	check(g.d.coins==50 and g.d.outing.mail_done==3,"Repeatable mail")
	print("All three controller outings completed.")
	await adopt()
	print("Companion and treasure complete.")
	await shopping()
	print("Controller shopping complete.")
	await decorate()
	await build_yard()
	check(g.record.learn.events().is_empty() and g.d.pending.is_empty() and not g.d.daily.count and not g.d.practice,"Entire free-play route with no math")
	await tap(JOY_BUTTON_START)
	await choose("title")
	check(g.mode=="title","Save and title")
	var saved=load("res://progress.gd").new(g.record.directory,true)
	saved.learn._integers(saved.data.blocks)
	check(saved.data.coins==0 and saved.data.pets.name=="Coco" and saved.data.home==g.d.home and saved.data.blocks==g.d.blocks,"Preserved pet, coins, decorations and blocks")
	await focus("exit")
	await wait(21)
	print("Controller free play ",checks," checks, ",failed," failures. Confirming Exit with A.")
	button_state(A,true)
	await wait(3)
	button_state(A,false)
	await wait(60)
	check(false,"Exit did not end the game")
