extends Node
## Process-local native controller adapter. The profile manager never receives
## a controller event or setting. Device IDs and held state are session-only.
const DEFAULTS={"horizontal":35,"vertical":25,"dead_left":18,"dead_right":20,"assist":true,
	"follow":true,"auto_run":true,"invert":false,"vibration":false,"distance":5.55,"delay":1.5,"prompts":true}
const LIMITS={"horizontal":[5,100],"vertical":[5,100],"dead_left":[0,45],"dead_right":[0,45],"distance":[3.4,7.85],"delay":[.5,4.]}
const KEYS=["a","b","x","y","lb","rb","lt","rt","start","view","ls","rs"]
const LABELS={
	"Xbox":["A","B","X","Y","LB","RB","LT","RT","Menu","View","LS","RS"],
	"PlayStation":["Cross","Circle","Square","Triangle","L1","R1","L2","R2","Options","Share","L3","R3"],
	"Nintendo":["B","A","Y","X","L","R","ZL","ZR","+","−","L stick","R stick"],
	"Generic":["A","B","X","Y","L1","R1","L2","R2","Start","Select","L3","R3"]
}
const BUTTONS={"a":JOY_BUTTON_A,"b":JOY_BUTTON_B,"x":JOY_BUTTON_X,"y":JOY_BUTTON_Y,
	"lb":JOY_BUTTON_LEFT_SHOULDER,"rb":JOY_BUTTON_RIGHT_SHOULDER,"ls":JOY_BUTTON_LEFT_STICK,"rs":JOY_BUTTON_RIGHT_STICK,
	"start":JOY_BUTTON_START,"view":JOY_BUTTON_BACK,"up":JOY_BUTTON_DPAD_UP,"down":JOY_BUTTON_DPAD_DOWN,
	"left":JOY_BUTTON_DPAD_LEFT,"right":JOY_BUTTON_DPAD_RIGHT}
const DIR={"left":Vector2.LEFT,"right":Vector2.RIGHT,"up":Vector2.UP,"down":Vector2.DOWN}
var g
var nav=preload("res://pad_nav.gd").new()
var panel=preload("res://control_panel.gd").new()
var prefs=DEFAULTS.duplicate()
var bindings={}
var layout_version=0
var path=""
var held={}
var raw_left=Vector2.ZERO
var raw_right=Vector2.ZERO
var raw_lt=0.
var raw_rt=0.
var devices={}
var active=-1
var family="Xbox"
var device_name=""
var controller=false
var disconnected=false
var running=false
var build_options=false
var quick_help=false
var wait_left=false
var wait_right=false
var manual=0.
var recenter=0.
var held_dir=Vector2.ZERO
var timer=0.
var clock=0.
var hold_view=-1.
var reset_timer=0.
var movement_noise=0.
var last_pointer=-10.
var last_change=-2.
var focused=true
var overlay
var saved_views=[]
var purchase=false
var menu_age=0.
var last_screen=""
var activated_at=-1
var stick_chord=false
var pending_clicks={}
var orbit=Vector2.ZERO
var pressed_direction=""
var acting=false

func setup(game):
	g=game
	process_mode=Node.PROCESS_MODE_ALWAYS
	path=g.profiles.root.path_join("controls-v1.json")
	load_settings()
	register_actions()
	nav.setup(self)
	panel.setup(g)
	Input.joy_connection_changed.connect(connection)
	for id in Input.get_connected_joypads(): connection(id,true)
	if g.testing_path and active<0 and devices: choose_device(devices.keys()[0])
	if devices: controller=true
	g.player.pad=self
	g.player.zoom=prefs.distance

func continue_session(previous):
	# A profile change rebuilds the game scene. The input source, including
	# button-up latches, belongs to the window rather than either player.
	if g.testing_path: devices=previous.devices.duplicate()
	if previous.active in devices: choose_device(previous.active)
	held=previous.held.duplicate()
	switch_source(previous.controller and active>=0)
	nav.dirty=true


