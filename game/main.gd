extends Node3D

const Economy=preload("res://economy.gd")
var reading=preload("res://story_trail.gd").new()
var lineup
var story=preload("res://story.gd").new()
var home=preload("res://home.gd").new()
var pets=preload("res://pets.gd").new()
var outing=preload("res://outing.gd").new()
var route:String:
	get: return d.route
	set(value): d.route=value
var areas={}
const Toys=preload("res://playthings.gd")
const Progress=preload("res://progress.gd")
const Challenge=preload("res://challenge.gd")
var quiz:=Challenge.new()
var bridge_question:Dictionary={}
var day_timer:=0.0
var celebration:=0.0
var last_speech:=""
const PIP=Vector3(1.65,0,10.0)
const DOOR=Vector3(0,0,-21.11)
const SLIDE=Vector3(11.5,0,11.55)
const LADDER=Vector3(11.5,0,2.6)
const LAMP=Vector3(-14,0,6.1)
const START=Vector3(0,.06,14)
var player=preload("res://explorer.gd").new()
var harbor=preload("res://harbor.gd").new()
var props=preload("res://props.gd").new()
var toys=Toys.new()
var pip=preload("res://pip.gd").new()
var lighting=preload("res://sunlight.gd").new()
var sound=preload("res://sounds.gd").new()
var ui=preload("res://ui.gd").new()
var record
var d:Dictionary
var mode:="title"
var parent_menu:="title"
var voice:=""
var speech=preload("res://speech.gd").new()
var session=preload("res://play_session.gd").new()
var chatter:={}
var response:=""
var responding:=false
var dialogue=preload("res://dialogue.gd").new()
var caption:=""
var caption_role:=""
var line:=""
var first_steps:=true
var notice:=""
var notice_time:=0.0
var idle_save:=0.0
var elapsed:=0.0
var paint:=0
var square=Vector2i(1,2)
var nearby:=""
var inside:=false
var bridge_hud:=false
var retry:=0.0
var brake:=0.0
var old_pos=START
var respawn=START
var offer:=false
var muted=false
var testing_path:=""
var profiles
var selected_profile:="player"
var profile_notice:=""
var replacing:=false
var pad=preload("res://input_router.gd").new()

func _ready():
	if DisplayServer.get_name()=="Windows":
		var icon=preload("res://harbor_icon.gd").image(64)
		if icon:DisplayServer.set_icon(icon)
	if OS.get_cmdline_user_args().has("--check-launch"):
		testing_path=OS.get_executable_path().get_base_dir().path_join("launch-test/")
	profiles=preload("res://profiles.gd").new(testing_path if testing_path else "user://",selected_profile)
	record=profiles.open_player()
	d=record.data
	player.wear(d.explorer)
	quiz.setup(self)
	for obj in [lighting,harbor,props,toys,pip,player,sound,ui]: add_child(obj)
	add_child(story)
	story.setup(self)
	areas={"home":home,"pets":pets,"outing":outing,"read":reading}
	for node in areas.values():
		add_child(node)
		node.setup(self)
	add_child(speech)
	var voice_start=Time.get_ticks_usec()
	speech.setup(self)
	var voice_ms=(Time.get_ticks_usec()-voice_start)*.001
	voice="Kristin" if speech.index else ""
	sync_world()
	toys.rebuild(d.blocks)
	audio_settings()
	add_child(pad)
	pad.setup(self)
	pip.position=PIP
	player.position=START
	show_mode("title")
	if OS.get_cmdline_user_args().has("--check-launch") and OS.get_cmdline_user_args().has("--check-controls"):
		_check_controls.call_deferred(voice_ms)

# A replacement scene clears every transient reference, from room undo and
# pet animations to current questions and PIN state. Only the session selects
# Testing. A normal launch always starts on Explorer.
func profile_action(op:String,path:String="")->bool:
	if replacing or mode!="parents" or not is_instance_valid(ui.parent_page) or not ui.parent_page.unlocked:
		return false
	if not profiles.perform(op,path,record): return false
	if op=="export": return true
	replacing=true
	record.locked=true
	var message={
		"guest":profiles.label()+" is ready.",
		"switch":profiles.label()+" is ready.",
		"copy":"Progress was copied to Parent Testing.",
		"assign_player":"Previous save assigned to player one.",
		"assign_testing":"Previous save assigned to Parent Testing. Player one starts fresh.",
		"adventure":"Adventure reset for "+profiles.label()+".",
		"reading":"Reading reset for "+profiles.label()+".",
		"math":"Math history reset for "+profiles.label()+".",
		"entire":"Profile reset for "+profiles.label()+".",
		"import":"Save imported for "+profiles.label()+".",
		"restore":"Backup restored for "+profiles.label()+"."
	}
	_replace_profile.call_deferred(message[op])
	return true

func _replace_profile(message:String):
	var tree=get_tree()
	var parent=get_parent()
	var current=tree.current_scene==self
	var fresh=get_script().new()
	fresh.name=name
	fresh.testing_path=testing_path
	fresh.muted=muted
	fresh.selected_profile=profiles.active
	fresh.profile_notice=message
	parent.remove_child(self)
	parent.add_child(fresh)
	fresh.pad.continue_session(pad)
	if current: tree.current_scene=fresh
	queue_free()

