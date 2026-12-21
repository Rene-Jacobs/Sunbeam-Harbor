extends SceneTree
## Run: .\tools\engine.ps1 --headless --script ../tests/learning_check.gd
## All writes go to isolated disposable profiles, never the player's directory.

const Progress = preload("res://progress.gd")
const Learning = preload("res://learning.gd")
var sandbox: String
var checks := 0
var failures := 0
var suites := 0


func _initialize() -> void:
	seed(170630)
	var base := ProjectSettings.globalize_path("user://fixtures/learning/").simplify_path()
	sandbox = base.path_join("%d-%d/" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()])
	if DirAccess.dir_exists_absolute(sandbox) or DirAccess.make_dir_recursive_absolute(sandbox) != OK:
		printerr("Cannot create a disposable profile")
		quit(2)
		return
	print("Test profiles: ", sandbox)
	_defaults()
	_migration()
	_parent_overrides()
	_practice()
	_adaptation()
	_mix()
	_recovery()
	_variety()
	_check(suites == 8, "every test completed")
	print("Adaptive learning checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures else 0)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED: ", label)


func _read(path: String):
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _defaults() -> void:
	var path := sandbox + "new/"
	var r := Progress.new(path)
	var s: Dictionary = r.data.settings
	_check(s.start == 3 and s.adaptive, "start and adaptive defaults")
	_check(s.arithmetic == 20 and not s.fixed_math and s.place == 100 and not s.fixed_place, "default caps")
	_check(s.goal == 15 and r.data.daily.count == 0, "daily goal")
	_check(s.hints and s.voice and r.data.voice and r.data.voice_volume > 0, "optional hints and speech")
	_check(not s.reveal and not s.timed and s.free, "no reveal or time limit, unrestricted exploration")
	_check(s.mix == [35,25,20,10,5,5] and s.frequency == 1, "algebra first and practice mix")
	_check(r.data.pin_hash == "", "parent access independent of play")
	for group in Learning.GROUPS:
		for skill in group:
			_check(r.data.skills[skill].level == 3 and not r.data.skills[skill].extra, skill + " starts at level 3")
			var q := r.learn.get_question(skill, skill)
			_check(q.level == 3 and q.help == 0 and q.attempts == 0 and q.cap == (100 if skill == "place" else 20), skill + " real limits")
	_check(r.data.daily.count == 0 and r.learn.events().is_empty(), "viewing questions creates no attempts")
	var original: Dictionary = r.data.pending.duplicate(true)
	r = Progress.new(path)
	_check(r.data.pending.size() == 14, "all pending questions restored")
	for key in original:
		var item := r.learn.get_question(key, key)
		_check(item.id == original[key].id and item.spoken == original[key].spoken and item.answer == original[key].answer, "resume " + key)
	suites += 1


func _migration() -> void:
	# Reconstruct a v1 snapshot and journal from synthetic gameplay.
	var source := sandbox + "synthetic-v1/"
	var seed_record = Progress.new(source)
	var snapshot = seed_record.default_data.duplicate(true)
	snapshot.visit = true
	snapshot.stars = 3
	for index in [1, 2]:
		snapshot.revision = index
		_write(source + "island%d.json" % index, snapshot)
	var log_file := FileAccess.open(source + "learning.jsonl", FileAccess.WRITE)
	for index in [1, 2]:
		log_file.store_line(JSON.stringify({"timestamp":"2025-01-01T12:00:0%d" % index,"task":"motor3","skill":"missing_addend","question":"3 + ? = 4","answer":index,"correct":index==1,"attempt":1,"independent":true,"guided":false,"used_hint":false}))
	log_file.close()
	var path := sandbox + "legacy/"
	DirAccess.make_dir_recursive_absolute(path)
	for name in ["island1.json", "island2.json", "learning.jsonl"]:
		_check(DirAccess.copy_absolute(source.path_join(name), path + name) == OK, "read-only backup copy " + name)
	var old1 = _read(path + "island1.json")
	var old2 = _read(path + "island2.json")
	var old = old1 if old1.revision > old2.revision else old2
	var history := FileAccess.get_file_as_string(path + "learning.jsonl")
	var r := Progress.new(path)
	_check(r.data.learning_version == 2 and r.data.settings == Learning.RECOMMENDED, "v1 promoted once")
	for key in old:
		if key not in ["revision", "voice"]:
			_check(JSON.parse_string(JSON.stringify(r.data[key])) == old[key], "adventure preserved " + key)
	_check(r.data.daily.count == 0 and r.learn.events().size() == history.split("\n", false).size(), "legacy report available without daily credit")
	for event in r.learn.events():
		_check(event.legacy and event.kind == "attempt" and event.level == 0, "legacy attempts labelled")
	for state in r.data.skills.values():
		_check(state.window.is_empty(), "legacy answers never seed mastery")
	_check(history == FileAccess.get_file_as_string(path + "before-learning/learning.jsonl"), "archived learning history")
	_check(old1 == _read(path + "before-learning/island1.json") and old2 == _read(path + "before-learning/island2.json"), "original saves archived")
	var revised: int = r.data.revision
	r = Progress.new(path)
	_check(r.data.revision == revised, "no second migration on launch")
	var q := r.learn.get_question("balance", "balance")
	r.learn.submit("balance", q.answer)
	var entries := r.learn.events()
	_check(entries.back().legacy == false and entries.front().legacy, "new events append alongside legacy")
	_check(FileAccess.get_file_as_string(path + "learning.jsonl").begins_with(history), "legacy journal untouched")
	var csv := r.learn.export_csv()
	_check(csv.begins_with(path) and FileAccess.file_exists(csv), "export written only to fixture")
	var file := FileAccess.open(csv, FileAccess.READ)
	var header := file.get_csv_line()
	_check(header.has("kind") and header.has("response") and header.has("legacy") and header.has("day"), "CSV columns")
	for entry in entries:
		var row := file.get_csv_line()
		_check(row.size() == header.size() and row[header.find("question")] == entry.question, "CSV row round-trip")
	file.close()
	suites += 1


