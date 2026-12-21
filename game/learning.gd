extends RefCounted
## The game, parent area and question generator share one local profile.
## Adventure save format 1 remains intact. Learning state has its own version.

const Questions = preload("res://questions.gd")
const GROUPS := [
	["gear", "balance", "bridge", "missing_sub"],
	["addition", "subtraction"], ["place", "sequence"],
	["duck", "wall"], ["time", "money"], ["shape", "measure"]
]
const RECOMMENDED := {
	"start":3, "adaptive":true, "arithmetic":20, "place":100,
	"fixed_math":false, "fixed_place":false, "goal":15, "hints":true,
	"voice":true, "mix":[35,25,20,10,5,5], "frequency":1,
	"up":90, "hold":70, "down":60, "timed":false, "reveal":false, "free":true
}
const RANGES := {
	"start":[1,5], "arithmetic":[5,100], "place":[10,100], "goal":[1,999],
	"frequency":[0,2], "up":[1,100], "hold":[1,100], "down":[1,100]
}
const VOLUMES := {"voice_volume":86, "music_volume":100, "fx_volume":100}
const WINDOW := 10
const RECENT := 20

var d: Dictionary
var directory: String
var celebrate := false
var log_failed := false
var _record: WeakRef
var _previous := {}


func _init(record) -> void:
	_record = weakref(record)
	d = record.data
	directory = record.directory
	if not d.has("learning_version"):
		_initialize_profile()
	_remember_settings()
	roll_day()


func _save() -> void:
	var record = _record.get_ref()
	if record != null:
		record.save()


static func _new_skill(level: int) -> Dictionary:
	return {
		"level":level, "extra":false, "window":[], "examples":[],
		"set_size":0, "low_sets":0, "recent":[], "variant":0, "credit":0
	}


func _initialize_profile() -> void:
	# V1 shipped without a parent area. Only explicit override or attainment
	# records from a legacy profile may supersede the new starting values.
	var saved_settings = d.get("settings", {})
	var overrides = d.get("parent_overrides", {})
	var old_skills = d.get("skills", {})
	var earned = d.get("earned_levels", {})
	var levels = d.get("parent_levels", {})
	d.settings = RECOMMENDED.duplicate(true)
	if overrides is Dictionary:
		for key in RECOMMENDED:
			if not overrides.has(key):
				continue
			var change = overrides[key]
			if change is bool and change and saved_settings is Dictionary and saved_settings.has(key) and RECOMMENDED[key] is not bool:
				change = saved_settings[key]
			if typeof(change) == typeof(RECOMMENDED[key]) or (change is float and RECOMMENDED[key] is int):
				d.settings[key] = change
		if overrides.get("levels") is Dictionary:
			levels = overrides.levels
	_normalize_settings()
	d.skills = {}
	for group in GROUPS:
		for skill in group:
			var level := int(d.settings.start)
			var prior = old_skills.get(skill) if old_skills is Dictionary else null
			if prior is Dictionary and _number(prior.get("level"), 1, 5):
				if prior.get("independent", false) or prior.get("earned", false):
					level = maxi(level, int(prior.level))
				if prior.get("parent", false):
					level = int(prior.level)
			if earned is Dictionary and _number(earned.get(skill), 1, 5):
				level = maxi(level, int(earned[skill]))
			if levels is Dictionary and _number(levels.get(skill), 1, 5):
				level = int(levels[skill])
			d.skills[skill] = _new_skill(level)
	d.pending = {}
	d.daily = {"day":Time.get_date_string_from_system(), "count":0, "celebrated":false}
	d.schedule = [0,0,0,0,0,0]
	d.serial = 0
	d.voice = d.settings.voice
	d.pin_hash = d.get("pin_hash", "") if d.get("pin_hash", "") is String else ""
	for key in VOLUMES:
		d[key] = int(overrides[key]) if overrides is Dictionary and _number(overrides.get(key), 0, 100) else VOLUMES[key]
	d.learning_version = 2


static func _number(value, low := 0, high := 9007199254740991) -> bool:
	return (value is int or value is float) and is_finite(value) and value == floor(value) and value >= low and value <= high


# JSON numbers are doubles on load. Recast the integer fields used in
# formatting, indexing, keyboard submission and level selection.
static func _integers(value) -> void:
	if value is Dictionary or value is Array:
		var keys = value.keys() if value is Dictionary else range(value.size())
		for key in keys:
			var item = value[key]
			if item is float and is_finite(item) and absf(item) < 9.01e15 and item == floor(item):
				value[key] = int(item)
			elif item is Dictionary or item is Array:
				_integers(item)