# Opt-in packaged smoke check. Inputs are delivered only to this game viewport
# and the test flag above confines even a release executable to launch-test/.
func _check_controls(voice_ms:float):
	await RenderingServer.frame_post_draw
	var title_ms=Time.get_ticks_msec()
	var at_title=mode=="title"
	await get_tree().create_timer(.4).timeout
	var passed=true
	var modes=["play","atlas","play","missions","play","pause","play"]
	var keys=[KEY_ENTER,KEY_M,KEY_ESCAPE,KEY_P,KEY_ESCAPE,KEY_ESCAPE,KEY_ESCAPE]
	for i in keys.size():
		for state in [true,false]:
			var e=InputEventKey.new()
			e.keycode=keys[i]
			e.pressed=state
			get_viewport().push_input(e,true)
		await get_tree().process_frame
		passed=passed and mode==modes[i]
	passed=passed and speech.played==0
	# Press the same on-screen Hear control used with a mouse.
	for state in [true,false]:
		var click=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=Vector2(476,51)
		click.pressed=state
		get_viewport().push_input(click,true)
	await get_tree().create_timer(.55).timeout
	var heard=last_speech
	var speaking=speech.busy()
	# The extracted-build check only runs in the isolated launch-test folder.
	# Exercise the exported InputMap through the same viewport as live input.
	var pad_ok=true
	pad.sim_connect(207,"Xbox Wireless Controller")
	for step in [[JOY_BUTTON_Y,"bag"],[JOY_BUTTON_B,"play"],[JOY_BUTTON_START,"pause"],[JOY_BUTTON_B,"play"]]:
		await get_tree().physics_frame
		for down in [true,false]:
			var button=InputEventJoypadButton.new()
			button.device=207
			button.button_index=step[0]
			button.pressed=down
			get_viewport().push_input(button,true)
		pad_ok=pad_ok and pad.controller and mode==step[1]
	var report=FileAccess.open(testing_path+"checks.json",FileAccess.WRITE)
	report.store_string(JSON.stringify({"title":at_title,"title_ms":title_ms,"audio_ms":voice_ms,"pid":OS.get_process_id(),"version":ProjectSettings.get_setting("application/config/version"),"controls":passed,"pad":pad_ok,"speech":speaking,"heard":heard,"voice":voice,"mode":mode}))
	report.close()
	get_tree().quit()

func earn():
	player.model.react("delighted")
	d.coins+=Economy.PAY

func pay(price:int)->bool:
	if price<1 or d.coins<price: return false
	d.coins-=price
	return true

func module_for(id:String):
	if "_" in id: return areas.get(id.get_slice("_",0))
	return null

func guide(key:String):
	if route=="read" and key!="read" and reading.active():
		session.leave()
		reading.R._event(reading.r,reading.k,"exit")
	if on_bridge() and key!="story":
		# Park on the town side without spending an attempt or a checkpoint.
		player.position=Vector3(0,.04,-1.27)
		player.velocity=Vector3.ZERO
		respawn=player.position
		brake=0
		retry=0
	route=key
	show_mode("play")
	if key!="free":
		player.face(goal_pos())
		if on_bridge(): player.yaw=0
		follow_cam(1.)
	save()

func title_view():
	player.position=Vector3(.77,.02,12.5)
	player.model.visible=true
	player.model.rotation.y=PI-.3
	pip.position=Vector3(1.96,0,12.03)
	pip.rotation.y=PI-.45
	player.look(Vector3(0,1.16,16.4),Vector3(-.57,1.032,12.3))

func resume_position():
	var a=d.position
	var saved=Vector3(a[0],a[1],a[2])
	if absf(saved.x)>26.8 or saved.z>29.9 or saved.z< -31 or saved.y<-.1: saved=START
	if saved.z< -3.5 and saved.z> -16.5 and absf(saved.x)<(3.45 if saved.z< -4.0 else 2.88): saved=checkpoint()
	if on_plot(saved): saved=Vector3(-12,.12,22.1)
	player.position=saved
	player.model.rotation.y=0
	player.pitch=.248
	player.yaw=0
	player.velocity=Vector3.ZERO
	respawn=saved
	pip.position=PIP
	pip.rotation.y=PI
	first_steps=not d.meet

func save():
	if mode not in ["title","settings","help","parents","explorers"] and player.ride<0 and not module_for(mode) and player.position.y>=-.02:
		var p=player.position if player.is_on_floor() else respawn
		if p.y>2.7 or on_plot(p): p=respawn
		d.position=[p.x,maxf(.02,p.y),p.z]
	record.save()
	if record.failed:session.event("save_error")

func audio_settings():
	sound.music=d.music and not muted
	sound.fx=d.fx and not muted
	sound.music_gain=d.music_volume*.01
	sound.fx_gain=d.fx_volume*.01
	if not d.settings.voice or d.voice_volume==0:speech.cancel()

# Only explicit controls can request a recording.
func say(text:String,requested:bool,start:=0,end:=-1)->bool:
	if not requested:return false
	last_speech=text
	if muted:return false
	if not d.settings.voice or d.voice_volume<=0:
		announce("Narration is off.",2.)
		return false
	if speech.request(text,start,end):return true
	if mode.begins_with("read_"):
		reading.message="Audio unavailable. You can still read this page."
		reading.stop_reading()
		ui.render(self)
	else:announce("Audio unavailable. You can still read along.",3.)
	return false

func gesture_for(who:String):
	var actor=pip if who=="Pip" else player.model
	actor.explain()
	actor.react({"Figby":"thinking","Slyder":"delighted","Bloomie":"curious","Pip":"surprised"}.get(who,"encouraging"))
	if who in ["Ripple","Pip"] and actor.gesture<0:actor.signature()

func remark(who:String,text:String,force:=false):
	if not force and (elapsed<chatter.get(text,-1.) or (speech.busy() and not speech.fading)):return
	chatter[text]=elapsed+42.
	caption=text
	caption_role=who
	gesture_for(who)
	if mode=="play":announce(who+"  •  "+text,4.)

func explorer_name()->String:
	return d.explorer.id.capitalize()

