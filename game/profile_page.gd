extends RefCounted
## Parent-only profile controls. All writes go through the game's profile service.
## Keep the path attached to the displayed row even if a new file appears later.

const OPERATIONS := {
	"adventure":"Reset Adventure Progress",
	"math":"Reset Math Learning History",
	"entire":"Reset Entire Player Profile",
	"restore":"Restore Previous Backup",
	"export":"Export Player Save",
	"import":"Import Player Save",
	"save":"Open Save Folder",
	"backup":"Open Backup Folder"
}
const PER_PAGE := 5
const BLUSH := Color("#ffe8df")
const HONEY := Color("#fff0bc")

var ui
var profiles
var dialog := ""
var op := ""
var detail := ""
var heading := ""
var chosen := ""
var files: Array = []
var page := 0
var picker: FileDialog
var busy := false
var draft:=""

func _init(board, service):
	ui=board
	profiles=service

func recovery():
	var other:String = profiles.display("player") if profiles.active=="testing" else "Parent Testing"
	ui._line("Use a backup or a portable save to recover this player’s progress.")
	ui._rect(270,120,965,173,HONEY,16)
	ui._txt(profiles.label()+" needs recovery",294,140,905,51,26,ui.INK,true)
	ui._txt("A profile file is missing or damaged. Before recovery, the game will copy any remaining save files to the Backup folder.",
			294,191,905,76,19,ui.INK,false,false,true)
	ui._btn("Restore Previous Backup",270,320,473,64,"profile/restore",ui.MINT,20)
	ui._btn("Import Player Save",762,320,473,64,"profile/import",ui.MINT,20)
	ui._btn("Open Backup Folder",270,402,473,58,"profile/backup",ui.WHITE)
	ui._btn("Open Save Folder",762,402,473,58,"profile/save",ui.WHITE)
	ui._btn("Switch to "+other,762,510,473,58,"profile/switch",ui.NAVY)

func draw():
	var d: Dictionary=ui.data
	var other:String = profiles.display("player") if profiles.active=="testing" else "Parent Testing"
	ui._line("Each launch starts on player one. All profiles share your local parent PIN.")
	ui._rect(270,120,965,108,ui.NAVY,16)
	ui._txt(profiles.label(),294,132,292,43,26,ui.GOLD,true)
	ui._txt(ui.reading_report.amount(d.stars,"star")+"    •    "+ui.reading_report.amount(d.coins,"coin"),294,173,281,39,18,ui.WHITE)
	ui._btn("Switch to "+other,587,148,277,52,"profile/switch",ui.MINT,17)
	ui._btn("Copy to Parent Testing",881,148,329,52,"profile/copy",ui.PAPER)
	if profiles.pending():
		ui._rect(270,241,965,99,HONEY)
		ui._txt("Previous save   •   "+ui.reading_report.amount(profiles.legacy_stars(),"star"),293,248,529,39,21,ui.INK,true)
		ui._txt("Choose who keeps it. The other player starts fresh.",293,283,524,43,17,ui.INK)
		ui._btn("Give to Explorer",820,265,174,49,"profile/assign_player",ui.GOLD)
		ui._btn("Give to Testing",1005,265,205,49,"profile/assign_testing",ui.GOLD)
	else:
		ui._rect(270,241,965,99,ui.FOAM)
		var slot="player" if profiles.active=="guest" else "guest"
		ui._txt("Player 1" if slot=="player" else "Player 2",290,252,200,26,17,ui.TEAL,true)
		ui._txt(profiles.display(slot),290,280,250,39,23,ui.INK,true)
		ui._btn("Switch player",587,264,277,52,"profile/guest",ui.MINT)
		if profiles.active!="testing":
			ui._btn("Rename "+profiles.label(),881,264,329,52,"profile/nickname",ui.GOLD,18)
	_column(270,"Save transfer",["export","import","save","backup"])
	_column(762,"Reset & recovery",["restore","adventure","math","entire"])
	ui._txt("Automatic backups protect each profile before a reset, import, restore, copy or assignment.",
			272,642,960,49,18,ui.QUIET)

func _column(x:int, title:String, actions:Array):
	ui._rect(x,354,473,278,ui.WHITE,16)
	ui._txt(title,x+22,360,431,46,22,ui.INK,true)
	for i in actions.size():
		var key: String=actions[i]
		var color=ui.MINT if i==0 else (BLUSH if key=="entire" else ui.FOAM)
		ui._btn(OPERATIONS[key],x+21,411+i*52,431,44,"profile/"+key,color)

func nickname_key(key:int)->bool:
	if dialog!="nickname": return false
	if key>=KEY_A and key<=KEY_Z: command("profile/letter/"+String.chr(key))
	elif key==KEY_BACKSPACE: command("profile/delete")
	elif key in [KEY_ENTER,KEY_KP_ENTER]: command("profile/done")
	else: return false
	return true

