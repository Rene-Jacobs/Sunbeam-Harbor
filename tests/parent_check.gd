## Disposable profile, isolated from the player's live progress.
## Run .\tools\engine.ps1 --headless --script ../tests/parent_check.gd
extends SceneTree
var gate = preload("res://../tests/test_gate.gd").new()
const Progress = preload("res://progress.gd")
const Parents = preload("res://parents.gd")
class Shell:
	var record
	var d
	var last_action := ""
	func _init(profile):
		record=profile
		d=profile.data
	func action(id): last_action=id

var shell
var board
var scratch: String
var failed := 0
var visual := false

func _initialize():
	go.call_deferred()

func check(ok: bool, label: String):
	if not ok: failed+=1
	print("OK  " if ok else "FAIL  ",label)

func click(id: String):
	for c in board.get_children():
		if c is Button and c.get_meta("action","")==id:
			c.pressed.emit()
			return
	check(false,"Missing button "+id.get_slice("/",0))

func key(code):
	var event := InputEventKey.new()
	event.keycode=code
	event.pressed=true
	board._input(event)

func enter(number: String):
	for n in number:
		key(KEY_0+int(n))

func number(field: String, n:int):
	click("edit/"+field)
	enter(str(n))
	key(KEY_ENTER)

func capture(id: String):
	await process_frame
	for c in board.get_children():
		var rect: Rect2=c.get_rect()
		if rect.end.x>1281 or rect.end.y>721:
			check(false,"Out of bounds "+id+" "+str(rect))
		if c is Label and c.autowrap_mode==TextServer.AUTOWRAP_OFF:
			var width=c.get_theme_font("font").get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,c.get_theme_font_size("font_size")).x
			if width>rect.size.x+2:
				check(false,"Clipped "+id+"   "+c.text+" width "+str(width)+" > "+str(rect.size.x))
	if visual:
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		image.save_png(ProjectSettings.globalize_path("user://fixtures/parent/parents-"+id+".png"))

func start():
	if board: board.free()
	shell=Shell.new(Progress.new(scratch))
	board=Parents.new()
	root.add_child(board)
	board.setup(shell)