func celebrate_story(k:int):
	var who=explorer_name()
	if k==3:
		var line="Ah! There it is! Right where I left it. Probably."
		if line in dialogue.recent:line=dialogue.pick("Pip","solved")
		else:dialogue.recent.push_front(line)
		remark("Pip",line,true)
	elif dialogue.enabled(self):
		remark(who,dialogue.pick(who,"win"+str(k)),true)

func mark_goal():
	if record.learn.celebrate:
		celebration=3.4
		sound.play(88,.65)
		ui.celebrate()

func announce(s:String,secs:=2.8):
	notice=s
	notice_time=secs
	ui.set_toast(s)

func sync_world():
	story.sync()
	for i in 2: toys.gear_nodes[i].visible=i not in d.found
	for i in 3:
		if i in d.ducks:
			toys.duck_nodes[i].position=Toys.NEST+Vector3(i*.86-.86,.10,-.52)
	for i in toys.shell_nodes.size(): toys.shell_nodes[i].visible=i not in d.shells
	toys.wheels[0].visible=d.gears==2
	for i in 3: toys.lanterns[i].visible=[d.gears==2,d.apples==3,d.fed==2][i]
	harbor.set_lit(d.lit)
	props.set_lamp(d.lamp)
	toys.festival.visible=d.lit
	toys.fill_scale(d.apples==3 and not (mode=="activity" and quiz.q.skill=="balance"))
	refresh_paths()
	lighting.sun.shadow_enabled=d.quality>0
	get_viewport().msaa_3d=Viewport.MSAA_2X if d.quality else Viewport.MSAA_DISABLED

func powered():
	return d.gears==2 and d.apples==3 and d.fed==2

func refresh_paths():
	bridge_question=d.pending.get("bridge",{})
	toys.refresh_bridge(d.rows,bridge_question.get("choices",[]))

func bind_bridge():
	bridge_question=record.learn.get_question("bridge","bridge")
	refresh_paths()

# A walk previews a path. Only E or the confirmation button scores it.
func lane():
	var p=player.position
	if not on_bridge() or retry>0 or not player.is_on_floor(): return -1
	var progress=-p.z-4.0*d.rows
	if progress<4.44 or progress>7.63: return -1
	var index=roundi(p.x/1.97)
	if absi(index)>1 or absf(p.x-index*1.97)>.84: return -1
	return index+1

func on_bridge():
	var pos=player.position
	return powered() and d.rows<3 and pos.z< -2.93 and pos.z> -16.65 and absf(pos.x)<(3.45 if pos.z< -4.0 else 2.88)

func on_plot(p):
	return absf(p.x+12)<3.3 and absf(p.z-18)<3.3

func checkpoint():
	return Vector3(0,.08,-3.79-4*d.rows)

func show_mode(next:String):
	if mode=="explorers" and next!="explorers":
		lineup.queue_free()
		lineup=null
	if next in ["help","settings","parents"]: parent_menu=mode
	if mode!=next:
		speech.cancel()
		caption=""
		caption_role=""
		response=""
		responding=false
	if mode!=next and mode.begins_with("read_"):reading.stop_reading()
	mode=next
	if next!="talk": offer=false
	notice_time=0
	toys.cursor.visible=mode=="build"
	toys.canopy.visible=true
	# Keep decorative fruit and past builds out of unanswered replays too.
	toys.fill_scale(d.apples==3 and not (mode=="activity" and quiz.q.skill=="balance"))
	toys.blocks.visible=mode!="activity"
	# One mascot at the pond. Story pickups never depict a math quantity.
	toys.pond_friend.visible=mode!="activity"
	for duck in toys.duck_nodes: duck.visible=mode!="activity"
	if next=="title": title_view()
	if mode!="play":
		player.model.visible=true
		player.jump=false
		player.velocity=Vector3.ZERO
	match mode:
		"talk":
			player.model.react("curious",4.)
		"activity":
			activity_camera(quiz.q.skill)
		"build":
			player.model.visible=false
			player.look(Vector3(-13.7,13.5,24.1),Vector3(-13.7,1,18))
			move_cursor()
		"play":
			player.model.visible=true
			bridge_hud=on_bridge()
			if bridge_hud: bind_bridge()
			follow_cam(1.0)
		"finish":
			player.look(Vector3(2,5,-11),Vector3(2,5.75,-25))
	ui.render(self)
	if mode=="play": refresh_hud()

func activity_camera(skill):
	# Keep the actual harbor on screen. The task panel occupies the right half.
	player.model.visible=false
	if quiz.active_board: return
	match skill:
		"balance":
			player.look(Vector3(12,3.0,15.8),Vector3(9.42,2.0,21))
		"gear":
			player.look(Vector3(-3.7,2.66,3.38),Vector3(-1.17,1.36,-1.5))
		"wall","measure","shape":
			player.look(Vector3(-12,7.9,23.9),Vector3(-7.6,1.1,17.3))
		"duck","subtraction","missing_sub":
			player.look(Vector3(19.55,1.17,18.28),Vector3(20.68,.60,16.3))
		"money","place":
			player.look(Vector3(0,3.8,16.6),Vector3(-5.6,2.7,26))
		_:
			player.look(Vector3(4.6,5.1,-10.2),Vector3(9.4,4.7,-24))

func talk(words:String):
	line=words
	show_mode("talk")
	gesture_for("Pip")
	if line.begins_with("HIC!"):
		response={"Rudder":"Come on! Let's see what's over there!","Bloomie":"Look! They go behind the flowers!","Figby":"Let's take another look at that clue.","Ripple":"Wait! There's something shiny by the water!","Slyder":"Race you there!"}[explorer_name()]
		ui.render(self)