func _keyboard():
	ui._rect(160,58,960,604,ui.PAPER,28)
	ui._title("Choose a nickname",195,79,890,63,35,ui.INK,true)
	ui._txt("Use a made-up name with 1 to 9 letters. It stays on this computer.",190,142,900,35,20,ui.TEAL,true,true)
	ui._rect(374,190,532,74,ui.WHITE,18)
	ui._title(draft if draft else "…",374,190,532,74,31,ui.INK,true)
	for i in 26:
		var letter=String.chr(65+i)
		ui._btn(letter,216+i%9*96,288+i/9*69,81,57,"profile/letter/"+letter,ui.MINT,24)
	ui._btn("Erase",984,426,81,57,"profile/delete",ui.FOAM,18)
	ui._txt(detail,180,496,920,40,18,ui.CORAL,true,true)
	ui._btn("Cancel",262,553,340,64,"back",ui.FOAM,22)
	ui._btn("Save nickname",660,553,350,64,"profile/done",ui.GOLD,22)

func popup():
	ui._rect(0,0,1280,720,Color("092744d2"),0)
	if dialog=="nickname":
		_keyboard()
		return
	if dialog=="list":
		_files()
		return
	ui._rect(215,110,850,500,ui.PAPER,24)
	var confirming := dialog=="confirm"
	var badge := "Check the profile" if confirming else ("Save unavailable" if dialog=="error" else "Export complete")
	var accent=ui.CORAL if dialog=="error" else ui.TEAL
	ui._txt(badge.to_upper(),250,141,780,32,16,accent,true,true)
	ui._title(heading,243,180,794,59,28,ui.INK,true)
	ui._txt(detail,277,249,726,218,20,ui.INK,false,true,true)
	if confirming:
		# Keep Confirm away from the originating buttons and the file rows.
		# A quick double-click on Reset should never approve it.
		var action := "Confirm reset" if op in ["adventure","math","entire"] else "Confirm"
		ui._btn(action,317,502,291,59,"profile/confirm",ui.GOLD,20)
		ui._btn("Cancel",672,502,291,59,"back",ui.MINT,20)
	elif dialog=="export":
		ui._btn("Open Transfers folder",317,502,327,59,"profile/transfer",ui.MINT,19)
		ui._btn("Done",677,502,286,59,"back",ui.GOLD,20)
	else:
		ui._btn("Back",470,502,340,59,"back",ui.GOLD,20)

func _files():
	var restore := op=="restore"
	var pages := maxi(1,ceili(float(files.size())/PER_PAGE))
	ui._rect(147,43,986,635,ui.PAPER,24)
	var title := "Restore a backup for " if restore else "Import a save for "
	ui._title(title+profiles.label(),183,68,930,55,28)
	var note := "Choose a backup to review before restoring. Newest first." if restore else "Choose an export in Transfers or browse for a .island file on this computer."
	ui._txt(note,183,126,920,41,18,ui.QUIET)
	ui._rect(182,183,916,344,ui.WHITE)
	if files.is_empty():
		var empty := "No backups for this player yet." if restore else "No matching exports in Transfers yet."
		ui._txt(empty,195,289,890,78,22,ui.QUIET,true,true)
	for i in mini(PER_PAGE,files.size()-page*PER_PAGE):
		var index := i+page*PER_PAGE
		var y := 196+i*64
		var name: String=files[index].get_file()
		var row=ui._txt(name,205,y,706,57,18,ui.INK,i==0 and page==0)
		row.mouse_filter=Control.MOUSE_FILTER_PASS
		row.tooltip_text=files[index]
		ui._btn("Review",925,y+5,150,47,"profile/file/"+str(index),ui.MINT)
		if i<PER_PAGE-1: ui._rect(205,y+59,868,1,ui.BORDER,0)
	if pages>1:
		if page>0: ui._btn("Previous",445,539,133,42,"profile/prev",ui.MINT)
		ui._txt("%d / %d"%[page+1,pages],585,539,110,42,18,ui.INK,true,true)
		if page<pages-1: ui._btn("Next",702,539,133,42,"profile/next",ui.MINT)
	ui._btn("Cancel",183,596,226,54,"back",ui.MINT)
	if restore:
		ui._btn("Open Backup Folder",798,596,300,54,"profile/backup",ui.FOAM)
	else:
		ui._btn("Open Transfers folder",505,596,305,54,"profile/transfer",ui.FOAM)
		ui._btn("Browse files",824,596,274,54,"profile/browse",ui.GOLD)

func _choose_file():
	picker=FileDialog.new()
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	picker.use_native_dialog=true
	picker.title="Import a save for "+profiles.label()
	picker.add_filter("*.island","Sunbeam Harbor player save")
	ui.add_child(picker)
	picker.current_dir=profiles.transfer_dir()
	picker.canceled.connect(_dismiss)
	picker.file_selected.connect(_from_disk)
	picker.popup_centered_ratio(.84)

func _dismiss():
	if picker:
		picker.queue_free()
		picker=null

