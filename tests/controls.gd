extends "res://../tests/pad_driver.gd"
## Input-only coverage of the controller preferences. All recorded pictures and
## settings use an isolated test folder and a named simulated device.
const Controls=preload("res://control_panel.gd")
const A=JOY_BUTTON_A
const B=JOY_BUTTON_B
const X=JOY_BUTTON_X
const Y=JOY_BUTTON_Y
const LB=JOY_BUTTON_LEFT_SHOULDER
const RB=JOY_BUTTON_RIGHT_SHOULDER
var pictures=false
var default_options
var default_bindings

func snap(name:String):
	await wait(5)
	var clipped=[]
	var outside=[]
	var primary=0
	for item in g.ui.base.get_children():
		var rect=item.get_rect()
		if rect.end.x>1281 or rect.end.y>721: outside.append(item.name)
		if item is Label or item is Button:
			var face=item.get_theme_font("font")
			var sz=item.get_theme_font_size("font_size")
			var text_size=face.get_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
			if text_size.x>item.size.x+1 and not item.text.contains("Connected"): clipped.append(item.text)
		if item is Button and item.get_meta("first",false): primary+=1
	check(outside.is_empty(),name+" fits canvas "+str(outside))
	check(clipped.is_empty(),name+" text size "+str(clipped))
	check(primary==1,name+" safe menu selection")
	if pictures:
		await RenderingServer.frame_post_draw
		var path=ProjectSettings.globalize_path("user://fixtures/input/controls-"+name+".png")
		check(root.get_texture().get_image().save_png(path)==OK,"Image written")
	for id in g.pad.ids():
		check(id==g.pad.focus_id() or not route(id).is_empty(),"D-pad access "+id)

func restart(model:String):
	g.free()
	await process_frame
	g=load("res://main.gd").new()
	g.testing_path=dir
	g.muted=true
	root.add_child(g)
	player=g.player
	await wait(8)
	g.pad.sim_connect(PAD,model)
	await wait(5)
	check(g.profiles.active=="player","Restart remains on Explorer")

func enter_settings():
	await choose("settings")
	await choose("ctl_main")
	check(g.mode=="ctl_main","Enter controls")

func key(code:int):
	for stage in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=stage
		root.push_input(e,true)
	await wait(6)

func click(id:String):
	for item in g.ui.base.get_children():
		if item is Button and item.get_meta("action","")==id:
			var position=item.get_global_rect().get_center()
			var mo=InputEventMouseMotion.new()
			mo.position=position
			root.push_input(mo,true)
			for stage in [true,false]:
				var e=InputEventMouseButton.new()
				e.position=position
				e.button_index=MOUSE_BUTTON_LEFT
				e.pressed=stage
				root.push_input(e,true)
			await wait(5)
			return
	check(false,"Mouse target "+id)

