extends SceneTree
var gate = preload("res://../tests/test_gate.gd").new()
## End-to-end player data lifecycle, with two disposable installation folders.
## Stage the travel only. Earn rewards, solve questions and transact through
## the same player and PIN gates used by the actual game.
var g
var base := ""
var scratch := ""
var pin: String = gate.code(0)
var checks := 0
var failed := 0
var player_file := ""
var testing_file := ""
var source_pin_hash := ""

const JOURNEY = ["visit","found","gears","ducks","fed","apples","rows","steps","lit","lamp","shells",
	"blocks","stars","earned","meet","cycle","home","pets","outing","coins","chapter","route"]
const LEARNING = ["skills","pending","daily","schedule","serial"]
const PREFERENCES = ["settings","voice","music","fx","quality","speed","music_volume","fx_volume","voice_volume"]

func _initialize():
	base=ProjectSettings.globalize_path("user://fixtures/profiles/session-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()]).simplify_path()
	run.call_deferred()

func check(ok:bool, what:String):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",what)

func frames(n:=5):
	for i in n: await process_frame

func isolated():
	var folder=g.record.directory.simplify_path()
	var root_dir=scratch.simplify_path().trim_suffix("/")+"/"
	check(folder.begins_with(root_dir) and g.record.learn.directory==g.record.directory,"Isolated record and journal")
	check(g.mode=="title","Returned to title after loading")

func launch(folder:String):
	if is_instance_valid(g):
		current_scene=null
		g.free()
		await process_frame
	scratch=base.path_join(folder)+"/"
	g=load("res://main.gd").new()
	g.name="Main"
	g.testing_path=scratch
	g.muted=true
	root.add_child(g)
	current_scene=g
	await frames()
	isolated()
	check(g.profiles.active=="player" and not g.profiles.pending(),"Launch enters Explorer profile without legacy records")

func start():
	g.action("start")
	await frames()
	check(g.mode=="play","Enter play")

func enter(code:String):
	for digit in code: g.ui.parent_page._command("digit/"+digit)

func dashboard():
	if g.mode=="parents" and g.ui.parent_page.unlocked: return
	if g.mode=="play": g.action("pause")
	if g.mode!="parents": g.action("parents")
	check(g.mode=="parents" and not g.ui.parent_page.unlocked,"Dashboard starts locked")
	if g.ui.parent_page.panel=="change": enter(pin)
	enter(pin)
	check(g.ui.parent_page.unlocked,"Current installation PIN")

func set_pin(next:String):
	dashboard()
	g.ui.parent_page._command("change")
	enter(next)
	enter(next)
	check(g.ui.parent_page._matches(next) and not g.ui.parent_page._matches(pin),"New parent PIN saved")
	pin=next
	g.ui.parent_page._command("back")

func operate(op:String, path:=""):
	dashboard()
	var active=g.profiles.active
	var before=g.profiles.backups()
	var ok=g.profile_action(op,path)
	check(ok,op+" from "+active+" "+g.profiles.error)
	if not ok: return
	if op=="export":
		check(FileAccess.file_exists(g.profiles.exported),"Export produced one player file")
		return
	await frames(6)
	g=root.get_node("Main")
	isolated()
	var want=active
	if op=="switch": want="testing" if active=="player" else "player"
	check(g.profiles.active==want,op+" active profile "+want)
	if op in ["math","entire","adventure","restore","import"]:
		var after=g.profiles.backups()
		check(after.size()>0 and not before.has(after[0]) and FileAccess.file_exists(after[0]),"Previous state backed up for "+op)

func raw_files(folder:String):
	var result={}
	for name in ["island1.json","island2.json","learning.jsonl"]:
		result[name]=FileAccess.get_sha256(folder.path_join(name))
	return result

func snapshot():
	var state=g.d.duplicate(true)
	state["history"]=g.record.learn.events()
	g.record.learn._integers(state.blocks)
	return state

func compare(state:Dictionary, fields:Array, label:String):
	for key in fields:
		var value=g.record.learn.events() if key=="history" else g.d.get(key)
		# Block colors are integer indices. JSON decodes them as 2.0 after reload.
		if key=="blocks":
			value=value.duplicate(true)
			g.record.learn._integers(value)
		check(value==state[key],label+" keeps "+key)

func same(state:Dictionary, label:String):
	compare(state,JOURNEY+LEARNING+PREFERENCES+["history","explorer"],label)
	check(is_equal_approx(state.practice,g.d.practice) and is_equal_approx(state.free,g.d.free),label+" keeps recorded times")
	if state.pets.kind!="":
		check(is_instance_valid(g.pets.friend) and g.home.pieces.size()==state.home.placed.size(),label+" rebuilt buddy and furnishings")

func blank_adventure():
	check(not g.d.visit and g.d.stars==0 and g.d.coins==0 and g.d.earned.is_empty(),"New adventure and wallet")
	check(g.d.blocks.is_empty() and g.d.shells.is_empty() and g.d.found.is_empty(),"No collection or building")
	check(not g.d.pets.kind and g.d.pets.digs==0 and not is_instance_valid(g.pets.friend),"Pet and treasure reset")
	check(g.d.home.owned=={"lamp":1,"rug":1} and g.d.home.placed.size()==1,"Starter room only")
	check(g.d.outing.mail_done==0 and g.d.outing.mail==-1 and g.d.free==0,"No outings or play time")

func blank_math():
	check(g.d.daily.count==0 and not g.d.daily.celebrated and g.d.pending.is_empty(),"Empty daily count and pending questions")
	check(g.record.learn.events().is_empty() and g.d.practice==0,"No learning history or practice time")
	for state in g.d.skills.values():
		check(state==g.record.learn._new_skill(g.d.settings.start),"Skill set to configured starting level")

func defaults():
	blank_adventure()
	blank_math()
	check(g.d.settings==g.record.learn.RECOMMENDED,"Approved educational settings")

func go(point:Vector3):
	g.player.position=point+Vector3.UP*.06
	g.player.velocity=Vector3.ZERO
	g.show_mode("play")
	await frames(10)

func deliver():
	var coins=g.d.coins
	await go(g.outing.MAIL)
	g.action("use")
	var dest=g.d.outing.mail
	check(dest>=0,"Pick up a parcel")
	await go(g.outing.DOORS[dest])
	g.action("use")
	check(g.d.coins==coins+10,"Paid once")

func answer(right:=true):
	var q=g.quiz.q
	var n=int(q.answer)
	if not right: n=1 if n==0 else 0
	if q.choices.is_empty():
		for digit in str(n): g.action("q_digit"+digit)
	else: g.action("q_select"+str(n))
	g.action("q_check")

func rich_save():
	await start()
	await go(g.toys.GEARS[0])
	await go(g.toys.SHELLS[0])
	await go(Vector3(-12,0,21.95))
	g.action("use")
	check(g.mode=="build","Block yard")
	g.action("color2")
	for i in 5: g.action("place")
	g.action("close")
	check("builder" in g.d.earned and 0 in g.d.found and 0 in g.d.shells,"Collectibles and block reward")
	for i in 3: await deliver()
	await go(g.pets.CORNER)
	for item in ["use","pets_pick_kitten","pets_adopt","pets_name_1","pets_confirm","pets_open","pets_hunt"]: g.action(item)
	check(g.d.pets.kind=="kitten" and g.d.pets.name=="Coco","Adopt Coco")
	await go(g.pets.SPOTS[g.d.pets.spot]+Vector3.BACK*.72)
	await frames(103)
	g.action("use")
	check(g.d.pets.digs==1,"Dig with pet")
	await go(Vector3(0,0,22.4))
	for item in ["use","home_item/daisy","home_color","home_buy","home_exit"]: g.action(item)
	check(g.d.coins==5 and g.d.home.owned.has("daisy"),"Spend coins in shop")
	await go(Vector3(-12,0,9.65))
	g.action("home_edit")
	for item in ["rug","daisy","bed","toy","treasure"]:
		for command in ["home_item/"+item,"home_color","home_rotate","home_place"]: g.action(command)
		check(g.d.home.placed.has(item),"Place "+item)
	g.action("home_exit")
	await go(g.outing.MAIL)
	g.action("use")
	check(g.d.outing.mail>=0 and g.d.outing.mail_done==3,"Save interrupted delivery")
	g.d.settings.goal=21
	g.d.music_volume=62
	g.d.settings.mix=[40,20,15,10,10,5]
	g.record.learn.settings_changed()
	g.action("missions")
	g.action("q_choose_addition")
	for i in 10:
		if i: g.action("q_again")
		await frames(4)
		answer()
		await frames(2)
	check(g.d.skills.addition.level==4 and g.d.daily.count==10,"Adaptive level increased through gameplay")
	g.action("q_exit")
	g.action("missions")
	g.action("q_choose_subtraction")
	answer(false)
	g.action("q_hint")
	g.action("q_exit")
	check(g.d.daily.count==11 and g.d.skills.subtraction.window==[false] and g.d.pending.more_subtraction.help==1,"Open retry with hint and partial goal")
	check(g.record.learn.events().size()==12 and g.d.practice>0,"Attempts and hint logged")

func run():
	seed(718)
	await launch("original")
	defaults()
	check(not g.profile_action("switch"),"Cannot enter testing from title")
	dashboard()
	g.action("back")
	g.action("parents")
	enter(gate.code(1))
	check(not g.ui.parent_page.unlocked and not g.profile_action("switch"),"Incorrect PIN blocks switch")
	g.action("back")
	g.action("explorers")
	g.action("pick/ripple")
	g.action("coat")
	g.action("accent")
	g.action("choose")
	check(g.d.explorer=={"id":"ripple","colors":{"ripple":[1,1]}},"Custom explorer before milestones")
	await rich_save()
	set_pin(gate.code(2))
	source_pin_hash=g.d.pin_hash
	var primary=snapshot()
	await operate("export")
	player_file=g.profiles.exported
	check(not source_pin_hash.is_empty() and not FileAccess.get_file_as_string(player_file).contains(source_pin_hash),"Portable file omits the PIN digest")
	var primary_dir=g.record.directory
	await operate("switch")
	defaults()
	check(g.player.model.kind==0,"Parent Testing starts independently")
	check(g.record.directory!=primary_dir,"Separate active directories")
	await start()
	await deliver()
	g.d.settings.goal=4
	g.d.settings.adaptive=false
	g.record.learn.settings_changed()
	g.action("missions")
	g.action("q_choose_balance")
	answer()
	g.action("q_exit")
	dashboard()
	var parent=snapshot()
	check(g.d.daily.count==1 and g.d.coins==10 and not g.d.pets.kind,"Distinct Parent Testing progress")
	check(not g.profile_action("import",player_file),"Reject Explorer file for testing")
	same(parent,"Wrong-profile import")
	await operate("export")
	testing_file=g.profiles.exported
	check(testing_file!=player_file and FileAccess.file_exists(player_file),"Two independent export files")
	await operate("switch")
	same(primary,"First return")
	dashboard()
	check(not g.profile_action("import",testing_file),"Reject testing file for Explorer")
	await operate("copy")
	same(primary,"Copy leaves Explorer untouched")
	await operate("switch")
	same(primary,"Deep copy in Parent Testing")
	var source_before=raw_files(primary_dir)
	var undo_copy=g.profiles.backups()[0]
	await start()
	var dest=g.d.outing.mail
	await go(g.outing.DOORS[dest])
	g.action("use")
	g.action("missions")
	g.action("q_choose_subtraction")
	answer()
	g.action("q_exit")
	g.action("pause")
	check(g.d.coins==15 and g.d.pending.is_empty() and g.record.learn.events().size()==13,"Testing mutates copy only")
	await operate("restore",undo_copy)
	same(parent,"Undo copy")
	check(raw_files(primary_dir)==source_before,"Copied math, play and testing restore leave all Explorer files byte-identical")
	await launch("original")
	same(primary,"Reopening after testing returns to Explorer")
	dashboard()
	check(not g.profile_action("restore",undo_copy),"Reject opposite backup")
	same(primary,"Denied restore")
	for op in ["adventure","math","entire"]:
		await operate(op)
		compare(primary,PREFERENCES+["pin_hash"],op+" preferences")
		if op!="math": blank_adventure()
		else: compare(primary,JOURNEY,"Math reset")
		if op!="adventure": blank_math()
		else: compare(primary,LEARNING+["history"],"Adventure reset")
		var undo=g.profiles.backups()[0]
		if op=="math":
			await start()
			var stars=g.d.stars
			g.action("missions")
			g.action("q_choose_addition")
			answer()
			g.action("q_exit")
			check(g.d.stars==stars+1 and g.d.daily.count==1,"First practice after math reset awards a fresh star")
		await operate("restore",undo)
		same(primary,"Restore "+op)
		await operate("switch")
		same(parent,"Other profile after "+op)
		await operate("switch")
	await launch("laptop")
	defaults()
	var local=g.profiles.transfer_dir().path_join(player_file.get_file())
	DirAccess.make_dir_recursive_absolute(local.get_base_dir())
	check(DirAccess.copy_absolute(player_file,local)==OK,"Copy single file to clean installation")
	check(g.profiles.transfers().has(local),"Moved save appears in offline picker")
	pin=gate.code(0)
	set_pin(gate.code(3))
	var laptop_pin=g.d.pin_hash
	await operate("import",local)
	same(primary,"Clean laptop transfer")
	check(laptop_pin==g.d.pin_hash and laptop_pin!=source_pin_hash,"Destination PIN retained")
	var previous=g.profiles.backups()[0]
	await launch("laptop")
	same(primary,"Update reopen")
	await operate("restore",previous)
	defaults()
	await operate("restore",g.profiles.backups()[0])
	same(primary,"Restore is itself reversible")
	await operate("switch")
	defaults()
	await operate("import",testing_file)
	same(parent,"Independent testing transfer")
	await operate("entire")
	blank_adventure()
	blank_math()
	compare(parent,PREFERENCES,"Testing reset")
	await launch("laptop")
	same(primary,"Testing reset leaves Explorer unchanged")
	print("Profile gameplay ",checks," checks, ",failed," failures.")
	quit(1 if failed else 0)
