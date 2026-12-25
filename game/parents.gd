## Local parent area. All figures come from the game's event log and current
## save. The PIN is a family access gate, not encryption of the local files.
extends Control

const INK := Color("#143856")
const NAVY := Color("#10314e")
const TEAL := Color("#107266")
const SEA := Color("#12658a")
const PAPER := Color("#fff9e9")
const WHITE := Color("#ffffff")
const GOLD := Color("#ffcc4e")
const MINT := Color("#c4eddf")
const FOAM := Color("#e9f5f3")
const QUIET := Color("#4d6575")
const CORAL := Color("#a33e2d")
const BORDER := Color("#d7e8e5")
const Access=preload("res://parent_access.gd")
static var failures:=0
static var retry_after:=0
const TABS := ["Overview","Skill levels","By day","Mistakes","Practice","Skill mix","Difficulty","Audio & PIN","Profiles & saves","Reading"]
var reading_report=preload("res://reading_report.gd").new()
const GROUPS := ["Algebra & missing numbers","Addition & subtraction","Number sense & place value",
		"Word problems & reasoning","Time & money","Geometry & measurement"]
const NAMES := {
	"gear":"Missing numbers", "balance":"Equal expressions", "bridge":"Bridge equations",
	"missing_sub":"Missing subtraction", "addition":"Addition", "subtraction":"Subtraction",
	"place":"Place value", "sequence":"Sequences", "duck":"Duck word problems",
	"wall":"Building problems", "time":"Time", "money":"Money", "shape":"Shapes",
	"measure":"Measurement"
}
const FREQUENCY := ["Light   1","Regular   3","Often   5"]

var game
var data: Dictionary
var learn
var font := SystemFont.new()
var strong := SystemFont.new()
var heading := SystemFont.new()
var section := 0
var page := 0
var unlocked := false
var legacy := false
var panel := "unlock"
var buffer := ""
var confirmation := ""
var status := ""
var target := ""
var editor := {}
var stats := {}
var days := {}
var skills := {}
var misses := []
var word := {}
var export_path := ""
var last_date := ""
var profile_page

func setup(current_game) -> void:
	game = current_game
	data = game.d
	if data.pin_hash.is_empty(): panel="change"
	learn = game.record.learn
	if "profiles" in game and game.profiles:
		profile_page = preload("res://profile_page.gd").new(self, game.profiles)
	size = Vector2(1280,720)
	mouse_filter = MOUSE_FILTER_STOP
	font.font_names = ["Segoe UI","Trebuchet MS"]
	strong.font_names = ["Segoe UI","Trebuchet MS"]
	strong.font_weight = 700
	heading.font_names = ["Cooper Black","Arial Rounded MT Bold","Segoe UI"]
	heading.font_weight = 900
	_draw_page()

func _input(event: InputEvent) -> void:
	if profile_page and profile_page.picker: return
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key := int(event.keycode)
	if profile_page and unlocked and profile_page.nickname_key(key):
		get_viewport().set_input_as_handled()
		return
	if key == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_command("back")
	elif panel in ["unlock","change","confirm","number"]:
		get_viewport().set_input_as_handled()
		if key >= KEY_0 and key <= KEY_9:
			_command("digit/"+str(key-KEY_0))
		elif key >= KEY_KP_0 and key <= KEY_KP_9:
			_command("digit/"+str(key-KEY_KP_0))
		elif key == KEY_BACKSPACE:
			_command("erase")
		elif key == KEY_DELETE:
			_command("clear")
		elif key == KEY_ENTER or key == KEY_KP_ENTER:
			_command("apply")

func _process(_delta: float) -> void:
	if unlocked and panel=="" and section==0 and Engine.get_process_frames()%120==0:
		if Time.get_date_string_from_system() != last_date:
			_reload()
			_draw_page()

func _box(color: Color, radius: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.set_corner_radius_all(radius)
	return st

func _put(node: Control, x: float,y: float,w: float,h: float) -> void:
	add_child(node)
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)

func _rect(x,y,w,h,color,r:=12) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",_box(color,r))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	_put(p,x,y,w,h)

