extends SceneTree
## Independent audit. Run from the project folder:
## .\tools\engine.ps1 --headless --script ../tests/question_check.gd
## Work only in memory. No generated problem metadata is used to solve it.
const Questions = preload("res://questions.gd")
const GROUPS = [
	["gear","balance","bridge","missing_sub"],["addition","subtraction"],["place","sequence"],
	["duck","wall"],["time","money"],["shape","measure"]
]
const SHAPES = {"circle":0,"triangle":3,"square":4,"pentagon":5,"hexagon":6,"octagon":8}
var digits := RegEx.new()
var facts := RegEx.new()
var failed := 0
var tested := 0
var q:Dictionary
var limit:int
var longest := {"text":0,"math":0,"spoken":0,"hint":0,"demo":0}
var bridge_lanes := [0,0,0]
var tf := [0,0]
var actual := ""

func check(ok:bool, label:String):
	if not ok:
		failed += 1
		if failed <= 6: print("FAIL ",label," cap=",limit," ",q)


func _initialize():
	digits.compile("[0-9]+")
	facts.compile("([0-9]+) ([+-]) ([0-9]+) = ([0-9]+)")
	seed(5742101)
	for category in GROUPS.size():
		for skill in GROUPS[category]:
			var unique := {}
			var minimum := 999
			for level in range(1,6):
				var regular := {}
				for variant in 128:
					limit = [5,10,20,30,100][level-1]
					if skill=="place" and level>=3: limit = 100
					one(skill,level,variant,category)
					regular[q.fingerprint]=true
					unique[q.fingerprint]=true
					if variant == 0 and level == 3:
						print(skill,": ",q.spoken," ",q.choices)
				minimum = mini(minimum,regular.size())
				check(regular.size() >= 10,"too few unique prompts L"+str(level))
				# Check every integer parent limit, including unusual and very low caps.
				for ceiling in range(5,101):
					limit = ceiling
					one(skill,level,randi_range(0,99),category)
					unique[q.fingerprint]=true
				for variant in 60:
					limit = 5
					one(skill,level,variant,category)
			print("  ",skill,": ",unique.size()," unique prompts, smallest standard pool ",minimum,".")
	for lane in bridge_lanes:
		check(lane > 300 and lane < 670,"bridge bias")
	for slot in tf: check(slot>120,"true/false ordering")
	check(tested==19880,"all cases reached")
	print(tested," problems. Failures: ",failed,". Maximum lengths: ",longest)
	print("Bridge correct indices ",bridge_lanes,", true statement button positions ",tf)
	quit(1 if failed else 0)


func one(skill:String,level:int,variant:int,category:int):
	q=Questions.make(skill,level,limit,variant)
	check(q.skill==skill and q.category==category and q.level==level,"identity")
	check(typeof(q.answer)==TYPE_INT and typeof(q.word)==TYPE_BOOL and q.choices is Array,"contract")
	for k in longest:
		longest[k] = maxi(longest[k],q[k].length())
		check(q[k] is String and (k=="math" or not q[k].is_empty()),"missing "+k)
	check(q.text.length()<=85 and q.hint.length()<=95 and q.demo.length()<=140,"length")
	check(numbers(q.hint).is_empty() and not q.spoken.contains("="),"no numeric strategy or raw equation in speech")
	check(q.fingerprint is String and q.fingerprint.length()>3,"fingerprint")
	if skill in ["gear","duck","wall","money","measure","time"]:
		check(q.word,"missing word tag")
	if skill in ["gear","balance","duck","wall"]:
		check(q.choices.is_empty(),"quantity entry required")
	if skill=="bridge":
		check(q.choices.size()==3,"path count")
		bridge_lanes[q.answer]+=1
	if not q.choices.is_empty():
		check(q.choices.size() in [2,3,4] and q.answer>=0 and q.answer<q.choices.size(),"choice count/index")
		for option in q.choices:
			check(option is String and option.length() in range(1,14) and q.choices.count(option)==1,"duplicate or invalid choice")
		actual=q.choices[q.answer]
	else:
		check(q.answer>=0 and q.answer<=limit,"entry range")
		actual=str(q.answer)
	var surface:String = q.text+" "+q.math+" "+q.spoken+" "+q.demo+" "+", ".join(q.choices)
	if skill != "time":
		for x in numbers(surface):
			check(x<=limit,"number above selected limit")
	for fact in facts.search_all(q.demo):
		var a := int(fact.get_string(1))
		var b := int(fact.get_string(3))
		check((a+b if fact.get_string(2)=="+" else a-b)==int(fact.get_string(4)),"demonstration arithmetic")
	speech()
	solve()
	tested+=1


func numbers(s:String) -> Array:
	var out := []
	for hit in digits.search_all(s): out.append(int(hit.get_string()))
	return out


# Reconstruct the visible equation from its spoken operators. For clocks
# the display uses HH:MM and speech calls out whole and half hours.
func speech():
	if q.skill=="time":
		var normalized:String = q.spoken.replace(" thirty",":30").replace(" o'clock",":00")
		check(normalized==q.text,"spoken time")
		return
	var spoken:String = q.spoken.replace(" centimeters"," cm")
	if q.math.is_empty() or q.math.contains("●"):
		check(spoken==q.text,"spoken prompt")
		return
	if q.text=="What number is missing?":
		check(spoken.ends_with("?") and spoken.count("?")==1,"One arithmetic question")
		spoken=spoken.trim_suffix("?").to_lower()
		if q.math.begins_with("? = ") or q.math.ends_with(" = ?"):
			check(spoken.begins_with("what is "),"Ask for the result once")
			spoken=spoken.trim_prefix("what is ")
			spoken="what number equals "+spoken if q.math.begins_with("? = ") else spoken+" equals what number"
		else:
			check(spoken.count("what number")==1,"Keep the missing operand")
	else:
		check(spoken.begins_with(q.text+" ") and spoken.ends_with("?"),"spoken question wording")
		spoken = spoken.trim_prefix(q.text+" ").trim_suffix("?")
	for pair in [["plus","+"],["minus","-"],["equals","="],["what number","?"]]:
		spoken=spoken.replace(pair[0],pair[1])
	check(spoken==q.math,"spoken symbol or operand mismatch")


