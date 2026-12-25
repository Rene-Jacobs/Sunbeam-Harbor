extends "res://../tests/explorer_review.gd"
## Scripted gameplay capture. Stage approaches between cuts and select specific
## authored variations. Movement, actions, grants and UI use the live game.
var t
var frames=0
var cue=0
var bad=false
var highlights=0
var actors={}
var prior=-1

func delay(seconds:float):
	var count=roundi(seconds*30.)
	frames+=count
	for i in (count if movie else mini(count,24)):
		await process_frame
		if g.speech.playing and g.speech.role:actors[g.speech.role]=true
		if t.spoken_word>=0 and prior!=t.spoken_word:
			prior=t.spoken_word
			highlights+=1

func still(label:String):
	print("FRAME ",frames," ",label," ",g.mode)
	await shot(label)
	await process_frame
	frames+=1

func verify(ok,context):
	if not ok:
		print("FAIL ",context," ",g.mode," ",p.position," near ",g.near_action())
		bad=true
		quit(1)

func read_out(id:String,duration:float):
	g.action("read_"+id)
	verify(t.channel==id and t.reading_line==g.last_speech,"Offline narration "+id)
	cue+=1
	print("VOICE ",cue,"|",g.last_speech.replace("\n"," "))
	verify(g.speech.busy(),"Recorded playback")
	if movie:
		var track=g.speech.resolve(g.last_speech)
		duration=maxf(duration,g.speech.index[track[0]].seconds+.65)
	await delay(.45)
	await still("voice-"+str(cue))
	await delay(duration-.45)
	g.action("read_stop")

func at_point(pt:Vector3,direction:float,zoom:=4.5):
	p.position=pt+Vector3.UP*.04
	p.velocity=Vector3.ZERO
	p.steer=Vector2.ZERO
	p.yaw=direction
	p.pitch=.31
	p.model.rotation.y=direction
	p.zoom=zoom
	g.show_mode("play")
	await delay(.7)

func approach(pt:Vector3,from:Vector3,tag:String,stop_at:=1.22):
	var direction=atan2(from.x,from.z)
	if tag=="source-2":direction=-1.58
	await at_point(pt+from,direction,4.65)
	if tag in ["star","heart","fish"]:p.pitch=.57
	if tag=="source-2":p.pitch=.51
	for i in 140:
		var d=pt-p.position
		d.y=0
		if d.length()<stop_at:break
		var local=d.normalized().rotated(Vector3.UP,-p.yaw)
		p.steer=Vector2(local.x,local.z)
		await process_frame
		frames+=1
		if i==11:await still("walk-"+tag)
	p.steer=Vector2.ZERO
	await delay(.82)
	await still(tag)
	verify(g.gap(p.position,pt)<1.85,"Approach "+tag)

func select_explorer(id:String):
	g.action("pause")
	await delay(.72)
	g.action("explorers")
	await delay(.82)
	g.action("pick/"+id)
	g.action("gesture")
	await delay(1.74)
	await still("pick-"+id)
	await delay(3.8)
	g.action("choose")
	g.action("close")
	g.sound.music=movie
	g.sound.fx=movie
	g.sound.music_gain=.22
	g.sound.fx_gain=.5
	await delay(1.)

func route_start(i:int,band:int,id:int,from:Vector3):
	g.d.reading.level=band
	g.d.reading.auto=false
	g.action("read_open")
	await delay(1.72)
	g.action("read_start"+str(i))
	verify(t.job and t.k==i,"Start")
	# Only staged vignettes use selected examples. Align their synthetic log.
	t.job.id=id
	t.r.recent[i]=[id]
	if t.r.events[-1][4] in ["start","resume"]:t.r.events[-1][2]=id
	verify(t.card.level==band,"Match band")
	await delay(1.)
	await still("start-"+str(i))
	await delay(4. if i==2 else 2.2)
	await approach(t.BASES[i],from,"source-"+str(i),1.50)
	g.action("use")
	verify(g.mode=="read_note","Open clue")
	await delay(.97)
	await still("level-"+str(band))
	await delay(3.5)