func register_actions():
	# Add named device-independent actions without changing Godot's ui_* or
	# installed keyboard bindings. Buttons use the active device's own event.
	for key in BUTTONS:
		var name="harbor_"+key
		if not InputMap.has_action(name):
			InputMap.add_action(name)
			var event=InputEventJoypadButton.new()
			event.device=-1
			event.button_index=BUTTONS[key]
			InputMap.action_add_event(name,event)
	var keys={"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],
		"jump":[KEY_SPACE],"use":[KEY_E,KEY_ENTER],"bag":[KEY_TAB],"atlas":[KEY_M],"pause":[KEY_ESCAPE],"missions":[KEY_P]}
	for key in keys:
		var name="island_"+key
		if InputMap.has_action(name): continue
		InputMap.add_action(name)
		for k in keys[key]:
			var event=InputEventKey.new()
			event.keycode=k
			InputMap.action_add_event(name,event)

func load_settings():
	for key in KEYS: bindings[key]=key
	if not FileAccess.file_exists(path): return
	var json=JSON.new()
	if json.parse(FileAccess.get_file_as_string(path))!=OK or json.data is not Dictionary: return
	var old=json.data.get("prefs")
	if old is Dictionary:
		for key in prefs:
			var v=old.get(key)
			if key in LIMITS:
				if (v is float or v is int) and is_finite(v):
					var val=clampf(v,LIMITS[key][0],LIMITS[key][1])
					prefs[key]=val if DEFAULTS[key] is float else roundi(val)
			elif v is bool: prefs[key]=v
	var mapping=json.data.get("bindings")
	if mapping is Dictionary and mapping.size()==KEYS.size() and mapping.has_all(KEYS):
		for key in KEYS:
			if key not in mapping.values(): return
		bindings=mapping

func save_settings()->bool:
	layout_version+=1
	g.player.zoom=prefs.distance
	if not prefs.vibration: stop_rumble()
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify({"prefs":prefs,"bindings":bindings}))
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	return ok and DirAccess.rename_absolute(path+".tmp",path)==OK

func reset_settings():
	prefs=DEFAULTS.duplicate()
	for key in KEYS: bindings[key]=key
	running=false
	save_settings()

func physical(key:String)->String:
	if key not in KEYS: return key.capitalize()
	if key=="view" and family=="PlayStation" and ("dualsense" in device_name.to_lower() or "ps5" in device_name.to_lower()): return "Create"
	return LABELS[family][KEYS.find(key)]

func text(key:String)->String: return physical(bindings.get(key,key))
func expand(words:String)->String:
	for k in KEYS: words=words.replace("{"+k+"}",text(k))
	return words

func detect(model:String)->String:
	var name=model.to_lower()
	for part in ["dualsense","dualshock","ps4","ps5","playstation","sony","wireless controller"]:
		if part in name and "xbox" not in name and "nintendo" not in name and "switch" not in name: return "PlayStation"
	if "nintendo" in name or "switch" in name or "pro controller" in name: return "Nintendo"
	if "xbox" in name or "xinput" in name or "microsoft" in name: return "Xbox"
	return "Generic"

func connection(id:int,connected:bool):
	if connected: add_device(id,Input.get_joy_name(id))
	else: unplug(id)

func sim_connect(id:int,model:String):
	if g.testing_path: add_device(id,model)

func sim_disconnect(id:int):
	if g.testing_path: unplug(id)

func add_device(id:int,model:String):
	devices[id]=model if model else "USB gamepad"
	if active<0 or disconnected:
		choose_device(id)
		if g.mode=="title" or disconnected: switch_source(true)

func choose_device(id:int):
	if active!=id: clear_holds()
	active=id
	device_name=devices.get(id,"")
	family=detect(device_name) if device_name else "Xbox"
	layout_version+=1

func unplug(id:int):
	devices.erase(id)
	if active!=id:return
	var was=controller
	choose_device(devices.keys()[0] if devices else -1)
	if was and g.mode!="title":
		disconnect_overlay()
	elif active<0: switch_source(false)