static func valid(raw: Dictionary) -> bool:
	if raw.learning_version != 2 or raw.get("pin_hash") is not String or not _number(raw.get("serial")):
		return false
	raw.serial = int(raw.serial)
	for key in VOLUMES:
		if not _number(raw.get(key), 0, 100):
			return false
		raw[key] = int(raw[key])
	for key in ["skills", "pending", "settings", "daily"]:
		if raw.get(key) is not Dictionary:
			return false
		_integers(raw[key])
	if raw.daily.get("day") is not String or not _number(raw.daily.get("count")) or raw.daily.get("celebrated") is not bool:
		return false
	if raw.get("schedule") is not Array or raw.schedule.size() != GROUPS.size():
		return false
	_integers(raw.schedule)
	for n in raw.schedule:
		if n is not int:
			return false
	for key in RECOMMENDED:
		if typeof(raw.settings.get(key)) != typeof(RECOMMENDED[key]):
			return false
		if RANGES.has(key) and not _number(raw.settings[key], RANGES[key][0], RANGES[key][1]):
			return false
	if not _valid_mix(raw.settings.mix) or raw.settings.reveal or raw.settings.timed or not raw.settings.free:
		return false
	if raw.settings.up < raw.settings.hold or raw.settings.hold < raw.settings.down:
		return false
	if raw.skills.size() != Questions.CATEGORIES.size():
		return false
	var schema := _new_skill(1)
	for group in GROUPS:
		for skill in group:
			var state = raw.skills.get(skill)
			if state is not Dictionary or not _number(state.get("level"), 1, 5):
				return false
			for key in schema:
				if typeof(state.get(key)) != typeof(schema[key]):
					return false
			if state.window.size() > WINDOW or state.examples.size() != state.window.size():
				return false
			if state.recent.size() > RECENT or not _number(state.low_sets):
				return false
			for result in state.window:
				if result is not bool:
					return false
			if not _number(state.set_size, 0, WINDOW - 1) or not _number(state.variant):
				return false
	for q in raw.pending.values():
		if q is not Dictionary or not raw.skills.has(q.get("skill")) or not _number(q.get("level"), 1, 5):
			return false
		if not _number(q.get("help"), 0, 2) or not _number(q.get("attempts")) or not _number(q.get("cap"), 5, 100):
			return false
		for key in ["id", "fingerprint", "spoken", "text", "math", "hint", "demo"]:
			if q.get(key) is not String:
				return false
		if q.get("choices") is not Array or q.get("word") is not bool or not _number(q.get("category"), 0, 5):
			return false
		if q.category != Questions.CATEGORIES[q.skill] or (q.skill == "bridge" and q.choices.size() != 3):
			return false
		for choice in q.choices:
			if choice is not String:
				return false
		if not _number(q.get("answer")) or (q.choices.size() > 0 and q.answer >= q.choices.size()):
			return false
		if q.get("first_wrong") is not bool:
			return false
	return true


static func _valid_mix(mix) -> bool:
	if mix is not Array or mix.size() != GROUPS.size():
		return false
	var total := 0
	for value in mix:
		if not _number(value, 0, 100):
			return false
		total += int(value)
	return total > 0


func _normalize_settings() -> void:
	var config: Dictionary = d.settings
	for key in RANGES:
		config[key] = clampi(int(config[key]), RANGES[key][0], RANGES[key][1])
	config.hold = mini(config.hold, config.up)
	config.down = mini(config.down, config.hold)
	if not _valid_mix(config.mix):
		config.mix = RECOMMENDED.mix.duplicate()
	_integers(config.mix)
	# Free play, untimed challenges and no automatic reveal are invariants.
	config.free = true
	config.timed = false
	config.reveal = false


func limit(skill: String) -> int:
	var level := int(d.skills[skill].level)
	var place := skill == "place"
	var start := int(d.settings.place if place else d.settings.arithmetic)
	var fixed := bool(d.settings.fixed_place if place else d.settings.fixed_math)
	if level < 3:
		return mini(level * 5, start)
	if fixed or level == 3:
		return start
	return maxi(start, 100 if place or level == 5 else 30)


func _remember_settings() -> void:
	_previous.mix = d.settings.mix.duplicate()
	for skill in d.skills:
		_previous[skill] = [d.skills[skill].level, limit(skill)]


func _forget_questions(skill: String) -> void:
	for slot in d.pending.keys():
		if d.pending[slot].skill == skill:
			d.pending.erase(slot)


func settings_changed() -> void:
	_normalize_settings()
	d.voice = d.settings.voice
	for key in VOLUMES:
		d[key] = clampi(int(d[key]), 0, 100)
	if d.settings.mix != _previous.mix:
		d.schedule = [0,0,0,0,0,0]
	for skill in d.skills:
		var state: Dictionary = d.skills[skill]
		state.level = clampi(int(state.level), 1, 5)
		if _previous[skill] != [state.level, limit(skill)]:
			_clear_window(state)
			_forget_questions(skill)
	_remember_settings()
	_save()