func _txt(s,x,y,w,h,sz:=19,ink:=INK,bold:=false,center:=false,wrap:=false) -> Label:
	var t := Label.new()
	t.text = str(s)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	t.add_theme_font_override("font",strong if bold else font)
	t.add_theme_font_size_override("font_size",sz)
	t.add_theme_color_override("font_color",ink)
	t.clip_text = true
	if wrap:
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_put(t,x,y,w,h)
	return t

func _title(s,x,y,w,h,sz:=32,ink:=INK,center:=false) -> void:
	_txt(s,x,y,w,h,sz,ink,true,center).add_theme_font_override("font",heading)

func _btn(s,x,y,w,h,id:String,bg:=FOAM,sz:=18) -> void:
	var b := Button.new()
	b.text = str(s)
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font",strong)
	b.add_theme_font_size_override("font_size",sz)
	var color := WHITE if bg in [NAVY,INK,TEAL,SEA] else INK
	for state in ["normal","hover","pressed","hover_pressed"]:
		var tint := bg
		if state=="hover": tint=bg.lightened(.11) if color==WHITE else bg.darkened(.075)
		if "pressed" in state: tint=bg.darkened(.15)
		b.add_theme_stylebox_override(state,_box(tint,10))
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",color)
	b.pressed.connect(_command.bind(id))
	b.set_meta("action",id)
	_put(b,x,y,w,h)

func _bar(x,y,w,h,fraction:float,col:=TEAL) -> void:
	_rect(x,y,w,h,BORDER,h/2)
	if fraction>0: _rect(x,y,maxf(h,w*minf(1.,fraction)),h,col,h/2)

func _pager(items: int, count: int) -> void:
	var pages := maxi(1,ceili(float(items)/count))
	page = clampi(page,0,pages-1)
	if pages==1: return
	if page>0: _btn("Previous",922,646,101,44,"prev",MINT)
	_txt("%d / %d"%[page+1,pages],1029,646,98,44,18,INK,true,true)
	if page<pages-1: _btn("Next",1133,646,101,44,"next",MINT)

func _draw_page() -> void:
	if "pad" in game and game.pad: game.pad.nav.dirty=true
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if panel in ["unlock","change","confirm","number"]:
		_keypad()
		return
	if not unlocked: return
	if panel!="":
		_popup()
		return
	if section==8 and profile_page.dialog:
		profile_page.popup()
		return
	_rect(0,0,1280,720,PAPER,0)
	_rect(0,0,235,720,NAVY,0)
	_title("Parent area",22,24,208,44,25,PAPER)
	_txt(game.profiles.label() if profile_page else "SUNBEAM HARBOR",24,65,202,30,18,GOLD,true)
	if profile_page and game.profiles.blocked:
		_title(TABS[8],271,18,606,55)
		_btn("Back to title",14,637,207,52,"back",PAPER)
		profile_page.recovery()
		return
	for i in TABS.size():
		if i>=8 and not profile_page: continue
		var y := 116+i*50+(13 if i>=4 else 0)
		var color := GOLD if i==section else (TEAL if i==8 else INK)
		_btn(TABS[i],14,y,207,41,"tab/"+str(i),color,19)
	_rect(27,320,180,1,Color("#46667a"),0)
	_btn("Math CSV" if section==9 else "Export CSV",14,626,207,39,"export",MINT)
	_btn("Back to game",14,671,207,41,"back",PAPER)
	_title(TABS[section],271,18,606,55)
	if section in [0,2,3]:
		_btn("Current",956,25,128,43,"current",MINT if legacy else TEAL)
		_btn("Earlier build",1092,25,144,43,"legacy",TEAL if legacy else MINT)
	else:
		_txt("Saved on this computer" if not game.record.failed else "Could not save changes",
				966,27,268,38,17,TEAL if not game.record.failed else CORAL,true,true)
	match section:
		0: _overview()
		1: _skill_list()
		2: _history()
		3: _mistakes()
		4: _practice()
		5: _mix()
		6: _difficulty()
		7: _audio()
		8: profile_page.draw()
		9: reading_report.draw(self)