func gap(a,b):
	return Vector2(a.x-b.x,a.z-b.z).length()

func goal():
	if on_bridge(): return ["Cross the glass bridge",checkpoint()+Vector3.FORWARD]
	if player.position.z< -4 and route not in ["free","story"]: return ["Cross back to town",Vector3(0,0,-2)]
	if inside and route not in ["free","home","story"]:
		return ["Leave by the front door",Vector3(-12,0,13.6)]
	match route:
		"read":return reading.target()
		"free": return ["Explore Sunbeam Harbor",START]
		"home","shop": return home.target(route)
		"pets","hunt": return pets.target(route)
		"mail","picnic","beach": return outing.target(route)
	return story_goal()

func story_goal():
	if not d.meet and d.found.size()<2 and not d.lit: return ["Meet Pip the puffin",PIP]
	if d.found.size()<2:
		var idx=0 if not 0 in d.found else 1
		return [("Find a gear by the cottage" if idx==0 else "Find a gear by the slide"),Toys.GEARS[idx]]
	if d.gears<2: return ["Operate the press" if d.chapter.press else "Power Pip’s gear press",Toys.MOTOR+Vector3.BACK]
	if d.apples<3: return ["Pull the fruit lever" if d.chapter.lever else "Balance the fruit baskets",Toys.MARKET+Vector3.FORWARD*1.6]
	for i in 3:
		if not i in d.ducks:
			return [["Find a duck by the cottage","Find a duck behind the slide","Find a duck by the shops"][i],Toys.DUCKS[i]]
	if d.rows<3: return ["Cross the glass bridge",checkpoint()+Vector3.FORWARD]
	if not d.lit:
		if player.position.z> -14: return ["Walk to the lighthouse",DOOR]
		if d.chapter.handle==0: return ["Find the brass handle",story.HANDLE]
		return [["", "Fit the handle", "Crack the pattern", "Turn the key"][d.chapter.handle],DOOR]
	if not d.lamp:
		if player.position.z< -4: return ["Take your lamp back to town",Vector3(0,0,-2)]
		if not inside: return ["Go inside your cottage",Vector3(-12,0,12)]
		return ["Place your lamp by the bed",LAMP]
	if "builder" not in d.earned: return ["Try a tower of 5 blocks",Toys.YARD]
	for i in Toys.SHELLS.size():
		if not i in d.shells: return ["Find a pink shell   %d / 6"%d.shells.size(),Toys.SHELLS[i]]
	return ["Explore, build or visit Pip",PIP]

func goal_pos(): return goal()[1]

func repeat_text(requested:bool):
	if not requested:return
	if mode=="talk":
		say(response if responding else line,true)
	elif mode=="activity":quiz.repeat(true)
	elif mode=="play":
		if on_bridge() and bridge_question:
			if say(bridge_question.spoken,true):session.event("math_narration")
		elif notice_time>0 and caption and notice.ends_with(caption):say(caption,true)
		elif notice_time>0 and not notice.begins_with("Audio unavailable") and not notice.begins_with("Narration is off"):say(notice,true)
		elif route=="free":say("Follow the paw prints. Or open your map!",true)
		else:say(goal()[0],true)

func interaction_distance(point:Vector3):
	var delta=point-player.position
	delta.y=0.
	var forward=Vector3.FORWARD.rotated(Vector3.UP,player.model.rotation.y)
	return delta.length()-.14*forward.dot(delta.normalized())*minf(1.,delta.length())

func near_action():
	var p=player.position
	var best=["","",INF]
	if reading.active():
		var story_action=reading.near(p)
		if story_action and story_action[0].begins_with("read_place"):return story_action
	if gap(p,LAMP)<1.23 and d.lit and not d.lamp: return ["lamp","Place my lamp",0.,LAMP]
	for area in areas.values():
		var entry=area.near(p)
		if entry and entry[2]<best[2]: best=entry
	for item in landmarks():
		var dist=gap(p,item[2])
		if dist<item[3]:
			var score=interaction_distance(item[2])
			if score<best[2]: best=[item[0],item[1],score,item[2]]
	if best[0]!="":
		if reading.active() and best[0].begins_with("outing_"):
			best[1]="Optional • "+best[1]
		return best
	if absf(p.x+12)<4.65 and absf(p.z-18)<4.42: return ["yard","Build with blocks",0.,Toys.YARD]
	if d.pets.get("kind","") and is_instance_valid(pets.friend) and pets.friend.visible and gap(p,pets.friend.position)<2.35:
		return ["pets_open","Play with "+d.pets.name,0.,pets.friend.position]
	return ["",""]

func landmarks():
	return [
		["pip","Talk to Pip",PIP,2.52],
		["motor","Spin the gears" if d.gears==2 else ("Operate the press" if d.chapter.press else "Use the gear press"),Toys.MOTOR,2.7],
		["apples","Roll apples" if d.apples==3 else ("Pull the lever" if d.chapter.lever else "Balance apples"),Toys.MARKET,3.19],
		["pond","Play with ducks" if d.fed==2 else "Duck pond",Toys.NEST,3.2],
		["slide","Ride the slide",SLIDE,2.34],["slide","Ride the slide",LADDER,2.12],
		["handle","Pick up handle",story.HANDLE,1.92 if d.chapter.handle==0 else 0.],
		["tower",["Find the handle","Fit the handle","Solve the pattern","Turn the key","Sound the horn"][d.chapter.handle],DOOR,2.72],
		["lamp","Place my lamp" if d.lit and not d.lamp else "Bedside table",LAMP,2.3]
	]

