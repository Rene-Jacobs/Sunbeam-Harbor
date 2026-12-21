extends SceneTree
var gate = preload("res://../tests/test_gate.gd").new()
# Test the PIN gate, UI confirmations, list paging and failures independently
# of the disk/scene integration tests. All saves and generated files are private.
const Progress = preload("res://progress.gd")
const Parents = preload("res://parents.gd")

class Files:
	var active="player"
	var assignment=true
	var blocked=false
	var error=""
	var exported=""
	var folder=""
	var saves=[]
	var allowed=true
	func pending(): return assignment
	func label(): return display(active)
	func display(id): return {"player":"Explorer","guest":"Scout","testing":"Parent Testing"}[id]
	func legacy_stars(): return 29
	func transfers(): return saves
	func backups(): return saves
	func open_folder(where):
		folder=where
		return allowed
	func inspect_file(path):
		if allowed and path in saves:
			return {"stars":35,"coins":15,"day":"2026-12-16","count":8}
		error="This file belongs to the other player."
		return {}

class Shell:
	var profiles=Files.new()
	var d
	var record
	var back=false
	var requests=[]
	func _init(path):
		record=Progress.new(path)
		d=record.data
		d.stars=37
		d.coins=310
		profiles.exported=path+"Explorer-2026-12-17-16-02-01.island"
	func action(id):
		if id=="back": back=true
	func profile_action(action,path):
		requests.append([action,path])
		if not profiles.allowed:
			profiles.error="Unable to create a backup."
			return false
		return true

var shell
var board
var ui
var folder=""
var shots=false
var checks=0
var failures=0
func _initialize():
	folder=ProjectSettings.globalize_path("user://fixtures/profiles/dashboard-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	shots=DisplayServer.get_name()!="headless"
	run.call_deferred()

func check(ok,what):
	checks+=1
	if not ok:
		print("FAIL ",what)
		failures+=1

func click(id):
	for item in board.get_children():
		if item is Button and item.get_meta("action","")==id:
			item.pressed.emit()
			return
	check(false,"Missing button "+id.get_slice("/",0))

func text_shown(s):
	for item in board.get_children():
		if item is Label and s in item.text: return true
	return false

func capture(name):
	await process_frame
	for item in board.get_children():
		if item is not Control: continue
		var bounds=item.get_rect()
		if bounds.end.x>1281 or bounds.end.y>721:
			check(false,"Overrun "+name+" "+str(bounds))
		if item is Label or item is Button:
			if item is Label and item.autowrap_mode!=TextServer.AUTOWRAP_OFF:
				if item.get_line_count()*item.get_line_height()>item.size.y+2:
					check(false,"Wrap "+name+" "+item.text)
				continue
			var width=item.get_theme_font("font").get_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,item.get_theme_font_size("font_size")).x
			if width>item.size.x+2: check(false,"Clipped "+name+" "+item.text)
	if shots:
		await RenderingServer.frame_post_draw
		var path=ProjectSettings.globalize_path("user://fixtures/profiles/ui-"+name+".png")
		if root.get_texture().get_image().save_png(path)!=OK: check(false,"Capture "+name)

var fixture_digest=""
func setup(who="player",pending=false):
	if board: board.free()
	shell=Shell.new(folder)
	shell.profiles.active=who
	shell.profiles.assignment=pending
	board=Parents.new()
	root.add_child(board)
	if not fixture_digest: fixture_digest=Parents.Access.create(gate.code(0))
	shell.d.pin_hash=fixture_digest
	board.setup(shell)
	ui=board.profile_page
	for key in gate.code(0): click("digit/"+key)
	check(board.unlocked and board.section==(8 if pending else 0),"Dashboard route")
	if not pending: click("tab/8")

func sample(n):
	var path=folder+"Parent-Testing-2026-12-17-16-32-22-before-operation-%02d.island"%n
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_string("Sample %d"%n)
	file.close()
	shell.profiles.saves.append(path)
	return path