func go():
	visual=DisplayServer.get_name()!="headless"
	scratch=ProjectSettings.globalize_path("user://fixtures/parent/parents-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	start()
	await capture("00-pin")
	check(not board.unlocked and board.stats.is_empty(),"No data before PIN")
	check(board.panel=="change","New install asks for setup")
	enter(gate.code(0))
	enter(gate.code(1))
	check(not board.unlocked and shell.d.pin_hash.is_empty(),"Mismatched setup rejected")
	enter(gate.code(0))
	enter(gate.code(0))
	check(board.unlocked,"New installation enrolled")
	start()
	enter(gate.code(1))
	check(not board.unlocked and not board.status.is_empty(),"Wrong PIN rejected")
	enter("02")
	key(KEY_BACKSPACE)
	click("clear")
	for n in gate.code(0): click("digit/"+str(n))
	check(board.unlocked and board.stats.first==0,"Temporary PIN and new profile")
	await capture("00-blank")
	var d=shell.d
	d.lamp=true
	d.stars=81
	d.practice=651
	d.free=5103
	var log:=FileAccess.open(scratch+"learning.jsonl",FileAccess.WRITE)
	log.store_line(JSON.stringify({"timestamp":"2026-12-02T14:02:45","task":"apples","skill":"equivalence","question":"2 + ? = 5","answer":2,"correct":false,"attempt":1,"independent":true,"guided":false,"used_hint":false}))
	log.store_line(JSON.stringify({"timestamp":"2026-12-02T14:02:53","task":"apples","skill":"equivalence","question":"2 + ? = 5","answer":3,"correct":true,"attempt":2,"independent":false,"guided":false,"used_hint":true}))
	log.store_line(JSON.stringify({"timestamp":"2026-12-03T14:00:00","task":"motor3","skill":"missing_addend","question":"3 + ? = 4","answer":1,"correct":true,"attempt":1,"independent":false,"guided":true,"used_hint":true}))
	log.close()
	var learn=shell.record.learn
	# Six first misses, one with help. Six retries. One unsubmitted demonstration.
	for i in 14:
		var id: String=board.NAMES.keys()[i]
		var q=learn.get_question("practice",id)
		if i==0:
			learn.help("practice",1)
			learn.help("practice",2)
		if i<6:
			var value=(q.answer+1)%q.choices.size() if q.choices.size()>0 else (q.answer+1)%7
			learn.submit("practice",value)
		learn.submit("practice",q.answer)
	learn.get_question("practice","addition")
	learn.help("practice",3)
	click("current")
	check(board.stats.first==14 and board.stats.right==8 and board.stats.independent==13 and board.stats.solo==8,"First-answer metrics")
	check(board._rate(board.stats.right,board.stats.first)=="8 / 14   ·   57%" and board._rate(board.stats.solo,board.stats.independent)=="8 / 13   ·   62%","Current counts and rounded percentages")
	check(board.stats.attempts==20 and board.stats.correct==14 and board.word.first>=2 and board.word.first<=14,"All-attempt and word counts")
	check(board.days.size()==1 and board.days[d.daily.day]==board.stats,"Local-day metrics agree with current history")
	check(board.stats.hints==1 and board.stats.tools==1 and board.stats.demos==1 and board.stats.help_first==1 and board.stats.assisted==7,"Hint, tool, demonstration, help and retry metrics")
	check(d.daily.count==14,"Daily count in overview")
	await capture("01-overview")
	click("legacy")
	check(board.stats.first==2 and board.stats.right==1 and board.misses.size()==1 and board.stats.assisted==2,"Legacy events separate")
	check(board._rate(board.stats.right,board.stats.first)=="1 / 2   ·   50%" and board._rate(board.stats.solo,board.stats.independent)=="0 / 1   ·   0%","Legacy percentages exclude retries and guided answers from independent accuracy")
	check(board.days.size()==2 and board.days["2026-12-02"].first==1 and board.days["2026-12-03"].independent==0,"Legacy day and assistance counts")
	await capture("01-legacy")
	click("tab/2")
	await capture("03-legacy")
	click("tab/3")
	await capture("04-legacy")
	click("tab/1")
	check(not board.legacy and board.skills.size()==14,"All current skills")
	await capture("02-skills")
	click("next")
	await capture("02-skills-b")
	click("prev")
	click("more/level/gear")
	check(d.skills.gear.level==4 and d.skills.addition.level==3,"Change one level")
	click("tab/2")
	await capture("03-byday")
	click("tab/3")
	check(board.misses.size()==6,"One row for each missed submission")
	await capture("04-mistakes")
	click("next")
	await capture("04-mistakes-b")
	click("tab/4")
	await capture("05-practice")
	click("edit/goal")
	enter("0")
	key(KEY_ENTER)
	check(board.panel=="number" and d.settings.goal==15,"Reject invalid value")
	enter("21")
	click("apply")
	click("frequency/2")
	click("toggle/hints")
	check(d.settings.goal==21 and d.settings.frequency==2 and not d.settings.hints,"Practice overrides")
	click("tab/5")
	await capture("06-mix")
	number("mix/0",55)
	number("mix/1",5)
	check(d.settings.mix==[55,5,20,10,5,5],"Adjust skill targets")
	click("tab/6")
	await capture("07-difficulty")
	click("more/start")
	click("toggle/adaptive")
	click("toggle/fixed_math")
	click("toggle/fixed_place")
	number("arithmetic",16)
	number("place",80)
	number("down",40)
	number("hold",65)
	number("up",95)
	check(learn.limit("gear")==16 and learn.limit("place")==80 and d.settings.start==4 and not d.settings.adaptive,"Fixed limits, adaptive and starting level")
	check(d.settings.up==95 and d.settings.hold==65 and d.settings.down==40,"Thresholds")
	click("tab/7")
	await capture("08-audio")
	for field in ["voice","fx","music"]:
		click("toggle/"+field)
		number(field+"_volume",35)
	check(not d.settings.voice and not d.voice and not d.music and not d.fx and d.music_volume==35 and d.fx_volume==35 and d.voice_volume==35,"Audio changes")
	click("change")
	var before_change=d.pin_hash
	enter(gate.code(2))
	enter(gate.code(3))
	check(board.panel=="change" and d.pin_hash==before_change,"PIN confirmation mismatch")
	enter(gate.code(4))
	enter(gate.code(4))
	check(board.panel=="saved" and d.pin_hash.length()>64,"PIN changed")
	key(KEY_ESCAPE)
	click("back")
	check(shell.last_action=="back","Escape and return")
	start()
	enter(gate.code(0))
	check(not board.unlocked,"Old PIN no longer works after restart")
	enter(gate.code(4))
	d=shell.d
	check(board.unlocked and d.settings.start==4 and d.settings.goal==21 and d.settings.fixed_math and d.skills.gear.level==4 and d.music_volume==35,"Restart retains settings and PIN")
	click("tab/1")
	click("reset/addition")
	await capture("09-reset")
	key(KEY_ESCAPE)
	check(d.skills.addition.level==3,"Cancel reset")
	click("reset/addition")
	click("yes")
	check(d.skills.addition.level==4 and d.skills.subtraction.level==3 and d.stars==81 and d.lamp,"Single skill reset")
	click("tab/4")
	click("restore")
	click("yes")
	check(d.settings==shell.record.learn.RECOMMENDED and d.skills.gear.level==4 and d.skills.addition.level==4 and d.daily.count==14 and d.lamp and d.stars==81 and not d.pin_hash.is_empty(),"Restore defaults without losing earned progress or PIN")
	click("export")
	var path: String=board.export_path
	check(FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).count("\n")==27,"CSV includes legacy rows and every new event")
	click("back")
	print("Parent test failures ",failed)
	quit(failed)
