extends "res://../tests/first_trip.gd"
const R=preload("res://reading.gd")
const C=R.Cards
var t
func settle(n:=23):
	await wait(n)
	g.player.steer=Vector2.ZERO

func reach(idx:int):
	var p=t.stops()[idx]
	await go(p)
	await settle()
	check(g.near_action()[0]=="read_place"+str(idx),"Target reachable "+str(p)+" got "+str(g.near_action()))

func inspect_site(i:int):
	await reach(i)
	g.action("use")
	await wait(3)

func run():
	seed(120)
	await launch()
	t=g.reading
	var before=g.d.skills.duplicate(true)
	var funds=g.d.coins
	for i in t.World.BOARDS.size():
		await go(t.World.BOARDS[i])
		await use("read_board"+str(i))
		check(g.mode=="read_sign","optional sign")
		g.action("read_exit")
	for band in [1,2,3,4,5]:
		t.r.level=band
		t.r.auto=false
		for k in 5:
			g.action("read_open")
			check(g.mode=="read_hub","open storybook")
			g.action("read_start"+str(k))
			check(t.job and t.k==k and t.card.level==band,"level")
			if k<4:
				check(t.active() and t.job.step==0,"depart")
				await inspect_site(0)
				check(g.mode=="read_note","examine")
			var id=t.job.id
			if band==1 and k==0:
				var old=t.r.events.size()
				g.muted=false
				g.d.settings.voice=true
				g.action("read_instructions")
				check(t.r.events.size()==old and g.last_speech==t.instruction(),"instruction separated")
				g.action("read_read")
				check(g.last_speech==t.passage() and t.job.reads==1,"read to me")
				g.action("read_first")
				g.action("read_word")
				check(t.job.reads==2,"individual word")
				g.action("read_exit")
				g.action("pause")
				g.action("explorers")
				g.action("pick/ripple")
				g.action("choose")
				g.action("close")
				check(t.job.id==id and t.job.reads==2,"switch in progress")
				g.save()
				await launch()
				t=g.reading
				check(t.active() and t.job.id==id and t.job.reads==2 and g.d.explorer.id=="ripple","reload")
				g.action("read_open")
			if k<4:
				var wrong=(t.answer()+1)%3
				g.action("read_go"+str(wrong))
				check(t.job.tries==0 and t.heading==wrong,"heading is unscored")
				await inspect_site(wrong)
				check(t.job.tries==1 and g.mode=="read_note","gentle retry")
				g.action("read_help")
				check(t.job.hint==1 and t.hint()!="","strategy")
				g.action("read_help")
				g.action("read_help")
				check(t.job.hint==3 and t.names()[t.answer()] not in t.hint() and not t.guided and "Guide me" in t.hint(),"third hint waits for explicit navigation")
				var correct=t.answer()
				g.action("read_go"+str(correct))
				await inspect_site(correct)
				if t.job and t.job.step==2:
					check(g.mode=="read_note","second clue")
					correct=t.answer()
					g.action("read_go"+str(correct))
					await inspect_site(correct)
				if k in [1,3]:
					check(t.job.step==3 and g.d.coins==funds,"carry and return")
					await inspect_site(0)
				funds+=g.Economy.PAY
			else:
				g.muted=false
				g.d.settings.voice=true
				var order=t.job.order
				var choices=t.names()
				g.action("read_choices")
				check(g.last_speech==", ".join([choices[order[0]],choices[order[1]],choices[order[2]]]) and t.job.reads==1,"speech order and punctuation")
				g.action("read_kite1")
				g.action("read_kite0")
				funds+=1
			check(g.mode=="read_reward" and g.d.coins==funds and not t.job,"exact reward")
			g.action("use")
			g.action("read_kite0")
			check(g.d.coins==funds and t.r.done[k]==band,"no duplicate")
			g.action("read_exit")
	g.action("read_open")
	g.action("read_album")
	check(g.mode=="read_album" and t.album().size()==35,"story pages")
	g.action("read_next")
	g.action("read_exit")
	check(g.d.skills==before,"math unchanged")
	check(R.valid(t.r),"valid play data")
	var csv=R.export_csv(t.r,g.record.directory)
	check(FileAccess.file_exists(csv),"CSV")
	var io=g.profiles.codec
	var doc=io.pack_player("player",g.d,"")
	check(doc and io.unpack_player(doc,"player").data.reading==t.r,"portable")
	g.save()
	var copy=t.r.duplicate(true)
	await launch()
	check(g.d.reading==copy and g.d.coins==funds,"keepsakes reload")
	check(g.profiles.perform("reading","",g.record),"reading-only reset")
	var reset=g.profiles.open_player()
	check(reset.data.reading.events.is_empty() and reset.data.coins==funds and reset.data.skills==before,"preserve adventure and math")
	done("Story trails")
