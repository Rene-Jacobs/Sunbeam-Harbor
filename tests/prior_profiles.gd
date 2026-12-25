extends SceneTree
const Progress=preload("res://progress.gd")
const Questions=preload("res://questions.gd")
var io=preload("res://portable.gd").new()
var dir=OS.get_environment("SUNBEAM_SHOTS").path_join("legacy-copy")+"/"
func _initialize():run.call_deferred()
func run():
	if OS.get_cmdline_user_args()[0]=="write":
		write()
		return
	var record=Progress.new(dir,true)
	var actual=record.data
	var doc=io.unpack_player(FileAccess.get_file_as_string(dir+"synthetic.island"),"player")
	var old=JSON.parse_string(FileAccess.get_file_as_string(dir+"island%d.json"%record.slot))
	if not record.slot or not doc or ("reading" not in old and actual.reading.level!=1) or JSON.stringify(doc.data.reading)!=JSON.stringify(actual.reading) or not doc.history==FileAccess.get_file_as_string(dir+"learning.jsonl"):
		print("FAIL document")
		quit(1)
		return
	var errors=0
	for key in old:
		if not JSON.parse_string(JSON.stringify(actual[key]))==old[key]:
			print("FAIL save field ",key)
			errors+=1
		if key not in doc.data or not JSON.parse_string(JSON.stringify(doc.data[key]))==old[key]:
			print("FAIL transfer field ",key)
			errors+=1
	print("Legacy fields ",old.size()," math log bytes ",doc.history.length()," failures ",errors)
	quit(errors)
func write():
	seed(818)
	var record=Progress.new(dir)
	var d=record.data
	d.explorer={"id":"bloomie","colors":{"bloomie":[3,2],"slyder":[2,1]}}
	if "reading" in d:
		var rules=load("res://reading.gd")
		d.reading.level=5
		for k in 5:
			var j=rules.start(d.reading,k)
			j.step=1
			rules.assist(d.reading,k,"word")
			if k in [2,3]:rules.submit(d.reading,k,rules.Cards.card(k,j.id).answer)
		d.reading.focus=3
		d.route="read"
	d.coins=58
	d.stars=45
	d.shells=[0,2,4,5]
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
	record.save()
	var doc=io.pack_player("player",d,history)
	var dest=FileAccess.open(dir+"synthetic.island",FileAccess.WRITE)
	dest.store_string(doc)
	dest.close()
	print("Legacy donor ",d.size()," ",record.slot," ",doc.length())
	quit(int(not doc or not record.slot))
