extends "res://../tests/pad_driver.gd"
## Run at each requested window size without changing the 1280×720 UI canvas.
func run():
	await launch(810)
	g.action("explorers")
	await wait(20)
	var size=root.size
	var folder=OS.get_environment("SUNBEAM_SHOTS")
	check(folder.is_absolute_path(),"External capture folder")
	for i in 5:
		var a=g.lineup.models[i]
		check(a.kind==i and a.visible,"Preview visible")
		var key="pick/"+a.Roster.IDS[i]
		check(g.pad.focus_id()==key,"Controller focus "+key)
		await tap(JOY_BUTTON_A)
		await wait(24)
		check(g.lineup.selected==i and absf(g.lineup.spotlight-i)<.01,"Selection transition")
		for node in g.ui.base.get_children():
			if node is Button or node is Label:
				check(Rect2(-1,-1,1282,722).encloses(node.get_global_rect()),"Control on canvas")
				if node is Label:
					check(node.get_minimum_size().x<=node.size.x+.1,"Label bounds")
		var camera=g.lineup.stage.get_camera_3d()
		for j in 5:
			var center=camera.unproject_position(g.lineup.models[j].head.global_position)
			check(absf(center.x-(640+(j-2)*241))<44,"Separate preview")
		if i==1 or i==4:
			await RenderingServer.frame_post_draw
			var file="focus-%dx%d-%d.png"%[size.x,size.y,i]
			check(root.get_texture().get_image().save_png(folder.path_join(file))==OK,"Captured focus")
		if i<4: await tap(JOY_BUTTON_DPAD_RIGHT)
	print("Viewport ",size)
	done("Lineup")