func clear_holds():
	held.clear()
	raw_left=Vector2.ZERO
	raw_right=Vector2.ZERO
	raw_lt=0.
	raw_rt=0.
	held_dir=Vector2.ZERO
	running=false
	wait_left=false
	wait_right=false
	hold_view=-1.
	recenter=0.
	pressed_direction=""
	stick_chord=false
	pending_clicks.clear()
	if is_instance_valid(g): g.player.jump=false

func switch_source(use_pad:bool):
	if use_pad==controller: return
	controller=use_pad
	nav.keyboard_nav=false
	last_change=clock
	if not use_pad:
		manual=prefs.delay
		recenter=0.
		held_dir=Vector2.ZERO
		wait_left=raw_left.length()>.18
		wait_right=raw_right.length()>.20
		hold_view=-1.
		pressed_direction=""
	nav.stamp=""
	nav.refresh()

func stop_rumble():
	if active in Input.get_connected_joypads(): Input.stop_joy_vibration(active)
func buzz():
	if controller and prefs.vibration and active in Input.get_connected_joypads():
		Input.start_joy_vibration(active,.25,.14,.10)

func scaled(raw:Vector2,zone:float)->Vector2:
	var dz=zone*.01
	var mag=raw.length()
	if mag<=dz:return Vector2.ZERO
	return raw.normalized()*clampf((mag-dz)/(1.-dz),0,1)

func move_stick()->Vector2:
	return scaled(raw_left,prefs.dead_left) if controller and not wait_left and not disconnected and focused else Vector2.ZERO
func look_stick()->Vector2:
	return scaled(raw_right,prefs.dead_right) if controller and not wait_right and not disconnected and focused else Vector2.ZERO

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused=false
		clear_holds()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN: focused=true

func _input(e):
	if not is_instance_valid(g) or g.replacing: return
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if not focused or not devices.has(e.device): return
		if e is InputEventJoypadMotion:
			motion(e)
		else:
			var key=BUTTONS.find_key(e.button_index)
			if key!=null and e.is_action("harbor_"+key): edge(e.device,key,e.pressed)
		return
	if e is InputEventMouseMotion:
		if disconnected: return
		var deliberate=bool(e.button_mask&(MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT))
		if clock-last_pointer>.24: movement_noise=0.
		last_pointer=clock
		movement_noise+=e.relative.length()
		if deliberate or (movement_noise>=24 and clock-last_change>.18):
			switch_source(false)
			nav.keyboard_nav=false
			manual=prefs.delay
			movement_noise=0.
		return
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed and not e.echo):
		switch_source(false)
		if e is InputEventMouseButton:
			nav.keyboard_nav=false
			return
		if disconnected:
			get_viewport().set_input_as_handled()
			if e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE,KEY_E,KEY_KP_ENTER]: resume()
			return
		if g.mode=="talk" and e.keycode in [KEY_H,KEY_R] and not quick_help:
			get_viewport().set_input_as_handled()
			g.action("talk_reply" if e.keycode==KEY_R else "hear")
			return
		if g.mode in ["talk","play","activity","read_reward"] and g.speech.busy() and e.keycode in [KEY_F5,KEY_F6,KEY_F7]:
			get_viewport().set_input_as_handled()
			g.action({KEY_F5:"voice_replay",KEY_F6:"voice_hold",KEY_F7:"voice_stop"}[e.keycode])
			return
		if e.keycode==KEY_F1:
			get_viewport().set_input_as_handled()
			if quick_help: close_help()
			else: show_help()
			return
		if e.keycode in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT] and g.mode in ["read_sign","read_album","read_note","read_kites"]:
			get_viewport().set_input_as_handled()
			g.reading.step_word(1 if e.keycode==KEY_BRACKETRIGHT else -1)
			return
		var parent_nav=g.mode=="parents" and g.ui.parent_page.unlocked and (g.ui.parent_page.panel in ["","reading_reset","export"]) and not g.ui.parent_page.profile_page.dialog
		var menu_keys=(parent_nav or g.mode in ["title","pause","explorers"] or (g.mode=="bag" and e.keycode!=KEY_TAB) or g.mode.begins_with("read_")) and (e.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB] or ((nav.keyboard_nav or g.mode=="explorers" or g.mode.begins_with("read_")) and e.keycode in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]))
		if menu_keys or g.mode.begins_with("ctl_") or purchase:
			get_viewport().set_input_as_handled()
			var key=e.keycode
			if key==KEY_F9 and not purchase: panel.restore()
			elif key==KEY_ESCAPE: back()
			elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: nav.activate()
			elif key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB]:
				nav.keyboard_nav=true
				nav.move({KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN,KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT}.get(key,Vector2.RIGHT))
			return
		nav.keyboard_nav=false