func run():
	setup("player",true)
	await capture("legacy")
	for who in ["player","testing"]:
		setup("player",true)
		click("profile/assign_"+who)
		check(ui.dialog=="confirm" and text_shown("29-star") and text_shown("both profiles"),"Assignment summary")
		await capture("assign-"+who)
		click("back")
		check(shell.requests.is_empty(),"Cancel assignment")
		click("profile/assign_"+who)
		click("profile/confirm")
		check(shell.requests==[["assign_"+who,""]],"Assign once")
	for who in ["player","testing"]:
		for action in ["switch","copy","adventure","math","entire"]:
			setup(who)
			if action=="switch": await capture(who)
			click("profile/"+action)
			check(ui.dialog=="confirm" and text_shown(shell.profiles.label()),"Identify "+action)
			await capture(who+"-"+action)
			click("back")
			check(shell.requests.is_empty() and ui.dialog=="","Cancel "+action)
			click("profile/"+action)
			click("profile/confirm")
			board._command("profile/confirm")
			check(shell.requests==[[action,""]],"Single confirmation "+action)
	setup("testing")
	click("profile/backup")
	check(shell.profiles.folder=="backup","Open backup folder")
	click("profile/save")
	check(shell.profiles.folder=="save","Open save folder")
	click("profile/export")
	check(shell.requests==[["export",""]] and ui.dialog=="export","Export")
	await capture("export")
	click("profile/transfer")
	check(shell.profiles.folder=="transfer","Open transfer folder")
	click("back")
	for action in ["restore","import"]:
		setup("testing")
		click("profile/"+action)
		check(ui.dialog=="list" and ui.files.is_empty(),"Empty "+action+" list")
		await capture("empty-"+action)
		click("back")
		for i in 8: sample(i)
		click("profile/"+action)
		await capture("list-"+action)
		click("profile/next")
		check(ui.page==1,"Page "+action)
		shell.profiles.allowed=false
		click("profile/file/5")
		check(ui.dialog=="error" and text_shown("other player") and shell.requests.is_empty(),"Rejected bad file")
		await capture("error")
		shell.profiles.allowed=true
		click("back")
		click("profile/file/5")
		check(ui.dialog=="confirm" and text_shown("35 stars") and text_shown("Parent Testing"),"Preview "+action)
		await capture("preview-"+action)
		click("back")
		click("profile/prev")
		check(ui.page==0 and shell.requests.is_empty(),"Cancel "+action)
		if action=="import":
			ui._from_disk(ui.files[0])
			await process_frame
		else: click("profile/file/0")
		click("profile/confirm")
		check(shell.requests==[[action,shell.profiles.saves[0]]],"Confirm "+action)
	setup()
	shell.profiles.allowed=false
	click("profile/adventure")
	click("profile/confirm")
	check(ui.dialog=="error" and text_shown("Unable to create"),"Operation failed without leaving")
	click("back")
	click("back")
	check(shell.back and not board.unlocked,"Leave and relock")
	board._command("profile/export")
	check(shell.requests.size()==1,"Lock rejects commands")
	await live_ui()
	print("Profile dashboard ",checks," checks, ",failures," failures")
	quit(failures)

# Drive the actual dashboard with viewport input on an isolated synthetic save.
var actual
var test_dir=""

func pointer(pos:Vector2):
	var motion=InputEventMouseMotion.new()
	motion.position=pos
	root.push_input(motion,true)
	for state in [true,false]:
		var event=InputEventMouseButton.new()
		event.position=pos
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=state
		root.push_input(event,true)
	await process_frame

func press(id:String):
	for item in board.get_children():
		if item is Button and item.get_meta("action","")==id:
			await pointer(item.get_rect().get_center())
			return
	check(false,"Missing clickable button "+id.get_slice("/",0))

func parents():
	await pointer(Vector2(1160,666))
	check(actual.mode=="parents","Open PIN")
	board=actual.ui.parent_page
	for i in (2 if board.panel=="change" else 1):
		for key in gate.code(0): await press("digit/"+key)
	check(board.unlocked,"Open parent dashboard")
	if board.section!=8: await press("tab/8")
	check(board.section==8,"Profiles tab")
	ui=board.profile_page

func launch():
	actual=load("res://main.gd").new()
	actual.name="ProfileUI"
	actual.testing_path=test_dir
	actual.muted=true
	root.add_child(actual)
	for i in 6: await process_frame

func approve():
	await press("profile/confirm")
	for i in 6: await process_frame
	actual=root.get_node("ProfileUI")
	check(actual.mode=="title","Successful operation returns to title")

func live_ui():
	board.free()
	test_dir=folder+"isolated/"
	var old=Progress.new(test_dir)
	old.data.stars=29
	old.data.coins=40
	old.save()
	FileAccess.open(test_dir+"pending-harbor-v4",FileAccess.WRITE).close()
	await launch()
	await parents()
	check(actual.profiles.pending() and actual.d.stars==0,"Unassigned waiting")
	await capture("actual-choice")
	await press("profile/assign_testing")
	await approve()
	check(not actual.profiles.pending() and actual.d.stars==0,"Assignment opened Explorer")
	await parents()
	await capture("actual-player")
	await press("profile/switch")
	await approve()
	check(actual.profiles.active=="testing" and actual.d.stars==29 and actual.d.coins==40,"Switch via UI")
	await parents()
	await capture("actual-testing")
	await press("profile/export")
	check(ui.dialog=="export" and FileAccess.file_exists(actual.profiles.exported),"Export via UI")
	await press("back")
	await press("profile/entire")
	await capture("actual-reset")
	await approve()
	check(actual.d.stars==0 and actual.d.coins==0 and actual.profiles.active=="testing","Reset via UI")
	await parents()
	await press("profile/import")
	await capture("actual-import")
	await press("profile/file/0")
	await capture("actual-preview")
	await approve()
	check(actual.d.stars==29 and actual.d.coins==40,"Import via UI")
	var path=actual.profiles.save_dir()
	check(path.simplify_path().begins_with(test_dir.simplify_path()),"Private fixture")
	if not path.simplify_path().begins_with(test_dir.simplify_path()): return
	actual.free()
	await process_frame
	for name in ["island1.json","island2.json"]:
		var file=FileAccess.open(path+name,FileAccess.WRITE)
		file.store_string("damaged")
		file.close()
	await launch()
	check(actual.profiles.active=="player" and not actual.profiles.blocked,"Restart defaults to undamaged Explorer")
	await parents()
	await press("profile/switch")
	await approve()
	check(actual.profiles.blocked,"Recovery required")
	await parents()
	await capture("actual-recovery")
	await press("profile/restore")
	await capture("actual-backups")
	await press("profile/file/1")
	await approve()
	check(actual.profiles.active=="testing" and not actual.profiles.blocked and actual.d.stars==29,"Restore via UI")