# A tiny parser for the child's visible symbols. Evaluate each side from
# left to right and reject any invalid running total, even if it later fits.
func expr(tokens:PackedStringArray,x:int) -> int:
	var value := 0
	var signum := 1
	for token in tokens:
		if token=="-":
			signum=-1
		elif token=="+":
			signum=1
		else:
			if token!="?" and not token.is_valid_int(): return -999
			value+=signum*(x if token=="?" else int(token))
			if value < 0 or value > limit: return -999
	return value


func equation():
	var sides:PackedStringArray = q.math.split(" = ")
	check(sides.size()==2,"two-sided equation")
	var left := sides[0].split(" ")
	var right := sides[1].split(" ")
	if q.text=="True or false?":
		var a:=expr(left,0)
		var b:=expr(right,0)
		check(a>=0 and b>=0 and q.choices.has("True") and q.choices.has("False"),"true/false validity")
		check(actual==("True" if a==b else "False"),"true/false truth")
		tf[q.choices.find("True")]+=1
		return
	check(q.math.count("?")==1,"one unknown")
	var solutions := []
	for x in range(limit+1):
		var a:=expr(left,x)
		if a>=0 and a==expr(right,x): solutions.append(str(x))
	check(solutions==[actual],"unique integer equation solution")


func paths():
	var target:=expr(q.math.split(" "),0)
	var values := []
	var reversed:PackedStringArray = q.math.split(" ")
	reversed.reverse()
	for path in q.choices:
		var value:=expr(path.split(" "),0)
		check(not values.has(value) and value>=0 and abs(value-target)<=3,"bridge distinct close alternative")
		check(path!=q.math and path!=" ".join(reversed),"bridge copying clue")
		values.append(value)
	check(target>=0 and values[q.answer]==target and values.count(target)==1,"bridge solution")


func pattern():
	var sequence:PackedStringArray=q.math.split(", ")
	check(sequence.count("?")==1 and sequence.size()>=3,"sequence blank")
	var solutions := []
	for x in range(limit+1):
		var step := 0
		var last := 0
		var fit := true
		for i in sequence.size():
			var value := x if sequence[i]=="?" else int(sequence[i])
			if i==1: step=value-last
			if i>1 and value-last != step: fit = false
			last = value
		if fit and absi(step) in [1,2,5,10]: solutions.append(str(x))
	check(solutions==[actual],"unique whole-step sequence solution")


func clock_value(stamp:String) -> int:
	var c:=numbers(stamp)
	check(c.size()==2 and c[0]>=1 and c[0]<=mini(limit,12) and c[1] in [0,30],"clock range")
	return c[0]*60+c[1]


func clock():
	var text:String = q.text
	var start := clock_value(text.split(" ")[2])
	var elapsed := 0
	if text.contains("30 minutes"): elapsed+=30
	if text.contains(" hour"): elapsed+=60*numbers(text)[2]
	var now:int=start-elapsed if text.contains("earlier") else start+elapsed
	check(elapsed>=30 and now==clock_value(actual),"time elapsed")
	for choice in q.choices: check(abs(clock_value(choice)-now)<=240,"clock option")


func solve():
	var v:=numbers(q.text)
	var want:=-1
	match q.skill:
		"balance","missing_sub","addition","subtraction":
			equation()
			return
		"bridge":
			paths()
			return
		"sequence":
			pattern()
			return
		"time":
			clock()
			return
		"shape":
			if q.text.begins_with("Which"):
				for key in q.choices: check(SHAPES.has(key),"valid shape")
				check(SHAPES[actual]==v[0],"shape identification")
				return
			want=0
			for name in SHAPES:
				want+=q.text.count(name)*SHAPES[name]
		"gear","wall":
			want=v[0]-v[1] if v.size()==2 else v[2]-v[0]-v[1]
		"duck":
			want=v[0]+v[1] if v.size()==2 else v[0]+v[2]-v[1]
			if v.size()==3: check(v[2]>=v[1] and v[0]>=v[1],"impossible return")
		"place":
			if q.math.contains("●"):
				want=q.math.count("●")
				check(q.level==1 and want in range(1,6),"counting range")
			elif v.size()==1:
				want=v[0]+1 if q.text.contains("after") else v[0]-1
			else:
				want=v[0]*10+v[1]
				var rev := (want%10)*10+floori(want/10.0)
				if rev<=limit and rev!=want:
					check(q.choices.has(str(rev)),"digit reversal missing")
		"money":
			want=v[0]-v[1] if v.size()==2 else v[0]-v[1]-v[2]
		"measure":
			want=abs(v[0]-v[1]) if v.size()==2 else v[0]-v[1]-v[2]
	check(want>=0 and want<=limit and str(want)==actual,"visible prompt answer")
	for option in q.choices:
		check(option.is_valid_int() and int(option)>=0 and int(option)<=limit,"numeric option range")
