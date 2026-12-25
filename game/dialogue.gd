extends RefCounted
## Written lines are attributed to the explorer or guide who reacts.
const LINES={
	"Rudder": {
		"square": [
			"Look how far we can see from here!",
			"Those rooftops would make a fine map."
		],
		"coast": [
			"I could sail all day on waves like these!",
			"That breeze could fill a sail."
		],
		"pet": [
			"Ahoy, little deckhand!",
			"Want to join my crew, little one?"
		],
		"begin0": [
			"Special delivery coming through!",
			"I'll keep this letter safe and dry."
		],
		"begin1": [
			"Let's pack a feast for the crew!",
			"I'll carry the basket. You check the list."
		],
		"begin2": [
			"A message from the sea!",
			"Here goes! My first treasure hunt today."
		],
		"begin3": [
			"Pip needs a search party. We're it!",
			"I'll keep a lookout while we investigate."
		],
		"win0": [
			"Safe in port! That's one happy neighbor.",
			"Letter delivered! Just like a real courier."
		],
		"win1": [
			"Lunch is served, crew!",
			"We packed enough for a voyage!"
		],
		"win2": [
			"Treasure on shore! We did it!",
			"Ha! X marks the spot after all!"
		],
		"win4": [
			"We caught the wind!",
			"Look at it fly!"
		]
	},
	"Bloomie": {
		"square": [
			"Even a tiny garden can feed a butterfly.",
			"I'd love to press a flower in my notebook."
		],
		"coast": [
			"I wonder what grows under the waves.",
			"Do you think the sea ever gets thirsty?"
		],
		"pet": [
			"Hello, little friend. You can sniff my hand.",
			"Oh, those tiny paws!"
		],
		"begin0": [
			"Maybe someone sent a pressed flower.",
			"A letter can brighten a whole day."
		],
		"begin1": [
			"I hope there's room for a picnic guest.",
			"Let's leave the grass as tidy as we found it."
		],
		"begin2": [
			"A bottle! Let's see what's tucked inside.",
			"There might be a whole story in there."
		],
		"begin3": [
			"I'll help Pip. Losing something feels awful.",
			"Let's give our friend a hand."
		],
		"win0": [
			"A little letter and a big smile!",
			"That was worth the walk."
		],
		"win1": [
			"Oh, what a lovely spot for lunch!",
			"There's room on the blanket for everyone."
		],
		"win2": [
			"We found it! Let's brush off the sand.",
			"Oh! It sparkles like morning dew."
		],
		"win4": [
			"It's floating like a butterfly!",
			"Up it goes! So light and lovely."
		]
	},
	"Slyder": {
		"square": [
			"I could race my shadow round this square!",
			"Hey! My shadow keeps copying me."
		],
		"coast": [
			"Think I could outrun a wave?",
			"That water looks just right for skipping stones."
		],
		"pet": [
			"Who's faster, you or me?",
			"No fair! You've got twice as many feet!"
		],
		"begin0": [
			"Express delivery! No stamp left behind.",
			"One little letter. One speedy courier!"
		],
		"begin1": [
			"Picnic patrol! Let's roll!",
			"Hear that growl? That's my tummy."
		],
		"begin2": [
			"Hey! Bet you can't catch me! Ready, set... Let's go!",
			"A treasure hunt? Count me in!"
		],
		"begin3": [
			"Time to put on my detective face.",
			"A mystery! I'll sneak up on it."
		],
		"win0": [
			"Yes! Delivered in a flash!",
			"Boom! Right to the doorstep!"
		],
		"win1": [
			"We did it! Last one to lunch is a pickle!",
			"Ha! Snack attack!"
		],
		"win2": [
			"Whoa! We struck gold!",
			"Yes! Treasure! And sand in my socks!"
		],
		"win4": [
			"Gotcha! Up you go!",
			"Ha! That kite nearly got away!"
		]
	},
	"Figby": {
		"square": [
			"From here the paths look like a giant puzzle.",
			"I wonder how many footsteps cross this square."
		],
		"coast": [
			"A ripple grows wider as it travels.",
			"I should draw that shoreline before the tide turns."
		],
		"pet": [
			"Hmm. I think I've made a friend.",
			"Tails tell quite a story."
		],
		"begin0": [
			"A letter! Let's study the details.",
			"A curious little envelope. Shall we investigate?"
		],
		"begin1": [
			"A list is a very useful invention.",
			"I'll keep track of our supplies."
		],
		"begin2": [
			"A message that traveled by water!",
			"I wonder who drew this map."
		],
		"begin3": [
			"A case for my notebook!",
			"Let's collect the facts before we guess."
		],
		"win0": [
			"Our theory was right. It arrived!",
			"A perfect match for the envelope."
		],
		"win1": [
			"Everything accounted for. Time to eat!",
			"The list is complete. The plates are waiting."
		],
		"win2": [
			"Aha! The clues fit together!",
			"A remarkable discovery. I must write this down."
		],
		"win4": [
			"What a splendid flight!",
			"I wonder how high it can go."
		]
	},
	"Ripple": {
		"square": [
			"This square is like a pool of sunshine!",
			"My flippers make a funny sound here."
		],
		"coast": [
			"Ooh! Look at those waves!",
			"Whoa! Did you see that splash?"
		],
		"pet": [
			"Hi there! Can you do a flipper shake?",
			"Oh! You tickle!"
		],
		"begin0": [
			"A letter! I'll keep it above the waves.",
			"Mail run! Let's make a splash!"
		],
		"begin1": [
			"Picnic time! I brought my appetite.",
			"My flippers are ready for picnic duty!"
		],
		"begin2": [
			"Ooh! Something shiny in the sand!",
			"A bottle! The sea sent us mail!"
		],
		"begin3": [
			"I'll help! Even if I have to dive for it.",
			"Let's see what washed up in this mystery."
		],
		"win0": [
			"Woohoo! A dry letter, all the way!",
			"We did it! High flipper!"
		],
		"win1": [
			"Yay! Let's dive into lunch!",
			"Oh! A feast by the water!"
		],
		"win2": [
			"Oh, wow! We did it! We found the treasure!",
			"Whoa! Look at it shine! We did it!"
		],
		"win4": [
			"Whee! It's swimming through the sky!",
			"We caught one! Flippers up!"
		]
	},
	"Pip": {
		"square": [
			"My compass points north. My boots disagree.",
			"Have you seen my notebook? Ah. I'm holding it."
		],
		"coast": [
			"Salt water and gears make a squeaky pair.",
			"I tried to invent a dry wave once."
		],
		"begin0": [
			"I've got a letter for you to deliver.",
			"Can you take this? My mail cart lost a wheel."
		],
		"begin1": [
			"I brought a blanket. Did I forget something?",
			"Our picnic basket is looking rather empty."
		],
		"begin2": [
			"A curious bottle! Mind the cork.",
			"Careful now. That cork has quite a spring!"
		],
		"begin3": [
			"My toolbox has a gap in it. Can you help?",
			"One of my tools has gone exploring again."
		],
		"solved": [
			"You found it! I was about to invent another one.",
			"My missing tool! Now I can fix the toolbox."
		],
		"repair": [
			"That's better! Listen to that lovely hum.",
			"All fixed! Just one tiny screw left over."
		],
		"lighthouse": [
			"The lighthouse has a very ticklish nose.",
			"I must remember to oil that slide."
		],
		"farewell": [
			"Thanks for stopping by the workshop!",
			"Mind the cogs on your way out!"
		],
		"gear": [
			"Aha! Let's try the machine again.",
			"I knew we could get it turning!"
		]
	}
}