func _parent_overrides() -> void:
	var path := sandbox + "overrides/"
	var r := Progress.new(path)
	var legacy := r.default_data.duplicate(true)
	legacy.revision = 8
	legacy.voice = false
	legacy.settings = {"start":1, "arithmetic":5, "goal":3}
	legacy.skills = {"gear":{"level":1}, "duck":{"level":4, "independent":true}}
	legacy.earned_levels = {"bridge":5}
	legacy.parent_overrides = {"goal":12, "place":80, "fixed_place":true}
	legacy.parent_levels = {"balance":2}
	_write(path + "island1.json", legacy)
	r = Progress.new(path)
	var d := r.data
	_check(d.settings.start == 3 and d.skills.gear.level == 3 and d.settings.arithmetic == 20 and d.settings.voice, "untagged legacy defaults replaced")
	_check(d.skills.duck.level == 4 and d.skills.bridge.level == 5, "independent prior levels survive")
	_check(d.settings.goal == 12 and d.skills.balance.level == 2 and r.learn.limit("place") == 80, "parent-selected legacy settings")
	d.settings.start = 4
	d.settings.arithmetic = 14
	d.settings.fixed_math = true
	d.settings.hints = false
	d.settings.voice = false
	d.settings.adaptive = false
	d.settings.frequency = 2
	d.settings.mix = [10,20,30,20,10,10]
	d.skills.gear.level = 5
	d.music_volume = 37
	d.pin_hash = "sample".sha256_text()
	d.found = [0]
	d.blocks = {"00":[3,2]}
	r.star("gear0")
	r.learn.settings_changed()
	var q := r.learn.get_question("gear", "gear")
	_check(q.cap == 14 and q.level == 5, "fixed arithmetic ceiling")
	r.learn.help("gear", 1)
	_check(q.help == 0 and r.learn.events().is_empty(), "disabled hints do not alter scoring")
	r = Progress.new(path)
	d = r.data
	_check(d.settings.start == 4 and d.settings.frequency == 2 and d.settings.mix[0] == 10, "starting settings resume")
	_check(d.skills.gear.level == 5 and not d.settings.voice and not d.voice and d.music_volume == 37, "audio and level resume")
	_check(d.pending.gear.id == q.id and d.settings.goal == 12, "pending persisted")
	var place := r.learn.get_question("place", "place")
	d.settings.goal = 33
	r.learn.settings_changed()
	_check(q.id == d.pending.gear.id, "unrelated edit keeps pending")
	d.settings.arithmetic = 10
	r.learn.settings_changed()
	_check(not d.pending.has("gear") and d.pending.place.id == place.id, "only incompatible caps invalidate pending")
	r.learn.reset_skill("balance")
	_check(d.skills.balance.level == 4 and d.skills.gear.level == 5, "individual reset to parent start")
	r.learn.restore_defaults()
	_check(d.settings == Learning.RECOMMENDED and d.skills.gear.level == 5 and d.voice, "restore settings without skill reset")
	_check(d.pin_hash == "sample".sha256_text() and d.stars == 1 and d.blocks["00"].size() == 2 and d.found == [0], "PIN and adventure untouched")
	suites += 1


func _wrong(q: Dictionary) -> int:
	return 1 if q.answer == 0 else 0


