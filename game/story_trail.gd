extends Node3D
## Read the clue and interact at the chosen site. Direction markers are optional.
const R=preload("res://reading.gd")
const C=R.Cards
const O=preload("res://outing.gd")
const World=preload("res://story_props.gd")
const BASES=[O.MAIL,O.PICNIC,O.BEACH,Vector3(1.65,0,10)]
const PLACES=["Pip’s postbox","Picnic blanket","Shell stand","Pip"]
const OPEN=["Open a letter","Check the list","Uncork bottle","Talk to Pip"]
const GO=["Deliver the letter","Pack the food","Search the beach","Find a witness"]
const ACTION=["Deliver here","Pack","Search","Ask"]
var g
var u
var r:Dictionary
var world=World.new()
var book=preload("res://story_pages.gd").new()
var heading:=-1
var board:=0
var tools_open:=false
var map_open:=false
var still:=false
var guided:=false
var previous_clue:=false
var page:=0
var result:={}
var message:=""
var word:=-1
var spoken_word:=-1
var reading_line:=""
var channel:=""
var block_time:=0.
var k:int:
	get:return r.focus
var job:Dictionary:
	get:return r.jobs[k]
var card:Dictionary:
	get:return C.card(k,job.id) if job else {}

func setup(game):
	g=game
	r=g.d.reading
	u=g.ui
	add_child(world)
	world.setup(g)
	book.setup(self)

func active()->bool:
	return g.route=="read" and k<4 and not job.is_empty()

func stops()->Array:
	if job.step==0 or job.step==3:return [BASES[k]]
	if k==3 and job.step==2:return World.TOOLS
	return [O.DOORS,World.FOOD,World.BEACH,O.DOORS][k]

func names()->Array:
	if k==4:return card.choices
	if job.step==0 or job.step==3:return [PLACES[k]]
	if k==3 and job.step==2:return C.TOOLS
	if k==0 or k==3:return ["Sun • Skipper","Heart • Nibbles","Flower • Bramble"]
	return C.LABELS[k]

func answer()->int:
	return card.next if job.step==2 else card.answer

func task()->String:
	if k==4:return "Pick a kite"
	if job.step==0:return OPEN[k]
	if job.step==3:return "Set the blanket" if k==1 else "Return to Pip"
	if job.step==2:return ["","Pack the second item","Dig for treasure","Find the lost tool"][k]
	return GO[k]

func target()->Array:
	if not active():return ["Visit the story post",World.BOARDS[0]]
	if job.step in [0,3]:return [task(),BASES[k]]
	if heading>=0:return [names()[heading],stops()[heading]]
	return [task(),g.player.position]

func near(p:Vector3)->Array:
	if active():
		var sites=stops()
		for i in sites.size():
			if g.gap(p,sites[i])<1.88:
				var text=task()
				if job.step in [1,2]:
					text=(["","Pack","Dig at","Take"][k] if job.step==2 else ACTION[k])+"   "+names()[i]
				return ["read_place"+str(i),text,-1.,sites[i]]
	for i in World.BOARDS.size():
		if g.gap(p,World.BOARDS[i])<1.48:
			return ["read_board"+str(i),"Read  •  "+World.SIGNS[i][0],g.interaction_distance(World.BOARDS[i]),World.BOARDS[i]]
	return []

func carried()->int:
	if g.mode=="read_note" and k<4:return k
	if g.mode=="play" and active() and job.step>0:return k
	if g.mode in ["read_sign","read_album","read_kites"]:return 3
	return -1

func _process(_dt):
	if world.visible:world.hold(carried())

func tick(dt):
	block_time=maxf(0.,block_time-dt)
	world.visible=g.mode=="play" or g.mode.begins_with("read_")
	if not world.visible:return
	if not active() and world.group:world.show_group("",[],[])
	world.trail.visible=g.mode=="play"
	world.tick(dt)
	if g.mode in ["read_note","read_sign","read_album","read_kites","read_reward"]:
		g.player.model.pose(dt,0,false)
	if g.mode=="read_kites":book.fly(g.elapsed)
	if reading_line and not g.muted and g.voice and g.speech.busy() and channel in ["read","sentence","word"]:
		var index=word if channel=="word" else (g.speech.word_index if r.get("highlight",true) else -1)
		if index!=spoken_word:
			spoken_word=index
			book.highlight()
	if reading_line and not g.muted and g.voice and not g.speech.busy() and block_time<=0.:
		stop_reading()
		if g.mode.begins_with("read_"):u.render(g)

