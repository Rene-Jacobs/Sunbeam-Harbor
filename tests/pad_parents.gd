extends "res://../tests/pad_driver.gd"
var gate = preload("res://../tests/test_gate.gd").new()
## Disposable old save with two profiles. Enter and change the PIN using
## only the D-pad, then test file lists, ownership, confirmation, recovery
## and switching without a keyboard. No native Windows dialogs are opened.
var page
var pin: String=gate.code(0)
var seen={}
var replaced:=0

func restart():
	if is_instance_valid(g):
		g.free()
		await process_frame
	g=load("res://main.gd").new()
	g.testing_path=dir
	g.name="Harbor"
	g.muted=true
	root.add_child(g)
	player=g.player
	await wait(8)
	g.pad.sim_connect(PAD,"Xbox Wireless Controller")
	await wait(5)
	check(g.mode=="title" and g.record.directory.simplify_path().begins_with(dir.simplify_path()),"Private installation")

func graph(label:String):
	if label in seen: return
	seen[label]=true
	var start=g.pad.focus_id()
	var ids=g.pad.ids()
	check(start in ids,"Visible first "+label)
	var graph={}
	var reverse={}
	for id in ids:
		graph[id]=[]
		reverse[id]=[]
	for id in ids:
		for direction in NAV.values():
			var dest=g.pad.neighbor(id,direction)
			if not dest: continue
			check(dest in ids,"No hidden controls on "+label)
			graph[id].append(dest)
			reverse[dest].append(id)
	for links in [graph,reverse]:
		var accessible={start:true}
		var queue=[start]
		while not queue.is_empty():
			var here=queue.pop_front()
			for dest in links[here]:
				if dest in accessible: continue
				accessible[dest]=true
				queue.append(dest)
		var missing=[]
		for id in ids:
			if not id in accessible: missing.append(id)
		check(missing.is_empty(),"%s inaccessible %s %s"%[label,"from" if links==graph else "return",str(missing)])

func digits(s:String):
	for c in s: await choose("digit/"+c)

func unlock(wrong:=false):
	await choose("parents")
	page=g.ui.parent_page
	if page.panel=="change":
		await digits(pin)
		await digits(pin)
		check(page.unlocked,"Controller setup")
		await tap(JOY_BUTTON_B)
		await choose("parents")
		page=g.ui.parent_page
	check(g.mode=="parents" and not page.unlocked and page.panel=="unlock","New PIN prompt")
	graph("PIN")
	if wrong:
		await digits(gate.code(1))
		check(not page.unlocked and not page.status.is_empty() and not "profile/switch" in g.pad.ids(),"Incorrect PIN rejected")
		await digits("31")
		await tap(JOY_BUTTON_X)
		check(page.buffer=="3","PIN backspace")
		await choose("clear")
		check(page.buffer=="","PIN clear")
	await digits(pin)
	check(page.unlocked and page.panel=="","Unlock dashboard")

func profiles():
	if g.mode!="parents": await unlock()
	if page.section!=8: await choose("tab/8")
	check(page.section==8 and not page.profile_page.dialog,"Profiles & saves")
	graph("Recovery" if g.profiles.blocked else ("Assignment" if g.profiles.pending() else "Profiles"))

func inspect(op:String):
	await profiles()
	await choose("profile/"+op)
	check(page.profile_page.dialog=="confirm" and g.pad.focus_id()=="back","Cancel selected before "+op)
	graph("Confirmation")

func approve(active:String):
	var previous=g.get_instance_id()
	await choose("profile/confirm",17)
	await wait(7)
	g=root.get_node("Harbor")
	player=g.player
	replaced+=1
	check(g.get_instance_id()!=previous and g.mode=="title" and g.profiles.active==active,"Profile operation returns to "+active)
	check(g.pad.controller and g.pad.active==PAD,"Session and pad survive reload")

func select_file(op:String,number:=0):
	await profiles()
	await choose("profile/"+op)
	check(page.profile_page.dialog=="list","List "+op)
	graph("Files "+op+" "+str(page.profile_page.files.size()))
	if number>=5:
		await choose("profile/next")
		check(page.profile_page.page==1,"Next backup page")
		graph("Earlier backups")
	await choose("profile/file/"+str(number))
	check(page.profile_page.dialog=="confirm" and g.pad.focus_id()=="back","Preview defaults to Cancel for "+op)

