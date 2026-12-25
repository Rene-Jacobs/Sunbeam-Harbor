extends RefCounted
## One portable JSON document. The checksum detects damage, not authorship.
## No imported text is executed or interpreted as an object or a file path.
const Prog = preload("res://progress.gd")
const Learning = preload("res://learning.gd")
const Furniture = preload("res://furniture.gd")
const Pets = preload("res://pets.gd")
const Outing = preload("res://outing.gd")
const FORMAT = "SunbeamHarbor.LocalPlayer"
const VERSION = 1
const MAX_BYTES = 64 * 1024 * 1024
const PROFILES = ["player", "testing", "guest"]

var error := ""
var validator = Prog.new("")

func _parse(text: String):
	var json := JSON.new()
	if json.parse(text) != OK: return null
	return json.data

func pack_player(profile: String, snapshot: Dictionary, history: String) -> String:
	error = ""
	# Only the game's player fields belong in a portable file. Never send the
	# dashboard's PIN digest or bookkeeping from the profile manager.
	var player := {}
	for key in validator.data:
		if snapshot.has(key): player[key] = snapshot[key]
	player.pin_hash = ""
	var body := JSON.stringify({"format":FORMAT, "version":VERSION,
		"profile":profile, "data":player, "history":history}, "", true, true)
	var document := JSON.stringify({"payload":body, "sha256":body.sha256_text()})
	# Run the same full check used for imports before handing a backup to disk.
	if unpack_player(document, profile).is_empty(): return ""
	return document

func unpack_player(text: String, expected: String) -> Dictionary:
	error = "Choose a player first."
	if expected not in PROFILES: return {}
	error = "The save is empty or larger than 64 MB."
	if text.is_empty() or text.length() > MAX_BYTES or text.to_utf8_buffer().size() > MAX_BYTES: return {}
	error = "The save is incomplete or damaged."
	var envelope = _parse(text)
	if envelope is not Dictionary or envelope.size() != 2 or envelope.get("payload") is not String: return {}
	var payload: String = envelope.payload
	if envelope.get("sha256") is not String or envelope.sha256 != payload.sha256_text(): return {}
	error = "This file is not a supported Sunbeam Harbor player save."
	var bundle = _parse(payload)
	if bundle is not Dictionary or bundle.get("format") is not String or bundle.format != FORMAT: return {}
	if not Learning._number(bundle.get("version"),VERSION,VERSION): return {}
	if bundle.size() != 5 or bundle.get("profile") not in PROFILES: return {}
	if bundle.profile != expected:
		var owner: String = {"player":"Explorer (slot 1)","guest":"Scout (slot 2)","testing":"Parent Testing"}[bundle.profile]
		error = "This save belongs to %s. Select that profile to import it." % owner
		return {}
	error = "The adventure or learning settings are invalid."
	var d = bundle.get("data")
	if d is not Dictionary or d.get("pin_hash") is not String or not d.pin_hash.is_empty(): return {}
	# Version 1 transfers may predate character selection or reading.
	if not d.has("reading"):d.reading=Prog.Reading.fresh()
	if not d.has("explorer"): d.explorer=Prog.Roster.defaults()
	if d.size() != validator.data.size() or not d.has_all(validator.data.keys()): return {}
	# Reject wrong JSON types before the existing slot reader compares versions.
	for key in ["version", "learning_version", "harbor_version"]:
		if not Learning._number(d[key]): return {}
	# Use Godot's parsed numeric types here, exactly as when reading a slot.
	if not validator._valid_snapshot(d) or not _player_valid(d): return {}
	error = "The pet, cottage or outing data is invalid."
	if not _home_valid(d.home) or not _pet_valid(d.pets) or not _outing_valid(d.outing): return {}
	error = "The learning history is incomplete or damaged."
	if bundle.get("history") is not String or not _history_valid(bundle.history): return {}
	error = ""
	return {"data":d, "history":bundle.history, "profile":bundle.profile}

func _short_text(s) -> bool:
	return s is String and s.length() <= 1024

func _coordinates(a: Array) -> bool:
	for n in a:
		if not (n is int or n is float) or not is_finite(n) or absf(n) > 1000: return false
	return true

func _date(s) -> bool:
	if s is not String or s.length() != 10: return false
	if s[4] != "-" or s[7] != "-": return false
	var digits: String = s.replace("-", "")
	return digits.length() == 8 and digits.is_valid_int() and int(s.substr(5,2)) in range(1,13) and int(s.right(2)) in range(1,32)