func sync():
	if active() and job.step in [1,2]:
		var key="tool" if k==3 and job.step==2 else ["doors","food","sand","doors"][k]
		world.show_group(key,stops(),names())
	else:world.show_group("",[],[])

func camera():
	var at=g.player.position+Vector3.UP*.95
	var across=Vector3(.68,0,.73)
	var pair=g.gap(g.player.position,g.PIP)<2.3 and k==3 and g.mode=="read_note" and job.step==1
	var witness=k==3 and g.mode=="read_note" and job.step==2 and g.gap(g.player.position,O.DOORS[card.answer])<2.8
	if witness:
		var friend=g.outing.recipients[card.answer].global_position
		across=(friend-g.player.position).slide(Vector3.UP).normalized()
		if across.length_squared()<.1:across=Vector3.RIGHT
		at=at.lerp(friend+Vector3.UP*.8,.5)
	elif pair:
		across=(g.PIP-g.player.position).slide(Vector3.UP).normalized()
		if across.length_squared()<.1:across=Vector3.RIGHT
		at=at.lerp(g.PIP+Vector3.UP*.95,.5)
	elif g.mode=="read_sign":
		across=Vector3.RIGHT
	elif g.player.position.z>21.:
		across=Vector3.LEFT
	elif g.player.position.x< -19.:
		across=Vector3.FORWARD
	var front=across.cross(Vector3.UP)
	if witness and front.z<0:
		front=-front
		across=-across
	if pair:g.pip.rotation.y=atan2(-front.x,-front.z)+.32
	g.player.model.rotation.y=atan2(-front.x,-front.z)-.23
	if witness:g.player.model.rotation.y=atan2(-across.x,-across.z)
	var distance=4.65 if pair or witness else 3.25
	var center=at+across*distance*.575
	g.player.look(center+front*distance+Vector3.UP*.64,center)

func celebration_view(c):
	if k==4:return
	var at=[g.outing.recipients[c.answer].global_position,O.PICNIC,world.treasure.position,g.PIP][k]
	var dir=(at-g.player.position).slide(Vector3.UP).normalized()
	if dir.length_squared()<.1:dir=Vector3.RIGHT
	var front=dir.cross(Vector3.UP)
	if k==2 and front.x>0.:front=-front
	if k==0:front=[Vector3(.6,0,-1.),Vector3(-.36,0,-1.),Vector3.RIGHT][c.answer].normalized()
	if k==1:front=Vector3(.77,0,.61)
	var mid=at.lerp(g.player.position,.44)
	var eye=mid+front*3.83+Vector3.UP*2.37
	g.player.look(eye,mid+Vector3.UP*.01)
	g.player.model.rotation.y=atan2(-front.x,-front.z)-.37
	if k==3:g.pip.rotation.y=atan2(-front.x,-front.z)+.36

func screen(mode:String):
	word=-1
	reading_line=""
	channel=""
	g.speech.cancel()
	tools_open=false
	map_open=false
	guided=false
	previous_clue=false
	g.show_mode("read_"+mode)
	if mode in ["note","kites","album","sign"]:
		camera()
		g.player.model.react("curious",3.)
	sync()

func journal():
	if active():g.session.event("reopen")
	message=""
	if active() and job.step in [1,2]:screen("note")
	else:screen("hub")