# Independent randomness keeps acting choices out of the educational generator.
var rng=RandomNumberGenerator.new()
var recent=[]
var until={}
var clock:=0.
var next_ambient:=62.
var zone:=""

func pick(role:String,event:String)->String:
	var options=LINES[role][event]
	var pool=[]
	for text in options:
		if text not in recent:pool.append(text)
	if pool.is_empty():
		var last=-1
		for text in options:
			if recent.find(text)>last:
				last=recent.find(text)
				pool=[text]
	var line=pool[rng.randi_range(0,pool.size()-1)]
	recent.push_front(line)
	if recent.size()>12:recent.pop_back()
	return line

func enabled(g)->bool:
	return not (g.pad.disconnected or g.pad.purchase or g.pad.quick_help) and g.mode!="parents"

func cue(g,role:String,event:String,ambient:=false)->bool:
	if not enabled(g) or g.speech.busy():return false
	var key=role+"/"+event
	if clock<until.get(key,0.):return false
	if ambient:
		if g.notice_time>0 or clock<next_ambient or clock<until.get(role,0.) or not exploring(g):return false
		next_ambient=clock+rng.randf_range(65.,115.)
	until[role]=clock+38.
	until[key]=clock+(120. if ambient else 12.)
	var text=pick(role,event)
	g.remark(role,text,true)
	return true

func exploring(g)->bool:
	return g.mode=="play" and g.route=="free" and not g.inside and not g.first_steps and not g.on_bridge() and g.player.ride<0 and not (g.pad.disconnected or g.pad.quick_help or g.pad.purchase or g.reading.active() )

func tick(g,dt:float):
	if g.mode!="play":return
	clock+=dt
	if not exploring(g) or g.player.velocity.length()<.4:return
	var p=g.player.position
	var here="coast" if p.x>19. else ("square" if g.gap(p,Vector3(0,0,15))<5.8 else "")
	if here==zone:return
	zone=here
	if here and g.notice_time<=0 and not g.nearby and g.celebration<=0:
		cue(g,g.explorer_name(),here,true)