func reset_skill(skill: String) -> void:
	if d.skills.has(skill):
		d.skills[skill] = _new_skill(d.settings.start)
		_forget_questions(skill)
		_remember_settings()
		_save()


func restore_defaults() -> void:
	d.settings = RECOMMENDED.duplicate(true)
	d.music = true
	d.fx = true
	for key in VOLUMES:
		d[key] = VOLUMES[key]
	settings_changed()


func roll_day() -> void:
	var today := Time.get_date_string_from_system()
	if d.daily.day != today:
		d.daily = {"day":today, "count":0, "celebrated":false}
		celebrate = false
		_save()


# Weighted round robin carries the balance into the next play session.
# Extra practice doubles a skill's share inside its category, never excluding
# the other skills. Story and explicitly chosen activities bypass this queue.
func _schedule_skill() -> String:
	var total := 0
	var chosen := -1
	for i in GROUPS.size():
		var weight := int(d.settings.mix[i])
		if weight <= 0:
			continue
		total += weight
		d.schedule[i] += weight
		if chosen < 0 or d.schedule[i] > d.schedule[chosen]:
			chosen = i
	d.schedule[chosen] -= total
	var skill := ""
	total = 0
	for key in GROUPS[chosen]:
		var weight := 2 if d.skills[key].extra else 1
		d.skills[key].credit += weight
		total += weight
		if skill.is_empty() or d.skills[key].credit > d.skills[skill].credit:
			skill = key
	d.skills[skill].credit -= total
	return skill


func get_question(slot: String, skill: String = "") -> Dictionary:
	roll_day()
	if d.pending.has(slot):
		return d.pending[slot]
	if skill.is_empty():
		skill = _schedule_skill()
	if not d.skills.has(skill):
		push_error("Unknown skill: " + skill)
		return {}
	var state: Dictionary = d.skills[skill]
	var cap := limit(skill)
	var q := {}
	var oldest := RECENT + 1
	# Preserve the normal rotation of formats. If every draw is a repeat,
	# sample alternative formats before falling back to the oldest candidate.
	for i in 24:
		var variant := int(state.variant) + maxi(0, i - 11)
		var candidate := Questions.make(skill, state.level, cap, variant)
		candidate.fingerprint = str(candidate.get("fingerprint", candidate.text + "|" + candidate.math))
		var used: int = state.recent.find(candidate.fingerprint)
		if used < oldest:
			q = candidate
			oldest = used
		if used == -1:
			break
	state.variant += 1
	state.recent.erase(q.fingerprint)
	state.recent.append(q.fingerprint)
	if state.recent.size() > RECENT:
		state.recent.pop_front()
	d.serial += 1
	q.id = "%s-%d" % [skill, d.serial]
	q.cap = cap
	q.attempts = 0
	q.help = 0
	q.first_wrong = false
	d.pending[slot] = q
	_save()
	return q


func help(slot: String, tier: int) -> void:
	if not d.settings.hints or not d.pending.has(slot) or tier < 1 or tier > 3:
		return
	roll_day()
	var q: Dictionary = d.pending[slot]
	q.help = maxi(tier, q.help)
	_log(q, "demo" if tier == 3 else "hint", slot, -1, false, tier)
	if tier == 3:
		d.pending.erase(slot)
	_save()


func submit(slot: String, value: int) -> bool:
	celebrate = false
	if not d.pending.has(slot):
		return false
	var q: Dictionary = d.pending[slot]
	if value < 0 or (not q.choices.is_empty() and value >= q.choices.size()):
		return false
	roll_day()
	q.attempts += 1
	var right := value == int(q.answer)
	if q.attempts == 1:
		q.first_wrong = not right
		d.daily.count += 1
		if d.daily.count == d.settings.goal and not d.daily.celebrated:
			d.daily.celebrated = true
			celebrate = true
		# New levels may already have been earned in another slot. Don't
		# count stale problems against the new evaluation window.
		if q.help == 0 and q.level == d.skills[q.skill].level:
			_evaluate(q, right)
	_log(q, "attempt", slot, value, right, q.help)
	if right:
		d.pending.erase(slot)
	_save()
	return right


func _clear_window(state: Dictionary) -> void:
	state.window = []
	state.examples = []
	state.set_size = 0
	state.low_sets = 0
	state.extra = false


