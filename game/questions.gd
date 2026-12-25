extends RefCounted
## One shared problem source for story encounters, practice and replays.
## The caller supplies the active per-skill level and parent-adjusted maximum.
## Numeric responses store the result itself. Choice responses store its index.

const CATEGORIES := {
	"gear":0, "balance":0, "bridge":0, "missing_sub":0,
	"addition":1, "subtraction":1, "place":2, "sequence":2,
	"duck":3, "wall":3, "time":4, "money":4, "shape":5, "measure":5
}

static func make(skill:String, level:int, cap:int, variant:int) -> Dictionary:
	var q := {"skill":skill, "level":level, "category":CATEGORIES[skill], "word":false,
		"text":"", "math":"", "spoken":"", "hint":"", "demo":"", "answer":0, "choices":[]}
	match skill:
		"gear", "wall", "duck": _story(q,cap,variant)
		"balance": _balance(q,cap,variant)
		"bridge": _bridge(q,cap,variant)
		"missing_sub", "addition", "subtraction": _arithmetic(q,cap,variant)
		"place": _place(q,cap,variant)
		"sequence": _sequence(q,cap,variant)
		"time": _time(q,cap,variant)
		"money": _money(q,cap,variant)
		"shape": _shape(q,cap,variant)
		"measure": _measure(q,cap,variant)
	# Never use solution positions or the random order of the choices as a key.
	q["fingerprint"] = skill + "|" + q.text + "|" + q.math
	return q


static func _ask(q:Dictionary, text:String, math:String, value:int, hint:String, demo:String, word:=false) -> void:
	q.text = text
	q.math = math
	q.answer = value
	q.hint = hint
	q.demo = demo
	q.word = word
	q.spoken = wording(text,math)


# Use only the printed operands. The blank can be on either side.
static func wording(text:String, math:String) -> String:
	var sound := math.replace(" + ", " plus ").replace(" - ", " minus ").replace(" = ", " equals ").replace("?", "what number")
	if text=="What number is missing?":
		if math.begins_with("? = "):return "What is "+sound.trim_prefix("what number equals ")+"?"
		if math.ends_with(" = ?"):return "What is "+sound.trim_suffix(" equals what number")+"?"
		return sound.left(1).to_upper()+sound.substr(1)+"?"
	return text if math.is_empty() else text + " " + sound + "?"


static func _choices(q:Dictionary, right:String, others:Array) -> void:
	var options := others.duplicate()
	options.append(right)
	options.shuffle()
	q.choices = options
	q.answer = options.find(right)


# Take at most three distinct nearby alternatives, favoring specific errors
# such as reversing tens and ones. Never let the upper bound give the answer.
static func _near(value:int, cap:int, preferred:=[], count:=3) -> Array:
	var offsets := [1,-1,2,-2,3,-3,4,-4]
	offsets.shuffle()
	var pool := preferred.duplicate()
	for offset in offsets:
		pool.append(value+offset)
	var out := []
	for x in pool:
		if x >= 0 and x <= cap and x != value and not out.has(x):
			out.append(x)
			if out.size() == count:
				break
	return out


static func _numbers(q:Dictionary, cap:int, preferred:=[]) -> void:
	var wrong := []
	for n in _near(q.answer,cap,preferred):
		wrong.append(str(n))
	_choices(q,str(q.answer),wrong)


static func _total(cap:int) -> int:
	if cap <= 7:
		return randi_range(2,cap)
	return randi_range(maxi(3,ceili(cap * 0.60)),cap)


static func _split(total:int) -> int:
	if total <= 5:
		return randi_range(1,total-1)
	var edge := maxi(1,ceili(total * 0.26))
	return randi_range(edge,total-edge)


static func _story(q:Dictionary, cap:int, variant:int) -> void:
	var total := _total(cap)
	var part := _split(total)
	var other := total - part
	var two:bool = q.level >= 4 and (q.level == 5 or variant % 2 == 0) and part >= 2
	var seek := "Start at what you have. Count the steps up to the goal."
	var find := "Put the two groups together first. Then count up to the goal."
	var demo := "Start at %d. Count up to %d. That takes %d steps. Check with %d + %d = %d." % [part,total,other,part,other,total]
	match q.skill:
		"gear", "wall":
			var gear:bool = q.skill == "gear"
			if two:
				var a := _split(part)
				var b := part-a
				var text := "Pip finds %d gears, then %d more. He needs %d. How many more?" if gear else "A wall has %d red and %d blue blocks. It needs %d blocks. How many more?"
				if gear and a == 1: text = text.replace("gears,", "gear,")
				_ask(q,text % [a,b,total],"",other,find,"First add %d + %d = %d. The goal is %d. Subtract %d - %d = %d." % [a,b,part,total,total,part,other],true)
			else:
				var text := "The lamp needs %d gears. Pip has %d. How many more?" if gear else "A wall needs %d blocks. You have %d. How many more?"
				_ask(q,text % [total,part],"",other,seek,demo,true)
		"duck":
			if two:
				var back := randi_range(1,part-1)
				var now := other+back
				_ask(q,"%d ducks left. Then %d came back. Now %d are here. How many at first?" % [part,back,now],"",total,
					"Think backwards. Undo the ones that came back, then the ones that left.",
					"Before they came back there were %d - %d = %d. Add back the ducks using %d + %d = %d." % [now,back,other,other,part,total],true)
			else:
				_ask(q,"%d %s left. %d stayed. How many ducks were there at first?" % [part,"duck" if part==1 else "ducks",other],"",total,
					"Imagine the ducks that left swimming back. Join both groups.",
					"Bring both groups together. %d that stayed plus %d that left makes %d ducks." % [other,part,total],true)