func refresh_hud():
	var arr=goal()
	ui.hint.text=arr[0]
	ui.wallet.text=str(d.coins)
	ui.deco.visible=inside and player.ride<0
	ui.pet_button.visible=d.pets.get("kind","")!="" and not on_bridge() and player.ride<0
	ui.face_button.text="Journal" if route=="read" and not on_bridge() else "Pets" if route=="free" and not on_bridge() else "Face clue"
	var closest=near_action()
	nearby=closest[0]
	ui.prompt.visible=nearby!="" and player.ride<0
	if reading.active() and nearby.begins_with("read_place") and reading.job.step in [0,3]:
		ui.hint.text=reading.C.TITLES[reading.k]
	ui.prompt.text=(pad.text("x") if pad.controller else "E")+"     "+closest[1]
	ui.target_pin.hide()
	if ui.prompt.visible and closest.size()>3 and not on_bridge() and not (reading.active() and nearby.begins_with("outing_")):
		var aim=closest[3]+Vector3.UP*(1.13 if nearby=="pets_open" or nearby.begins_with("home_use") else 1.96)
		if not player.cam.is_position_behind(aim):
			var spot=player.cam.unproject_position(aim)
			if Rect2(43,131,1194,426).has_point(spot):
				ui.target_pin.position=spot-Vector2(24,42+sin(elapsed*4.)*3.)
				ui.target_pin.show()
	if on_bridge() and bridge_question:
		var idx=lane()
		ui.prompt.visible=idx>=0
		if idx>=0: ui.prompt.text=(pad.text("a") if pad.controller else "E")+"    Choose   "+str(bridge_question.choices[idx])
		if ui.choices:
			for i in 3:
				ui.choices[i].add_theme_color_override("font_color",ui.TIDE if i==idx else ui.INK)
	var target=arr[1]+Vector3.UP*(2.0 if arr[1] in [PIP,Toys.MOTOR+Vector3.BACK] else 1.55)
	var cam=player.cam
	var point=cam.unproject_position(target)
	var behind=cam.is_position_behind(target)
	if behind: point=Vector2(95 if (cam.to_local(target)).x<0 else 1185,370)
	var edge=behind or point.x<39 or point.x>1241
	var x=clampf(point.x,44,1236)
	var y=clampf(point.y+sin(elapsed*3.6)*6,148,590)
	ui.arrow.position=Vector2(x-30,y-42)
	ui.arrow.text=("◀" if x<640 else "▶") if edge else "▼"
	ui.arrow.visible=not on_bridge() and player.ride<0 and gap(player.position,arr[1])>1.4 and route!="free"
	if ui.target_pin.visible and ui.arrow.position.distance_to(ui.target_pin.position)<90:ui.arrow.hide()
	if record.failed or record.learn.log_failed: ui.hint.text="Could not save here"

func pip_reply(_event:String):
	pip.signature()
	pip.react("delighted")

func reward(key:String,s:String):
	player.model.react("delighted")
	record.star(key)
	sound.chime()
	sync_world()
	save()
	show_mode("play")
	announce(s,3.2)

func collect():
	var pos=player.position
	for i in 2:
		if i not in d.found and gap(pos,Toys.GEARS[i])<1.38:
			player.model.react("use",.26)
			d.found.append(i)
			reward("gear"+str(i),"Sun gear!   %d of 2"%d.found.size())
			if d.found.size()==2:pip_reply("gear")
	for i in 3:
		if i not in d.ducks and gap(pos,Toys.DUCKS[i])<1.58:
			player.model.react("happy",1.)
			d.ducks.append(i)
			sound.quack()
			if d.ducks.size()==3:
				d.fed=2
				record.star("snacks0")
				record.star("snacks1")
				story.burst("ducks",pos)
				reward("duck"+str(i),"Together again! The pond light is on.")
			else:
				reward("duck"+str(i),"Back to the pond!   %d of 3"%d.ducks.size())
	for i in Toys.SHELLS.size():
		if i not in d.shells and gap(pos,Toys.SHELLS[i])<1.23:
			d.shells.append(i)
			reward("shell"+str(i),"All six pearls! You’re a treasure hunter!" if d.shells.size()==6 else "A hidden pearl!   %d of 6"%d.shells.size())