func _evaluate(q: Dictionary, right: bool) -> void:
	var state: Dictionary = d.skills[q.skill]
	state.window.append(right)
	state.examples.append(q.fingerprint)
	if state.window.size() > WINDOW:
		state.window.pop_front()
		state.examples.pop_front()
	state.set_size += 1
	if state.window.size() < WINDOW:
		return
	var score: int = state.window.count(true) * 100 / WINDOW
	state.extra = score < d.settings.hold
	var new_level := int(state.level)
	# Only consecutive disjoint ten-question sets can reduce difficulty.
	if state.set_size == WINDOW:
		state.set_size = 0
		state.low_sets = state.low_sets + 1 if score < d.settings.down else 0
		if state.low_sets >= 2:
			new_level = maxi(1, state.level - 1)
	if score >= d.settings.up:
		var different := {}
		for i in WINDOW:
			if state.window[i]:
				different[state.examples[i]] = true
		# Small pools such as shape recognition can run out of examples.
		# Repeating one successful problem must not trigger a promotion.
		if different.size() >= mini(6, ceili(d.settings.up / 10.0)):
			new_level = mini(5, state.level + 1)
	if d.settings.adaptive and new_level != state.level:
		state.level = new_level
		_clear_window(state)
		_previous[q.skill] = [state.level, limit(q.skill)]


func _log(q: Dictionary, kind: String, slot: String, value: int, right: bool, tier: int) -> void:
	var attempt := kind == "attempt"
	var response := ""
	var expected := str(q.answer)
	if not q.choices.is_empty():
		expected = q.choices[q.answer]
	if attempt:
		response = str(value) if q.choices.is_empty() else str(q.choices[value])
	var event := {
		"timestamp":Time.get_datetime_string_from_system(true), "day":d.daily.day,
		"kind":kind, "legacy":false, "id":q.id, "task":slot, "skill":q.skill,
		"category":q.category, "word":q.word, "level":q.level, "cap":q.cap,
		"question":(q.text + " " + q.math).strip_edges(),
		"answer":value, "response":response, "expected":expected,
		"attempt":q.attempts, "correct":right, "guided":kind == "demo",
		"help":tier, "used_hint":tier > 0, "independent":attempt and q.attempts == 1 and tier == 0,
		"practice_seconds":int(d.practice), "explore_seconds":int(d.free)
	}
	var path := directory.path_join("learning.jsonl")
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	log_failed = file == null
	if file:
		# Keep an interrupted final line separate from the next complete event.
		var separator := false
		if file.get_length() > 0:
			file.seek_end(-1)
			separator = file.get_8() != 10
		file.seek_end()
		if separator:
			file.store_8(10)
		file.store_line(JSON.stringify(event))
		file.flush()
		log_failed = file.get_error() != OK
		file.close()


func events() -> Array:
	var result := []
	var file := FileAccess.open(directory.path_join("learning.jsonl"), FileAccess.READ)
	if not file:
		return result
	while file.get_position() < file.get_length():
		var json := JSON.new()
		if json.parse(file.get_line()) != OK or json.data is not Dictionary:
			continue
		var entry: Dictionary = json.data
		if not entry.has_all(["timestamp", "task", "skill", "question", "answer", "correct", "attempt", "independent", "guided", "used_hint"]):
			continue
		if entry.has("kind") and not entry.has_all(["legacy", "level", "day", "help", "response", "expected", "word", "category"]):
			continue
		_integers(entry)
		if not entry.has("kind"):
			# Preserve the original record and interpretation for reports only.
			entry.merge({
				"kind":"attempt", "legacy":true, "level":0, "category":-1, "cap":0,
				"id":"legacy-" + str(entry.task), "word":false, "response":str(entry.answer),
				"expected":"", "help":3 if entry.guided else (1 if entry.used_hint else 0),
				"day":str(entry.timestamp).left(10), "practice_seconds":0, "explore_seconds":0
			})
		result.append(entry)
	file.close()
	return result


func export_csv() -> String:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := directory.path_join("SunbeamHarbor-learning-" + stamp + ".csv")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return ""
	var columns := PackedStringArray([
		"timestamp", "day", "kind", "legacy", "id", "task", "skill", "category", "word",
		"level", "cap", "question", "answer", "response", "expected", "attempt", "correct",
		"guided", "help", "used_hint", "independent", "practice_seconds", "explore_seconds"
	])
	file.store_csv_line(columns)
	for entry in events():
		var row := PackedStringArray()
		for key in columns:
			var item = entry.get(key, "")
			var text := str(item)
			if item is String and not text.is_empty() and text.left(1) in ["=", "+", "-", "@", "\t", "\r"]:
				text = "'" + text
			row.append(text)
		file.store_csv_line(row)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ProjectSettings.globalize_path(path) if ok else ""