func _keypad() -> void:
	var numeric := panel=="number"
	_rect(0,0,1280,720,Color("092744ca"),0)
	_rect(390,38,500,645,PAPER,28)
	var titles := {"unlock":"Parent area","change":"Change PIN" if unlocked else "Set parent PIN","confirm":"Confirm PIN","number":editor.get(target,{}).get("label","")}
	_title(titles[panel],405,64,470,55,29,INK,true)
	var help := "Type your four-digit PIN."
	match panel:
		"change": help="Choose a new four-digit PIN." if unlocked else "Parents, choose a four-digit PIN and keep it safe."
		"confirm": help="Enter the new PIN once more."
		"number": help="Enter a number from %d to %d."%[editor[target].low,editor[target].high]
	_txt(status if status else help,407,119,466,44,18,CORAL if status else TEAL,true,true)
	if numeric:
		_rect(465,170,350,55,WHITE)
		_txt(buffer if buffer else "—",465,170,350,55,32,INK,true,true)
	else:
		for i in 4:
			_rect(536+i*58,175,34,34,TEAL if i<buffer.length() else BORDER,17)
	for n in 12:
		var text := str(n+1)
		var cmd := "digit/"+text
		if n==9: text="Clear"; cmd="clear"
		if n==10: text="0"; cmd="digit/0"
		if n==11: text="Erase"; cmd="erase"
		_btn(text,462+(n%3)*122,245+(n/3)*72,112,62,cmd,MINT if n in [9,11] else WHITE,19 if n in [9,11] else 27)
	if numeric:
		_btn("Cancel",462,550,171,52,"back",MINT)
		_btn("Apply",645,550,171,52,"apply",GOLD)
	else:
		if panel=="unlock" and profile_page and game.profiles.has_method("can_recover") and game.profiles.can_recover():
			_btn("Back",462,550,158,52,"back",GOLD)
			_btn("Reset with key",630,550,202,52,"recover",MINT,18)
		else:
			_btn("Back to game" if not unlocked else "Cancel",462,550,356,52,"back",GOLD)
	_txt("Records stay on this computer.",411,615,455,37,17,QUIET,false,true)

func _popup() -> void:
	_rect(0,0,1280,720,Color("092744d2"),0)
	_rect(298,158,684,404,PAPER,25)
	var caption := ""
	var detail := ""
	match panel:
		"export":
			caption=("Playtest HTML + JSON saved" if export_path.ends_with(".html") else "CSV saved") if export_path else "Export failed"
			detail=export_path if export_path else "Check that the local save folder is writable."
		"recovery":
			caption="Recovery key" if status=="created" else "Key not created"
			detail="Move Harbor.key from Parent recovery in the game data folder to private offline storage. This replaces any previous key. Never share it." if status=="created" else "Check free space and move any previous Harbor.key out of Parent recovery before trying again."
		"saved":
			caption="PIN changed" if not game.record.failed else "PIN could not be saved"
			detail="Use the new code next time you open the parent area." if not game.record.failed else "Check the local save folder and try again."
		"reading_failed":
			caption="Reading reset canceled"
			detail=game.profiles.error
		"reading_reset":
			caption="Reset reading for "+game.profiles.label()+"?"
			detail="Clear reading history, story trails and collected pages. Keep reading settings, coins, math records and other adventures. A backup is saved first."
		"reset":
			caption="Reset this skill?"
			detail="%s will restart at level %d. Future answers will determine the next level. Other skills, past reports and adventure progress will stay."%[NAMES[target],data.settings.start]
		"restore":
			caption="Restore recommended settings?"
			detail="Restore learning and audio settings, including the daily goal. Keep earned skill levels, history, your PIN and all adventure progress."
	if profile_page and panel in ["reset","restore"]:
		detail=game.profiles.label()+"\n"+detail
	_title(caption,317,185,646,69,27,INK,true)
	_txt(detail,346,258,588,161,20,INK,false,true,true)
	if panel in ["reset","restore","reading_reset"]:
		_btn("Cancel",383,456,232,57,"back",MINT,20)
		_btn("Reset reading" if panel=="reading_reset" else "Reset skill" if panel=="reset" else "Restore",661,456,232,57,"yes",GOLD,20)
	else:
		_btn("Done",461,456,358,57,"back",GOLD,20)

