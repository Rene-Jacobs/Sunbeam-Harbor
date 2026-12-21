extends "res://../tests/pad_driver.gd"

const Access=preload("res://parent_access.gd")
const Profiles=preload("res://profiles.gd")

func run():
	await launch(40)
	check(OS.get_user_data_dir().get_file()=="SunbeamHarborGame","App identity")
	check(g.profiles.label()=="Explorer" and g.d.stars==0 and g.record.learn.events().is_empty(),"Fresh local progress")
	var gate=preload("res://../tests/test_gate.gd").new()
	var pin=gate.code(0)
	# Public PBKDF2 reference vector, independent of game credentials.
	check(Access.derive("password","salt".to_utf8_buffer(),2).hex_encode()=="ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43","KDF interoperability")
	g.name="Harbor"
	await choose("parents")
	var board=g.ui.parent_page
	check(board.panel=="change" and not board.unlocked,"No default credentials")
	for i in 2:
		for digit in pin: await choose("digit/"+digit)
	check(board.unlocked and g.d.pin_hash.begins_with("p1:"),"Setup via pad")
	check(g.profiles.make_recovery_key(),"Opt-in parent recovery")
	check(not g.profiles.can_recover(),"Key must be supplied manually")
	var path=g.profiles.root
	DirAccess.copy_absolute(path.path_join("Parent recovery/Harbor.key"),path.path_join("Harbor.key"))
	check(g.profiles.can_recover(),"Parent key recognized")
	await tap(JOY_BUTTON_B)
	await choose("parents")
	await choose("recover")
	for i in 2:
		for digit in gate.code(1): await choose("digit/"+digit)
	check(g.ui.parent_page.unlocked and not g.profiles.can_recover(),"Recovery changes PIN and retires key")
	await choose("tab/8")
	await choose("profile/nickname")
	for letter in "FINCH": await choose("profile/letter/"+letter)
	await choose("profile/done")
	check(g.profiles.label()=="Finch","Nickname via pad")
	for invalid in ["","Scout","Testing","A/B","Name\n","123","LONGERNAME","[b]"]:
		check(not g.profiles.rename_player(invalid),"Reject unsafe or duplicate name")
	var original=g.profiles.save_dir()
	g.d.coins=42
	g.record.save()
	check(g.profiles.perform("export","",g.record),"Export player")
	var file=g.profiles.exported
	var text=FileAccess.get_file_as_string(file)
	check("Finch" not in file and "Finch" not in text and g.d.pin_hash not in text,"No personal labels or credentials in transfers")
	var envelope=JSON.parse_string(text)
	envelope.payload=envelope.payload.replace(g.profiles.codec.FORMAT,"OtherGame.Player")
	envelope.sha256=envelope.payload.sha256_text()
	check(g.profiles.codec.unpack_player(JSON.stringify(envelope),"player").is_empty(),"Refuse valid checksum for foreign app")
	await choose("profile/guest")
	await choose("profile/confirm",16)
	await wait(10)
	g=root.get_node("Harbor")
	player=g.player
	check(g.profiles.active=="guest" and g.d.coins==0 and g.profiles.save_dir()!=original,"Independent second adventure")
	check(g.profiles.inspect_file(file).is_empty(),"Reject cross-slot import")
	check(g.profiles.rename_player("Coral"),"Second nickname")
	g.d.coins=13
	g.record.save()
	check(g.profiles.perform("export","",g.record),"Second export")
	var transfer=g.profiles.exported
	check(g.profiles.perform("entire","",g.record),"Reset with backup")
	var guest=Profiles.new(dir,"guest")
	var record=guest.open_player()
	check(record.data.coins==0 and guest.label()=="Coral" and guest.backups().size()==1,"Second profile backup")
	check(guest.perform("import",transfer,record),"Reimport")
	var session=Profiles.new(dir)
	check(session.label()=="Finch" and session.open_player().data.coins==42,"Restart on player one")
	check(Profiles.new(dir,"guest").open_player().data.coins==13,"Restored second player")
	check(Profiles.new(dir,"testing").open_player().data.coins==0,"Testing separate")
	var model=player.model
	model.pose(.2,4.,true)
	check(model.jump>0 and model.visible,"Airborne otter")
	model.sit(.1)
	check(model.hips[0].rotation.x>1.,"Seated pose")
	g.quiz.finished=true
	g.quiz.draw()
	check(g.ui.base.get_children().any(func(node): return node is Label and "Coral" in node.text),"Feedback uses active label")
	done("Foundation")
