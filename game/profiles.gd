extends RefCounted
## Two players and a separate testing folder. A small, mirrored index selects the active
## generation of each folder and the installation PIN. It never stores who was playing.
## The old flat save is read-only. It has no owner until a parent chooses one.
const Progress = preload("res://progress.gd")
const Learning = preload("res://learning.gd")
const PLAYERS = ["player","testing"]
const SLOTS = ["player","testing","guest"]
const DEFAULTS = {"player":"Explorer","guest":"Scout","testing":"Parent Testing"}
const FILES = ["island1.json","island2.json","learning.jsonl"]
const MAX_BYTES = 64 * 1024 * 1024
const PREFS = ["settings","speed","quality","music","fx","voice","voice_volume","fx_volume","music_volume"]
const REASONS = {
	"reading":"reading-reset","adventure":"adventure-reset", "math":"math-reset", "entire":"profile-reset",
	"copy":"copy", "import":"import", "restore":"restore"
}
var root: String
var active: String
var error := ""
var exported := ""
var warning := ""
var blocked := false
var state := {}
var codec=preload("res://portable.gd").new()
var _file_check := {}
var _last_hash := ""

func _init(base:String, selected:="player"):
	root=ProjectSettings.globalize_path(base).simplify_path()
	active=selected if selected in SLOTS else "player"
	state=_index()
	if state.is_empty():
		if FileAccess.file_exists(_index_path(1)) or FileAccess.file_exists(_index_path(2)):
			error="The profile index is unreadable. Your saved files have been left in place."
			return
		_install()

func label() -> String:
	return display(active)

func display(id:String)->String:
	var nickname=state.get("names",{}).get(id,"")
	return nickname if id!="testing" and valid_name(nickname) else DEFAULTS[id]

static func valid_name(value)->bool:
	if value is not String or value.length()<1 or value.length()>9: return false
	for ch in value:
		if ch not in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz": return false
	return value.to_lower()!="testing"

func rename_player(value:String)->bool:
	if not valid_name(value) or active=="testing" or state.is_empty(): return false
	if display("guest" if active=="player" else "player").to_lower()==value.to_lower(): return false
	var next=state.duplicate(true)
	next.names[active]=value
	return _commit(next)

func pending() -> bool:
	return state.get("owner","")=="pending"

func legacy_stars() -> int:
	return int(state.get("stars",0))

func _folder(path:String) -> String:
	var full=root.path_join(path)
	if FileAccess.file_exists(full) or FileAccess.file_exists(full.get_base_dir()) or DirAccess.make_dir_recursive_absolute(full)!=OK:
		error="Could not create a save folder. Check permissions and free space."
		return ""
	return full

func _path(id:String, generation:String) -> String:
	return root.path_join("Profiles/"+id+"/"+generation+"/")

func save_dir() -> String:
	if state.is_empty(): return root
	return _path(active,state[active])

func backup_dir() -> String:
	return _folder("Backups/"+active)

func transfer_dir() -> String:
	return _folder("Transfers")

func open_folder(which:String) -> bool:
	var path:String
	match which:
		"backup": path=backup_dir()
		"transfer": path=transfer_dir()
		"save": path=save_dir()
		_: return false
	if not path or OS.shell_open(path)!=OK:
		error="Could not open the folder in File Explorer."
		return false
	return true

func _list(path:String, exports:bool) -> Array:
	var out=[]
	if path:
		for name in DirAccess.get_files_at(path):
			if name.ends_with(".island") and (not exports or name.begins_with(active+"-")):
				out.append(path.path_join(name))
	out.sort()
	out.reverse()
	return out

func backups() -> Array: return _list(backup_dir(),false)
func transfers() -> Array: return _list(transfer_dir(),true)

func _token() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()

func _read(path:String) -> String:
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>MAX_BYTES:
		error="File is missing, unreadable or larger than 64 MB."
		return ""
	var n=file.get_length()
	var bytes=file.get_buffer(n)
	file.close()
	if bytes.size()!=n:
		error="Could not finish reading the file."
		return ""
	var result=bytes.get_string_from_utf8()
	if result.to_utf8_buffer()!=bytes:
		error="The file contains damaged text."
		return ""
	return result

