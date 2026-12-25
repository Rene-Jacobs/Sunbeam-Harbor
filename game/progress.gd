extends RefCounted

const Reading=preload("res://reading.gd")
const Roster = preload("res://roster.gd")
const Learning = preload("res://learning.gd")

# Each slot is a complete snapshot. Never overwrite the last good one.
var directory := "user://"
var data := {
	"version":1,"visit":false,"found":[],"gears":0,"ducks":[],"fed":0,
	"apples":0,"rows":0,"steps":0,"lit":false,"lamp":false,"shells":[],
	"blocks":{},"stars":0,"earned":[],"music":true,"voice":true,
	"fx":true,"quality":1,"speed":1.0,"position":[0,0,14],
	"practice":0.0,"free":0.0,"tries":{},"hinted":{},"cycle":0,
	"meet":false,"revision":0
}
var default_data: Dictionary
var dirty := false
var failed := false
var slot := 0
var learn: Learning
var _last_voice := true
var locked := false
var pin_writer: Callable

const LIMITS := {"gears":2, "apples":3, "fed":2, "rows":3, "steps":3, "quality":1}
const PICKUP_COUNTS := {"found":2, "ducks":3, "shells":6}
const MAX_JSON_INT := (1 << 53) - 1

func _init(where:String, read_only:=false):
	directory = where
	locked = read_only or where.is_empty()
	# Optional in pre-Explorers snapshots. Never rewrite a read-only generation.
	default_data = data.duplicate(true)
	data.explorer=Roster.defaults()
	data.reading=Reading.fresh()
	if where.is_empty():
		_upgrade_harbor()
		learn=Learning.new(self)
		return
	if not read_only: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	for i in [1,2]:
		var path := directory + "island%d.json"%i
		if not FileAccess.file_exists(path):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK:
			continue
		var raw = json.data
		if _valid_snapshot(raw) and raw.revision > data.revision:
			slot=i
			data=raw
	if not data.has("explorer"): data.explorer=Roster.defaults()
	if not data.has("reading"):data.reading=Reading.fresh()
	var migrate := slot != 0 and not data.has("learning_version")
	if migrate and not read_only:
		_archive_original()
	var upgrade := not data.has("harbor_version")
	if upgrade:
		_upgrade_harbor()
	learn = Learning.new(self)
	_last_voice = data.voice
	if not read_only and (migrate or (upgrade and slot != 0)):
		save()

func _upgrade_harbor() -> void:
	# Completed practice answers substitute for the shorter chapters. Keep the
	# physical step available to a half-finished player, with no new question.
	data.harbor_version=3
	data.coins=0
	data.home={}
	data.pets={}
	data.outing={}
	data.route="story" if data.visit else "free"
	data.chapter={"press":data.gears>0, "lever":data.apples>0,
		"handle":4 if data.lit else (3 if data.steps>0 else 0)}
	if data.ducks.size()==3 or data.fed>0:
		data.fed=2
		star("snacks0")
		star("snacks1")
	# An optional pond/market puzzle left open is still available in Math.
	if data.get("pending") is Dictionary:
		for k in ["duck","rescue","balance","sequence","gear"]:
			if not data.pending.has(k): continue
			if k=="balance" and not data.chapter.lever: continue
			if k=="gear" and not data.chapter.press: continue
			if k=="sequence" and data.steps==0: continue
			var key="more_"+data.pending[k].skill
			if not data.pending.has(key):
				data.pending[key]=data.pending[k]
				data.pending.erase(k)

func _harbor_valid(raw) -> bool:
	if not raw.has("harbor_version"):
		return true
	if not _whole(raw.harbor_version) or raw.harbor_version!=3 or not _whole(raw.get("coins")) or raw.get("route") not in ["story","home","shop","free","pets","hunt","mail","picnic","beach","read"]:
		return false
	raw.coins=int(raw.coins)
	for key in ["home","pets","outing","chapter"]:
		if raw.get(key) is not Dictionary: return false
		Learning._integers(raw[key])
	if raw.chapter.get("press") is not bool or raw.chapter.get("lever") is not bool or not _whole(raw.chapter.get("handle"),4):
		return false
	if raw.pets.get("kind","") not in ["","puppy","kitten","bunny"]: return false
	for key in ["owned","placed","on"]:
		if raw.home.get(key,{}) is not Dictionary: return false
	for n in raw.home.get("owned",{}).values():
		if not _whole(n): return false
	for spot in raw.home.get("placed",{}).values():
		if spot is not Array or spot.size()<3: return false
		for n in spot:
			if not _whole(n): return false
	return true