func interact():
	if on_bridge():
		confirm_path()
		return
	var what=near_action()[0]
	if what: player.model.react("use",.54)
	if module_for(what):
		action(what)
		return
	match what:
		"pip":
			# Frame both faces clear of the dialogue card, even with tall ears.
			var across=(player.position-PIP).slide(Vector3.UP).normalized()
			if across.length_squared()>.5:
				var center=(player.position+PIP)*.5
				var side=across.cross(Vector3.UP)
				var eye=center+side*2.91+across*.74+Vector3.UP*1.47
				player.look(eye,center+Vector3.UP*.684)
				player.model.rotation.y=atan2(across.x,across.z)+.26
				pip.rotation.y=atan2(-across.x,-across.z)-.39
			pip.signature()
			route="story"
			if not d.meet:
				d.meet=true
				first_steps=false
				save()
				talk("HIC! The lighthouse sneezed out two gears!\nOne flew to the cottage. One hit the slide.\nNow my slide QUACKS!")
			elif d.lamp and d.rows==3:
				offer=true
				talk("Want a fresh glass bridge puzzle?\nYour lamp and stars are safe.\nMy boots are waterproof. I hope.")
			else: talk(goal()[0]+".\nFollow the yellow arrow. I’ll be right here!")
		"motor":
			if d.gears==2:
				story.burst("press",Toys.MOTOR)
				sound.play(64)
			elif d.found.size()<2:
				route="story"
				talk("Find both sun gears to power the press!\nLook near the cottage and the slide.")
			elif d.chapter.press:
				d.gears=2
				record.star("fit3")
				story.burst("press",Toys.MOTOR)
				reward("fit4","You fixed the press! The light is on.")
				pip_reply("repair")
			else:
				route="story"
				quiz.open("gear","gear")
		"apples":
			if d.apples==3:
				story.burst("apples",Toys.MARKET)
				sound.play(78)
			elif d.chapter.lever:
				d.apples=3
				for i in 2: record.star("balance%d"%i)
				story.burst("apples",Toys.MARKET)
				reward("balance2","Here they roll! The market light is on.")
			else:
				route="story"
				quiz.open("balance","balance")
		"pond":
			if d.ducks.size()<3:
				route="story"
				talk("The quack scared my ducks!\nFind the three little ones around town.")
			else:
				sound.quack()
				story.burst("ducks",Toys.NEST)
		"handle":
			if d.rows==3 and d.chapter.handle==0:
				route="story"
				d.chapter.handle=1
				sound.chime()
				story.sync()
				save()
				player.model.react("surprised")
				announce("A winding handle! Fit it at the door.")
		"tower":
			route="story"
			if d.lit:
				sound.quack()
				announce("HOOOOONK! Hello, Sunbeam Harbor!")
			elif d.rows==3:
				match d.chapter.handle:
					0: announce("The brass handle is by the bridge.")
					1:
						d.chapter.handle=2
						story.sync()
						sound.play(74)
						save()
						announce("It fits! Try the pattern.")
					2: quiz.open("sequence","sequence")
					3:
						d.steps=3
						d.chapter.handle=4
						d.lit=true
						for i in 3: record.star("pattern%d"%i)
						story.burst("finale",Vector3(2,5,-22))
						sync_world()
						save()
						sound.quack()
						show_mode("finish")
						pip_reply("lighthouse")
		"slide":
			if explorer_name()=="Slyder" and dialogue.enabled(self) and not speech.busy():remark("Slyder","Race you there!")
			player.ride=0
			player.velocity=Vector3.ZERO
			sound.quack()
			ui.prompt.hide()
		"lamp":
			if not d.lit: announce("A little table waiting for a light.")
			elif not d.lamp:
				d.lamp=true
				reward("lamp","Home sweet home! Your lamp will stay here.")
			else: announce("The lighthouse shines all the way home!")
		"yard":
			if on_plot(player.position): player.position=Vector3(-12,.1,22.12)
			show_mode("build")
		_: pass

func advance(slot):
	# Save the solved step independently. Leaving the machine or the tower
	# before operating it must never require a second correct answer.
	var note=""
	match slot:
		"gear":
			d.chapter.press=true
			note="That fits! Use the press."
		"balance":
			d.chapter.lever=true
			note="It balances! Pull the lever."
		"sequence":
			d.chapter.handle=3
			note="You cracked the pattern! Turn the key."
	save()
	show_mode("play")
	announce(note)

func bridge_help():
	if not d.settings.hints or retry>0 or not on_bridge(): return
	quiz.bind_question("bridge","bridge")
	quiz.active_board=true
	show_mode("activity")
	quiz.help(1)

func confirm_path():
	var idx=lane()
	if idx<0 or not bridge_question or brake>0: return
	var key="glass%d-%d"%[d.cycle,d.rows]
	var right=record.learn.submit("bridge",idx)
	mark_goal()
	player.model.react("delighted" if right else "encouraging",2.4)
	if right:
		record.star(key)
		d.rows+=1
		sound.chime()
		sync_world()
		respawn=checkpoint()
		save()
		show_mode("play")
		announce("Bridge complete!" if d.rows==3 else "That lights it up!",1.5)
	else:
		retry=.76
		old_pos=player.position
		ui.render(self)
		announce("Let’s try a different path.",2.2)
	brake=.2

func move_cursor():
	var h=d.blocks.get("%d%d"%[square.x,square.y],[]).size()
	toys.cursor.position=toys.cell(square.x,square.y)+Vector3.UP*(h*1.21+.15)
func edit_plot(put:bool):
	var k="%d%d"%[square.x,square.y]
	var stack:Array=d.blocks.get(k,[])
	if put:
		if stack.size()>=5:
			announce("Five high! Pick a new square.")
			return
		stack.append(paint)
		sound.play(65+stack.size()*2)
	else:
		if stack.is_empty(): return
		stack.pop_back()
		sound.play(62)
	d.blocks[k]=stack
	if stack.size()==5 and not "builder" in d.earned:
		record.star("builder")
		announce("Five blocks high! You earned a builder star.")
		sound.chime()
	toys.rebuild(d.blocks)
	move_cursor()
	save()