func motion(e):
	var axis=int(e.axis)
	var value=clampf(e.axis_value,-1.,1.)
	if axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		var key="lt" if axis==JOY_AXIS_TRIGGER_LEFT else "rt"
		if e.device!=active and value<.62: return
		if e.device!=active:choose_device(e.device)
		if key=="lt": raw_lt=value
		else: raw_rt=value
		if value>=.62:edge(e.device,key,true)
		elif value<.32:edge(e.device,key,false)
		return
	if axis<0 or axis>3:return
	var limit=prefs.dead_left if axis<2 else prefs.dead_right
	if e.device!=active:
		if absf(value)<maxf(.34,limit*.01+.1):return
		choose_device(e.device)
	match axis:
		JOY_AXIS_LEFT_X: raw_left.x=value
		JOY_AXIS_LEFT_Y: raw_left.y=value
		JOY_AXIS_RIGHT_X: raw_right.x=value
		JOY_AXIS_RIGHT_Y: raw_right.y=value
	var amount=raw_left.length() if axis<2 else raw_right.length()
	if amount<=maxf(.09,limit*.01):
		if axis<2: wait_left=false
		else: wait_right=false
	if disconnected:return
	if amount>=maxf(.25,limit*.01+.07) and not (wait_left if axis<2 else wait_right): switch_source(true)

func edge(id:int,physical_key:String,down:bool):
	if id!=active:
		if not down:return
		choose_device(id)
	if down==held.get(physical_key,false):return
	held[physical_key]=down
	var key=bindings.find_key(physical_key) if physical_key in KEYS else physical_key
	# The rescue gesture uses physical stick clicks even when, for example,
	# the player has swapped Back and the right stick. Resolve single clicks
	# on release while on a settings page so both presses can be recognized.
	if not disconnected and physical_key in ["ls","rs"] and (g.mode.begins_with("ctl_") or physical_key in pending_clicks):
		if down:
			switch_source(true)
			pending_clicks[physical_key]=key
			stick_chord=held.get("ls",false) and held.get("rs",false)
		else:
			if not stick_chord and physical_key in pending_clicks:press(pending_clicks[physical_key])
			pending_clicks.erase(physical_key)
			if not pending_clicks:stick_chord=false
		return
	if not down:
		if key=="view" and hold_view>=0. and not disconnected:
			hold_view=-1.
			press("view")
		if key==pressed_direction:
			held_dir=Vector2.ZERO
			pressed_direction=""
		return
	switch_source(true)
	movement_noise=0.
	if disconnected:
		if key in ["a","start"]: resume()
		return
	if key=="view":
		hold_view=0.
		return
	if key in DIR:
		var d=DIR[key]
		if pressed_direction and DIR[pressed_direction]==-d:
			held_dir=Vector2.ZERO
			return
		pressed_direction=key
		held_dir=d
		timer=.43
		direction(d,false)
		return
	press(key)

func menu_changed():
	menu_age=0.
	if last_screen==g.mode:return
	last_screen=g.mode
	orbit=Vector2.ZERO
	recenter=0.
	held_dir=Vector2.ZERO
	pressed_direction=""
	wait_left=raw_left.length()>.25
	wait_right=raw_right.length()>.26
	if g.mode!="build": build_options=false


func ids()->Array:
	nav.rebuild()
	return nav.buttons.keys()
func focus_id()->String:
	nav.rebuild()
	return nav.selected
func neighbor(id:String,d:Vector2)->String:return nav.neighbor(id,d)

