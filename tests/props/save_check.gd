extends SceneTree
## Run tools/engine.ps1 --headless --script ../tests/props/save_check.gd.
## Every run gets its own disposable fixture tree under the sandbox user://.

const Progress = preload("res://progress.gd")

var scratch: String
var checks := 0
var failures := 0
var completed := 0


func _initialize() -> void:
	scratch = ProjectSettings.globalize_path("user://fixtures/saves/").simplify_path()
	scratch = scratch.path_join("%d-%d/" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()])
	if DirAccess.dir_exists_absolute(scratch) or DirAccess.make_dir_recursive_absolute(scratch) != OK:
		printerr("Could not create fresh test fixtures: ", scratch)
		quit(2)
		return
	print("Testing progress in ", scratch)
	_snapshots()
	_learning_log()
	_recovery()
	_bad_metadata()
	_unwritable_save()
	_check(completed == 5, "all suites ran to the end")
	print("PROGRESS CHECKS: %d, FAILURES: %d" % [checks, failures])
	quit(1 if failures else 0)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED: ", label)


func _write(path: String, text: String) -> void:
	var out := FileAccess.open(path, FileAccess.WRITE)
	_check(out != null, "fixture writable: " + path)
	if out:
		out.store_string(text)
		out.close()


func _snapshots() -> void:
	var dir := scratch + "journey/"
	var state := Progress.new(dir)
	_check(state.slot == 0 and state.data.revision == 0 and not state.failed, "fresh state")
	_check(state.data.stars == 0 and state.data.found.is_empty(), "no prior player data")
	state.data.visit = true
	state.data.found.append(0)
	state.star("gear0")
	state.star("gear0")
	state.dirty = true
	state.save()
	_check(state.slot == 1 and not state.dirty and not state.failed, "first save")
	var first := FileAccess.get_file_as_string(dir + "island1.json")
	var raw: Dictionary = JSON.parse_string(first)
	_check(raw.version == 1 and raw.revision == 1 and raw.stars == 1, "snapshot header and one-time reward")
	_check(raw.has_all(state.default_data.keys()), "all fields on disk")
	_check(not FileAccess.file_exists(dir + "island2.json"), "no early second slot")
	state = Progress.new(dir)
	_check(state.data.found == [0] and state.data.found[0] is int, "single gear reload")
	state.star("gear0")
	_check(state.data.stars == 1, "the same reward stays unique between sessions")
	state.data.found.append(1)
	state.data.gears = 2
	state.data.ducks = [0, 2, 1]
	state.data.shells = [5, 2]
	state.data.apples = 3
	state.data.fed = 2
	state.data.rows = 2
	state.data.blocks = {"02":[0, 3, 4], "13":[2]}
	state.data.position = [-9.25, 0.125, 12.5]
	state.data.voice = false
	state.data.speed = 0.65
	state.save()
	_check(FileAccess.get_file_as_string(dir + "island1.json") == first, "old slot remains byte-for-byte intact")
	state = Progress.new(dir)
	_check(state.slot == 2 and state.data.revision == 2, "newest slot selected")
	_check(state.data.ducks == [0, 2, 1] and state.data.shells == [5, 2], "collectible IDs")
	_check(state.data.rows == 2 and state.data.rows is int and state.data.gears == 2, "quest checkpoint")
	_check(state.data.position == [-9.25, 0.125, 12.5], "fractional spawn coordinates")
	_check(not state.data.voice and state.data.speed == 0.65, "preferences")
	_check(state.data.blocks.size() == 2 and state.data.blocks["02"].size() == 3 and state.data.blocks["02"][2] == 4, "stacked blocks")
	state.data.rows = 3
	state.data.steps = 3
	state.data.lit = true
	state.data.lamp = true
	state.star("lamp")
	state.save()
	state = Progress.new(dir)
	_check(state.slot == 1 and state.data.revision == 3, "third save rotates back to first slot")
	_check(state.data.lit and state.data.lamp and state.data.stars == 2, "lighthouse reward")
	_check(not FileAccess.file_exists(dir + "learning.jsonl"), "free play does not log attempts")
	completed += 1