func _write(path:String, text:String) -> bool:
	# Publish only closed, verified files. The previous generation remains
	# active until every file in a replacement has been read back.
	var tmp=path+".part-"+_token()
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.flush()
		var ok=f.get_error()==OK
		f.close()
		if ok and FileAccess.get_sha256(tmp)==text.sha256_text():
			if DirAccess.rename_absolute(tmp,path)==OK: return true
	error="Could not verify the file. Check permissions and free space."
	return false

func _index_path(n:int) -> String:
	return root.path_join("Profiles/index%d.json"%n)

func _parse(text:String):
	var json=JSON.new()
	if json.parse(text)==OK: return json.data
	return null

func _index() -> Dictionary:
	var latest={}
	for i in [1,2]:
		var path=_index_path(i)
		if not FileAccess.file_exists(path): continue
		var raw=_parse(FileAccess.get_file_as_string(path))
		if raw is not Dictionary or raw.get("body") is not String or raw.get("checksum") is not String or raw.body.sha256_text()!=raw.checksum: continue
		var m=_parse(raw.body)
		if m is not Dictionary or not Learning._number(m.get("schema"),1,1) or not Learning._number(m.get("seq"),1): continue
		if m.get("pin") is not String or m.get("owner") not in ["none","pending","testing","player"]: continue
		var valid:bool=m.get("names") is Dictionary and m.get("app")=="harbor-v4"
		for id in SLOTS:
			var key=m.get(id)
			if key is not String or key.length()!=16 or not key.is_valid_hex_number(false): valid=false
		if valid and int(m.seq)>int(latest.get("seq",0)):
			m.seq=int(m.seq)
			latest=m
	return latest

func _commit(next:Dictionary) -> bool:
	if _index().get("seq",0)!=state.get("seq",0):
		error="The profiles changed in another window. Close this game and reopen it."
		return false
	next.seq=int(state.get("seq",0))+1
	var body=JSON.stringify(next)
	var text=JSON.stringify({"body":body,"checksum":body.sha256_text()})
	var first=1+next.seq%2
	if not _write(_index_path(first),text): return false
	state=next
	# With one verified index published, this second copy is redundant.
	if not _write(_index_path(3-first),text):
		warning="Only one profile index could be written. Check free space."
		error=""
	return true

func store_pin(hash_text:String) -> bool:
	if hash_text==state.pin: return true
	var updated=state.duplicate()
	updated.pin=hash_text
	updated.erase("recovery")
	return _commit(updated)

# Optional parent-held recovery token. Only its digest belongs in the index.
func make_recovery_key()->bool:
	if not state.get("pin",""): return false
	var folder=_folder("Parent recovery")
	if not folder: return false
	var path=folder.path_join("Harbor.key")
	if FileAccess.file_exists(path): return false
	var key=Crypto.new().generate_random_bytes(32).hex_encode()
	if not _write(path,key): return false
	var next=state.duplicate()
	next.recovery=key.sha256_text()
	return _commit(next)

func can_recover()->bool:
	if not state.get("recovery",""): return false
	var f=FileAccess.open(root.path_join("Harbor.key"),FileAccess.READ)
	if not f or f.get_length()!=64: return false
	return f.get_as_text().sha256_text()==state.recovery

func _install() -> void:
	if not _folder("Profiles"): return
	var next={"app":"harbor-v4","names":{},"schema":1,"owner":"none","pin":"","stars":0}
	if FileAccess.file_exists(root.path_join("pending-harbor-v4")):
		# Take the original files as a set, never auto-import either slot.
		var archive=_folder("Backups/Unassigned")
		if not archive: return
		for filename in FILES:
			var src=root.path_join(filename)
			if not FileAccess.file_exists(src): continue
			var dst=archive.path_join(filename)
			if not FileAccess.file_exists(dst):
				if DirAccess.copy_absolute(src,dst)!=OK:
					error="Could not protect the original save. Please check free space."
					return
			if FileAccess.get_sha256(src)!=FileAccess.get_sha256(dst):
				error="The earlier save changed while it was being backed up. Both copies were kept."
				return
		var legacy=Progress.new(archive+"/",true)
		if not legacy.slot:
			error="The earlier save is unreadable. Its original files have been kept."
			return
		next.pin=legacy.data.pin_hash
		next.stars=legacy.data.stars
		next.owner="pending"
	for id in SLOTS:
		next[id]=_stage(id,Progress.new("").data,"")
		if not next[id]: return
	_commit(next)