func _physics_process(dt):
	if not is_instance_valid(g) or g.replacing:return
	clock+=dt
	menu_age+=dt
	if disconnected:return
	if hold_view>=0.:
		hold_view+=dt
		if hold_view>=.7:
			hold_view=-1.
			if quick_help:close_help()
			else:show_help()
	if g.mode.begins_with("ctl_"):
		panel.tick(dt)
		if held.get("ls",false) and held.get("rs",false):
			reset_timer+=dt
			if reset_timer>=2.:
				reset_timer=-10.
				panel.restore()
		else: reset_timer=0.
	nav.rebuild()
	if controller and g.mode!="play":
		var raw=move_stick()
		var vec=Vector2.ZERO
		if pressed_direction and held.get(pressed_direction,false): vec=DIR[pressed_direction]
		elif raw.length()>(.27 if held_dir!=Vector2.ZERO else .49):
			vec=Vector2(signf(raw.x),0) if absf(raw.x)>absf(raw.y) else Vector2(0,signf(raw.y))
		if vec!=held_dir:
			held_dir=vec
			timer=.43
			if vec: direction(vec,true)
		elif vec:
			timer-=dt
			if timer<=0:
				direction(vec,not pressed_direction)
				timer=.18
		if g.mode in ["home_decor","build"]: orbit_view(dt)
	nav.refresh()

func camera(dt):
	var p=g.player
	manual=maxf(0.,manual-dt)
	if not controller or not focused or g.mode!="play": return
	var v=look_stick()
	if v.length()>.01:
		recenter=0.
		manual=prefs.delay
		p.turn(v.x*dt*(prefs.horizontal*.064),v.y*dt*prefs.vertical*.057*(-1 if prefs.invert else 1))
		p.pitch=clampf(p.pitch,.095,1.01)
		return
	if recenter>0:
		p.yaw=lerp_angle(p.yaw,0. if g.on_bridge() else p.model.rotation.y,1.-exp(-dt*8.))
		p.pitch=lerpf(p.pitch,.39,1.-exp(-dt*8.))
		recenter-=dt
		return
	var mv=move_stick()
	if not prefs.assist or not prefs.follow or manual>0 or g.on_bridge() or g.inside or mv.y>-.17:return
	# Steer towards forward travel only. A sustained strafe or a backwards
	# step must not take the view away from the object being approached.
	var weight=smoothstep(.42,.93,-mv.normalized().y)*smoothstep(.1,.6,mv.length())
	if g.nearby and g.nearby!="pets_open": weight*=.24
	# Follow the requested travel angle. The animated rig can still be
	# finishing a previous turn when the stick changes direction.
	var delta=atan2(-mv.x,-mv.y)
	if absf(delta)<1.2:
		p.yaw+=clampf(delta*1.38,-.83,.83)*weight*dt
		p.pitch=lerpf(p.pitch,.39,weight*dt*.88)

func orbit_view(dt):
	var v=look_stick()
	if v:
		orbit.x=clampf(orbit.x-v.x*dt*1.27,-.62,.62)
		orbit.y=clampf(orbit.y+v.y*dt*.67*(-1 if prefs.invert else 1),-.13,.24)
	if orbit==Vector2.ZERO: return
	var decor=g.mode=="home_decor"
	var center=Vector3(-15.55,0,6.71) if decor else Vector3(-13.7,1,18)
	var offset=Vector3(0,10.22,6.49) if decor else Vector3(0,12.5,6.1)
	g.player.look(center+offset.rotated(Vector3.RIGHT,-orbit.y).rotated(Vector3.UP,orbit.x),center)