func embark(i:int):
	if i not in range(5):return
	if k!=i:heading=-1
	if g.on_bridge():g.guide("free")
	if g.route=="read" and i==4:g.route="free"
	if k!=i and active():R._event(r,k,"exit")
	var resuming=not r.jobs[i].is_empty()
	R.start(r,i)
	g.session.begin(i,resuming)
	R._event(r,i,"resume" if resuming else "start")
	message=""
	if k==4:screen("kites")
	else:
		g.route="read"
		if job.step in [1,2]:screen("note")
		else:
			walk_to(0)
			if job.step==0:
				var who=g.explorer_name()
				if who=="Slyder" and k==2:g.player.model.signature()
				if g.dialogue.enabled(g):
					var event="begin"+str(k)
					var line=g.dialogue.pick(who,event)
					if who=="Slyder" and k==2 and not g.dialogue.until.has("race"):
						g.dialogue.until["race"]=1
						line=g.dialogue.LINES.Slyder.begin2[0]
					g.remark(who,line)
	g.save()

func walk_to(i:int):
	heading=i
	sync()
	g.first_steps=false
	g.show_mode("play")
	if i>=0:
		g.player.face(stops()[i])
		g.follow_cam(1.)
	g.save()

func feedback(i:int):
	if k==4:return
	g.outing.joy=i
	g.outing.joy_time=3.

func visit(i:int):
	if not active() or g.mode!="play" or block_time>0:return
	var options=near(g.player.position)
	if not options or options[0]!="read_place"+str(i):return
	block_time=.28
	g.session.event("interaction")
	message=""
	if job.step==0:
		job.step=1
		heading=-1
		if k==3:g.pip.signature()
		if k==2:world.uncork=1.
		screen("note")
		g.session.event("step")
		g.sound.play(77,.24)
		if k==3 or g.gap(g.player.position,g.PIP)<6.:
			g.remark("Pip",g.dialogue.pick("Pip","begin"+str(k)))
		elif k==2 and g.explorer_name()=="Ripple" and g.dialogue.enabled(g):
			g.gesture_for("Ripple")
	elif job.step==3:complete()
	else:choose(i)
	g.save()

func choose(i:int):
	if job.step not in [1,2] or i not in range(3):return
	var first=job.step==1
	var solo=not job.tries and not job.hint and not job.reads
	g.session.event("reading_independent" if solo else "reading_supported")
	var good=R.submit(r,k,i)
	g.session.event("step" if good else "miss")
	g.session.decision(k,job.id if job else 0,1 if first else 2)
	heading=-1
	if not good:
		message="Take another look. Try Help me." if r.hints else "Look for another match."
		if k==0:message="Try another door. Compare its sign with the letter."
		if k==1:message="Check the first item on your list."
		if k==2:message="No treasure here. Compare the landmark with the map."
		if k==3:message="Check the witness notes." if not first else "Try another door. Who did Pip visit?"
		if not first and k==1:message="One item packed. What comes next?"
		if k!=4:screen("note")
		else:
			g.speech.cancel()
			stop_reading()
			u.render(g)
			var kite=book.kites_in_air[job.order.find(i)]
			if not still and not g.pad.controller:
				var bounce=kite.create_tween()
				bounce.tween_property(kite,"rotation",.065,.12)
				bounce.tween_property(kite,"rotation",0.,.19)
		g.player.model.react("encouraging")
		g.sound.play(69,.24)
	elif job.step==2:
		if k==3:
			feedback(i)
			g.session.event("interview")
		message=["","Packed! Now find the second item.","Another slip of paper!",""][k]
		g.sound.play(84,.29)
		screen("note")
	elif k in [1,3]:
		walk_to(0)
		g.player.model.react("happy")
		g.sound.play(80,.26)
	else:complete()
	g.save()

func complete():
	var finished=card
	var id=job.id
	if not R.finish(r,k):return
	if k==0:
		feedback(finished.answer)
		world.deliver(finished.answer)
	if k==1:
		world.present(finished)
		g.outing.party_time=5.
		g.sound.quack()
	if k==2:
		world.treasure.position=World.BEACH[finished.next]
		world.show_time=6.
		world.treasure.show()
		g.outing.dig_time=1.35
		g.outing.dig_spot=world.treasure.position
	if k==3:
		world.glow_time=3.
		g.pip.react("delighted",3.)
		g.pip.signature()
		world.lamp.show()
	if k!=4:
		g.route="free"
		g.earn()
	else:
		g.d.coins+=1
		g.player.model.react("delighted")
	g.session.finish(k)
	result={"route":k,"id":id}
	message=""
	g.sound.chime()
	screen("reward")
	g.celebrate_story(k)
	u.render(g)
	celebration_view(finished)
	g.save()