# The dashboard never recomputes progress or feeds legacy data into mastery.
func _empty() -> Dictionary:
	return {"attempts":0,"correct":0,"first":0,"right":0,"independent":0,"solo":0,
			"assisted":0,"help_first":0,"hints":0,"tools":0,"demos":0}

func _count(row: Dictionary, e: Dictionary) -> void:
	match e.kind:
		"demo": row.demos+=1
		"hint":
			if e.help==2: row.tools+=1
			else: row.hints+=1
		"attempt":
			row.attempts+=1
			if e.correct: row.correct+=1
			if not e.independent: row.assisted+=1
			if e.attempt!=1: return
			row.first+=1
			if e.correct: row.right+=1
			if e.independent:
				row.independent+=1
				if e.correct: row.solo+=1
			else:
				row.help_first+=1

func _reload() -> void:
	learn.roll_day()
	last_date=Time.get_date_string_from_system()
	stats=_empty()
	word=_empty()
	days.clear()
	skills.clear()
	misses.clear()
	for e in learn.events():
		if e.legacy!=legacy: continue
		if not days.has(e.day): days[e.day]=_empty()
		if not skills.has(e.skill): skills[e.skill]=_empty()
		_count(stats,e)
		_count(days[e.day],e)
		_count(skills[e.skill],e)
		if e.word: _count(word,e)
		if e.kind=="attempt" and not e.correct: misses.append(e)
	misses.reverse()

func _rate(right:int,total:int) -> String:
	if total==0: return "0 answers"
	return "%d / %d   ·   %d%%"%[right,total,roundi(100.*right/total)]

func _duration(seconds:float) -> String:
	var n := int(seconds)
	if n>=3600: return "%d h %d min"%[n/3600,n%3600/60]
	return "%d min %d s"%[n/60,n%60]

func _line(s:String) -> void:
	_txt(s,272,74,965,35,18,QUIET)

func _overview() -> void:
	var cfg: Dictionary = data.settings
	_line("Earlier results stay separate and never change mastery." if legacy else "Each day counts one first submission per question, including assisted or missed answers.")
	_rect(270,124,965,106,NAVY,17)
	if legacy:
		_txt("Before the math update",293,136,598,44,24,GOLD,true)
		_txt("Earlier questions may have shown the answer. Help records are limited.",293,179,855,34,18,WHITE)
	else:
		_txt("Today    /    "+str(data.daily.day),295,135,404,34,18,GOLD,true)
		_txt("%d of "%data.daily.count+reading_report.amount(cfg.goal,"question"),295,165,396,48,27,WHITE,true)
		_bar(673,165,528,21,float(data.daily.count)/cfg.goal,GOLD)
	_rect(270,249,567,368,WHITE,16)
	_rect(853,249,382,368,WHITE,16)
	_txt("Answer history",291,265,480,36,23,INK,true)
	var rows := [
		["First answers correct",_rate(stats.right,stats.first)],
		["Independent first answers correct",_rate(stats.solo,stats.independent)],
		["Assisted or retried answers",_rate(stats.assisted,stats.attempts)],
		["Help before first answer",_rate(stats.help_first,stats.first)],
		["All answers correct",_rate(stats.correct,stats.attempts)],
		["Word problems on first try","Not recorded" if legacy else _rate(word.right,word.first)]]
	for i in rows.size():
		var y := 311+i*48
		_rect(291,y,523,1,BORDER,0)
		_txt(rows[i][0],291,y,306,47,17)
		_txt(rows[i][1],600,y,214,47,18,TEAL,true,true)
	_txt("Help requested",875,265,323,36,23,INK,true)
	for i in 3:
		_txt(["Strategy hints","Visual tools","Demonstrations"][i],875,308+i*36,217,35,18)
		_txt("—" if legacy else str([stats.hints,stats.tools,stats.demos][i]),1094,308+i*36,114,35,19,TEAL,true,true)
	_rect(875,428,335,1,BORDER,0)
	_txt("Time across all builds",875,443,330,36,21,INK,true)
	var fraction := float(data.practice)/maxf(.01,float(data.practice+data.free))
	_bar(875,493,332,14,fraction)
	_txt("Practice",875,521,140,36,18)
	_txt(_duration(data.practice),1010,521,198,36,18,TEAL,true,true)
	_txt("Exploration",875,558,140,36,18)
	_txt(_duration(data.free),1010,558,198,36,18,TEAL,true,true)
	_txt("Independent results use first answers without help. A retry cannot replace a first answer.",272,637,955,54,18,QUIET)

