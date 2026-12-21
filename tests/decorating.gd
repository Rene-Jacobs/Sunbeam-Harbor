## Local-only interaction regression and optional render captures.
extends SceneTree
var path=""
var g
var h
var checks=0
var fail=0
var has_video=false

func _initialize():
	path=ProjectSettings.globalize_path("user://fixtures/world/home-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	has_video=DisplayServer.get_name()!="headless"
	run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		fail+=1
		print("FAIL ",label)

func wait(count=5):
	for i in count: await physics_frame

func fresh():
	if is_instance_valid(g):
		g.free()
		await process_frame
	g=load("res://main.gd").new()
	g.testing_path=path
	g.muted=true
	root.add_child(g)
	preload("res://../tests/with_explorer.gd").select(g)
	h=g.home
	await wait()
	g.action("start")
	await wait()

func teleport(p,yaw=0.):
	g.player.position=p+Vector3.UP*.1
	g.player.velocity=Vector3.ZERO
	g.player.yaw=yaw
	g.player.pitch=.38
	g.show_mode("play")
	await wait(13)

func capture(name):
	if not has_video: return
	await wait(3)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("user://fixtures/world/room-"+name+".png"))==OK,"Capture "+name)
	for item in g.ui.base.get_children():
		if (item is Label or item is Button) and item.visible:
			check(item.position.x>=-1 and item.position.y>=-1 and item.position.x+item.size.x<=1282 and item.position.y+item.size.y<=722,"UI bounds "+name+" "+item.text)

func click(x,y):
	var p=Vector2(x,y)
	var m=InputEventMouseMotion.new()
	m.position=p
	root.push_input(m,true)
	for pressed in [true,false]:
		var e=InputEventMouseButton.new()
		e.pressed=pressed
		e.position=p
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)
	await process_frame

func key(code):
	for pressed in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=pressed
		root.push_input(e,true)
	await process_frame

func run():
	await fresh()
	check(g.d.coins==0 and g.d.daily.count==0 and h.data.owned=={"rug":1,"lamp":1},"Fresh rug, lamp")
	var entry=Vector3(-12,0,9.71)
	await teleport(entry)
	await key(KEY_C)
	check(g.mode=="home_decor" and h.selected=="rug","Hotkey")
	await capture("initial")
	var marker=g.player.cam.unproject_position(h.SLOTS[11]+Vector3.UP*.1)
	await click(marker.x,marker.y)
	check(h.idx==11,"Pointer chooses a new snap")
	g.action("home_spot/10")
	check(h.idx==10,"Free rug preview")
	await click(1188,638)
	check(h.data.placed.has("rug"),"Place rug by click")
	g.action("home_item/rug")
	g.action("home_spot/12")
	await key(KEY_R);await key(KEY_C)
	g.action("home_place")
	check(h.data.placed.rug==[12,1,1],"Moved and recolored")
	g.action("home_undo")
	check(h.data.placed.rug==[10,0,0],"Undo move")
	g.action("home_item/rug")
	g.action("home_away")
	check(not h.data.placed.has("rug") and h.data.owned.rug==1,"Stored safely")
	g.action("home_undo")
	check(h.data.placed.rug==[10,0,0],"Undo put away")
	g.action("home_item/lamp")
	g.action("home_spot/3")
	g.action("home_cancel")
	check(h.data.placed.lamp==[0,0,0],"Cancel move")
	await key(KEY_ESCAPE)
	await teleport(Vector3(-10.91,0,5.33))
	g.action("use")
	check(h.data.on.get("lamp",false),"Free lamp can switch on")
	check(not g.d.lamp,"Lighthouse lamp stays special")
	await teleport(Vector3(0,0,16),PI)
	await capture("street")
	await teleport(Vector3(0,0,22.6),PI)
	g.action("use")
	check(g.mode=="home_store" and h.selected=="daisy","Shop by walking in")
	g.action("home_buy")
	check(g.d.coins==0 and not h.data.owned.has("daisy"),"Insufficient funds")
	await capture("short")
	g.action("home_mail")
	check(g.route=="mail" and g.mode=="play","Mail directions")
	g.d.coins=400
	g.action("use")
	g.action("home_cancel")
	check(g.d.coins==400 and not h.data.owned.has("daisy"),"Purchase cancellation")
	g.action("use")
	await capture("store")
	var spent=0
	for id in h.Economy.PRICES:
		g.action("home_item/"+id)
		g.action("home_color")
		if id in ["floor_lamp","pet_tent","sun_art","moon_rug","music_box"]: await capture(id)
		g.action("home_buy")
		g.action("home_buy")
		spent+=h.Economy.PRICES[id]
		check(h.data.owned.get(id)==1 and h.data.paint.get(id)==1 and g.d.coins==400-spent,id+" bought once")
	g.action("home_exit")
	for id in h.GIFTS: h.grant(id)
	h.grant("treasure")
	check(h.data.owned.treasure==2,"Matched repeats")
	await teleport(entry)
	g.action("home_edit")
	check(not h.can_place("chair",0) and not h.can_place("rug",0) and not h.can_place("chair",17) and not h.can_place("lamp",133),"Blocked spots")
	g.action("home_item/chair")
	g.action("home_spot/0")
	g.action("home_place")
	check(not h.data.placed.has("chair") and h.data.placed.has("lamp"),"Occupied tile")
	for id in ["chair","table","daisy","floor_lamp","bed","treasure","music_box","bubble_machine","toy","moon_rug","rainbow_rug","sun_art","fish_art","shell_frame"]:
		g.action("home_item/"+id)
		check(h.can_place(id,h.idx),"Valid auto preview "+id)
		g.action("home_place")
		check(h.data.placed.has(id),"Placement "+id)
	await capture("full")
	g.action("home_item/chair")
	await capture("chair")
	g.action("home_exit")
	await teleport(Vector3(-9.14,0,5.65))
	g.action("use")
	check(g.mode=="home_sit","Sit in chair")
	await capture("sit")
	g.action("home_exit")
	check(g.mode=="play" and g.player.model.position.is_zero_approx(),"Stand up")
	await teleport(entry)
	await capture("home")
	await teleport(Vector3(-11.14,0,7.45))
	g.action("use")
	await wait(29)
	check(h.fx_item=="bubble_machine" and h.pieces.bubble_machine.get_child(0).get_child(0).visible,"Bubbles")
	check(is_equal_approx(h.pieces.toy.position.y,.057),"Unrelated toy stays still")
	await teleport(Vector3(-13.25,0,7.98))
	g.action("use")
	await wait(5)
	check(h.fx_item=="toy" and h.pieces.toy.position.y>.058,"Bounce ball")
	await teleport(entry)
	g.action("home_edit")
	g.action("home_item/chair")
	g.action("home_rotate")
	g.action("home_place")
	g.action("home_exit")
	await teleport(Vector3(-9.14,0,5.65))
	g.action("use")
	check(g.mode=="home_sit","Sit rotated")
	await capture("turned")
	g.action("home_exit")
	await teleport(entry)
	g.save()
	var saved=h.data.duplicate(true)
	await fresh()
	check(g.d.coins==400-spent,"Coins persist")
	check(h.data==saved,"Room persists")
	check(g.d.daily.count==0 and g.record.learn.events().size()==0,"Math unaffected")
	check(h.pieces.size()==saved.placed.size(),"Furniture rebuilt")
	await teleport(entry)
	g.player.steer=Vector2.DOWN
	await wait(65)
	g.player.steer=Vector2.ZERO
	check(g.player.position.z>12,"Clear exit")
	print("Home tests: ",checks," checks, ",fail," failures. Profile ",path)
	quit(fail)