func _player_valid(d: Dictionary) -> bool:
	if d.speed < 0.1 or d.speed > 4.0 or not _coordinates(d.position): return false
	for field in Prog.PICKUP_COUNTS:
		var ids: Array = d[field]
		if ids.size() > Prog.PICKUP_COUNTS[field]: return false
		for id in ids:
			if ids.count(id) != 1: return false
	for key in d.earned:
		if not _short_text(key): return false
	if not _date(d.daily.day): return false
	for state in d.skills.values():
		for value in state.examples + state.recent:
			if not _short_text(value): return false
	for slot in d.pending:
		var q: Dictionary = d.pending[slot]
		if slot == "bridge" and q.skill != "bridge": return false
		if q.choices.size() > 4 or q.choices.size() == 1: return false
		for key in ["id","text","math","spoken","hint","demo","fingerprint"]:
			if not _short_text(q[key]): return false
		for choice in q.choices:
			if not _short_text(choice): return false
	return true

func _home_valid(h: Dictionary) -> bool:
	# Empty modules are valid directly after an upgrade, before scene setup.
	for key in ["owned","placed","paint","on"]:
		if h.get(key,{}) is not Dictionary: return false
	var owned: Dictionary = h.get("owned",{}).duplicate()
	owned.merge({"rug":1, "lamp":1})
	for id in owned:
		if not Furniture.NAMES.has(id) or not Learning._number(owned[id],1): return false
	var occupied := {}
	for id in h.get("placed",{}):
		var at: Array = h.placed[id]
		if not owned.has(id) or at.size() != 3 or occupied.has(at[0]): return false
		if at[1] > 3 or at[2] > 3: return false
		var spots := range(10,13) if id in Furniture.RUGS else (range(13,17) if id in Furniture.ART else range(10))
		if at[0] not in spots: return false
		occupied[at[0]] = true
	for id in h.get("on",{}):
		if not owned.has(id) or id not in Furniture.LAMPS or h.on[id] is not bool: return false
	for id in h.get("paint",{}):
		if not owned.has(id) or not Learning._number(h.paint[id],0,3): return false
	return true

func _pet_valid(p: Dictionary) -> bool:
	if p.get("kind","") != "":
		if p.get("name") not in Pets.NAMES: return false
	elif p.get("name","") not in [""]: return false
	if not Learning._number(p.get("spot",0),0,Pets.SPOTS.size()-1) or not Learning._number(p.get("digs",0)): return false
	if p.get("follow",true) is not bool or p.get("asleep",false) is not bool: return false
	var rest = p.get("rest",[])
	return rest is Array and rest.size() in [0,2] and _coordinates(rest)

func _outing_valid(o: Dictionary) -> bool:
	for key in ["mail_done","picnic_done","beach_done"]:
		if not Learning._number(o.get(key,0)): return false
	for key in ["mail","last_mail"]:
		if not Learning._number(o.get(key,-1),-1,Outing.DOORS.size()-1): return false
	if not Learning._number(o.get("parcel",0),0,2) or not Learning._number(o.get("guest",0),0,2): return false
	if o.get("design","shell_frame") not in ["shell_frame","shell_crown"]: return false
	for key in Outing.STOPS:
		var stage = o.get(key,-1)
		var ids = o.get(key+"_spots",[])
		if not Learning._number(stage,-1,3) or ids is not Array: return false
		if ids.is_empty() and stage == -1: continue
		if ids.size() != 3: return false
		# Each trail has one item per zone. A replay needs spare spots in every zone.
		var zones := {}
		for id in ids:
			if not Learning._number(id,0,Outing.STOPS[key].size()-1): return false
			zones[int(id)/3] = true
		if zones.size() != 3: return false
	return true

func _history_valid(history: String) -> bool:
	# Validate one line at a time. Keep the original JSONL including CRLF,
	# legacy rows and any final newline so the transferred log is lossless.
	var offset := 0
	while offset < history.length():
		var end := history.find("\n", offset)
		if end == -1: end = history.length()
		if end - offset > 16384: return false
		var line := history.substr(offset,end-offset).strip_edges()
		offset = end+1
		if line.is_empty(): continue
		var e = _parse(line)
		if e is not Dictionary: return false
		for key in ["timestamp","task","skill","question"]:
			if not _short_text(e.get(key)): return false
		for key in ["correct","independent","guided","used_hint"]:
			if e.get(key) is not bool: return false
		if not Learning._number(e.get("answer"),-1) or not Learning._number(e.get("attempt")): return false
		for key in ["practice_seconds","explore_seconds"]:
			if not Learning._number(e.get(key,0)): return false
		if not e.has("kind"):
			# The first release recorded these events without a category or level.
			if e.has("day") or e.has("legacy") or e.has("word"): return false
			continue
		if e.kind not in ["attempt","hint","demo"] or e.get("legacy") is not bool or e.legacy: return false
		if e.get("word") is not bool or not Learning._number(e.get("level"),1,5): return false
		if not Learning._number(e.get("help"),0,3) or not Learning._number(e.get("category"),0,5): return false
		if not Learning._number(e.get("cap"),5,100): return false
		if Learning.Questions.CATEGORIES.get(e.skill,-1) != e.category: return false
		if not _date(e.get("day")): return false
		for key in ["id","response","expected"]:
			if not _short_text(e.get(key)): return false
	return true