func direction(d:Vector2,stick:bool):
	if g.mode=="play":
		if g.player.ride>=0:return
		if d==Vector2.UP:g.action("missions")
		elif d==Vector2.DOWN:g.action("pets_open")
		elif d==Vector2.LEFT:g.action("hear")
		elif d==Vector2.RIGHT:g.action("face")
		return
	if g.mode=="build" and not build_options:
		g.square=(g.square+Vector2i(d)).clamp(Vector2i.ZERO,Vector2i(3,3))
		g.move_cursor()
	elif stick and g.mode=="home_decor" and g.home.selected:
		var h=g.home
		var choices=h._spot_set(h.selected)
		var best=-1
		var score=INF
		for idx in choices:
			if idx==h.idx or not h.can_place(h.selected,idx):continue
			var v=h.SLOTS[idx]-h.SLOTS[h.idx]
			var diff=Vector2(v.x,v.z)
			var cost=diff.length()*(1.24-diff.normalized().dot(d))
			if cost<score and diff.dot(d)>.02:
				best=idx
				score=cost
		if best<0:
			var step=1 if d.x+d.y>0 else -1
			for n in range(1,choices.size()):
				var idx=choices[posmod(choices.find(h.idx)+step*n,choices.size())]
				if h.can_place(h.selected,idx):
					best=idx
					break
		if best>=0:
			g.action("home_spot/"+str(best))
			nav.rebuild()
			nav.select("home_place")
	else:
		nav.move(d)

func back():
	var m=g.mode
	if m=="pad_confirm": close_buy(false)
	elif m.begins_with("ctl_"): panel.back()
	elif m=="parents":g.ui.parent_page._command("back")
	elif m=="activity":
		g.action("q_hide" if g.quiz.tier in [1,2] else "q_exit")
	elif m=="build" and build_options: build_options=false;nav.dirty=true
	elif m=="home_decor" and g.home.selected: g.action("home_cancel")
	elif m.begins_with("home_"): g.action("home_exit")
	elif m.begins_with("pets_"):g.action("pets_back" if m in ["pets_visit","pets_name","pets_short"] else "pets_exit")
	elif m.begins_with("read_"):g.action("read_exit")
	elif m.begins_with("outing_"):g.action("outing_cancel")
	elif m in ["settings","help"]:g.action("back")
	elif m=="play":
		if g.on_bridge():
			if g.d.lamp: g.action("skip_replay")
			else:g.guide("free")
	elif m!="title":g.action("close")
	nav.dirty=true

func press(key:String):
	if acting or g.replacing:return
	if Engine.get_physics_frames()==activated_at:return
	activated_at=Engine.get_physics_frames()
	acting=true
	dispatch(key)
	acting=false
	nav.rebuild()
	nav.refresh()