func passage()->String:
	if g.mode=="read_sign":return World.SIGNS[board][1]
	if g.mode=="read_album":
		var p=album()[page]
		return C.passage(p[0],C.card(p[0],p[1]),p[2])
	return C.passage(k,card,int(job.step==2 and not previous_clue))

func owner()->String:
	if g.mode=="read_sign":return "Narrator"
	if g.mode=="read_album":
		var p=album()[page]
		return C.speaker(p[0],C.card(p[0],p[1]),p[2])
	return C.speaker(k,card,int(job.step==2 and not previous_clue))

func album()->Array:
	var out=[]
	for i in 5:
		for id in r.pages[i]:
			out.append([i,id,0])
			if i in [2,3]:out.append([i,id,1])
	return out

func instruction()->String:
	if g.mode=="read_sign":return "Explore this sign or open the storybook."
	if g.mode=="read_album":return "Turn the page to see your discoveries."
	if g.mode=="read_kites":return "Pick the kite that fits the clue."
	if job.step==2:return ["","Pack the second item on the list.","Choose where to dig. Walk there and dig.","Find the missing tool and bring it back."][k]
	return ["Read the letter. Walk to a door and deliver it.","Read your list. Walk to the food and pack it.","Follow the map. Look for a sign in the sand.","Read what Pip remembers. Find a friend and ask for a clue."][k]

func hint()->String:
	if not r.hints or not job.hint:return ""
	if job.hint==1:return "Read the clue again. Take your time."
	if job.hint==2:
		if k==4:
			match card.skill:
				1:return "Look for the lowercase letter."
				2:return "Say the words slowly. Listen to the start."
				5:return "Listen to the sounds at the end."
				7:return "Look at the last few letters."
				_:return "Try each word in the clue."
		if k==3 and job.step==2:return "Look for a bell, key or wrench. What does each do?"
		return ["Compare the pictures on the doors.","Read the list in order.","Look at the shapes on the signs.","Match the clue to a door."][k]
	return "Choose Guide me if you want to see where to try."

func stop_reading():
	spoken_word=-1
	reading_line=""

func sentence_bounds()->Vector2i:
	var words=parts()
	var from=maxi(0,word if word>=0 else spoken_word)
	var to=from
	while from>0 and not words[from-1].right(1) in [".","!","?"]:from-=1
	while to<words.size():
		to+=1
		if words[to-1].right(1) in [".","!","?"]:break
	return Vector2i(from,to)

func hear_word(index:int):
	if not g.mode in ["read_note","read_album","read_kites","read_sign"] or not r.aloud:return
	if index<0 or index>=parts().size():return
	word=index
	speak("word")

func step_word(dir:int):
	if not r.aloud:return
	var next=posmod(word+dir,parts().size()) if word>=0 else (0 if dir>0 else parts().size()-1)
	hear_word(next)

func speak(kind:String):
	var text=instruction()
	if kind=="hint":
		text=hint()
		if not text:return
	elif kind!="instructions":
		if not r.aloud or not g.d.settings.voice or g.d.voice_volume<=0 or not g.voice:
			message="Recorded audio is off or unavailable."
			u.render(g)
			return
		text=passage()
		if kind=="word":
			var words=parts()
			if word<0 or not words:return
			text=words[word].trim_suffix(".")
		if kind=="choices":
			var options=names()
			if k==4:options=[options[job.order[0]],options[job.order[1]],options[job.order[2]]]
			text=", ".join(options)
	if not g.voice or not g.d.settings.voice or g.d.voice_volume<=0:
		message="Speech is off. Read the instructions below."
		u.render(g)
		return
	var bounds=sentence_bounds() if kind=="sentence" else Vector2i(0,-1)
	channel=kind
	spoken_word=-1
	reading_line=text
	block_time=.35
	u.render(g)
	var started=g.say(text,true,bounds.x,bounds.y)
	if started and kind not in ["instructions","hint"] and g.mode in ["read_note","read_kites"]:
		var event="word" if kind=="word" else "read"
		R.assist(r,k,event)
		g.session.event(event)
		g.session.event("narrate_"+kind)
		g.save()