func action(id:String):
	if replacing: return
	if id in ["voice_hold","voice_stop","voice_replay"] and speech.busy():
		if id=="voice_stop":speech.cancel()
		elif id=="voice_hold" and speech.playing:speech.stream_paused=not speech.stream_paused
		elif id=="voice_replay":say(speech.last_key,true)
		return
	if id=="pad_resume": pad.resume();return
	if id=="pad_buy" or id=="pad_cancel":pad.close_buy(id=="pad_buy");return
	if id.begins_with("ctl_"):
		if id=="ctl_main":show_mode(id)
		elif id=="ctl_help":pad.show_help()
		else:pad.panel.action(id)
		return
	if profiles.blocked and id not in ["parents","back","exit"]: return
	if profiles.state.is_empty() and id=="parents": return
	if mode=="title" and id!="parents": profile_notice=""
	if player.ride>=0 and id not in ["parents","pause","close","title","home","settings","help","back","voice","fx","music","window","quality","speed","bag","atlas"]: return
	if id=="read_open" and mode in ["bag","pause"] and player.ride<0:
		reading.journal()
		return
	if mode=="explorers":
		lineup.action(self,id)
		return
	if id=="explorers" and mode in ["title","pause"]:
		lineup=preload("res://lineup.gd").new()
		ui.add_child(lineup)
		ui.move_child(lineup,0)
		lineup.setup(self)
		show_mode("explorers")
		return
	if id=="other_player" and mode=="title" and profiles.active in ["player","guest"] and not profiles.pending():
		if profiles.perform("guest","",record):
			replacing=true
			record.locked=true
			_replace_profile.call_deferred(profiles.label()+" is ready.")
		return
	var module=module_for(id)
	if module:
		if (mode=="play" or module_for(mode)==module) and retry<=0: module.action(id)
		return
	if id.begins_with("go_"):
		guide(id.trim_prefix("go_"))
		return
	if id.begins_with("q_") and mode in ["activity","missions"]:
		quiz.action(id.trim_prefix("q_"))
		return
	match id:
		"parents":
			if mode in ["title","pause"]: show_mode("parents")
		"missions":
			if mode=="play" and retry<=0: show_mode("missions")
		"wall":
			if mode=="build": quiz.open("wall","wall")
		"skip_replay":
			if d.lit and d.lamp:
				d.rows=3
				d.pending.erase("bridge")
				retry=0
				refresh_paths()
				show_mode("play")
				save()
		"replay":
			if not offer: return
			route="story"
			d.cycle+=1
			d.rows=0
			sync_world()
			save()
			show_mode("play")
			announce("New bridge puzzles! Follow the arrow.")
		"start":
			resume_position()
			var fresh=not d.visit
			d.visit=true
			show_mode("play")
			if fresh:
				player.yaw=1.0
				player.model.rotation.y=player.yaw
				player.pitch=.39
				follow_cam(1.)
				sound.quack()
				announce("Follow the paw prints, or visit your cottage!",4)
			elif on_bridge(): player.yaw=0
			elif route!="free" and gap(player.position,goal_pos())>.01: player.face(goal_pos())
		"settings","help","bag","atlas": show_mode(id)
		"pause": save(); show_mode("pause")
		"title":
			save()
			player.ride=-1
			show_mode("title")
		"exit": get_tree().quit()
		"home":
			player.position=START
			player.ride=-1
			player.yaw=0
			retry=0
			respawn=START
			show_mode("play")
			save()
		"back":
			audio_settings()
			refresh_paths()
			show_mode(parent_menu)
		"close","face":
			if mode=="title": return
			if id=="face" and route=="read" and not on_bridge():
				reading.journal()
				return
			if id=="face" and route=="free" and not on_bridge():
				guide("pets")
				return
			if mode=="finish" or id=="face":
				player.face(goal_pos())
				if on_bridge(): player.yaw=0
			show_mode("play")
		"music","fx","quality","speed","window":
			if id=="window":
				var full=DisplayServer.window_get_mode()!=DisplayServer.WINDOW_MODE_WINDOWED
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			elif id=="quality": d.quality=1-d.quality
			elif id=="speed":
				d.speed=1.5 if d.speed==1.0 else (.65 if d.speed==1.5 else 1.0)
			else: d[id]=not d[id]
			audio_settings()
			sync_world()
			record.save()
			ui.render(self)
		"talk_reply":
			if mode=="talk" and response:
				speech.cancel()
				responding=not responding
				gesture_for(explorer_name() if responding else "Pip")
				ui.render(self)
		"map_hear": say("Pick a picture. Follow the gold arrow.",true)
		"tip": bridge_help()
		"hear": repeat_text(true)
		"use":
			if mode=="play": interact()
		"place","remove": edit_plot(id=="place")
		_:
			if id.begins_with("color"):
				paint=int(id[-1])
				ui.render(self)

func _unhandled_input(event):
	if mode=="parents": return
	var module=module_for(mode)
	if module and event is InputEventMouseButton and event.pressed and module.has_method("pointer"):
		module.pointer(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k=event.keycode
		if module and k!=KEY_F11:
			module.key(k)
			return
		if mode=="activity" and k!=KEY_F11:
			quiz.key(k)
			return
		if k==KEY_ESCAPE:
			if mode=="play": action("pause")
			elif mode in ["settings","help"]: action("back")
			elif mode!="title": action("close")
		elif k==KEY_F11: action("window")
		elif mode=="title" and k in [KEY_ENTER,KEY_SPACE]: action("start")
		elif mode=="play" and player.ride<0:
			match k:
				KEY_E,KEY_ENTER: action("use")
				KEY_SPACE: player.jump=true
				KEY_TAB: action("bag")
				KEY_M: action("atlas")
				KEY_P: action("missions")
				KEY_J: action("read_open")
				KEY_H: action("tip" if on_bridge() else "hear")
				KEY_F:
					if route!="free" and gap(player.position,goal_pos())>.01: player.face(goal_pos())
				KEY_C:
					if inside: action("home_edit")
				KEY_B:
					if d.pets.get("kind",""): action("pets_open")
		elif mode in ["talk","finish"] and k in [KEY_ENTER,KEY_E,KEY_SPACE]: action("replay" if offer else "close")
		elif mode=="bag" and k==KEY_TAB or mode=="atlas" and k==KEY_M: action("close")
		elif mode=="build":
			match k:
				KEY_W,KEY_UP: square.y=maxi(0,square.y-1)
				KEY_S,KEY_DOWN: square.y=mini(3,square.y+1)
				KEY_A,KEY_LEFT: square.x=maxi(0,square.x-1)
				KEY_D,KEY_RIGHT: square.x=mini(3,square.x+1)
				KEY_E,KEY_SPACE: edit_plot(true)
				KEY_BACKSPACE,KEY_DELETE: edit_plot(false)
			move_cursor()
	if event is InputEventMouseMotion and mode=="play" and event.button_mask&(MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_LEFT):
		player.turn(event.relative.x*.006*d.speed,event.relative.y*.004*d.speed)
	if event is InputEventMouseButton and event.pressed:
		if mode=="play" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			player.zoom=clampf(player.zoom+(.5 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -.5),3.4,7.85)
		if mode=="build" and event.button_index in [1,2]:
			var cam=player.cam
			var ray=cam.project_ray_normal(event.position)
			var world=Plane(Vector3.UP,.1).intersects_ray(cam.position,ray)
			var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.position,cam.position+ray*50))
			if hit and hit.position.y>.1: world=hit.position
			if world and on_plot(world):
				square=Vector2i(clampi(floori((world.x+15)/1.5),0,3),clampi(floori((world.z-15)/1.5),0,3))
				move_cursor()
				if event.button_index==2: edit_plot(false)