func _stage(id:String, data:Dictionary, history:String) -> String:
	var token=_token()
	var folder=_path(id,token)
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		error="Cannot create a new save folder."
		return ""
	var fresh=data.duplicate(true)
	fresh.pin_hash=""
	fresh.revision=maxi(1,int(fresh.revision)+1)
	var contents=JSON.stringify(fresh)
	for filename in FILES:
		if not _write(folder+filename,history if filename=="learning.jsonl" else contents): return ""
	var check=Progress.new(folder,true)
	if check.slot==0 or check.data.revision!=fresh.revision:
		error="Could not verify the new save. The previous copy is still active."
		return ""
	return token

func open_player():
	if state.is_empty():
		blocked=true
		return Progress.new("")
	var p=Progress.new(save_dir(),true)
	p.data.pin_hash=state.pin
	if not p.slot or not FileAccess.file_exists(save_dir()+"learning.jsonl"):
		blocked=true
		error=label()+" needs recovery. Use Parents to restore a backup or import a save."
		return p
	p.pin_writer=store_pin
	p.locked=false
	return p

func _load_portable(path:String) -> Dictionary:
	error=""
	if not path.is_absolute_path() or path.get_extension().to_lower()!="island":
		error="Choose a .island player save."
		return {}
	var text=_read(path)
	if error: return {}
	var bundle=codec.unpack_player(text,active)
	error=codec.error
	_last_hash=text.sha256_text()
	if _file_check.get("path","")==path and _last_hash!=_file_check.hash:
		error="The file changed. Select it again to verify the contents."
		return {}
	return bundle

func inspect_file(path:String) -> Dictionary:
	_file_check={}
	var data=_load_portable(path)
	if data.is_empty(): return {}
	_file_check={"path":path,"hash":_last_hash}
	var d=data.data
	return {"stars":d.stars,"coins":d.coins,"day":d.daily.day,"count":d.daily.count}

func _store(id:String, reason:String, bundle:Dictionary) -> bool:
	var text=codec.pack_player(id,bundle.data,bundle.history)
	if text.is_empty():
		# A damaged log cannot be exported as a valid player save. Preserve
		# the original bytes before allowing an explicit recovery instead.
		if reason in ["import","restore"]: return _raw_backup(id)
		error=codec.error
		return false
	var path=transfer_dir() if reason=="export" else _folder("Backups/"+id)
	if path.is_empty(): return false
	var stamp=Time.get_datetime_string_from_system().replace(":","-").replace("T","_")
	var name="%s-%s-%08d-%s-%s.island"%[id,stamp,state.seq,reason,_token().left(6)]
	path=path.path_join(name)
	if not _write(path,text): return false
	if reason=="export": exported=path
	return true

func _bundle(id:String, current) -> Dictionary:
	var path=_path(id,state[id])
	var p=current if id==active else Progress.new(path,true)
	if not p.slot:
		error="A player save needs recovery first."
		return {}
	var history=_read(path+"learning.jsonl")
	if error: return {}
	return {"data":p.data.duplicate(true),"history":history}

func _raw_backup(id:String) -> bool:
	var guard=_folder("Backups/"+id+"/damaged-"+_token())
	if not guard: return false
	var old=_path(id,state[id])
	for file in FILES:
		if FileAccess.file_exists(old+file):
			var target=guard.path_join(file)
			if DirAccess.copy_absolute(old+file,target)!=OK or FileAccess.get_sha256(old+file)!=FileAccess.get_sha256(target):
				error="Could not protect damaged files. No changes made."
				return false
	return true