func parts()->PackedStringArray:
	return passage().replace("\n"," ").replace("___","").split(" ",false)

func action(id:String):
	if g.mode=="play":
		if id in ["read_open","read_clue"] and not g.on_bridge():journal()
		elif id.begins_with("read_place"):visit(int(id[-1]))
		elif id.begins_with("read_board"):
			var nearby=near(g.player.position)
			if nearby and nearby[0]==id:
				board=int(id[-1])
				message=""
				screen("sign")
		return
	if not g.mode.begins_with("read_"):return
	if id=="read_evidence" and active() and job.step==2:
		previous_clue=not previous_clue
		g.speech.cancel()
		stop_reading()
		word=-1
		u.render(g)
		return
	if id=="read_explore" and active():
		walk_to(-1)
		return
	if id=="read_more":
		tools_open=not tools_open
		map_open=false
		u.render(g)
		return
	if id=="read_map" and active():
		map_open=not map_open
		tools_open=true
		u.render(g)
		return
	if id=="read_still":
		still=not still
		u.render(g)
		return
	if id=="read_replay" and reading_line:
		speak(channel)
		return
	if id=="read_stop":
		g.speech.cancel()
		stop_reading()
		u.render(g)
		return
	if id=="read_hold" and reading_line and (g.speech.playing or g.speech.stream_paused):
		g.speech.stream_paused=not g.speech.stream_paused
		u.render(g)
		return
	if id=="read_again" and g.caption:
		g.say(g.caption,true)
		return
	if id=="read_exit":
		if g.mode=="read_kites":
			R._event(r,k,"exit")
			g.session.leave()
		g.show_mode("play")
		g.save()
		return
	if id=="read_hub":
		if g.mode=="read_kites":
			g.session.leave()
			R._event(r,k,"exit")
		message=""
		screen("hub")
		return
	if id=="read_pause":
		if active():R._event(r,k,"exit")
		g.session.leave()
		g.route="free"
		heading=-1
		sync()
		g.guide("free")
		return
	if id=="read_album" and album():
		page=album().size()-1
		message=""
		screen("album")
		return
	match g.mode:
		"read_hub":
			if id.begins_with("read_start"):embark(int(id[-1]))
			return
		"read_reward":return
		"read_album":
			if id in ["read_prev","read_next"]:
				page=posmod(page+(1 if id=="read_next" else -1),album().size())
				screen("album")
				return
		"read_note":
			if id.begins_with("read_go"):
				R.navigation(r,k)
				g.session.event("map")
				walk_to(int(id[-1]))
				return
		"read_kites":
			if id.begins_with("read_kite"):
				choose(int(id[-1]))
				return
	if id=="read_help" and r.hints and g.mode in ["read_note","read_kites"]:
		g.session.event("hint")
		if job.hint==3:
			g.session.event("guided")
			R.navigation(r,k)
			if k!=4:
				walk_to(answer())
				return
			guided=true
		else:R.assist(r,k,"hint")
		message=""
		g.save()
		u.render(g)
		g.player.model.react("thinking")
	elif id in ["read_read","read_word","read_choices","read_instructions","read_sentence","read_hint"]:
		speak(id.trim_prefix("read_"))
	elif id in ["read_forward","read_rewind","read_first"]:
		if reading_line:
			g.speech.cancel()
			stop_reading()
		tools_open=true
		word=posmod(word+(1 if id=="read_forward" else -1),parts().size()) if word>=0 else 0
		u.render(g)

func draw():book.draw()
func draw_hud():
	sync()
	book.hud()
func key(code):
	if code==KEY_ESCAPE:action("read_exit")
	elif code==KEY_R and g.mode in ["read_note","read_kites","read_album","read_sign"]:speak("read")
	elif code==KEY_H and g.mode in ["read_note","read_kites","read_album","read_sign"]:speak("instructions")