func assess_bridge():
	var p=player.position
	if p.z<=-3.94 and p.z> -16.4 and absf(p.x)<3.42:
		if not powered():
			player.position.z=-3.9
			player.velocity.z=0
			if notice_time<=0: announce("Light all three signals first. "+goal()[0],3)
		elif d.rows<3:
			# Hold at the end of the current row. Walking, jumping or
			# colliding cannot spend an attempt or advance a checkpoint.
			var edge=-6.67-d.rows*4
			if p.z<edge:
				player.position.z=edge
				player.velocity.z=0

func follow_cam(delta):
	var p=player.position
	inside=absf(p.x+12)<5.25 and p.z<13.35 and p.z>1.55
	props.cutaway(inside)
	player.follow(delta,inside,on_bridge())

func _process(delta):
	if mode=="activity":quiz.follow_speech()
	dialogue.tick(self,delta)
	session.tick(delta,reading.active() and mode=="play" or mode in ["read_note","read_kites"])
	var pair=mode in ["talk","read_note","read_reward"] and gap(player.position,PIP)<3.
	var pip_leads=(not responding) if mode=="talk" else caption_role=="Pip" or (mode=="read_note" and reading.k==3)
	pip.listening=pair and not pip_leads
	player.model.listening=pair and pip_leads
	if (mode=="talk" or (mode=="read_note" and reading.k==3)) and gap(player.position,PIP)<3:
		var to_pip=PIP-player.position
		player.model.rotation.y=lerp_angle(player.model.rotation.y,atan2(-to_pip.x,-to_pip.z),1.-exp(-delta*7.))
		pip.rotation.y=lerp_angle(pip.rotation.y,atan2(to_pip.x,to_pip.z),1.-exp(-delta*7.))

func _physics_process(delta):
	if pad.quick_help or pad.purchase or pad.disconnected:return
	elapsed+=delta
	story.tick(delta)
	for area in areas.values(): area.tick(delta)
	if celebration>0:
		celebration-=delta
		if celebration<=0 and is_instance_valid(ui.prize): ui.prize.hide()
	day_timer+=delta
	if day_timer>=1.0:
		day_timer=0
		var today=d.daily.day
		record.learn.roll_day()
		if today!=d.daily.day and mode not in ["parents","title"]:
			ui.render(self)
	if (mode=="activity" and not quiz.finished) or (mode=="play" and on_bridge()): d.practice+=delta
	elif mode=="play" or mode=="build" or module_for(mode): d.free+=delta
	if notice_time>0:
		notice_time-=delta
		if notice_time<=0: ui.set_toast("")
	player.model.paper=reading.carried() in [0,2,3]
	pip.carrying=mode=="read_note" and reading.k==3 and reading.job.step==1
	pip.paper=pip.carrying
	player.model.carrying=(reading.carried()>=0 or (mode=="play" and d.outing.get("mail",-1)>=0)) and not on_bridge() and player.ride<0
	if mode in ["title","talk"]:
		player.model.pose(delta,0,false)
		return
	if mode!="play": return
	if player.ride>=0:
		if player.sliding(delta):
			sound.quack()
			announce("Quack! Again?",1.5)
		return
	if retry>0:
		player.model.pose(delta,0.,false)
		retry=maxf(0,retry-delta)
		var f=1-retry/.72
		player.position=old_pos.lerp(checkpoint(),f)+Vector3.UP*sin(PI*f)*1.15
		player.velocity=Vector3.ZERO
	elif brake>0:
		brake-=delta
		player.velocity=Vector3.ZERO
	else:
		pad.camera(delta)
		player.walk(delta)
		assess_bridge()
	var p=player.position
	if p.y<-.57:
		player.position=respawn
		player.velocity=Vector3.ZERO
		announce("Splash! Back on dry land.",1.5)
	elif player.is_on_floor() and p.y<.18 and absf(p.x)<24 and p.z>=-.9 and p.z<=26 and not on_plot(p):
		respawn=p
	elif player.is_on_floor() and p.z< -17 and absf(p.x)<7: respawn=p
	if first_steps and (gap(p,START)>2 or elapsed>15):
		first_steps=false
		ui.render(self)
	if gap(p,PIP)<9: pip.rotation.y=atan2(PIP.x-p.x,PIP.z-p.z)
	collect()
	follow_cam(delta)
	if bridge_hud!=on_bridge():
		bridge_hud=on_bridge()
		if bridge_hud: bind_bridge()
		ui.render(self)
		if bridge_hud:
			if pad.controller:
				if pad.manual<=0:pad.recenter=.72
			else:
				player.yaw=0
				player.pitch=.55
	refresh_hud()
	idle_save+=delta
	if idle_save>=12:
		idle_save=0
		save()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and record and d.visit: save()