func dispatch(key:String):
	var m=g.mode
	nav.rebuild()
	if key=="b":
		back()
		return
	if m=="play":
		if g.player.ride>=0 and key!="start":return
		match key:
			"a":
				if g.on_bridge():
					if g.lane()>=0: g.action("use")
				else: g.player.jump=true
			"x","rt":
				if not g.on_bridge(): g.action("use")
			"y":g.action("bag")
			"ls":running=not running
			"rs":recenter=.75;manual=prefs.delay
			"start":g.action("pause")
			"view":g.action("atlas")
			"rb":
				if g.on_bridge():g.action("tip")
				elif g.inside:g.action("home_edit")
				else:g.action("face")
			"lb":g.action("hear")
			"lt":
				if g.inside:g.action("home_edit")
				else:g.action("face")
		return
	if m=="build":
		match key:
			"rt":g.action("place")
			"lt":g.action("remove")
			"x":g.action("wall")
			"y":build_options=not build_options;nav.dirty=true
			"ls","rs":orbit=Vector2.ZERO;g.show_mode("build")
			"a":
				if build_options:nav.activate()
				else:g.action("place")
			"lb","rb":g.action("color"+str(posmod(g.paint+(-1 if key=="lb" else 1),5)))
		return
	if key=="a":
		if nav.selected in ["pad_buy","profile/confirm","ctl_apply","pets_confirm","confirm"] and menu_age<.22:return
		nav.activate()
		return
	if m=="pad_confirm":return
	if key in ["lb","rb"]:
		var step=1 if key=="rb" else -1
		if m in ["read_sign","read_album","read_note","read_kites"]:
			g.reading.step_word(step)
			return
		if m.begins_with("ctl_"):
			if m!="ctl_test": panel.page(step)
		elif m=="parents":
			var p=g.ui.parent_page
			if p.unlocked and p.panel=="" and not p.profile_page.dialog and not g.profiles.blocked:
				var to=posmod(p.section+step,p.TABS.size())
				p._command("tab/"+str(to))
				nav.rebuild()
				nav.select("tab/"+str(to))
			else:nav.cycle(step)
		elif m=="home_store":g.action("home_right" if step==1 else "home_left")
		elif m=="home_decor":
			if g.home.selected:
				if step==-1:g.home.turn=posmod(g.home.turn+2,4)
				g.action("home_rotate")
			else:g.action("home_right" if step==1 else "home_left")
		elif m=="activity":
			if g.quiz.tier==2:
				var tools=["Frames","Tens","Line"]
				g.action("q_tool_"+tools[posmod(tools.find(g.quiz.tool)+step,3)])
			elif key=="rb" and "q_tools" in ids():g.action("q_tools")
			elif key=="rb" and "q_hint" in ids():g.action("q_hint")
			elif key=="lb":g.action("q_hear")
		else:nav.cycle(step)
		return
	match m:
		"bag":
			if key=="y":back()
			if key=="view":g.action("atlas")
		"atlas":
			if key=="view":back()
			if key=="y":g.action("map_hear")
		"pause":
			if key=="start":back()
		"activity":
			if key=="start" and "q_check" in ids():g.action("q_check")
			if key=="x" and "q_digitErase" in ids():g.action("q_digitErase")
			if key=="y":g.action("q_hear")
			if key in ["lt","rt"]:
				if g.quiz.tier==2:g.action("q_n1" if key=="rt" else "q_n-1")
				elif "q_increase" in ids():g.action("q_increase" if key=="rt" else "q_decrease")
		"talk":
			if key=="y":g.action("hear")
			if key=="x":g.action("close")
		"home_decor":
			if key=="rt" and g.home.selected:g.action("home_place")
			if key=="lt" and g.home.selected:g.action("home_away")
			if key=="x":
				if g.home.selected:g.action("home_color")
				elif nav.selected.begins_with("home_item/"):g.action(nav.selected)
			if key=="y":
				for id in nav.buttons:
					if id.begins_with("home_item/"):nav.select(id);break
			if key=="rs":orbit=Vector2.ZERO;g.ui.render(g)
		"home_store":
			if key=="x":g.action("home_color")
			if key=="rt" and "home_buy" in ids():confirm_buy()
			if key=="lt":g.action("home_rotate")
		"parents":
			if key=="x" and "erase" in ids():g.ui.parent_page._command("erase")
		_:
			if key=="y" and m.begins_with("pets_"):g.action("pets_hear")
			if key=="y" and m.begins_with("read_"):g.action("read_instructions")
			if key=="y" and m.begins_with("outing_"):g.action("outing_hear")

func _overlay(mode:String):
	saved_views.append({"mode":g.mode,"ui":g.ui,"focus":nav.selected,"options":build_options,"orbit":orbit})
	g.ui.hide()
	g.mode=mode
	g.ui=preload("res://ui.gd").new()
	g.add_child(g.ui)
	g.ui.render(g)
	nav.dirty=true

func _return_view():
	var saved_view=saved_views.pop_back()
	g.ui.hide()
	g.ui.queue_free()
	g.mode=saved_view.mode
	g.ui=saved_view.ui
	g.ui.show()
	panel.u=g.ui
	build_options=saved_view.options
	nav.dirty=true
	nav.rebuild()
	orbit=saved_view.orbit
	nav.select(saved_view.focus)

func show_help():
	if quick_help:return
	if g.mode=="parents" and g.ui.parent_page.profile_page.picker:return
	quick_help=true
	_overlay("ctl_guide")

func close_help():
	if not quick_help:return
	quick_help=false
	_return_view()

func confirm_buy():
	if purchase or g.mode!="home_store" or g.home.selected not in g.Economy.PRICES:return
	purchase=true
	_overlay("pad_confirm")

func close_buy(buy:bool):
	if not purchase:return
	purchase=false
	_return_view()
	if buy:
		g.action("home_buy")
		buzz()