func exercise_panels():
	await unlock()
	for index in 9:
		if index: await tap(JOY_BUTTON_RIGHT_SHOULDER)
		check(page.section==index,"Bumper to section "+str(index))
		graph("Section "+str(index))
		match index:
			0:
				await choose("legacy")
				check(page.legacy,"Switch to earlier reports")
				await choose("current")
				await choose("export")
				check(page.panel=="export" and FileAccess.file_exists(page.export_path) and page.export_path.simplify_path().begins_with(dir.simplify_path()),"CSV export remains private")
				await tap(JOY_BUTTON_B)
			1:
				await choose("next")
				check(page.page==1,"Second skill page")
				graph("Second skill page")
				await choose("prev")
				await choose("more/level/gear")
				check(g.d.skills.gear.level==4,"Edit skill")
				await choose("reset/gear")
				check(g.pad.focus_id()=="back","Cancel preselected for skill reset")
				await choose("yes",16)
				check(g.d.skills.gear.level==3,"Reset skill")
				await choose("reset/gear")
				check(g.pad.focus_id()=="back","Repeated skill reset still defaults to Cancel")
				await tap(JOY_BUTTON_B)
			4:
				await choose("edit/goal")
				graph("Parent number keypad")
				await choose("clear")
				await digits("21")
				await choose("apply")
				check(g.d.settings.goal==21,"Set daily goal")
				await choose("restore")
				check(g.pad.focus_id()=="back","Keep preferences selected first")
				await tap(JOY_BUTTON_B)
				check(g.d.settings.goal==21,"Back cancels restore")
			5:
				await choose("more/mix/0")
				check(g.d.settings.mix[0]==36,"Mix weight")
			6:
				await choose("toggle/fixed_math")
				check(g.d.settings.fixed_math,"Ceiling")
			7:
				await choose("less/music_volume")
				check(g.d.music_volume==99,"Audio controls")
				await choose("change")
				await digits(gate.code(2))
				check(page.panel=="confirm","PIN confirmation")
				await digits(gate.code(2))
				check(page.panel=="saved" and not g.d.pin_hash.is_empty(),"New PIN saved")
				pin=gate.code(2)
				await tap(JOY_BUTTON_B)
	await tap(JOY_BUTTON_LEFT_SHOULDER)
	check(page.section==7,"Previous section via bumper")
	await tap(JOY_BUTTON_RIGHT_SHOULDER)

func run():
	seed(3971)
	dir=ProjectSettings.globalize_path("user://fixtures/input/parent-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	var fixture=load("res://progress.gd").new(dir)
	fixture.data.stars=12
	fixture.data.coins=43
	var q=fixture.learn.get_question("more_gear","gear")
	fixture.learn.submit("more_gear",q.answer)
	fixture.save()
	FileAccess.open(dir+"pending-harbor-v4",FileAccess.WRITE).close()
	await restart()
	await unlock(true)
	check(g.profiles.pending() and page.section==8 and g.d.stars==0,"Both profiles await ownership")
	await inspect("assign_testing")
	await tap(JOY_BUTTON_B)
	check(g.profiles.pending(),"Assignment cancelled")
	await inspect("assign_player")
	await approve("player")
	check(g.d.stars==12 and g.d.coins==43 and g.d.daily.count==1 and not g.profiles.pending(),"Assigned to Explorer")
	await exercise_panels()
	await inspect("copy")
	await tap(JOY_BUTTON_DPAD_LEFT,1,1)
	await tap(JOY_BUTTON_A,1,1)
	check(g.mode=="parents" and page.profile_page.dialog=="confirm","Rapid confirm refused")
	await approve("player")
	var original=g.record.directory
	var hashes=[]
	for f in ["island1.json","island2.json","learning.jsonl"]:
		hashes.append(FileAccess.get_sha256(original+f))
	await inspect("switch")
	await approve("testing")
	check(g.d.coins==43 and g.d.settings.goal==21 and g.d.daily.count==1 and g.d.settings.fixed_math and g.d.music_volume==99,"Independent copy with parent preferences")
	await profiles()
	await choose("profile/export")
	check(page.profile_page.dialog=="export" and FileAccess.file_exists(g.profiles.exported),"Export testing file")
	await tap(JOY_BUTTON_B)
	for op in ["adventure","math","entire"]:
		await inspect(op)
		await tap(JOY_BUTTON_B)
		check(g.d.coins==43 and g.d.daily.count==1,"Cancel "+op)
		await inspect(op)
		await approve("testing")
		check(g.d.coins==(43 if op=="math" else 0) and g.d.daily.count==(1 if op=="adventure" else 0),"Reset only requested progress "+op)
		check(g.d.settings.goal==21 and g.d.music_volume==99,"Preserved parent preferences")
		await select_file("import" if op=="entire" else "restore")
		await approve("testing")
		check(g.d.coins==43 and g.d.daily.count==1,"Undo "+op)
	await select_file("restore",5)
	await tap(JOY_BUTTON_B)
	check(page.profile_page.dialog=="list","Back to list from review")
	await choose("profile/prev")
	check(page.profile_page.page==0,"Previous backup page")
	await tap(JOY_BUTTON_B)
	check(not page.profile_page.dialog,"Cancel backup list")
	var path=g.profiles.save_dir()
	check(path.simplify_path().begins_with(dir.simplify_path()) and path!=original,"Private testing directory")
	if not path.simplify_path().begins_with(dir.simplify_path()) or path==original: return
	await inspect("switch")
	await approve("player")
	for f in ["island1.json","island2.json","learning.jsonl"]:
		check(FileAccess.get_sha256(original+f)==hashes.pop_front(),"Explorer file unchanged "+f)
	# Exercise recovery from a damaged disposable testing profile.
	for name in ["island1.json","island2.json"]:
		var file=FileAccess.open(path.path_join(name),FileAccess.WRITE)
		file.store_string("{")
		file.close()
	await restart()
	check(g.profiles.active=="player" and g.d.coins==43,"Restart on Explorer after testing")
	await inspect("switch")
	await approve("testing")
	check(g.profiles.blocked,"Recovery required")
	await select_file("restore",1)
	await approve("testing")
	check(not g.profiles.blocked and g.d.coins==43 and g.d.daily.count==1,"Recovered testing profile")
	print(seen.size()," menu layouts, ",replaced," protected operations.")
	done("Controller parents")