func _skill_list() -> void:
	_line("Change a level or reset one skill. Accuracy includes all questions since the math update.")
	var ids := NAMES.keys()
	_pager(ids.size(),7)
	_rect(270,127,965,490,WHITE,16)
	for entry in [["Skill",289,201],["Level",497,142],["Limit",647,113],["First correct",762,158],["Independent",932,163]]:
		_txt(entry[0],entry[1],127,entry[2],49,16,QUIET,true,entry[0]!="Skill")
	for i in 7:
		var id: String = ids[i+page*7]
		var row: Dictionary = skills.get(id,_empty())
		var y := 176+i*63
		var entry: Dictionary = data.skills[id]
		_rect(285,y,932,1,BORDER,0)
		_txt(NAMES[id],289,y+3,209,30,18,INK,true)
		_txt("Extra practice" if entry.extra else "%d / 10 in review"%entry.window.size(),289,y+32,209,24,15,CORAL if entry.extra else QUIET)
		_stepper("level/"+id,entry.level,1,5,500,y+12,137)
		_txt(str(learn.limit(id)),649,y,109,61,18,INK,true,true)
		_txt(_rate(row.right,row.first),757,y,171,61,16,TEAL,true,true)
		_txt(_rate(row.solo,row.independent),927,y,171,61,16,TEAL,true,true)
		_btn("Reset",1111,y+12,100,40,"reset/"+id,FOAM,16)
	_txt("Review uses varied, independent first answers. Reset keeps past reports.",272,643,630,48,17,QUIET)

func _history() -> void:
	_line("Earlier build by recorded UTC date. These answers do not affect skill levels." if legacy else "First answers count on the local day they were submitted. Hints and demos are separate events.")
	var dates := days.keys()
	dates.sort()
	dates.reverse()
	_pager(dates.size(),8)
	_rect(270,127,965,490,WHITE,16)
	if dates.is_empty():
		_txt("No recorded practice yet.",291,245,925,80,23,QUIET,true,true)
		return
	var cols := [287,439,637,834,969,1089,1220]
	var headers := ["Day","First correct","Independent","Assisted","Hints","Demos"]
	for j in headers.size(): _txt(headers[j],cols[j],128,cols[j+1]-cols[j],49,17,QUIET,true,true)
	for i in mini(8,dates.size()-page*8):
		var date: String = dates[i+page*8]
		var r: Dictionary = days[date]
		var fields := [date,_rate(r.right,r.first),_rate(r.solo,r.independent),str(r.assisted),
				"—" if legacy else str(r.hints+r.tools),"—" if legacy else str(r.demos)]
		var y := 179+i*54
		_rect(285,y,932,1,BORDER,0)
		for j in fields.size(): _txt(fields[j],cols[j],y,cols[j+1]-cols[j],54,17,TEAL if j in [1,2] else INK,true,true)
	_txt("Assisted includes retries. Hints include requests for visual tools.",272,642,645,46,17,QUIET)

func _mistakes() -> void:
	_line("Newest first. Past answers stay here even after the question is solved.")
	_pager(misses.size(),4)
	if misses.is_empty():
		_rect(270,127,965,490,WHITE,16)
		_txt("No missed answers recorded.",291,245,925,80,23,QUIET,true,true)
		return
	for i in mini(4,misses.size()-page*4):
		var e: Dictionary = misses[page*4+i]
		var y := 126+i*125
		_rect(270,y,965,113,WHITE,14)
		var tag := "Independent" if e.independent else ("Retry" if e.attempt>1 else "With help")
		var level := "" if legacy else "   /   L%d"%e.level
		_txt("%s   /   %s%s   /   Try %d   /   %s"%[e.day,NAMES.get(e.skill,str(e.skill).capitalize()),level,e.attempt,tag],290,y+7,675,31,16,TEAL,true)
		var q := str(e.question).replace("\n","  ")
		_txt(q,290,y+36,667,68,17,INK,false,false,true)
		_rect(969,y+16,1,81,BORDER,0)
		_txt("Answer     "+str(e.response),994,y+14,223,41,18,CORAL,true)
		var expected := str(e.get("expected",""))
		_txt("Expected  "+(expected if expected else "—"),994,y+55,223,41,18,INK)
	_txt("Missed submissions, including retries    %d"%misses.size(),272,642,604,46,17,QUIET)