func run():
	pictures=DisplayServer.get_name()!="headless"
	await launch(42)
	await enter_settings()
	default_options=g.pad.prefs.duplicate()
	default_bindings=g.pad.bindings.duplicate()
	check(default_options.assist and default_options.auto_run and default_options.follow and default_options.prompts,"Child-friendly defaults")
	check(not default_options.invert and not default_options.vibration and default_options.dead_left==18 and default_options.dead_right==20,"Input defaults")
	check(default_options.horizontal==35 and default_options.vertical==25 and default_options.delay==1.5,"Camera defaults")
	await snap("main")
	for name in Controls.ADJUST:
		var before=g.pad.prefs[name]
		await choose("ctl_more/"+name)
		check(g.pad.prefs[name]>before,"Increase "+name)
		await choose("ctl_less/"+name)
		check(is_equal_approx(g.pad.prefs[name],before),"Decrease "+name)
	for name in Controls.TOGGLES:
		await choose("ctl_toggle/"+name)
		check(g.pad.prefs[name]!=default_options[name],"Toggle "+name)
	await choose("ctl_defaults")
	await snap("defaults")
	check(g.pad.focus_id()=="ctl_back","Cancel preselected for defaults")
	await tap(B)
	check(g.mode=="ctl_main" and not g.pad.prefs.assist,"Cancel retains options")
	await choose("ctl_defaults")
	await choose("ctl_apply",12)
	check(g.pad.prefs==default_options,"Restore")
	await tap(RB)
	check(g.mode=="ctl_guide","Bumper enters guide")
	await snap("guide-Xbox")
	await choose("ctl_hear")
	check(g.pad.text("x") in g.last_speech,"Spoken controller guide")
	await tap(RB)
	check(g.mode=="ctl_remap","Bumper enters remap")
	await snap("remap")
	await choose("ctl_swap/x")
	await choose("ctl_swap/y")
	check(g.mode=="ctl_confirm" and g.pad.focus_id()=="ctl_back","Default cancel on swap")
	await snap("swap")
	await tap(B)
	check(g.mode=="ctl_remap" and g.pad.bindings==default_bindings,"Cancel remap")
	await choose("ctl_swap/x")
	await choose("ctl_swap/y")
	await choose("ctl_apply",11)
	check(g.mode=="ctl_remap" and g.pad.bindings.x=="y" and g.pad.bindings.y=="x","Safe remap")
	for id in Controls.ORDER:
		check(g.pad.bindings.values().count(id)==1,"Unique binding "+id)
	await snap("swapped")
	await tap(RB)
	check(g.mode=="ctl_test","Bumper enters test")
	await key(KEY_F1)
	check(g.pad.quick_help and g.mode=="ctl_guide","F1 from test")
	await key(KEY_F1)
	check(not g.pad.quick_help and g.mode=="ctl_test" and is_instance_valid(g.pad.panel.live_art),"F1 closes to live input")
	axis(JOY_AXIS_RIGHT_X,.39)
	axis(JOY_AXIS_RIGHT_Y,-.52)
	axis(JOY_AXIS_TRIGGER_RIGHT,.83)
	button_state(X,true)
	await wait(6)
	await snap("test")
	check(g.pad.panel.live_keys.text.contains("X") and g.pad.panel.bars[3][1].text=="83%","Live input")
	button_state(X,false)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.)
	axis(JOY_AXIS_RIGHT_X,0.)
	axis(JOY_AXIS_RIGHT_Y,0.)
	await tap(B)
	check(g.mode=="ctl_main","Back from test")
	await click("ctl_more/horizontal")
	check(g.pad.prefs.horizontal==40,"Mouse takeover")
	await tap(B)
	check(g.mode=="settings","Return settings")
	await tap(B)
	check(g.mode=="title","Return title")
	await choose("start")
	await tap(X)
	check(g.mode=="bag","Rebound X opens inventory")
	await tap(B)
	await tap(JOY_BUTTON_BACK,56)
	check(g.pad.quick_help and g.mode=="ctl_guide","Hold map key for guide")
	await snap("quick")
	await tap(B)
	check(g.mode=="play" and not g.pad.quick_help,"Quick help returns")
	await tap(JOY_BUTTON_START)
	await enter_settings()
	await tap(B)
	await tap(B)
	check(g.mode=="pause","Nested controls return to pause")
	await tap(B)
	check(g.mode=="play","Play after controls")
	for device in ["DualSense Wireless Controller","Nintendo Switch Pro Controller"]:
		await restart(device)
		var family="PlayStation" if device.begins_with("Dual") else "Nintendo"
		check(g.pad.family==family,"Connected "+family)
		check(g.pad.prefs.horizontal==40 and g.pad.bindings.x=="y","Settings retained after restart")
		await enter_settings()
		await tap(RB)
		await snap("rebound-"+family)
	await key(KEY_F9)
	check(g.pad.prefs==default_options and g.pad.bindings==default_bindings,"Keyboard recovery")
	for device in ["DualSense Wireless Controller","Nintendo Switch Pro Controller"]:
		await restart(device)
		check(g.pad.prefs==default_options and g.pad.bindings==default_bindings,"Recovery persisted")
		await enter_settings()
		await tap(RB)
		await snap("guide-"+g.pad.family)
		check(g.record.learn.events().is_empty() and g.d.daily.count==0 and g.d.pending.is_empty(),"Controls never score")
	done("Controls")