static func _balance(q:Dictionary, cap:int, variant:int) -> void:
	var harder:bool = q.level >= 4 and cap >= 8
	var total := _total(cap)
	var extra := 0
	if harder:
		total = mini(total,cap-2)
		extra = randi_range(1,cap-total)
	var a := _split(total)
	var b := total - a
	var c := randi_range(1,total-1)
	if total >= 5:
		while c == a or c == b:
			c = 1+c%(total-1)
	var result := total - c
	var shown := "%d + %d" % [a,b]
	var blank := "%d + ?" % c if variant%2 == 0 else "? + %d" % c
	var method := "Take away %d. That leaves %d." % [c,result]
	if harder:
		if variant%2 == 0:
			shown = "%d - %d" % [total+extra, extra]
		else:
			blank = "%d - ?" % (total+extra)
			result = extra
			method = "Count from %d to %d. The gap is %d." % [total,total+extra,result]
	var equation := shown + " = " + blank if variant%4 < 2 else blank + " = " + shown
	_ask(q,"Which number balances the apples?",equation,result,
		"Find the side with no blank. Both sides must have the same value.",
		"The full side gives %s = %d. %s" % [shown,total,method])


static func _expression(value:int, cap:int, minus:bool, avoid:="") -> String:
	var pool := []
	# Four or more candidate addends allow at least two different partitions.
	var edge := mini(floori(value*0.25), floori((value-2)*0.5))
	for n in range(1 if minus else edge,cap-value+1 if minus else value-edge+1):
		var expr := "%d - %d" % [value+n,n] if minus else "%d + %d" % [n,value-n]
		if expr == avoid or (not minus and avoid == "%d + %d" % [value-n,n]):
			continue
		pool.append(expr)
	return pool.pick_random()


static func _bridge(q:Dictionary, cap:int, variant:int) -> void:
	var minus:bool = q.level >= 4 and variant%2 == 1
	var high := cap if not minus else cap-2
	var low := maxi(2,ceili(cap*0.48)) if not minus else maxi(2,ceili(cap*0.33))
	if cap <= 7: low = 2
	var total := randi_range(low,high)
	var shown := _expression(total,cap,minus)
	var right := _expression(total,cap,minus,shown)
	var wrong := []
	var offsets := [-1,1,-2,2,3,-3]
	offsets.shuffle()
	for k in offsets:
		var x:int = total+k
		if x >= 2 and x <= (cap-1 if minus else cap):
			wrong.append(_expression(x,cap,minus))
		if wrong.size() == 2: break
	_ask(q,"Which path has the same value as",shown,total,
		"Work out the sign first. Then check the value on each path.",
		"The sign gives %s = %d. The path %s gives %d too. The two sides match." % [shown,total,right,total])
	_choices(q,right,wrong)


