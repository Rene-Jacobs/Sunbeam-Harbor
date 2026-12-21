extends SceneTree
## Use private copies only. Also exercise a single-slot layout with
## a pet, custom PIN, coins, a placement and interrupted learning.
const Manager=preload("res://profiles.gd")
const Progress=preload("res://progress.gd")
const Learning=preload("res://learning.gd")
var checks:=0
var failures:=0
var base:String
var current
var root_path:String
var p
var pin=preload("res://parent_access.gd").create(preload("res://../tests/test_gate.gd").new().code(0))

func _initialize():
	base=ProjectSettings.globalize_path("user://fixtures/profiles/migration-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())+"/")
	run.call_deferred()

func check(value, name:String):
	checks+=1
	if not value:
		failures+=1
		print("FAIL ",name," - ",current.error if current else "")

func put(path:String,text:String):
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func start_folder(key:String):
	root_path=base+key+"/"
	DirAccess.make_dir_recursive_absolute(root_path)

func boot(active:="player"):
	current=Manager.new(root_path,active)
	p=current.open_player()

func perform(op:String,path:=""):
	var ok=current.perform(op,path,p)
	check(ok,"Operation "+op)
	if ok: boot(current.active)

func hashes(path:String):
	var result=[]
	for file in Manager.FILES:
		result.append(FileAccess.get_sha256(path+file))
	return result

func original():
	var checkpoint=base+"synthetic29/"
	if not FileAccess.file_exists(checkpoint+"island1.json"):
		var fixture=Progress.new(checkpoint)
		fixture.data.stars=29
		fixture.data.gears=2
		fixture.data.found=[0,1]
		fixture.data.apples=3
		fixture.data.ducks=[2,0,1]
		fixture.data.fed=2
		fixture.data.earned=["snacks0","snacks1"]
		fixture.learn.get_question("more_gear","gear")
		fixture.learn.help("more_gear",1)
		for field in ["harbor_version","chapter","route","coins","pets","home","outing"]:
			fixture.data.erase(field)
		fixture.save()
		fixture.save()
	for name in Manager.FILES:
		check(DirAccess.copy_absolute(checkpoint+name,root_path+name)==OK,"Copy "+name)
	put(checkpoint+"pending-harbor-v4","")
	put(root_path+"pending-harbor-v4","")
	return hashes(checkpoint)

func is_fresh():
	return p.data.stars==0 and p.data.coins==0 and p.data.settings==Learning.RECOMMENDED and not p.data.daily.count and p.learn.events().is_empty() and not p.data.pets.get("kind","") and p.data.skills.gear.level==3

func migration(who:String):
	start_folder("old-"+who)
	var before=original()
	var previous=Progress.new(root_path,true)
	var log_size=previous.learn.events().size()
	boot()
	check(current.pending() and current.legacy_stars()==29 and current.active=="player","Unowned original")
	check(is_fresh(),"Safe start")
	check(hashes(root_path+"Backups/Unassigned/")==before,"Byte-faithful archive")
	p.data.coins=3
	p.save()
	perform("switch")
	check(current.pending() and is_fresh(),"Second starts fresh")
	p.data.coins=7
	p.save()
	boot()
	check(current.active=="player" and current.pending() and p.data.coins==3,"Normal launch before ownership")
	perform("assign_"+who)
	check(not current.pending() and current.active=="player","One-time assignment")
	check(not current.perform("assign_player" if who=="testing" else "assign_testing","",p),"Reject reassignment")
	for id in Manager.PLAYERS:
		boot(id)
		check(current.backups().size()==1,"Backup for "+id)
		var preview=current.inspect_file(current.backups()[0])
		check(preview.get("coins")== (7 if id=="testing" else 3),"Prior profile backup "+id)
		if id==who:
			check(p.data.stars==29 and p.data.gears==2 and p.data.apples==3 and p.data.ducks.size()==3,"29-star state")
			for field in ["daily","pending","skills","settings","blocks","shells","earned","position","serial"]:
				check(JSON.stringify(p.data[field])==JSON.stringify(previous.data[field]),"Migration "+field)
			check(log_size==p.learn.events().size() and before[2]==hashes(p.directory)[2],"History preserved")
		else:
			check(is_fresh(),"Other fresh")
	boot()
	check(current.active=="player" and not current.pending() and hashes(root_path)==before,"Original untouched")

func single_slot():
	start_folder("single_slot")
	put(root_path+"pending-harbor-v4","")
	var old=Progress.new(root_path)
	old.data.pin_hash=pin
	old.data.visit=true
	old.data.coins=43
	old.data.stars=8
	old.data.pets={"kind":"bunny","name":"Coco","follow":true,"rest":[],"spot":3,"digs":1}
	old.data.home={"owned":{"rug":1,"lamp":1,"bed":1,"toy":1},"placed":{"bed":[3,1,2]},"paint":{"bed":2},"on":{"lamp":true}}
	old.data.settings.goal=11
	old.data.skills.place.level=4
	old.learn.settings_changed()
	var q=old.learn.get_question("more_addition","addition")
	old.learn.help("more_addition",1)
	old.save()
	var before=hashes(root_path)
	boot()
	check(is_fresh() and current.pending() and p.data.pin_hash==pin,"Use preexisting installation PIN before assignment")
	perform("assign_player")
	check(p.data.coins==43 and p.data.stars==8 and p.data.pets.kind=="bunny" and p.data.home.placed.bed==[3,1,2],"Old single-slot play state")
	check(p.data.pin_hash==pin and p.data.settings.goal==11 and p.data.skills.place.level==4 and p.data.pending.more_addition.id==q.id and p.learn.events().size()==1,"Old single-slot parent and learning state")
	check(hashes(root_path)==before,"Old single-slot unchanged")
	var previous=p.directory
	perform("switch")
	check(p.data.pin_hash==pin and is_fresh(),"Shared PIN, fresh defaults")
	boot()
	check(p.directory==previous and p.data.coins==43,"Automatic update")
	perform("math")
	check(p.data.skills.place.level==3 and p.data.settings.goal==11 and p.data.pin_hash==pin,"Math reset retains preferences")
	var backup=current.backups()[0]
	check(not pin in FileAccess.get_file_as_string(backup),"No PIN in backup")
	perform("restore",backup)
	check(p.data.skills.place.level==4 and p.data.coins==43 and p.data.pending.more_addition.id==q.id,"Recovered single-slot")
	check(current.perform("export","",p),"Export single-slot")
	var file=current.exported
	var pristine=FileAccess.get_file_as_string(file)
	check(current.inspect_file(file).stars==8,"Preview valid import")
	var old_state=hashes(p.directory)
	var backup_count=current.backups().size()
	p.data.coins=99
	var different=current.codec.pack_player("player",p.data,FileAccess.get_file_as_string(p.directory+"learning.jsonl"))
	p.data.coins=43
	put(file,different)
	check(not current.perform("import",file,p) and hashes(p.directory)==old_state,"Prevent swap after preview")
	put(file,"{}")
	check(not current.perform("import",file,p) and current.backups().size()==backup_count,"No replacement after damage")
	put(file,pristine)
	check(not current.inspect_file(file).is_empty(),"Revalidate original")
	perform("import",file)
	check(p.data.coins==43,"Valid transfer")
	var systempath=current._index_path(1)
	put(systempath,"bad")
	boot()
	check(p.data.coins==43 and p.data.pin_hash==pin and not current.pending(),"Redundant profile index recovery")
	p.data.coins=54
	p.save()
	p.data.coins=55
	p.save()
	put(p.directory+"island%d.json"%p.slot,"!torn write")
	boot()
	check(p.data.coins==54 and p.data.pin_hash==pin,"Automatic alternating slot recovery")
	put(p.directory+"island%d.json"%p.slot,"!corrupt")
	boot()
	check(current.blocked and p.data.pin_hash==pin,"No silent start after loss of both slots")
	var previous_directory=p.directory
	perform("restore",backup)
	check(not current.blocked and p.data.coins==43 and p.directory!=previous_directory and FileAccess.get_file_as_string(previous_directory+"island1.json").begins_with("!"),"Restore from damaged profile")
	put(p.directory+"learning.jsonl","torn{")
	perform("restore",backup)
	check(p.learn.events().size()==1 and p.data.pin_hash==pin,"Recover broken history")
	# Force a pre-reset write failure with a file occupying a directory.
	start_folder("permissions")
	boot()
	p.data.stars=14
	p.save()
	put(root_path+"Backups","occupied")
	var safe=hashes(p.directory)
	check(not current.perform("entire","",p) and hashes(p.directory)==safe,"Backup failure leaves both slots intact")
	boot()
	check(p.data.stars==14,"State retained on failed reset")
	start_folder("broken")
	put(root_path+"pending-harbor-v4","")
	put(root_path+"island1.json","{")
	boot()
	check(current.state.is_empty() and current.blocked,"Broken legacy is held for recovery")

func run():
	for id in Manager.PLAYERS: migration(id)
	single_slot()
	print("Migration and recovery ","PASS" if failures==0 else "FAIL"," - ",checks," checks, ",failures," failures.")
	quit(1 if failures else 0)