func _practice() -> void:
	var path := sandbox + "daily/"
	var r := Progress.new(path)
	var q := r.learn.get_question("gear", "gear")
	_check(not r.learn.submit("gear", _wrong(q)), "wrong answer")
	_check(q.first_wrong and q.help == 0 and r.data.daily.count == 1, "wrong answer is first attempt, no automatic hints")
	r = Progress.new(path)
	var resumed := r.learn.get_question("gear", "gear")
	_check(q.id == resumed.id and resumed.attempts == 1, "resume retry")
	for i in 5:
		r.learn.submit("gear", _wrong(q))
	_check(resumed.help == 0 and resumed.attempts == 6 and r.data.daily.count == 1, "no automatic reveal or goal inflation")
	r.learn.submit("gear", q.answer)
	_check(r.data.skills.gear.window == [false], "correct retry never overwrites first miss")
	var helped := r.learn.get_question("gear", "gear")
	r.learn.help("gear", 1)
	r.learn.help("gear", 2)
	_check(r.learn.submit("gear", helped.answer), "assisted answer succeeds")
	_check(r.data.skills.gear.window == [false] and r.data.daily.count == 2, "assisted counts toward goal only")
	var example := r.learn.get_question("gear", "gear")
	r.learn.help("gear", 3)
	_check(not r.data.pending.has("gear") and not r.learn.submit("gear", example.answer), "example not submitted")
	var another := r.learn.get_question("gear", "gear")
	_check(another.id != example.id and another.fingerprint != example.fingerprint and r.data.daily.count == 2, "fresh follow-up")
	r.learn.submit("gear", another.answer)
	var events := r.learn.events()
	_check(events.size() == 12 and events[0].independent and not events[0].correct, "unassisted miss logged")
	_check(not events[6].independent and events[6].attempt == 7 and not events[6].used_hint, "unhinted retry identified")
	_check(events[7].kind == "hint" and events[8].help == 2 and not events[9].independent and events[9].attempt == 1, "assistance before first response")
	_check(events[10].kind == "demo" and events[10].attempt == 0 and events[11].independent, "demo separate from solution")
	for i in range(3, 16):
		q = r.learn.get_question("bridge", "bridge")
		r.learn.submit("bridge", q.answer)
		_check(r.learn.celebrate == (i == 14), "only celebrate at fifteen")
	_check(r.data.daily.count == 16 and r.data.settings.free, "no lockout")
	q = r.learn.get_question("duck", "duck")
	r.learn.submit("duck", _wrong(q))
	r.data.daily.day = "1999-10-31"
	r.save()
	r = Progress.new(path)
	_check(r.data.daily.day == Time.get_date_string_from_system() and r.data.daily.count == 0, "new local date")
	_check(r.data.pending.duck.id == q.id and r.data.skills.bridge.level == 4, "day rollover preserves challenge and level")
	r.learn.submit("duck", q.answer)
	_check(r.data.daily.count == 0, "yesterday's retry not double counted")
	q = r.learn.get_question("duck", "duck")
	r.learn.submit("duck", q.answer)
	_check(r.data.daily.count == 1, "new daily count")
	suites += 1


func _batch(r, skill: String, successes: int, total := 10) -> void:
	for i in total:
		var q: Dictionary = r.learn.get_question(skill, skill)
		if i >= successes:
			r.learn.submit(skill, _wrong(q))
		r.learn.submit(skill, q.answer)