static func _arithmetic(q:Dictionary, cap:int, variant:int) -> void:
	var total := _total(cap)
	var a := _split(total)
	var b := total - a
	var reverse := variant%2 == 1
	var take:bool = q.skill != "addition"
	var shown := "%d - %d" % [total,a] if take else "%d + %d" % [a,b]
	var result := b if take else total
	var ask := "What number is missing?"
	var hint := "Start at the bigger number. Count back." if take else "Start at the larger part. Count on by the other part."
	var demo := "Start at %d and count back %d to reach %d." % [total,a,b] if take else "Start at %d and count on %d to reach %d." % [a,b,total]
	if q.skill == "missing_sub" and variant%3 != 2:
		if variant%3 == 0:
			shown = "%d - ?" % total
			result = a
			hint = "How far is it from the number left to the starting number?"
			demo = "Find the gap with %d - %d = %d. Check with %d - %d = %d." % [total,b,a,total,a,b]
		else:
			shown = "? - %d" % a
			result = total
			hint = "Put the part taken away back together with what is left."
			demo = "Join the parts with %d + %d = %d. Check with %d - %d = %d." % [a,b,total,total,a,b]
		_ask(q,ask,"%d = %s" % [b,shown] if reverse else "%s = %d" % [shown,b],result,hint,demo)
		return
	if q.level >= 4 and q.skill != "missing_sub" and b >= 2:
		var c := randi_range(1,b-1)
		shown += " - %d" % c
		demo += " Then take away %d. That leaves %d." % [c,result-c]
		result -= c
		hint = "Work from left to right. Finish the first step before the next."
	if q.skill != "missing_sub" and variant%4 == 2:
		var guess := result if randi_range(0,1) else int(_near(result,cap)[0])
		_ask(q,"True or false?","%s = %d" % [shown,guess],result,hint,demo)
		_choices(q,"True" if result == guess else "False",["False" if result == guess else "True"])
		return
	_ask(q,ask,"? = "+shown if reverse else shown+" = ?",result,hint,demo)
	if q.skill != "missing_sub" and variant%4 == 1:
		_numbers(q,cap)


static func _place(q:Dictionary, cap:int, variant:int) -> void:
	if q.level == 1 and variant%4 in [0,1]:
		# Counting is the task here. Speech must never read the objects aloud.
		var n := randi_range(1,mini(cap,5))
		var count_text := "How many dots can you count?"
		_ask(q,count_text,"●  ".repeat(n).strip_edges(),n,"Touch each dot once as you count from left to right.",
				"Count from the left. There "+("is one dot." if n==1 else "are %d dots."%n))
		q.spoken = count_text
		_numbers(q,cap)
		return
	if cap < 19 or q.level == 1:
		var up := variant%2 == 0
		var base := randi_range(0,cap-1) if up else randi_range(1,cap)
		var value := base+1 if up else base-1
		var what := "after" if up else "before"
		_ask(q,"What number comes just %s %d?" % [what,base],"",value,
			"Picture the numbers in a row. Move just one step.",
			"Count from %d to %d. Just %s %d is %d." % [mini(base,value),maxi(base,value),what,base,value])
		_numbers(q,cap)
		return
	var value := randi_range(10,cap)
	var tens := floori(value/10.0)
	var ones := value%10
	var swap := ones*10+tens
	var clue := "Which number has %d %s and %d %s?" % [tens,"ten" if tens==1 else "tens",ones,"one" if ones==1 else "ones"]
	var demo := "The tens make %d. Add %d more to get %d." % [tens*10,ones,value]
	if q.level >= 4 and variant%2 == 1 and value >= 20:
		clue = "Count %d bags of ten shells and %d loose shells. How many shells?" % [tens-1,ones+10]
		if tens == 2: clue = clue.replace("bags","bag")
		demo = "Make a new bag of ten. The bags hold %d. Add %d more to get %d." % [tens*10,ones,value]
	_ask(q,clue,"",value,"Make groups of ten. Write tens first and leftover ones last.",demo,clue.begins_with("Count"))
	var decoys := [value+10,value-10,value+1,value-1]
	decoys.shuffle()
	_numbers(q,cap,[swap]+decoys)


static func _sequence(q:Dictionary, cap:int, variant:int) -> void:
	var steps := [1,2] if q.level == 1 or cap < 10 else [2,5,10]
	steps = steps.filter(func(n): return n*2 <= cap)
	var step:int = steps[variant%steps.size()]
	var length := mini(5,1+floori(float(cap)/step))
	var first := randi_range(0,cap-(length-1)*step)
	var blank := randi_range(0,length-1)
	var parts := PackedStringArray()
	for i in length:
		parts.append(str(first+i*step))
	var backwards := (variant+floori(float(variant)/6))%2 == 0
	if backwards: parts.reverse()
	var answer := int(parts[blank])
	var mode := "back" if backwards else "on"
	var demo := "Count %s by %d. We get %s. The missing number is %d." % [mode,step,", ".join(parts),answer]
	parts[blank] = "?"
	_ask(q,"What number fits the pattern?",", ".join(parts),answer,
		"Do the numbers go up or down? Try equal jumps in every gap.",demo)


static func _clock(h:int) -> String:
	var hours := floori(h/2.0)
	return "%d:%s" % [1+(hours+11)%12,"00" if h%2==0 else "30"]


