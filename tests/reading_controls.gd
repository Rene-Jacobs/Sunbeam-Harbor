extends "res://../tests/pad_driver.gd"
const R=preload("res://reading.gd")
const C=R.Cards
var folder=OS.get_environment("SUNBEAM_SHOTS")
var t
var graphical=false

func graph():
	for id in g.pad.ids():
		check(id==g.pad.focus_id() or not route(id).is_empty(),"Reachable "+id)

func inspect(name:String,capture:=false):
	await process_frame
	await process_frame
	for node in g.ui.base.get_children():
		if not node.visible:continue
		if node.has_meta("passage"):
			check(node.get_content_height()<=node.size.y+1,name+" body height "+str(node.get_content_height()))
		if node is Label or node is Button:
			check(Rect2(-2,-2,1284,724).encloses(node.get_global_rect()),name+" control "+node.text)
			if node is Label and node.text:
				check(node.get_minimum_size().x<=node.size.x+1,name+" label "+node.text)
	if capture and graphical:
		await RenderingServer.frame_post_draw
		var file="layout-%dx%d-"%[root.size.x,root.size.y]+name+".png"
		check(root.get_texture().get_image().save_png(folder.path_join(file))==OK,"Capture")

func key(code):
	for down in [true,false]:
		var event=InputEventKey.new()
		event.keycode=code
		event.pressed=down
		root.push_input(event,true)
		await wait(2)

func click(id:String):
	var pos=g.pad.nav.buttons[id].get_global_rect().get_center()
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=pos
		e.button_index=1
		e.pressed=down
		root.push_input(e,true)
		await wait(3)

func run():
	graphical=DisplayServer.get_name()!="headless"
	await launch(722)
	t=g.reading
	await tap(JOY_BUTTON_A)
	await tap(JOY_BUTTON_Y)
	await choose("read_open")
	check(g.mode=="read_hub","Journal from bag")
	graph()
	await inspect("hub",true)
	await choose("read_start4")
	check(g.mode=="read_kites","Kite")
	graph()
	await choose("read_help")
	check(t.job.hint==1,"First help")
	await tap(JOY_BUTTON_B)
	await key(KEY_J)
	check(g.mode=="read_hub","keyboard")
	await key(KEY_RIGHT)
	await key(KEY_ESCAPE)
	check(g.mode=="play","close")
	await click("read_open")
	check(g.mode=="read_hub","click")
	await click("read_start0")
	check(g.mode=="play" and t.active(),"menu click")
	await walk(5.8,13.4)
	await tap(JOY_BUTTON_X)
	check(g.mode=="read_note","physical letter")
	graph()
	await wait(21)
	await inspect("letter",true)
	await key(KEY_H)
	check(g.last_speech==t.instruction() or not g.voice or not g.d.settings.voice,"safe instructions")
	await key(KEY_ESCAPE)
	check(g.mode=="play","note dismissal")
	for k in 5:
		t.r.focus=k
		t.r.jobs[k]={}
		R.start(t.r,k)
		var j=t.job
		j.step=1
		for id in C.count(k):
			j.id=id
			t.screen("kites" if k==4 else "note")
			await inspect(str(k)+"-"+str(id),id==C.count(k)-1)
			if t.card.next>=0:
				j.step=2
				t.screen("note")
				await inspect("next"+str(k)+"-"+str(id))
				j.step=1
		t.r.jobs[k]={}
	g.route="free"
	g.show_mode("play")
	await wait(5)
	g.action("pause")
	g.action("parents")
	var p=g.ui.parent_page
	p._unlock()
	p._draw_page()
	await choose("tab/9")
	await choose("literacy/2")
	graph()
	await choose("literacy/band5")
	check(t.r.level==5,"manual")
	await choose("literacy/auto")
	check(not t.r.auto,"auto off")
	await choose("literacy/aloud")
	await choose("literacy/hints")
	check(not t.r.aloud and not t.r.hints,"audio controls")
	await choose("literacy/csv")
	check(p.panel=="export" and FileAccess.file_exists(p.export_path),"reading CSV")
	await tap(JOY_BUTTON_B)
	await choose("literacy/reset")
	check(p.panel=="reading_reset" and g.pad.focus_id()=="back","safe reset confirmation")
	await tap(JOY_BUTTON_B)
	check(not p.panel and t.r.level==5,"cancel reset")
	check("literacy/coins" not in g.pad.ids(),"test coins gated")
	print("Viewport ",root.size)
	done("Reading controls")