func _adaptation() -> void:
	var path := sandbox + "adapt/"
	var r := Progress.new(path)
	var waiting := r.learn.get_question("more_gear", "gear")
	_batch(r, "gear", 9)
	_check(r.data.skills.gear.level == 4 and r.data.skills.gear.window.is_empty(), "nine of ten advances with fresh window")
	_check(r.data.skills.balance.level == 3 and r.learn.limit("gear") == 30 and r.learn.limit("balance") == 20, "independent difficulty and arithmetic caps")
	r = Progress.new(path)
	_check(r.data.skills.gear.level == 4 and r.learn.limit("place") == 100, "restart retains promoted level")
	r.data.settings.goal = 18
	r.learn.settings_changed()
	_check(r.learn.get_question("more_gear", "gear").id == waiting.id, "unrelated edit preserves pending even after promotion")
	r.learn.submit("more_gear", waiting.answer)
	_check(r.data.skills.gear.window.is_empty(), "older level still playable but cannot alter new evaluation")
	_batch(r, "gear", 10)
	_check(r.learn.limit("gear") == 100 and r.data.skills.gear.level == 5, "second promotion")
	_batch(r, "balance", 7)
	_check(r.data.skills.balance.level == 3 and not r.data.skills.balance.extra, "70 percent maintains")
	_batch(r, "addition", 6)
	_check(r.data.skills.addition.extra and r.data.skills.addition.low_sets == 0, "60 percent offers help, no drop")
	_batch(r, "duck", 5)
	_batch(r, "duck", 5, 9)
	_check(r.data.skills.duck.level == 3 and r.data.skills.duck.low_sets == 1, "19 observations cannot trigger a drop")
	r = Progress.new(path)
	_batch(r, "duck", 0, 1)
	_check(r.data.skills.duck.level == 2 and r.data.skills.duck.window.is_empty() and r.learn.limit("duck") == 10, "two disjoint low sets reduce one step")
	_batch(r, "wall", 5)
	_batch(r, "wall", 6)
	_batch(r, "wall", 5)
	_check(r.data.skills.wall.level == 3 and r.data.skills.wall.low_sets == 1, "interrupted low sets do not combine")
	r.data.settings.up = 80
	r.learn.settings_changed()
	_batch(r, "sequence", 8)
	_check(r.data.skills.sequence.level == 4, "custom advancement threshold")
	r.data.settings.adaptive = false
	r.learn.settings_changed()
	_batch(r, "time", 10)
	_check(r.data.skills.time.level == 3, "disabled adaptive mode")
	r.data.settings.adaptive = true
	r.learn.settings_changed()
	for i in 10:
		var item := r.learn.get_question("shape", "shape")
		item.fingerprint = "repeated example"
		r.learn.submit("shape", item.answer)
	_check(r.data.skills.shape.level == 3, "one repeated exercise alone cannot promote")
	suites += 1


func _mix() -> void:
	var path := sandbox + "mix/"
	var r := Progress.new(path)
	var count := [0,0,0,0,0,0]
	for i in 100:
		if i % 17 == 0:
			r = Progress.new(path)
		var q := r.learn.get_question("practice")
		count[q.category] += 1
		r.learn.submit("practice", q.answer)
	_check(count == [35,25,20,10,5,5], "mix across sessions")
	r.data.settings.mix = [0,100,0,0,0,0]
	r.data.skills.addition.extra = true
	r.learn.settings_changed()
	var additions := 0
	for i in 6:
		var q := r.learn.get_question("practice")
		_check(q.category == 1, "parent-selected category")
		additions += int(q.skill == "addition")
		r.learn.submit("practice", q.answer)
	_check(additions >= 3 and additions < 6, "extra practice and review")
	_check(r.learn.get_question("gear", "gear").skill == "gear", "story available outside mix")
	suites += 1


func _recovery() -> void:
	var path := sandbox + "recovery/"
	var r := Progress.new(path)
	var q := r.learn.get_question("bridge", "bridge")
	r.learn.help("bridge", 1)
	var bad = _read(path + "island2.json")
	bad.pending.bridge.answer = 999
	_write(path + "island2.json", bad)
	r = Progress.new(path)
	_check(r.slot == 1 and r.data.pending.bridge.id == q.id, "bad question shape falls back to earlier slot")
	r.learn.submit("bridge", q.answer)
	r = Progress.new(path)
	_check(r.data.daily.count == 1 and not r.data.pending.has("bridge"), "can save after recovery")
	var file := FileAccess.open(path + "learning.jsonl", FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string('{"timestamp":"truncated')
	file.close()
	var total := r.learn.events().size()
	q = r.learn.get_question("wall", "wall")
	r.learn.submit("wall", q.answer)
	_check(r.learn.events().size() == total + 1 and r.learn.events().back().id == q.id, "truncated final line cannot swallow next event")
	r.data.daily.day = "2000-01-01"
	r.learn.roll_day()
	_check(r.data.daily.count == 0 and r.data.daily.day == Time.get_date_string_from_system(), "in-session local midnight rollover")
	suites += 1


func _variety() -> void:
	var path := sandbox + "variety/"
	var r := Progress.new(path)
	for level in [1, 3]:
		for group in Learning.GROUPS:
			for skill in group:
				r.data.skills[skill].level = level
				r.learn.settings_changed()
				var prompts := {}
				var last := ""
				var consecutive := 0
				for i in 14:
					var question := r.learn.get_question(skill, skill)
					if question.fingerprint == last:
						consecutive += 1
					prompts[question.fingerprint] = true
					last = question.fingerprint
					r.learn.help(skill, 3)
				_check(consecutive == 0, "never repeat a worked example immediately: %s L%d" % [skill, level])
				_check(prompts.size() >= 6, "enough distinct work for mastery: %s L%d" % [skill, level])
	_check(r.data.daily.count == 0 and r.learn.events().size() == 392, "unsubmitted examples never contribute to goal")
	suites += 1