func _stepper(key:String, value:int, low:int, high:int, x:int,y:int,w:int, caption:="",unit:="") -> void:
	editor[key] = {"value":value,"low":low,"high":high,"label":caption}
	_btn("−",x,y,39,40,"less/"+key,MINT if value>low else FOAM,23)
	if caption:
		_btn(str(value)+unit,x+42,y,w-84,40,"edit/"+key,FOAM,18)
	else:
		_txt(str(value),x+40,y,w-80,40,19,INK,true,true)
	_btn("+",x+w-39,y,39,40,"more/"+key,MINT if value<high else FOAM,23)

func _toggle(key:String,enabled:bool,x:int,y:int,w:=102,on:="On",off:="Off") -> void:
	_btn(on if enabled else off,x,y,w,40,"toggle/"+key,TEAL if enabled else FOAM,17)

func _practice() -> void:
	var cfg: Dictionary=data.settings
	_line("These choices apply to this profile. Tap a number to type a new value.")
	_rect(270,126,965,310,WHITE)
	for i in 2: _rect(291,229+i*102,920,1,BORDER,0)
	_txt("Daily question goal",294,141,521,34,21,INK,true)
	_txt("One count per new question. Resets at local midnight.",294,177,617,30,17,QUIET)
	_stepper("goal",cfg.goal,1,999,1003,157,201,"Daily goal")
	_txt("Practice frequency",294,243,401,34,21,INK,true)
	_txt("Questions per optional mixed mission.",294,279,521,30,17,QUIET)
	for i in 3:
		_btn(FREQUENCY[i],813+i*132,260,124,42,"frequency/"+str(i),TEAL if i==cfg.frequency else FOAM)
	_txt("Hints and demonstrations",294,344,541,34,21,INK,true)
	_txt("Allow requests for a strategy, counting tools or a worked example.",294,380,666,30,17,QUIET)
	_toggle("hints",cfg.hints,997,363,207,"On request","Off")
	_rect(270,455,965,109,NAVY)
	_txt("Always available",295,467,484,35,21,GOLD,true)
	_txt("Unlimited thinking time and free exploration. Answers never appear automatically.",
			295,501,910,48,18,WHITE,false,false,true)
	_btn("Restore recommended settings",270,612,354,54,"restore",MINT,18)
	_txt("Restores practice and audio settings. Keeps skill levels.",647,612,570,54,18,QUIET)

func _mix() -> void:
	var values: Array = data.settings.mix
	var total := 0
	for n in values: total+=int(n)
	_line("Tap a weight to edit it. Each target is its share of the total weight. Keep at least one weight above zero.")
	_rect(270,127,965,491,WHITE)
	_txt("Practice category",292,138,365,41,18,QUIET,true)
	_txt("Weight",674,138,198,41,18,QUIET,true,true)
	_txt("Target share",911,138,266,41,18,QUIET,true,true)
	for i in GROUPS.size():
		var y := 182+i*71
		_rect(291,y,924,1,BORDER,0)
		_txt(GROUPS[i],292,y,366,69,20,INK,true)
		var fraction := float(values[i])/total
		_stepper("mix/"+str(i),values[i],1 if total==values[i] else 0,100,672,y+15,204,GROUPS[i])
		_bar(917,y+29,192,14,fraction)
		_txt("%.1f%%"%(100.*fraction),1119,y,96,69,18,TEAL,true,true)
	_txt("The mix guides optional practice. Story activities and review can change the actual share.",272,634,947,53,18,QUIET)