func goto_choice(i:int,from:Vector3,tag:String):
	var dest=t.stops()[i]
	g.action("read_explore")
	await delay(2.)
	await approach(dest,from,tag)
	g.action("use")
	await delay(.41)
	await still("after-"+tag)
	await delay(2.8)

func leave_reward(tag:String):
	verify(g.mode=="read_reward","Pay "+tag)
	await still("reward-"+tag)
	await delay(4.7 if tag=="mystery" else 2.8)
	g.action("read_exit")
	await delay(2.)
	await still("outcome-"+tag)

# This entire delivery uses normal movement and proximity. Read the word,
# try a different door, then follow the requested guide through the harbor.
func stroll(point:Vector3,stop:=.32):
	p.face(point)
	for i in 480:
		var delta=(point-p.position).slide(Vector3.UP)
		if delta.length()<stop:
			p.steer=Vector2.ZERO
			await delay(.38)
			return
		var direction=delta.normalized().rotated(Vector3.UP,-p.yaw)
		p.steer=Vector2(direction.x,direction.z)
		await process_frame
		frames+=1
	p.steer=Vector2.ZERO
	verify(false,"Walking to "+str(point))

func lane(i:int,back:=false):
	var x=[-6.,6.,-20.][i]
	if not back:await stroll(Vector3(x,0,13.55))
	if i!=2:await stroll(Vector3(x,0,23.5))
	if back:await stroll(Vector3(x,0,13.55))
	else:await stroll(t.stops()[i],1.19)

func delivery():
	await still("continuous-start")
	g.action("read_open")
	await delay(1.8)
	g.action("read_start0")
	await delay(3.3)
	await stroll(Vector3(t.BASES[0].x,0,13.55))
	await still("walk-source-0")
	await stroll(t.BASES[0],1.17)
	await still("source-0")
	g.action("use")
	await delay(1.3)
	verify(g.mode=="read_note","Physical envelope")
	await still("level-1")
	await delay(3.)
	await read_out("instructions",4.5)
	var wrong=1 if t.passage()=="Sun" else 0
	g.action("read_explore")
	await stroll(Vector3(t.BASES[0].x,0,13.55))
	await still("carry-mail")
	await lane(wrong)
	await still("try-sun")
	g.action("use")
	await delay(1.1)
	verify(g.mode=="read_note" and t.job.tries==1,"Delivery retry")
	await still("after-try-sun")
	await delay(2.6)
	for tag in ["hint","second-hint","guide"]:
		g.action("read_help")
		await delay(1.)
		await still(tag)
		await delay(1.8)
	g.action("read_more")
	await delay(.8)
	await still("more")
	g.action("read_first")
	await read_out("word",2.2)
	g.action("read_help")
	verify(t.heading>=0 and g.mode=="play","Requested guide")
	await lane(wrong,true)
	await lane(t.heading)
	await still("heart")
	g.action("use")
	await delay(.44)
	await still("after-heart")
	await delay(2.6)
	await leave_reward("mail")
	await still("continuous-end")

