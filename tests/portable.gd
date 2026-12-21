extends SceneTree
## Run with tools/engine.ps1 --headless --script ../tests/portable.gd.
## Fixtures are generated below and never selected from the Windows user folder.
const Save = preload("res://portable.gd")
const Progress = preload("res://progress.gd")
const Questions = preload("res://questions.gd")
var io = Save.new()
var checks := 0
var failures := 0

func _initialize():
	go.call_deferred()

func expect(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",label, "  ",io.error)

func envelope(bundle: Dictionary) -> String:
	var text := JSON.stringify(bundle,"",true,true)
	return JSON.stringify({"payload":text, "sha256":text.sha256_text()})

func malformed(snapshot, label: String, history := ""):
	var file := envelope({"format":Save.FORMAT, "version":Save.VERSION, "profile":"player", "data":snapshot, "history":history})
	expect(io.unpack_player(file, "player").is_empty() and not io.error.is_empty(), label)

func roundtrip(snapshot, history, name):
	var doc = io.pack_player("player",snapshot,history)
	expect(not doc.is_empty(), "Export "+name)
	if doc.is_empty(): return
	var saved = io.unpack_player(doc,"player")
	expect(saved.get("profile") == "player" and saved.get("history") == history, "Log and owner "+name)
	if saved.is_empty(): return
	for key in snapshot:
		if key=="pin_hash": continue
		var a = JSON.parse_string(JSON.stringify(snapshot[key],"",true,true))
		var b = JSON.parse_string(JSON.stringify(saved.data[key],"",true,true))
		expect(a == b, "Preserved "+name+" "+key)

func go():
	seed(42)
	var dir := ProjectSettings.globalize_path("user://fixtures/profiles/portable-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	var record = Progress.new(dir)
	var d = record.data
	roundtrip(d,"","defaults")
	var old=d.duplicate(true)
	old.erase("explorer")
	old.coins=83
	var legacy=io.unpack_player(io.pack_player("player",old,""),"player")
	expect(legacy.data.explorer==Progress.Roster.defaults() and legacy.data.coins==83,"0.1.0 portable upgrade")
	old.revision=3
	var source=FileAccess.open(dir+"island1.json",FileAccess.WRITE)
	source.store_string(JSON.stringify(old))
	source.close()
	var original=FileAccess.get_sha256(dir+"island1.json")
	var loaded=Progress.new(dir,true)
	expect(loaded.slot==1 and loaded.data.coins==83 and loaded.data.explorer==Progress.Roster.defaults(),"Pre-selection snapshot defaults")
	for invalid in [null,{},{"id":"pip","colors":{}},{"id":"rudder","colors":{"figby":[4,1]}},{"id":"figby","colors":{"figby":[0,.1]}},{"id":"ripple","colors":{"ripple":[0,3]}},{"id":"figby","colors":{},"extra":"bad"}]:
		var bad=old.duplicate(true)
		bad.revision=4
		bad.explorer=invalid
		malformed(bad,"Damaged explorer")
		var broken=FileAccess.open(dir+"island2.json",FileAccess.WRITE)
		broken.store_string(JSON.stringify(bad))
		broken.close()
		expect(Progress.new(dir,true).slot==1,"Damaged explorer falls back to previous revision")
	expect(original==FileAccess.get_sha256(dir+"island1.json"),"Read-only recovery does not rewrite old data")
	d.explorer={"id":"bloomie","colors":{"bloomie":[3,2],"slyder":[2,1]}}
	d.pin_hash = "only-on-original"
	d.coins=58
	d.stars=45
	d.shells=[0,2,4,5]
	d.pet_placeholder="nonportable-data"
	d.home={"owned":{"chair":1,"bed":1,"toy":1,"rug":1,"lamp":1,"shell_crown":2},
		"placed":{"rug":[11,2,2],"chair":[0,0,0],"bed":[1,3,3]},
		"on":{"lamp":true},"paint":{"rug":2,"chair":0}}
	d.pets={"kind":"puppy","name":"Sunny","follow":false,"digs":2,"spot":3,"rest":[-6.65,7.08],"asleep":true}
	d.outing={"beach":1,"beach_spots":[0,4,8],"beach_done":2,"picnic":-1,
		"picnic_spots":[1,5,7],"mail":2,"mail_done":10,"parcel":1,"last_mail":0,"guest":2}
	d.blocks={"32":[0,1,2,3,4]}
	record.log_event("missing_addend","motor3","3 + ? = 4",1,true,true)
	for skill in Questions.CATEGORIES:
		var slot="more_"+skill
		for i in 6:
			var q=record.learn.get_question(slot,skill)
			if i==0: record.learn.help(slot,1)
			if i==1: record.learn.help(slot,2)
			if i==2:
				record.learn.help(slot,3)
				continue
			record.learn.submit(slot,q.answer)
		record.learn.get_question(slot,skill)
	record.learn.get_question("bridge","bridge")
	var history=FileAccess.get_file_as_string(dir+"learning.jsonl")
	var doc=io.pack_player("player",d,history)
	expect(not doc.is_empty(),"Saves active quests, pending answers and repeats")
	expect(not "only-on-original" in doc and not "nonportable-data" in doc and d.pin_hash=="only-on-original","No PIN or manager metadata exported")
	d.erase("pet_placeholder")
	roundtrip(d,history,"full")
	roundtrip(d,history.replace("\n","\r\n"),"Windows")
	roundtrip(d,history.strip_edges(),"no terminal newline")
	expect(io.unpack_player(doc,"testing").is_empty() and "Explorer" in io.error,"Crossed profile")
	expect(io.unpack_player(io.pack_player("testing",d,history),"player").is_empty() and "Parent Testing" in io.error,"Reverse cross")
	expect(io.pack_player("unknown",d,history).is_empty(),"Unknown profile")
	expect(io.unpack_player(doc.left(doc.length()-3),"player").is_empty(),"Truncated envelope")
	expect(io.unpack_player(doc.replace("Sunny","Mochi"),"player").is_empty(),"Modified pet without matching hash")
	expect(io.unpack_player(doc.replace("player","testing"),"testing").is_empty(),"Modified owner without matching hash")
	for text in ["", " ", "null", "[]","{","{bad-json}","{}", "\u0001"]:
		expect(io.unpack_player(text,"player").is_empty(),"Reject invalid envelope")
	d.pin_hash=""
	for bad in [[],{},"unknown",false]:
		var fields={"format":Save.FORMAT,"version":Save.VERSION,"profile":"player","data":d,"history":history}
		for key in ["format","version","profile","data","history"]:
			var changed=fields.duplicate()
			changed[key]=bad
			expect(io.unpack_player(envelope(changed),"player").is_empty(),"Wrong type in "+key)
	var b={"format":Save.FORMAT,"version":Save.VERSION+1,"profile":"player","data":d,"history":history}
	expect(io.unpack_player(envelope(b),"player").is_empty(),"Unknown file version")
	for change in [["revision",-1],["speed",0],["version",[]],["learning_version","2"],["harbor_version",{}],["pin_hash",false],["version",2],["learning_version",44],["harbor_version",12],
			["shells",[5,5]],["found",[2]],["position",[1.0,3.0]],["position",[1.0,"n",3.0]],["blocks",{"0A":[1]}],
			["coins",-10],["pin_hash","attack"],["earned",[{}]],["pending",{"bridge":d.pending.more_time}],
			["skills",{}],["outing",{"beach":0,"beach_spots":[0,1,2]}],["outing",{"mail":7}],["outing",{"picnic":1}],
			["outing",{"guest":-1}],["home",{"owned":{"bed":1},"placed":{"bed":[1,-1,0]}}],
			["home",{"placed":{"rug":[1,0,0]}}],["home",{"owned":{"bad":1}}],["home",{"on":{"lamp":0}}],
			["home",{"owned":{"chair":1},"placed":{"lamp":[2,0,1],"chair":[2,1,3]}}],
			["pets",{"name":[]}],["pets",{"spot":99}],["pets",{"name":"Duck"}],["pets",{"kind":"snake"}],["pets",{"rest":[0,"w"]}]]:
		var modified: Dictionary = d.duplicate(true)
		modified[change[0]] = change[1]
		malformed(modified,"Malformed "+change[0])
	var last=JSON.parse_string(history.strip_edges().split("\n")[-1])
	for key in last:
		var wrong=last.duplicate()
		wrong[key]=[]
		malformed(d,"Malformed journal field "+key,JSON.stringify(wrong))
	for frame in ["not a row","{", "[]", "null","{}",history.replace("attempt","damaged"),history.replace("expected","x")]:
		malformed(d,"Malformed log",frame)
	# A synthetic pre-harbor player must survive promotion and transfer.
	var scratch=dir+"migrated/"
	var fixture=Progress.new(scratch)
	fixture.data.stars=29
	fixture.log_event("missing_addend","motor3","3 + ? = 4",1,true,true)
	for field in ["harbor_version","chapter","route","coins","pets","home","outing"]:
		fixture.data.erase(field)
	fixture.save()
	fixture.save()
	var migrated=Progress.new(scratch)
	var rows=FileAccess.get_file_as_string(scratch+"learning.jsonl")
	expect(migrated.data.stars==29,"Synthetic checkpoint")
	roundtrip(migrated.data, rows, "migrated")
	print("Portable save checks ",checks,", failures ",failures)
	quit(failures)
