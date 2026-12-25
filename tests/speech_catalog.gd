extends SceneTree
const Q=preload("res://questions.gd")
const C=preload("res://reading_cards.gd")
var speech=preload("res://speech.gd").new()
var seen={}
var bad=0
var count=0
var uses={}
var question_count=0
var whole_questions=0
var joined=0
var complete=0

func audit(s:String):
	count+=1
	if s in seen:return
	var keys=speech.resolve(s)
	seen[s]=true
	for key in keys:uses[key]=true
	if keys.is_empty():
		bad+=1
		if bad<15:print("GAP ",s)
	elif keys.size()==1:complete+=1
	else:joined+=1

func _initialize():
	speech.setup(null)
	if not speech.index:
		var index=OS.get_environment("SUNBEAM_TEST_INDEX")
		if index:speech.index=JSON.parse_string(FileAccess.get_file_as_string(index))
	if not speech.index:
		quit(1)
		return
	seed(864)
	for skill in Q.CATEGORIES:
		for level in range(1,6):
			for cap in [5,10,15,20,50,100]:
				for variant in 32:
					var q=Q.make(skill,level,cap,variant)
					question_count+=1
					if speech.index.has(speech.clean(q.spoken)):whole_questions+=1
					audit(q.spoken)
					audit(q.hint)
					audit(q.demo.replace(" + "," plus ").replace(" - "," minus ").replace(" = "," equals ").replace("?"," what number ").replace(":00"," o'clock").replace(":30"," thirty").replace(" cm"," centimeters"))
	for n in 101:audit(str(n))
	for k in 5:
		for i in C.count(k):
			var c=C.card(k,i)
			for part in (2 if c.next>=0 else 1):
				var t=C.passage(k,c,part)
				audit(t)
				if not speech.index.has("slow/"+speech.clean(t)):bad+=1
				for word in t.replace("\n"," ").split(" "):
					if word!="___":audit(word)
			if k==4:
				for s in c.choices:audit(s)
	var pets=preload("res://pets.gd")
	for name in pets.NAMES:
		for template in ["%s","Want to play with %s?","Follow %s!","Dig with %s","%s waits safely on shore.","%s is following you!","%s is staying here.","%s caught a scent! Follow the paws.","Come home, %s! A bed and toy are yours.","A treasure for your room! Well done, %s!"]:
			audit(template%name)
	for place in pets.LANDMARKS:audit("Sniff by the "+place)
	for id in pets.KINDS:audit("Hello, little "+id+"! Let's play.")
	for item in preload("res://furniture.gd").NAMES.values():
		audit(item+". You have 2 coins. It costs 10. Deliver mail to earn more.")
		audit(item+". It costs 10 coins. Do you want to buy it?")
		audit(item+". Tap a green spot or use the arrows. Then tap Place.")
	var trail=preload("res://story_trail.gd")
	for text in trail.OPEN+trail.GO+trail.ACTION:audit(text)
	for text in ["Choose a name. Tap Hear to listen.","Set the blanket","Return to Pip","Pack the second item","Dig for treasure","Find the lost tool","Pick a kite","Pick the kite that fits the clue.","Sun • Skipper, Heart • Nibbles, Flower • Bramble","Read the letter. Walk to a door and deliver it.","Read your list. Walk to the food and pack it.","Choose where to dig. Walk there and dig.","Find the missing tool and bring it back.","Read what Pip remembers. Find a friend and ask for a clue.","Follow the map. Look for a sign in the sand.","Visit the story post","Pack the second item on the list.","Turn the page to see your discoveries.","Explore this sign or open the storybook."]:
		audit(text)
	for s in ["Choose Guide me if you want to see where to try.","Look for the lowercase letter.","Say the words slowly. Listen to the start.","Listen to the sounds at the end.","Look at the last few letters.","Try each word in the clue.","Look for a bell, key or wrench. What does each do?","Compare the pictures on the doors.","Read the list in order.","Look at the shapes on the signs.","Match the clue to a door.","Read the clue again. Take your time."]:
		audit(s)
	for role in preload("res://dialogue.gd").LINES.values():
		for lines in role.values():
			for text in lines:audit(text)
	for sign in preload("res://story_props.gd").SIGNS:audit(sign[1])
	print("Math prompts ",question_count," complete ",whole_questions," joined ",question_count-whole_questions)
	print("Direct ",complete," assembled ",joined)
	print("Spoken prompts ",count," unique ",seen.size()," missing ",bad)
	speech.free()
	quit(int(bad>0))