func draw_buy():
	var u=g.ui
	var item=g.home.selected
	var cost=g.Economy.PRICES[item]
	u.card(0,0,1280,720,Color("08233daa"),0,0)
	u.card(295,180,690,360,u.PAPER,30)
	u.txt("Buy "+g.home.F.NAMES[item]+"?",314,217,652,70,34,u.INK,true,true)
	u.txt("%d coins     •     You have %d"%( [cost,g.d.coins]),311,302,658,57,26,u.TIDE)
	u.btn("Keep looking",343,406,283,72,"pad_cancel",u.MINT,23)
	u.btn("Buy for %d coins"%cost,654,406,281,72,"pad_buy",u.GOLD,23)

func disconnect_overlay():
	if disconnected:return
	disconnected=true
	nav.refresh()
	get_tree().paused=true
	overlay=preload("res://ui.gd").new()
	add_child(overlay)
	overlay.g=g
	overlay.layer=60
	var u=overlay
	u.card(0,0,1280,720,Color("08233dbc"),0,0)
	u.card(234,162,812,403,u.PAPER,31)
	u.banner("GAME PAUSED",502,134,276)
	u.txt("Let’s reconnect!",246,212,788,78,43,u.INK,true,true)
	u.txt("Your game is safe. Connect a controller or use the keyboard.",259,296,762,55,23,u.INK)
	u.txt("Press the pause button or Enter, or click below.",268,353,744,52,21,u.TIDE)
	u.btn("Keep playing",426,436,428,76,"pad_resume",u.GOLD,29)

func resume():
	if not disconnected:return
	disconnected=false
	get_tree().paused=false
	overlay.queue_free()
	overlay=null
	menu_age=0.
	wait_left=raw_left.length()>.18
	wait_right=raw_right.length()>.20
	nav.dirty=true
	nav.rebuild()

func tips():
	var m=g.mode
	if m=="play":
		if g.notice_time>0 or g.first_steps:return ""
		if g.on_bridge():
			var hint="    •    {rb}  Hint" if g.d.settings.hints else ""
			return expand("{a}  Choose"+hint+"    •    {b}  Leave bridge")
		if g.inside:return expand("{x}  Use    •    {lt}  Decorate    •    ↓  Buddy")
		if running:return expand("{ls}  Run on    •    {rs}  Center view")
		if not g.nearby:return ""
		return expand("{y}  Bag      •      {view}  Map      •      Hold {view}  Help")
	if m=="title":return expand("{a}  Choose     •     Hold {view}  Controller guide")
	if m=="build" and not build_options:return expand("{lt}  Remove    •    {rt}  Place    •    {lb}/{rb}  Color    •    {x}  Puzzle    •    {y}  Options    •    {b}  Done")
	if m=="home_decor":return expand("Stick  Move    •    {lb}/{rb}  Turn    •    {x}  Color    •    {rt}  Place    •    {lt}  Store    •    {b}  Cancel")
	if m=="home_store":return expand("{a}  Select    •    {lb}/{rb}  Page    •    {x}  Color    •    {rt}  Buy    •    {b}  Exit")
	if m=="activity" and not g.quiz.finished and g.quiz.tier<3:
		if g.quiz.tier==2:return expand("{a}  Choose    •    {lb}/{rb}  Tools    •    {lt}/{rt}  Count    •    {y}  Listen    •    {b}  Hide")
		var t="{a}  Select    •    {y}  Listen"
		if g.quiz.q.choices.is_empty():t+="    •    {x}  Erase"
		if not g.quiz.active_board:t+="    •    {start}  Check"
		if g.d.settings.hints:t+="    •    {rb}  "+("Tools" if g.quiz.tier else "Hint")
		return expand(t+"    •    {b}  Back")
	if m=="parents" and not g.ui.parent_page.panel and not g.ui.parent_page.profile_page.dialog:return expand("{lb}/{rb}  Sections    •    {a}  Choose    •    {b}  Back")
	if m.begins_with("ctl_") and not quick_help and m not in ["ctl_test","ctl_confirm"]:return expand("{a}  Choose    •    {b}  Back    •    {lb}/{rb}  Tabs    •    Hold both sticks 2 seconds to reset")
	return expand("{a}  Choose      •      {b}  Back")