func _learning_log() -> void:
	var dir := scratch + "practice/"
	var state := Progress.new(dir)
	state.data.free = 57.25
	state.data.practice = 9.75
	state.log_event("missing_addend", "motor3", "3 + ? = 4", 1, true, true)
	state.log_event("missing_addend", "glass0-0", "2 + ? = 5", 2, false)
	var prefix := FileAccess.get_file_as_string(dir + "learning.jsonl")
	state = Progress.new(dir)
	_check(state.data.tries.get("glass0-0") == 1 and state.data.hinted.get("glass0-0") == true, "retry survives restart")
	_check(state.data.free == 57.25 and state.data.practice == 9.75, "practice and free play timers")
	state.data.practice += 3
	state.log_event("missing_addend", "glass0-0", "2 + ? = 5", 3, true)
	state.data.hinted["glass0-1"] = true
	state.log_event("missing_addend", "glass0-1", "4 + ? = 6", 2, true)
	state.log_event("subtraction", "snacks0", "5 − 2 = ?", 3, true)
	var content := FileAccess.get_file_as_string(dir + "learning.jsonl")
	_check(content.begins_with(prefix) and content.ends_with("\n"), "prior JSONL preserved and final line terminated")
	var lines := content.split("\n", false)
	_check(lines.size() == 5, "one log entry per submitted event")
	var expected := [
		["motor3", 1, 1, true, true, false, false],
		["glass0-0", 2, 1, false, false, false, true],
		["glass0-0", 3, 2, true, false, true, false],
		["glass0-1", 2, 1, true, false, true, false],
		["snacks0", 3, 1, true, false, false, true]
	]
	for i in mini(5, lines.size()):
		var event: Dictionary = JSON.parse_string(lines[i])
		var row: Array = expected[i]
		_check(event.task == row[0] and event.answer == row[1] and event.attempt == row[2], "task, answer and attempt #%d" % i)
		_check(event.correct == row[3] and event.guided == row[4], "correct and guided #%d" % i)
		_check(event.used_hint == row[5] and event.independent == row[6], "hint and independence #%d" % i)
		_check(event.explore_seconds == 57 and event.practice_seconds == (9 if i < 2 else 12), "elapsed seconds #%d" % i)
		_check(Time.get_unix_time_from_datetime_string(event.timestamp) > 0, "valid UTC timestamp #%d" % i)
		if i == 4:
			_check(event.question == "5 − 2 = ?" and event.skill == "subtraction", "UTF-8 and separate skill")
	state = Progress.new(dir)
	_check(state.data.tries["glass0-0"] == 2 and state.data.tries["snacks0"] == 1, "recorded attempts by task")
	completed += 1


func _recovery() -> void:
	var dir := scratch + "recovery/"
	var state := Progress.new(dir)
	state.star("gear0")
	state.save()
	var old := FileAccess.get_file_as_string(dir + "island1.json")
	state.star("gear1")
	state.save()
	_write(dir + "island2.json", '{"version":1,"revision":2,"found":[')
	state = Progress.new(dir)
	_check(state.slot == 1 and state.data.stars == 1, "truncated newer file falls back")
	state.star("recovered")
	state.save()
	_check(not state.failed and state.slot == 2, "can save after recovery")
	_check(FileAccess.get_file_as_string(dir + "island1.json") == old, "last good copy survived recovery")
	state = Progress.new(dir)
	_check(state.data.earned == ["gear0", "recovered"], "recovered copy reloads")
	var bad := state.data.duplicate(true)
	bad.revision = 3
	bad.erase("position")
	_write(dir + "island1.json", JSON.stringify(bad))
	_check(Progress.new(dir).slot == 2, "missing field in first slot falls back to second")
	_write(dir + "island2.json", "[]")
	state = Progress.new(dir)
	_check(state.slot == 0 and state.data.revision == 0 and state.data.stars == 0, "no valid file gives clean state")
	completed += 1


func _bad_metadata() -> void:
	var dir := scratch + "invalid/"
	var state := Progress.new(dir)
	state.save()
	for key in ["version", "stars", "position", "coordinates", "blocks", "block key", "revision"]:
		var bad := state.data.duplicate(true)
		bad.revision = 2
		match key:
			"version": bad.version = 100
			"stars": bad.stars = "three"
			"position": bad.position = [0, 4]
			"coordinates": bad.position = [null, 0, 14]
			"blocks": bad.blocks = {"02":[99]}
			"block key": bad.blocks = {"x":[0]}
			"revision": bad.revision = "two"
		_write(dir + "island2.json", JSON.stringify(bad))
		var recovered := Progress.new(dir)
		_check(recovered.slot == 1 and recovered.data.revision == 1, "reject invalid " + key)
	state.save()
	_write(dir + "island1.json", '{"version":1,"revision":"two"}')
	_check(Progress.new(dir).slot == 2, "bad first header cannot mask a valid second slot")
	completed += 1


func _unwritable_save() -> void:
	var dir := scratch + "io/"
	var state := Progress.new(dir)
	state.save()
	# A directory with this filename safely simulates a failed open.
	_check(DirAccess.make_dir_absolute(dir + "island2.json") == OK, "inject write failure")
	state.dirty = true
	state.star("new")
	state.save()
	_check(state.failed and state.dirty and state.slot == 1, "write failure signaled")
	var recovered := Progress.new(dir)
	_check(recovered.data.revision == 1 and recovered.data.stars == 0, "failed save keeps old snapshot")
	completed += 1