func _from_disk(path:String):
	_dismiss()
	if ui.is_inside_tree() and ui.unlocked and dialog=="list" and op=="import":
		_review(path)
		ui._draw_page.call_deferred()

func _review(path:String):
	var preview: Dictionary=profiles.inspect_file(path)
	if preview.is_empty():
		_error()
		return
	chosen=path
	dialog="confirm"
	heading=("Restore backup for " if op=="restore" else "Import save for ")+profiles.label()+"?"
	var file := path.get_file()
	if file.length()>88: file=file.left(42)+"…"+file.right(42)
	var totals=ui.reading_report
	detail="%s\n%s   •   %s   •   %s on %s\n\n"%[
			file,totals.amount(preview.stars,"star"),totals.amount(preview.coins,"coin"),
			totals.amount(preview.count,"answer"),preview.day]
	detail+="This replaces "+profiles.label()+"’s progress and settings after saving a backup. The parent PIN and the other profile stay the same."

func _error():
	dialog="error"
	heading="Could not complete this action"
	detail=profiles.error if profiles.error else "Check the save location and try again."

func _ask(action:String):
	op=action
	dialog="confirm"
	var name: String=profiles.label()
	var other:String = profiles.display("player") if profiles.active=="testing" else "Parent Testing"
	match op:
		"guest","switch":
			if op=="guest": other=profiles.display("player" if profiles.active=="guest" else "guest")
			heading="Switch to "+other+"?"
			detail="Save "+name+"’s progress and open "+other+" at the title screen.\n\nThe next time you launch the game it will open on player one."
			if profiles.blocked: detail="Open "+other+" at the title screen. "+name+" will still need recovery."
		"copy":
			heading="Replace Parent Testing?"
			var source=profiles.display("player") if profiles.active=="testing" else name
			detail="Back up Parent Testing and replace it with a copy of "+source+"’s progress and settings. The original stays unchanged."
		"assign_player","assign_testing":
			var player := op=="assign_player"
			var owner:String = profiles.display("player") if player else "Parent Testing"
			heading="Give the %d-star save to %s?"%[profiles.legacy_stars(),owner]
			detail="This one-time choice backs up both profiles and replaces their current progress.\n\n"+owner+" gets the previous save. "+("Parent Testing" if player else profiles.display("player"))+" starts fresh. The game opens on player one."
		"math","adventure","entire":
			heading=OPERATIONS[op]+"?"
			detail="Only "+name+" will change. A backup is saved first.\n\n"
			match op:
				"math":
					detail+="Clear learning records, reviews, open questions and daily counts. Skills return to the starting level. Keep the adventure and all belongings."
				"adventure":
					detail+="Start the adventure again without pets, furnishings, items, coins or stars. Keep learning history, skill levels and daily counts."
				"entire":
					detail+="Start the adventure and learning records over, including all pets, items, furnishings, coins, stars, skill levels and daily counts."
			detail+="\n\nParent preferences and PIN stay the same."

func _execute():
	busy=true
	if not ui.game.profile_action(op,chosen):
		busy=false
		_error()
	elif op=="export":
		busy=false
		heading=profiles.label()+"’s save is ready"
		detail="Copy this one file to the other computer. It includes learning records. Keep it private.\n\n"+profiles.exported
		dialog="export"

func command(id:String):
	if busy or picker or not ui.unlocked: return
	var key := id.trim_prefix("profile/")
	if id=="back":
		dialog="list" if (dialog in ["confirm","error"] and op in ["restore","import"]) else ""
		chosen=""
	elif key in ["save","backup","transfer"]:
		if not profiles.open_folder(key): _error()
	elif dialog=="nickname":
		detail=""
		if key.begins_with("letter/") and draft.length()<9:
			var letter=key.get_slice("/",1)
			draft+=letter if draft.is_empty() else letter.to_lower()
		if key=="delete": draft=draft.left(maxi(0,draft.length()-1))
		if key=="done":
			if profiles.rename_player(draft):
				dialog=""
				ui.game.profile_notice=""
			else: detail=profiles.error if profiles.error else "Pick a different nickname for each player."
	elif dialog=="confirm":
		if key=="confirm": _execute()
	elif dialog=="list":
		if key=="browse" and op=="import":
			_choose_file()
			return
		if key.begins_with("file/"):
			var index := int(key.get_slice("/",1))
			if index>=0 and index<files.size(): _review(files[index])
		elif key=="prev" and page>0: page-=1
		elif key=="next" and (page+1)*PER_PAGE<files.size(): page+=1
	elif dialog=="":
		chosen=""
		op=key
		match key:
			"import","restore":
				files=profiles.backups() if key=="restore" else profiles.transfers()
				page=0
				dialog="list"
			"export": _execute()
			"nickname":
				if profiles.active!="testing":
					draft=""
					detail=""
					dialog="nickname"
			"guest","switch","copy","adventure","math","entire": _ask(key)
			"assign_player","assign_testing":
				if profiles.pending(): _ask(key)
	if not busy: ui._draw_page()