func _reset(op:String, old:Dictionary) -> Dictionary:
	var fresh=Progress.new("").data
	var previous=old.data
	for key in PREFS: fresh[key]=previous[key]
	for skill in fresh.skills: fresh.skills[skill]=Learning._new_skill(fresh.settings.start)
	for key in ["hints","auto","aloud","level"]:fresh.reading[key]=previous.reading[key]
	for key in ["highlight","slow"]:
		if previous.reading.has(key):fresh.reading[key]=previous.reading[key]
	if op=="reading":
		previous.reading=fresh.reading
		if previous.route=="read":previous.route="free"
		return {"data":previous,"history":old.history}
	if op=="entire": return {"data":fresh,"history":""}
	if op=="adventure":
		fresh.explorer=previous.explorer.duplicate(true)
		fresh.reading=previous.reading.duplicate(true)
		for key in ["skills","practice","daily","schedule","serial","tries","hinted"]:
			fresh[key]=previous[key]
		# Preserve unfinished optional missions. A new story starts at its first gear.
		for slot in previous.pending:
			if slot.begins_with("more_") or slot=="practice":
				fresh.pending[slot]=previous.pending[slot]
		return {"data":fresh,"history":old.history}
	# Keep the question sequence number so future practice stars cannot
	# collide with stars in the preserved adventure.
	for key in ["skills","schedule","daily","practice","pending","tries","hinted"]:
		previous[key]=fresh[key]
	return {"data":previous,"history":""}

func _assign(id:String, current) -> bool:
	if not pending():
		error="The previous save was already assigned."
		return false
	var from=root.path_join("Backups/Unassigned/")
	var old=Progress.new(from,true)
	if not old.slot:
		error="The previous save could not be read."
		return false
	var history=""
	if FileAccess.file_exists(from+"learning.jsonl"):
		history=_read(from+"learning.jsonl")
		if error: return false
	if codec.pack_player(id,old.data,history).is_empty():
		error=codec.error
		return false
	for key in PLAYERS:
		var now=_bundle(key,current)
		if now.is_empty() or not _store(key,"assignment",now): return false
	var next=state.duplicate()
	next.owner=id
	for key in PLAYERS:
		next[key]=_stage(key,old.data if key==id else Progress.new("").data,history if key==id else "")
		if not next[key]: return false
	if not _commit(next): return false
	active="player"
	return true

func perform(op:String, path:String, current) -> bool:
	error=""
	if state.is_empty() or _index().get("seq",0)!=state.get("seq",-1):
		error="Profiles are unavailable or have changed. Please reopen the game."
		return false
	if op=="guest" and not pending():
		active="player" if active=="guest" else "guest"
		return true
	if op=="switch":
		active="player" if active=="testing" else "testing"
		return true
	if blocked and op not in ["restore","import"]:
		error="Restore or import this profile first."
		return false
	if op in ["assign_testing","assign_player"]: return _assign(op.trim_prefix("assign_"),current)
	if op=="export":
		var original=_bundle(active,current)
		return not original.is_empty() and _store(active,"export",original)
	if not REASONS.has(op):
		error="Choose a profile action."
		return false
	var target="testing" if op=="copy" else active
	var incoming={}
	if op in ["import","restore"]:
		if op=="restore" and path not in backups():
			error="Choose a backup from this profile."
			return false
		incoming=_load_portable(path)
		if incoming.is_empty(): return false
	elif op=="copy":
		incoming=_bundle("guest" if active=="guest" else "player",current)
		if incoming.is_empty(): return false
		if codec.pack_player("testing",incoming.data,incoming.history).is_empty():
			error=codec.error
			return false
	if blocked:
		if not _raw_backup(target): return false
	else:
		var before=_bundle(target,current)
		if before.is_empty():
			if op not in ["import","restore"]: return false
			error=""
			if not _raw_backup(target): return false
		elif not _store(target,REASONS[op],before): return false
		if op in ["adventure","math","entire","reading"]: incoming=_reset(op,before)
	var next=state.duplicate()
	next[target]=_stage(target,incoming.data,incoming.history)
	return not next[target].is_empty() and _commit(next)