func _difficulty() -> void:
	var cfg: Dictionary = data.settings
	_line("Tap a number to edit it. Arithmetic and place value use separate limits.")
	_rect(270,125,965,306,WHITE)
	_txt("Starting level",292,139,304,33,20,INK,true)
	_txt("Applies to new and reset skills.",292,174,425,28,17,QUIET)
	_stepper("start",cfg.start,1,5,573,154,155)
	_txt("Adaptive difficulty",807,157,223,36,19,INK,true)
	_toggle("adaptive",cfg.adaptive,1091,154,117)
	for i in 2:
		var y := 219+i*100
		var name_key := "arithmetic" if i==0 else "place"
		var fixed := "fixed_math" if i==0 else "fixed_place"
		var caption := "Arithmetic" if i==0 else "Place value"
		_rect(290,y,920,1,BORDER,0)
		_txt(caption+"   /   0 to "+str(cfg[name_key]),292,y+13,346,33,21,INK,true)
		var explanation := "Limited to 100." if cfg[name_key]==100 else "May grow after level 3."
		_txt("Upper limit for all levels." if cfg[fixed] else explanation,292,y+49,345,28,17,QUIET)
		_stepper(name_key,cfg[name_key],5 if i==0 else 10,100,636,y+27,200,caption+" limit")
		_toggle(fixed,cfg[fixed],935,y+27,273,"Fixed ceiling","By level")
	_rect(270,450,965,189,WHITE,14)
	_txt("Latest 10 independent first answers",293,460,861,39,21,INK,true)
	for i in 3:
		var key: String = ["up","hold","down"][i]
		var x := 298+i*310
		_txt(["Advance at or above","Extra practice below","Step down below"][i],x,503,269,34,17,QUIET,true)
		_stepper(key,cfg[key],[cfg.hold,cfg.down,1][i],[100,cfg.up,cfg.hold][i],x,547,215,
				["Advance threshold","Extra practice threshold","Lower level threshold"][i],"%")
	_txt("A lower level requires two separate sets below the last threshold. Levels change one step at a time.",293,596,925,32,17,QUIET)
	_txt("Changing a skill’s effective limit starts a fresh review window for that skill.",272,654,944,36,17,QUIET)

func _audio() -> void:
	_line("Set the sound level for each part of the game. Tap a percentage to type it.")
	_rect(270,126,965,308,WHITE)
	for i in 3:
		var key: String=["voice","music","fx"][i]
		var caption: String=["Narration","Background music","Sound effects"][i]
		var enabled: bool=data.settings.voice if i==0 else data[key]
		var y := 127+i*102
		var level := int(data[key+"_volume"])
		if i: _rect(292,y,918,1,BORDER,0)
		_txt(caption,294,y,308,100,20,INK,true)
		_toggle(key,enabled,605,y+29)
		_bar(753,y+43,172,13,float(level)/100.,TEAL if enabled else QUIET)
		_stepper(key+"_volume",level,0,100,977,y+29,222,caption,"%")
	_rect(270,454,965,123,WHITE)
	_txt("Parent PIN",294,473,421,36,21,INK,true)
	_txt("Shared by all local players.",294,513,605,35,18,QUIET)
	if profile_page: _btn("Create recovery key",723,489,244,51,"key",MINT,18)
	_btn("Change PIN",983,489,215,51,"change",GOLD)
	_txt("The PIN protects this menu. Anyone who can open local files can read the saved records.",272,608,938,53,17,QUIET)

func _change(key:String,value:int) -> void:
	if value<editor[key].low or value>editor[key].high: return
	if key.begins_with("level/"):
		data.skills[key.get_slice("/",1)].level=value
	elif key.begins_with("mix/"):
		data.settings.mix[int(key.get_slice("/",1))]=value
	elif key.ends_with("_volume"):
		data[key]=value
	else:
		data.settings[key]=value
	learn.settings_changed()

func _matches(pin:String) -> bool:
	return Access.matches(pin,data.pin_hash)

func _unlock():
	unlocked=true
	panel=""
	failures=0
	retry_after=0
	if profile_page and (game.profiles.pending() or game.profiles.blocked): section=8
	_reload()