# Keep the unmodified original and history outside the rotating save slots.
func _archive_original() -> void:
	var path := ProjectSettings.globalize_path(directory)
	var archive := path.path_join("before-learning")
	if DirAccess.make_dir_recursive_absolute(archive) != OK:
		return
	for name in ["island1.json", "island2.json", "learning.jsonl"]:
		var src := path.path_join(name)
		var dst := archive.path_join(name)
		if FileAccess.file_exists(src) and not FileAccess.file_exists(dst):
			DirAccess.copy_absolute(src, dst)

# Godot reads JSON numbers as floats. Reject damaged IDs before converting
# them to integers, so an invalid slot can never displace a valid backup.
func _whole(n, maximum := MAX_JSON_INT) -> bool:
	return (n is float or n is int) and is_finite(n) and n >= 0 and n <= maximum and n == floor(n)

func _valid_snapshot(raw) -> bool:
	if raw is not Dictionary or not _whole(raw.get("version")) or raw.version != 1:
		return false
	if raw.has("reading"):
		if not Reading.valid(raw.reading):return false
		Learning._integers(raw.reading)
	if raw.get("route")=="read" and (not raw.has("reading") or raw.reading.focus==4 or not raw.reading.jobs[raw.reading.focus]):return false
	if raw.has("explorer") and not Roster.valid(raw.explorer): return false
	for key in default_data:
		if not raw.has(key):
			return false
		if default_data[key] is int:
			if not _whole(raw[key], LIMITS.get(key, MAX_JSON_INT)):
				return false
			raw[key] = int(raw[key])
		elif typeof(raw[key]) != typeof(default_data[key]):
			return false
		elif raw[key] is float and (not is_finite(raw[key]) or raw[key] < 0):
			return false
	if raw.position.size() != 3:
		return false
	for n in raw.position:
		if not (n is float or n is int) or not is_finite(n):
			return false
	for key in PICKUP_COUNTS:
		for i in raw[key].size():
			if not _whole(raw[key][i], PICKUP_COUNTS[key] - 1):
				return false
			raw[key][i] = int(raw[key][i])
	# The yard is a 4 by 4 grid with up to five blocks per cell and five colors.
	for cell in raw.blocks:
		if cell.length() != 2 or cell[0] not in "0123" or cell[1] not in "0123":
			return false
		var stack = raw.blocks[cell]
		if stack is not Array or stack.size() > 5:
			return false
		for color in stack:
			if not _whole(color, 4):
				return false
	for count in raw.tries.values():
		if not _whole(count):
			return false
	for hint in raw.hinted.values():
		if hint is not bool:
			return false
	if raw.has("learning_version") and (not _whole(raw.learning_version) or not Learning.valid(raw)): return false
	return _harbor_valid(raw)

func save():
	if locked: return
	# The PIN belongs to this installation, never to a transferable player.
	var snapshot=data
	if pin_writer.is_valid():
		if not pin_writer.call(data.pin_hash):
			failed=true
			return
		snapshot=data.duplicate()
		snapshot.pin_hash=""
	# Keep the old audio control compatible with the shared learning settings.
	if data.voice != _last_voice and data.settings.voice == _last_voice:
		data.settings.voice = data.voice
	data.voice = data.settings.voice
	_last_voice = data.voice
	var n := 2 if slot==1 else 1
	data.revision+=1
	snapshot.revision=data.revision
	snapshot.voice=data.voice
	var path := directory+"island%d.json"%n
	var file := FileAccess.open(path,FileAccess.WRITE)
	failed = true
	if file:
		file.store_string(JSON.stringify(snapshot))
		file.flush()
		if file.get_error()==OK:
			slot=n
			failed=false
			dirty=false
		file.close()

func star(key:String):
	if key not in data.earned:
		data.earned.append(key)
		data.stars+=1

func log_event(skill:String, task:String, question:String, answer:int, right:bool, guided:=false):
	var attempt := int(data.tries.get(task,0))+1
	var help:bool = guided or data.hinted.get(task,false) or attempt>1
	var record := {"timestamp":Time.get_datetime_string_from_system(true),"skill":skill,
		"task":task,"question":question,"answer":answer,"correct":right,"attempt":attempt,
		"guided":guided,"used_hint":data.hinted.get(task,false),"independent":not help,
		"practice_seconds":int(data.practice),"explore_seconds":int(data.free)}
	data.tries[task]=attempt
	if not right:
		data.hinted[task]=true
	var path:=directory+"learning.jsonl"
	var file:=FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file:
		file.seek_end()
		file.store_line(JSON.stringify(record))
		file.close()
	save()
