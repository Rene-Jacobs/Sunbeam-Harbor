extends "res://../tests/pad_driver.gd"
const R=preload("res://roster.gd")
const Progress=preload("res://progress.gd")

func key(code):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)
	await wait(2)

func click(at):
	var motion=InputEventMouseMotion.new()
	motion.position=at
	root.push_input(motion,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=at
		e.global_position=at
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
	await wait(3)

func run():
	await launch(226)
	g.name="Cast"
	check(g.d.explorer==R.defaults(),"Original appearance")
	check(g.profiles.rename_player("Finch"),"Local nickname")
	g.d.coins=16
	g.record.save()
	var capsule=player.get_children().filter(func(n): return n is CollisionShape3D)[0]
	var physical=capsule.shape
	await choose("explorers")
	check(g.mode=="explorers" and g.lineup.models.size()==5 and "pick/pip" not in g.pad.ids(),"Five animated previews, resident excluded")
	await choose("pick/bloomie")
	await choose("coat")
	await choose("accent")
	await choose("turn_left")
	check(g.lineup.angle!=0. and g.lineup.models[1].colors==[1,1],"Controller edits and rotates preview")
	await tap(JOY_BUTTON_B)
	check(g.mode=="title" and g.d.explorer==R.defaults(),"Back discards draft")
	await click(Vector2(755,595))
	await click(Vector2(1122,268))
	check(g.mode=="explorers" and g.lineup.selected==4,"Mouse selects 3D character")
	await key(KEY_ESCAPE)
	await click(Vector2(755,595))
	var original=g.pad.focus_id()
	await key(KEY_RIGHT)
	check(g.pad.focus_id()!=original,"Arrow navigation")
	var expected=g.pad.focus_id()
	await key(KEY_ENTER)
	check(expected=="pick/"+g.lineup.draft.id,"Keyboard preview")
	await key(KEY_ESCAPE)
	for i in 5:
		var id=R.IDS[i]
		await choose("explorers")
		await choose("pick/"+id)
		await choose("intro")
		check(R.NAMES[i] in g.last_speech and R.INTRO[i] in g.last_speech,"Spoken introduction "+id)
		await choose("gesture")
		await wait(119)
		var preview=g.lineup.models[i]
		check(preview.gesture>1. and preview.kit.visible==(i in [1,2,3]),"Signature props "+id)
		await choose("coat")
		await choose("accent")
		await choose("choose")
		var a=player.model
		check(a.kind==i and a.colors==[1,1] and a.trim==Color(R.ACCENT[i][1]) and a.fur==Color(R.FUR[i][1]),"Color and model "+id)
		check(g.profiles.label()=="Finch" and g.d.coins==16,"Profile retained")
		var snapshot=Progress.new(g.record.directory,true)
		check(snapshot.data.explorer==g.d.explorer and snapshot.data.explorer.colors.size()==i+1,"Independent stored palettes")
		check(capsule.shape==physical and physical.radius>.35 and physical.height>1.76,"Same collision")
		check(a.hips.size()==(0 if i==4 else 2) and a.feet.size()==2,"Species anatomy")
		for emotion in R.EXPRESSIONS:
			a.react(emotion)
			a.pose(.4,0.,false)
			check(a.mood==emotion and a.head.transform.is_finite() and a.mouth.transform.is_finite(),"Expression "+emotion)
		a.react("",0.)
		a.signature()
		a.pose(.6,0.,false)
		for j in 32: a.pose(.016,4.25,false)
		check(not a.kit.visible and a.travel>.93,"Stow before play")
		for j in 360:
			a.pose(1./60.,4.25 if j%44<25 else 0.,false)
			check(absf(a.torso.position.z)<.1 and absf(a.torso.position.x)<.1,"Visual rig stays inside capsule")
		a.sit(.2)
		check(a.seat==1.,"Seated "+id)
		a.pose(.4,0.,false)
		await choose("start")
		player.position=Vector3(0,.04,14)
		player.yaw=0.
		await wait(9)
		var screen=player.cam.unproject_position(a.head.global_position+Vector3.UP*(.68 if i==1 else .46))
		check(a.visible and screen.y>95 and screen.y<600,"Head and ears in camera "+id)
		player.jump=true
		await wait(5)
		check(player.velocity.y>4. and a.jump>.2,"Jump "+id)
		await wait(53)
		check(player.is_on_floor(),"Land "+id)
		player.position=g.LADDER
		g.action("use")
		check(player.ride>=0.,"Slide starts "+id)
		await wait(188)
		check(player.ride<0 and player.position.z>10.,"Slide ends "+id)
		g.action("pause")
		g.action("title")
		await wait()
	var chosen=g.d.explorer.duplicate(true)
	g.action("other_player")
	await wait(9)
	g=root.get_node("Cast")
	player=g.player
	check(g.profiles.active=="guest" and g.d.explorer==R.defaults() and not g.d.coins,"Second player has own progress")
	g.action("explorers")
	g.action("pick/figby")
	g.action("choose")
	check(not g.profile_action("switch"),"Chooser never unlocks Parent Testing")
	g.action("other_player")
	await wait(9)
	g=root.get_node("Cast")
	player=g.player
	check(g.d.explorer==chosen and player.model.kind==4 and g.profiles.label()=="Finch","Return to first player")
	g.action("start")
	g.action("pause")
	g.action("explorers")
	g.action("pick/rudder")
	g.action("choose")
	check(g.mode=="pause" and g.d.explorer.colors.rudder==[1,1],"Pause switch remembers colors")
	done("Explorers")