func _enter() -> void:
	if panel=="number" and unlocked:
		var prop: Dictionary = editor[target]
		var value := int(buffer)
		if buffer.is_empty() or value<prop.low or value>prop.high:
			status="Enter a number from %d to %d."%[prop.low,prop.high]
			buffer=""
			return
		_change(target,value)
		panel=""
	elif buffer.length()==4:
		match panel:
			"unlock":
				if Time.get_ticks_msec()<retry_after:
					status="Please wait a moment before trying again."
				elif _matches(buffer):
					_unlock()
				else:
					failures+=1
					if failures>=5: retry_after=Time.get_ticks_msec()+30000
					status="Wait 30 seconds and try again." if failures>=5 else "That PIN didn’t match. Try again."
			"change":
				if not data.pin_hash.is_empty() and _matches(buffer):
					status="Choose a different PIN."
				else:
					confirmation=buffer
					panel="confirm"
			"confirm":
				if confirmation==buffer:
					var old:String=data.pin_hash
					data.pin_hash=Access.create(buffer)
					if profile_page:
						game.record.failed=not game.profiles.store_pin(data.pin_hash)
					else:
						learn.settings_changed()
					if game.record.failed:
						data.pin_hash=old
						panel="change"
						status="Could not save the PIN. Check local storage."
					elif unlocked: panel="saved"
					else: _unlock()
				else:
					panel="change"
					status="The codes differed. Choose a PIN again."
				confirmation=""
	buffer=""

func _command(id:String) -> void:
	if not is_inside_tree(): return
	status=""
	if unlocked and section==9 and panel=="" and id.begins_with("literacy/") and not game.profiles.blocked:
		reading_report.command(self,id)
		return
	if unlocked and section==8 and panel=="" and (profile_page.dialog or id.begins_with("profile/")):
		profile_page.command(id)
		return
	if id=="back":
		buffer=""
		confirmation=""
		if panel=="" or not unlocked:
			unlocked=false
			game.action("back")
			return
		panel=""
	elif panel in ["unlock","change","confirm","number"]:
		if id=="recover" and panel=="unlock" and profile_page and game.profiles.can_recover():
			panel="change"
			buffer=""
			status="Choose a different PIN. This retires your recovery key."
		if id=="erase": buffer=buffer.left(maxi(0,buffer.length()-1))
		if id=="clear": buffer=""
		if id.begins_with("digit/") and buffer.length()<(3 if panel=="number" else 4):
			buffer+=id.get_slice("/",1)
		if id=="apply" or buffer.length()==4: _enter()
	elif unlocked:
		if id.begins_with("tab/"):
			if id in ["tab/8","tab/9"] and not profile_page: return
			section=int(id.get_slice("/",1))
			page=0
			if section==1: legacy=false
			_reload()
		elif id in ["current","legacy"]:
			legacy=id=="legacy"
			page=0
			_reload()
		elif id=="next": page+=1
		elif id=="prev": page-=1
		elif id=="restore": panel="restore"
		elif id=="key" and profile_page:
			status="created" if game.profiles.make_recovery_key() else "failed"
			panel="recovery"
		elif id=="change": panel="change"
		elif id=="export":
			export_path=learn.export_csv()
			panel="export"
		elif id.begins_with("reset/"):
			target=id.get_slice("/",1)
			panel="reset"
		elif id=="yes":
			if panel=="reading_reset":
				if game.profile_action("reading"):return
				panel="reading_failed"
				_draw_page()
				return
			if panel=="reset": learn.reset_skill(target)
			if panel=="restore": learn.restore_defaults()
			panel=""
			_reload()
		elif id.begins_with("toggle/"):
			var key := id.get_slice("/",1)
			if key in ["fx","music"]: data[key]=not data[key]
			else: data.settings[key]=not data.settings[key]
			learn.settings_changed()
		elif id.begins_with("frequency/"):
			data.settings.frequency=int(id.get_slice("/",1))
			learn.settings_changed()
		elif id.begins_with("edit/"):
			target=id.trim_prefix("edit/")
			panel="number"
		elif id.begins_with("more/") or id.begins_with("less/"):
			var key := id.substr(5)
			_change(key,int(editor[key].value)+(1 if id.begins_with("more/") else -1))
	_draw_page()