func run():
	movie=OS.get_cmdline_user_args().has("movie") or OS.get_environment("SUNBEAM_MOVIE")=="1"
	print("Full playback ",movie)
	seed(810)
	g=load("res://main.gd").new()
	g.testing_path=ProjectSettings.globalize_path("user://fixtures/literacy-%d/"%Time.get_ticks_usec())
	g.muted=false
	root.add_child(g)
	g.session.enabled=true
	g.dialogue.rng.seed=43
	t=g.reading
	p=g.player
	g.d.voice=true
	g.d.voice_volume=92
	g.d.settings.voice=true
	g.sound.music=movie
	g.sound.fx=movie
	g.sound.music_gain=.22
	g.sound.fx_gain=.5
	await delay(.6)
	await still("title")
	g.action("explorers")
	await delay(.98)
	await still("choose")
	g.action("gesture")
	await delay(5.7)
	g.action("choose")
	g.action("start")
	await delay(2.)
	await at_point(Vector3(0,0,16.8),0.,5.55)
	p.steer=Vector2.UP
	await delay(1.45)
	await still("explore")
	p.steer=Vector2.LEFT
	await delay(.57)
	p.steer=Vector2.ZERO
	await delay(2.)
	await approach(g.PIP,Vector3(.5,0,4.),"mechanic",1.47)
	g.action("use")
	verify(g.mode=="talk","Pip conversation")
	await delay(2.)
	await still("pip-talk")
	verify(g.speech.played==0,"Silent opening, exploration and conversation")
	await delay(3.)
	g.action("talk_reply")
	await delay(1.)
	await still("reply")
	await delay(3.)
	g.action("talk_reply")
	g.action("hear")
	await delay(1.2)
	await still("read-dialogue")
	await delay(8.8)
	g.action("close")
	await approach(t.World.BOARDS[0],Vector3(4.,0,.7),"post",1.12)
	g.action("use")
	verify(g.mode=="read_sign","Story post")
	await delay(1.)
	await still("sign")
	await read_out("read",8.)
	g.action("read_hub")
	await delay(1.)
	await still("hub")
	await delay(3.5)
	g.action("read_exit")
	await at_point(Vector3(0,0,14.),0.,5.7)
	await delivery()
	await select_explorer("bloomie")
	await approach(g.pets.CORNER,Vector3(1.3,0,3.),"pet-corner")
	g.action("pets_meet")
	await delay(2.6)
	g.action("pets_pick_puppy")
	await delay(2.5)
	g.action("pets_pet")
	await delay(.9)
	await still("pet")
	await delay(5.5)
	g.action("pets_exit")
	g.action("read_open")
	g.action("read_start2")
	await delay(3.)
	await still("switch-before")
	g.action("read_open")
	await delay(1.)
	await still("switch-choice")
	g.action("read_exit")
	await at_point(Vector3(-1.,0,14.),0.)
	g.guide("free")
	await delay(4.)
	await route_start(1,3,10,Vector3(1.6,0,-3.9))
	await still("independent")
	await delay(5.5)
	await goto_choice(1,Vector3(0,0,-4.),"lemonade")
	await approach(t.BASES[1],Vector3(0,0,4.),"blanket")
	g.action("use")
	await delay(1.)
	await leave_reward("picnic")
	await select_explorer("slyder")
	await route_start(2,4,15,Vector3(1.75,0,-3.8))
	await read_out("read",6.)
	await goto_choice(0,Vector3(-3.3,0,-.65),"star")
	await still("dig-map")
	await delay(2.7)
	await goto_choice(2,Vector3(.8,0,-4.2),"fish")
	await leave_reward("treasure")
	await select_explorer("figby")
	await route_start(3,5,19,Vector3(.1,0,3.9))
	g.action("read_read")
	await delay(2.)
	g.action("read_hold")
	await still("paused")
	await delay(1.65)
	g.action("read_hold")
	await delay(1.8)
	g.action("read_stop")
	await delay(.7)
	await read_out("read",10.)
	t.hear_word(1)
	await delay(.31)
	await still("direct-word")
	await delay(1.3)
	g.action("read_more")
	await delay(.8)
	await still("sentence-menu")
	await read_out("sentence",4.6)
	g.action("read_more")
	await goto_choice(2,Vector3(3.6,0,-.6),"witness")
	await still("tool-clue")
	g.action("read_evidence")
	await delay(1.8)
	g.action("read_evidence")
	await read_out("read",8.)
	await goto_choice(1,Vector3(-3.7,0,0),"key")
	await approach(t.BASES[3],Vector3(1.,0,4.),"return")
	g.action("use")
	await delay(.8)
	await leave_reward("mystery")
	await select_explorer("ripple")
	g.guide("free")
	await delay(3.)
	await at_point(Vector3(17.9,0,13.55),-PI/2,4.9)
	p.steer=Vector2.UP
	await delay(1.)
	await still("coast")
	p.steer=Vector2.ZERO
	await delay(4.)
	await at_point(Vector3(-2.,0,15.),0.,4.9)
	for i in (360 if movie else 33):
		p.steer=Vector2.UP.rotated(sin(i*.037)*1.6)
		p.yaw=sin(i*.023)*.65
		await process_frame
		frames+=1
		if i==24:await still("ripple")
	p.steer=Vector2.ZERO
	await delay(1.)
	await at_point(Vector3(.3,0,13.8),.2,4.8)
	g.action("bag")
	await delay(1.5)
	await still("bag")
	await delay(1.8)
	g.action("read_open")
	await delay(2.)
	t.r.level=2
	g.action("read_start4")
	t.job.id=48
	t.r.events[-1][2]=48
	g.ui.render(g)
	await delay(1.)
	await still("level-2")
	await delay(2.)
	await read_out("read",2.75)
	g.action("read_still")
	await delay(1.)
	await still("still-kites")
	g.action("read_still")
	g.action("read_kite0")
	await delay(.9)
	await leave_reward("kite")
	g.action("read_open")
	await delay(1.)
	await still("collection")
	await delay(2.4)
	g.action("read_album")
	g.action("read_prev")
	await delay(1.65)
	await still("album")
	await delay(2.65)
	g.action("read_exit")
	g.quiz.open("practice","addition")
	await delay(1.4)
	verify(not g.speech.busy(),"Quiet math")
	await still("math")
	await delay(4.2)
	g.action("q_hear")
	await delay(.8)
	await still("math-audio")
	await delay(7.4)
	g.action("q_exit")
	await delay(1.2)
	g.action("pause")
	await delay(1.)
	g.action("parents")
	var panel=g.ui.parent_page
	# Skip the PIN entry in this disposable driver only.
	panel._unlock()
	panel._command("tab/9")
	await delay(1.2)
	await still("progress")
	panel._command("literacy/3")
	await delay(1.2)
	await still("accuracy")
	await delay(5.)
	panel._command("literacy/1")
	await delay(1.)
	await still("history")
	await delay(5.)
	panel._command("literacy/2")
	await delay(1.)
	await still("settings")
	await delay(4.8)
	panel._command("literacy/slow")
	panel._command("literacy/highlight")
	await delay(1.)
	await still("pace")
	await delay(2.5)
	panel._command("tab/7")
	await delay(2.)
	await still("audio")
	panel._command("toggle/voice")
	await delay(2.)
	await still("disabled")
	await delay(3.)
	var path=g.session.export(g.record.directory)
	verify(path.ends_with(".html"),"Session report")
	for ext in [".html",".json"]:
		var code=DirAccess.copy_absolute(path.get_basename()+ext,folder.get_base_dir().path_join("Playtest"+ext))
		verify(code==OK,"Export sample")
	panel._command("back")
	g.action("close")
	await delay(2.)
	verify(g.d.coins==41 and t.r.done==[1,1,1,1,1],"All five stories")
	var last=g.speech.played
	g.action("read_open")
	g.action("read_album")
	await delay(1.)
	g.action("read_read")
	await delay(.6)
	await still("no-voice")
	await delay(4.)
	verify(not g.d.settings.voice and last==g.speech.played and not g.speech.busy(),"Narration fully off")
	print("Live actors ",actors," highlights ",highlights," missing ",g.speech.missing," failed ",g.speech.failures)
	verify(g.speech.missing==0 and g.speech.failures==0,"Audio availability")
	if movie:verify(actors.keys()==["Narrator"] and highlights>15,"Only narrator and timing")
	print("Reel complete ",frames," frames, ",cue," speech cues, ",g.d.coins," coins")
	g.queue_free()
	for i in 12:await process_frame
	quit(int(bad))