static func _time(q:Dictionary, cap:int, variant:int) -> void:
	var half:bool = q.level >= 3 and cap >= 6
	var late:bool = variant%2 == 0
	var high := mini(12,cap)
	var delta := randi_range(1,2)*2
	if q.level >= 2:
		delta = randi_range(1,mini(maxi(2,q.level-1),high-2))*2
		if half and randi_range(0,1): delta -= 1
	var start := randi_range(2,high*2-delta)
	if not half: start -= start%2
	var finish := start+delta
	if not late:
		var tmp := finish
		finish = start
		start = tmp
	var amount:String = ["","30 minutes","1 hour","1 hour and 30 minutes","2 hours","2 hours and 30 minutes","3 hours","3 hours and 30 minutes","4 hours"][delta]
	var direction := "later" if late else "earlier"
	var text := "It is %s. What time is it %s %s?" % [_clock(start),amount,direction]
	var motion := "forward" if late else "back"
	_ask(q,text,"",finish,"Think of the clock hands. Move them in the direction of time in the story.",
		"Start at %s. Move %s %s to reach %s." % [_clock(start),motion,amount,_clock(finish)],true)
	q.spoken = text.replace(":00"," o'clock").replace(":30"," thirty")
	var pool := []
	for offset in [1,-1,2,-2,3,-3,4,-4]:
		var code:int = finish+(offset if half else 2*offset)
		if code >= 2 and code <= high*2: pool.append(_clock(code))
	pool.shuffle()
	_choices(q,_clock(finish),pool.slice(0,3))


static func _money(q:Dictionary, cap:int, variant:int) -> void:
	var purse := _total(cap)
	var cost := _split(purse)
	var left := purse-cost
	var text := "You have %d cents. A shell costs %d. How many cents will be left?" % [purse,cost]
	var demo := "Start with %d cents. Take away %d. You have %d cents left." % [purse,cost,left]
	if q.level>=4 and cost>=2 and variant%2 == 0:
		var a := _split(cost)
		text = "You have %d cents. Spend %d on a flag and %d on a map. How many cents left?" % [purse,a,cost-a]
		demo = "First add the costs. %d + %d = %d. Now %d - %d = %d cents." % [a,cost-a,cost,purse,cost,left]
	_ask(q,text,"",left,"Count up from the price to the coins you started with.",demo,true)
	if variant%2 == 1: _numbers(q,cap)


static func _shape(q:Dictionary, cap:int, variant:int) -> void:
	var figures := {"circle":0,"triangle":3,"square":4,"pentagon":5}
	if q.level >= 3 and cap>=6: figures["hexagon"] = 6
	if q.level >= 4 and cap>=8: figures["octagon"] = 8
	var name:String = figures.keys().pick_random()
	var n:int = figures[name]
	var feature := "corners" if variant%2==0 else "straight sides"
	var item := ("an " if name=="octagon" else "a ")+name
	var demo := "Trace %s once. It has %d %s." % [item,n,feature]
	if q.level >= 4 and cap >= 10 and variant%3 == 2:
		var other:String = ["triangle","square","pentagon"].pick_random()
		name = ["triangle","square","pentagon"].pick_random()
		n = figures[name]+figures[other]
		_ask(q,"How many %s on a %s and a %s altogether?" % [feature,name,other],"",n,
			"Trace one shape at a time. Add the two counts.",
			"First count %d on the %s and %d on the %s. That makes %d." % [figures[name],name,figures[other],other,n])
		_numbers(q,cap)
	elif variant%3 == 1:
		_ask(q,"Which shape has %d %s?" % [n,feature],"",n,"Picture each shape. Trace its outline with your finger.",demo)
		var rest := figures.keys()
		rest.erase(name)
		rest.shuffle()
		_choices(q,name,rest.slice(0,3))
	else:
		_ask(q,"How many %s does %s have?" % [feature,item],"",n,"Trace a shape in the air. Count as you go around once.",demo)
		var options := figures.values()
		options.shuffle()
		_numbers(q,cap,options)


static func _measure(q:Dictionary, cap:int, variant:int) -> void:
	var longer := _total(cap)
	var shorter := _split(longer)
	var gap := longer-shorter
	if q.level>=4 and variant%2==1 and shorter >= 2:
		var a := _split(shorter)
		_ask(q,"A rope is %d cm long. Cut off %d cm, then %d cm. How many cm are left?" % [longer,a,shorter-a],"",gap,
			"Add the lengths you cut off. Then take the total away.",
			"Cut away %d + %d = %d cm. Now %d - %d = %d cm." % [a,shorter-a,shorter,longer,shorter,gap],true)
	else:
		_ask(q,"Two ropes are %d cm and %d cm. How many cm longer is the long rope?" % [shorter,longer],"",gap,
			"Line up the rope ends. Find the gap between the other two ends.",
			"Only the extra part counts. %d - %d = %d cm." % [longer,shorter,gap],true)
	q.spoken = q.text.replace(" cm"," centimeters")
