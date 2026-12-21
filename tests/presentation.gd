extends "res://../tests/pad_driver.gd"
## Supplemental graphical check. Run with the isolated launcher at each size.

func run():
	await launch(73)
	check(ProjectSettings.get_setting("application/config/name")=="Sunbeam Harbor","Game title")
	check(root.title.begins_with("Sunbeam Harbor"),"Window title")
	var labels=[]
	for node in g.ui.base.get_children():
		if not (node is Label or node is Button): continue
		var box=node.get_rect()
		check(Rect2(0,0,1280,720).encloses(box),"Inside design canvas")
		var face=node.get_theme_font("font")
		var size=node.get_theme_font_size("font_size")
		var required=face.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
		check(required.x<=box.size.x+1,"Text fits menu control")
		labels.append(node.text)
	for word in ["Sunbeam","Harbor","THE LIGHTHOUSE THAT HICCUPPED","Playing as Explorer"]:
		check(word in labels,"Expected title label")
	for action in ["help","settings","parents","exit","start"]:
		await focus(action)
		await wait()
		check(g.pad.nav.ring.is_visible_in_tree(),"Visible focus")
		check(g.pad.nav.ring.get_rect().has_point(g.pad.nav.buttons[action].get_rect().get_center()),"Focus tracks selection")
	var output=OS.get_environment("SUNBEAM_SHOTS")
	if output.is_absolute_path():
		check(DirAccess.make_dir_recursive_absolute(output)==OK,"Capture folder")
		await RenderingServer.frame_post_draw
		var frame=root.get_texture().get_image()
		check(frame.save_png(output.path_join("focus-%dx%d.png"%[frame.get_width(),frame.get_height()]))==OK,"Menu capture")
		print("Captured viewport ",frame.get_size())
	# Signal generation and the playback pipeline are distinct from human listening.
	var tone=g.sound.sound(76,.35)
	var effect=g.sound.sound(63,.23,true)
	for sample in [tone,effect]:
		check(sample.mix_rate==22050 and sample.get_length()>.2,"PCM rate and duration")
		check(sample.data.count(0)<sample.data.size(),"Non-silent PCM")
	check(tone.data!=effect.data,"Separate music and effect samples")
	await choose("start")
	check(g.mode=="play","Start reaches harbor")
	done("Presentation")
