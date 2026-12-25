extends RefCounted
## The answer stays in the learning record. Drawing, steering, speech and
## selection never consult it. Only an explicit submission goes to the scorer.
const NAMES = {
	"gear":"Lamp gears", "balance":"Apple balance", "bridge":"Glass bridge", "missing_sub":"Mystery numbers",
	"addition":"Add it up", "subtraction":"Take away", "place":"Tens and ones", "sequence":"Lighthouse code",
	"duck":"Duck rescue", "wall":"Build a wall", "time":"Clock tower", "money":"Pocket money",
	"shape":"Shape hunt", "measure":"Measure it"
}
const INK=Color("143856")
const GOLD=Color("ffcc4e")
const SEA=Color("117568")
const CREAM=Color("fff9ed")
const MINT=Color("d2f2e4")
const BLUE=Color("115c86")
const FAINT=Color("e1eff0")
const LIGHT=Color("fff2c3")

var g
var u
var q: Dictionary={}
var slot:=""
var text:=""
var pick:=-1
var tier:=0
var tool:="Frames"
var tally:=0
var result:=""
var retry_face:=false
var finished:=false
var batch:=0
var active_board:=false
var feedback
var display
var math_line

# Resolve offsets against what is printed, including a blank on either
# side. The highlight never looks at the expected result or the choices.
var speech_map=[]
var speech_prompt:=""
var marker
var marked:=-1

static func equation_map(q:Dictionary) -> Array:
	var indices=[]
	if q.math.is_empty() or q.math.contains("●"):return indices
	var result=q.text=="What number is missing?" and (q.math.begins_with("? = ") or q.math.ends_with(" = ?"))
	var skip=2 if result else (0 if q.text=="What number is missing?" else q.text.split(" ",false).size())
	for j in skip:indices.append(-1)
	var tokens=q.math.split(" ",false)
	for j in tokens.size():
		if result and tokens[j] in ["?","="]:continue
		indices.append(j)
		if tokens[j]=="?":indices.append(j)
	return indices

func follow_speech():
	if not is_instance_valid(marker) or not is_instance_valid(math_line):return
	var speech=g.speech
	var n=-1
	if g.d.reading.get("highlight",true) and speech.last_key==speech_prompt and speech.playing and not speech.fading:
		var idx=speech.prompt_index
		if idx>=0 and idx<speech_map.size():n=speech_map[idx]
	if n==marked:return
	marked=n
	marker.visible=false
	if n<0:return
	var items=math_line.text.split(" ",false)
	if n>=items.size():return
	var sz=math_line.get_theme_font_size("font_size")
	var before=" ".join(items.slice(0,n))+(" " if n else "")
	var gap=u.type.get_string_size(before,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var width=u.type.get_string_size(items[n],HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var full=u.type.get_string_size(math_line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	marker.position=math_line.position+Vector2((math_line.size.x-full)*.5+gap-4.,4.)
	marker.size=Vector2(width+8.,math_line.size.y-8.)
	marker.visible=true

func setup(game):
	g=game
	u=g.ui

func bind_question(location:String, skill:String):
	slot=location
	q=g.record.learn.get_question(slot,skill)
	text=""
	pick=-1
	tier=0
	retry_face=false
	result=""
	tool="Frames"
	tally=0
	finished=false
	active_board=false

func open(location:String,skill:String=""):
	bind_question(location,skill)
	g.show_mode("activity")

func begin_mix():
	batch=0
	open("practice")

func label(s,x,y,w,h,size:=24,c=INK,align_center:=true):
	# Lay out lines before adding the Label. System fonts otherwise cache
	# a minimum height based on the initial zero-width Control.
	var out=""
	while size>=15:
		var lines=PackedStringArray()
		for paragraph in s.split("\n"):
			var line=""
			for word in paragraph.split(" ",false):
				var tmp=word if line.is_empty() else line+" "+word
				if line and u.type.get_string_size(tmp,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w-14:
					lines.append(line)
					line=word
				else: line=tmp
			lines.append(line)
		out="\n".join(lines)
		if lines.size()*(u.type.get_height(size)+4)<=h or size==15: break
		size-=1
	return u.txt(out,x,y,w,h,size,c,align_center)

func fitted(s,x,y,w,h,sz,c=INK):
	while sz>18 and u.type.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w-12: sz-=1
	return u.txt(s,x,y,w,h,sz,c)

func button(s,x,y,w,h,id,col=MINT,sz:=22):
	return u.btn(s,x,y,w,h,"q_"+str(id),col,sz)

func draw_board():
	u.card(0,0,1280,720,Color("092f4599"),0,0)
	u.card(105,40,1070,642,CREAM,27)
	u.txt("Pip’s missions",153,65,600,57,40,INK,false,true)
	u.btn("Explore",944,77,185,57,"close",MINT)
	var count=int(g.d.daily.count)
	var goal=int(g.d.settings.goal)
	u.txt("Today     %d / %d"%( [count,goal]),153,126,465,40,23,SEA,false)
	u.card(154,179,673,18,FAINT,9,0)
	if count:
		u.card(154,179,maxf(19.0,673*minf(1.0,float(count)/goal)),18,SEA,9,0)
	button("Mix it up!",857,155,272,63,"mix",GOLD,27)
	u.txt("Pick a mission, or let Pip choose.",157,230,890,46,26,INK,false)
	var i=0
	for k in NAMES:
		var x=154+245*(i%4)
		var y=295+88*(i/4)
		button(NAMES[k],x,y,232,70,"choose_"+k,MINT if i/4!=0 else LIGHT,21)
		i+=1
	if "practice" in g.d.pending:
		u.txt("Your mixed mission is saved.",667,573,454,44,19,SEA)

func repeat(force:=false):
	if q.is_empty(): return
	if tier==3:
		g.say(readable(q.demo),force)
		return
	# Older pending problems keep their saved fields. Speak the current
	# rendering of the printed equation without modifying the record.
	var prompt=q.spoken
	if q.text=="What number is missing?":prompt=preload("res://questions.gd").wording(q.text,q.math)
	speech_prompt=prompt
	if g.say(prompt,force):g.session.event("math_narration")

func readable(s:String):
	return s.replace(":00"," o'clock").replace(":30"," thirty").replace(" cm"," centimeters").replace(" + "," plus ").replace(" - "," minus ").replace(" = "," equals ").replace("?", " what number ")

func show_tools():
	if not g.d.settings.hints: return
	u.card(24,102,567,582,CREAM,24)
	u.txt("Pip’s hint",51,118,340,50,31,SEA,false,true)
	button("Listen",447,121,118,44,"read_hint",MINT,18)
	label(q.hint,55,169,508,92,22,INK,false)
	if tier==1:
		u.txt("Want to work it out together?",45,313,524,52,25,INK)
		button("Use counting tools",93,397,429,76,"tools",GOLD,26)
		button("Hide help",93,549,429,59,"hide",MINT,23)
		return
	for i in 3:
		var tab=["Frames","Tens","Line"][i]
		button(tab,46+i*174,268,161,41,"tool_"+tab,GOLD if tab==tool else FAINT,19)
	u.card(46,321,523,155,FAINT,16,0)
	match tool:
		"Frames":
			# A blank, general-purpose ten frame. The child chooses every dot.
			var full=tally/10
			var rest=tally%10
			for i in 10:
				u.card(70+43*(i%5),338+43*(i/5),36,36,SEA if i<rest else Color.WHITE,18,0)
			u.txt("%d full tens"%full,297,345,263,61,27,BLUE)
			u.txt("and %d ones"%rest,297,401,263,44,23,INK)
		"Tens":
			for i in tally/10:
				for j in 10:
					u.card(73+i*34,341+j*10,24,9,SEA,3,0)
			for i in tally%10:
				u.card(420+31*(i%4),339+32*(i/4),26,28,GOLD,4,0)
		"Line":
			var start=clampi(tally-5,0,90)
			u.card(73,383,468,4,INK,1,0)
			for i in 11:
				var x=77+46*i
				u.card(x-2,374,4,24,INK,2,0)
				if start+i==tally: u.txt("▼",x-19,333,38,39,25,SEA)
				u.txt(str(start+i),x-21,400,42,49,19,INK)
	u.txt(str(tally),245,489,124,51,35,INK)
	for i in 4:
		var amount=[-10,-1,1,10][i]
		button(["−10","−1","+1","+10"][i],[48,149,378,477][i],491,93,49,"n"+str(amount),MINT,23)
	button("Hide help",47,590,168,61,"hide",FAINT,20)
	button("Show me how",235,590,332,61,"demo",GOLD,23)

func draw_demo():
	u.card(0,0,1280,720,Color("14385499"),0,0)
	u.card(204,103,872,511,CREAM,27)
	u.txt("Work it out with Pip",224,132,832,64,40,INK,true,true)
	label(q.text+"  "+q.math,253,202,774,90,25,SEA)
	u.card(244,303,792,155,LIGHT,15,0)
	label(q.demo,285,306,710,150,25,INK)
	button("Read to me",245,504,189,64,"hear",MINT,19)
	button("New example to try",457,504,357,64,"fresh",GOLD,24)
	button("Explore",837,504,196,64,"exit",MINT,21)

func draw():
	if tier==3:
		draw_demo()
		return
	if finished:
		u.card(333,384,614,270,CREAM)
		u.txt("Nice work, "+g.profiles.label()+"!",343,405,594,72,31,INK,true,true)
		u.txt("Today    %d / %d"%[g.d.daily.count,g.d.settings.goal],353,479,574,44,24,SEA)
		button("Explore",366,550,239,69,"exit",MINT,23)
		button("Play again",623,550,286,69,"again",GOLD,24)
		return
	button("Explore",26,28,160,56,"exit",CREAM,22)
	var stage=NAMES.get(q.skill,"Island mission")
	u.banner(stage,201,35,373)
	u.card(611,22,647,674,CREAM,25)
	var progress="Today    %d / %d"%[g.d.daily.count,g.d.settings.goal]
	u.txt(progress,644,44,246,42,20,SEA,false)
	button("Read to me",890,36,190,56,"hear",MINT,20)
	if g.d.settings.hints:
		button("Hint",1094,36,132,56,"hint",MINT,22)
	label(q.text,645,100,580,117,28)
	math_line=null
	marker=null
	marked=-1
	speech_map=equation_map(q)
	display=null
	if not q.math.is_empty():
		marker=u.card(641,219,10,62,GOLD,10,0)
		marker.visible=false
		math_line=fitted(q.math,641,215,587,70,43)
	feedback=label(result,638,284,589,50,19,BLUE)
	if active_board:
		for i in 3:
			u.card(649+192*i,347,180,75,FAINT,14,0)
			fitted(str(q.choices[i]),649+192*i,347,180,75,29)
		label("Choose your path on the bridge.\nConfirm when you’re ready.",659,439,547,98,24)
		button("Back to bridge",689,559,490,75,"hide",GOLD,24)
	elif not q.choices.is_empty():
		var cols=2 if q.choices.size()!=3 else 3
		var w=280 if cols==2 else 181
		for i in q.choices.size():
			var caption=str(q.choices[i])
			var size=31
			while size>17 and u.type.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w-22: size-=1
			button(caption,649+(w+12)*(i%cols),355+106*(i/cols),w,87,"select"+str(i),GOLD if pick==i else FAINT,size)
		button("Check",669,581,532,77,"check",GOLD,31)
	else:
		# A neutral keypad and quantity picker. No answer-based clamp, sound,
		# animation or change of color during editing.
		var noun={"gear":"Gears","balance":"My number","duck":"Ducks","wall":"Blocks"}.get(q.skill,"My number")
		if q.math=="":
			u.card(713,222,446,58,LIGHT,15,0)
			u.txt("Choose a number",714,222,444,58,23,INK)
		u.card(647,344,221,128,FAINT,16,0)
		u.txt(noun,650,349,215,39,20,BLUE)
		display=u.txt("",652,384,211,77,45,INK)
		button("−1",647,488,104,61,"decrease",MINT,27)
		button("+1",764,488,104,61,"increase",MINT,27)
		for i in 12:
			var digit=str(i+1) if i<9 else ["Clear","0","Erase"][i-9]
			button(digit,889+116*(i%3),342+79*(i/3),105,67,"digit"+digit,FAINT if i in [9,11] else MINT,20 if i in [9,11] else 30)
		button("Check",647,572,221,79,"check",GOLD,28)
		update_entry()
	if tier>0: show_tools()

func update_entry():
	if is_instance_valid(display):
		display.text=text if text else "?"
	if is_instance_valid(math_line) and q.choices.is_empty():
		var eq=q.math.replace("?",text if text else "?")
		marked=-2
		var size=43
		while size>20 and u.type.get_string_size(eq,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>570: size-=1
		math_line.add_theme_font_size_override("font_size",size)
		math_line.text=eq
	if is_instance_valid(feedback): feedback.text=result

func help(level:int):
	if not g.d.settings.hints or tier==3 or finished: return
	if level>tier: g.record.learn.help(slot,level)
	tier=level
	g.ui.render(g)
	g.speech.cancel()

func exit():
	var next="play"
	if slot=="wall": next="build"
	if active_board and tier==3: g.bind_bridge()
	active_board=false
	g.show_mode(next)

func fresh():
	if active_board:
		g.bind_bridge()
		active_board=false
		g.show_mode("play")
	else: open(slot,q.skill)

func action(id:String):
	if id=="mix":
		begin_mix()
		return
	if id.begins_with("choose_"):
		var skill=id.trim_prefix("choose_")
		open("more_"+skill,skill)
		return
	if id=="exit":
		exit()
		return
	if id=="hear":
		repeat(true)
		return
	if tier==3:
		if id=="fresh": fresh()
		return
	if finished:
		if id=="again":
			if slot=="practice": begin_mix()
			else: open(slot,q.skill)
		return
	if id=="hint" and tier==0: help(1)
	elif id=="tools" and tier==1: help(2)
	elif id=="demo" and tier==2: help(3)
	elif id=="read_hint": g.say(q.hint,true)
	elif id=="hide":
		if active_board:
			exit()
		else:
			tier=0
			g.ui.render(g)
	elif id.begins_with("tool_"):
		tool=id.trim_prefix("tool_")
		g.ui.render(g)
	elif tier==2 and id.begins_with("n"):
		tally=clampi(tally+int(id.substr(1)),0,100)
		g.ui.render(g)
	elif active_board: return
	elif id=="check":
		if text=="" and pick<0:
			result="Choose an answer first."
			feedback.text=result
			return
		submit()
	elif id.begins_with("select"):
		pick=int(id.substr(6))
		result=""
		g.ui.render(g)
	elif id.begins_with("digit") or id in ["increase","decrease"]:
		var digit=id.trim_prefix("digit")
		result=""
		match digit:
			"increase": text=str(mini(999,int(text)+1))
			"decrease": text=str(maxi(0,int(text)-1))
			"Clear": text=""
			"Erase": text=text.left(maxi(0,text.length()-1))
			_:
				if text.length()<3: text=str(int(text+digit))
		update_entry()

func submit():
	var answer=int(text) if q.choices.is_empty() else pick
	var correct=g.record.learn.submit(slot,answer)
	retry_face=not correct
	g.mark_goal()
	g.player.model.react("delighted" if correct else "encouraging")
	if not correct:
		g.session.event("math_retry")
		result="Take another look. You can try again!"
		text=""
		pick=-1
		g.ui.render(g)
		g.speech.cancel()
		return
	g.session.event("math_complete")
	g.sound.chime()
	if slot=="practice" or slot.begins_with("more_") or slot=="wall":
		# No limit or cooldown. Frequency controls the length of an optional
		# mixed mission before the player gets to choose the next one.
		g.record.star("practice-"+q.id)
		g.save()
		batch+=1
		if slot=="practice" and batch<[1,3,5][int(g.d.settings.frequency)]:
			open("practice")
			result="Nice work! Here’s the next mission."
			feedback.text=result
		else:
			finished=true
			g.ui.render(g)
	else:
		g.advance(slot)

func key(code):
	if code==KEY_ESCAPE:
		exit()
	elif code==KEY_R and not finished: repeat(true)
	elif tier==3:
		if code==KEY_ENTER: fresh()
	elif finished:
		if code==KEY_ENTER: action("again")
	elif code==KEY_H: action("hint")
	elif active_board:
		if code==KEY_E or code==KEY_ENTER: exit()
	elif code in [KEY_E,KEY_ENTER,KEY_KP_ENTER]: action("check")
	elif q.choices.is_empty():
		if code>=KEY_0 and code<=KEY_9: action("digit"+str(code-KEY_0))
		elif code>=KEY_KP_0 and code<=KEY_KP_9: action("digit"+str(code-KEY_KP_0))
		elif code==KEY_BACKSPACE: action("digitErase")
		elif code==KEY_DELETE: action("digitClear")
		elif code in [KEY_RIGHT,KEY_UP,KEY_KP_ADD,KEY_EQUAL]: action("increase")
		elif code in [KEY_LEFT,KEY_DOWN,KEY_KP_SUBTRACT,KEY_MINUS]: action("decrease")
	elif code>=KEY_1 and code<KEY_1+q.choices.size(): action("select"+str(code-KEY_1))