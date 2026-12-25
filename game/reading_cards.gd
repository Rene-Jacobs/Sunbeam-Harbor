extends RefCounted
## Stable slots within each route. Append new entries, never renumber old ones.
## Columns are band, skill, first destination, optional second stop printed text and the author of the primary clue.
const TITLES=["Mixed-Up Mail","The Missing Picnic","The Secret Beach Message","The Harbor Story Mystery","Word Kites"]
const SKILLS=["Letters","Letter pairs","First sounds","Short words","Sight words","Rhymes","Vocabulary","Word patterns","Directions","Details","Sequence","Inference","Meaning","Signs"]
const DOORS=["Sun","Heart","Flower"]
const FRIENDS=["Skipper","Nibbles","Bramble"]
const FOODS=["Strawberry","Lemonade","Sandwich"]
const SAND=["Star","Boat","Fish"]
const TOOLS=["Bell","Key","Wrench"]
const LABELS=[DOORS,FOODS,SAND,DOORS]
const SCENES=[
[
[1,13,0,-1,"Sun","Narrator"],
[1,13,1,-1,"Heart","Narrator"],
[1,13,2,-1,"Flower","Narrator"],
[2,8,2,-1,"To the flower.","Narrator"],
[2,3,0,-1,"To the sun door.","Narrator"],
[2,8,1,-1,"Find the heart.","Narrator"],
[3,9,2,-1,"Bramble is planting seeds. Take this to the flower door.","Narrator"],
[3,8,0,-1,"Carry my card to Skipper at the sun door.","Pip"],
[3,12,1,-1,"A big hug for Nibbles! Look for a heart.","Narrator"],
[3,11,0,-1,"Find the door with a sign that shines in the sky.","Narrator"],
[3,12,2,-1,"A bee wants to visit. Take it to the sign with petals.","Narrator"],
[3,9,1,-1,"This note is for the friend with a heart sign.","Narrator"],
[3,8,0,-1,"My postcard shows a sunny day. Match the sign to the weather.","Pip"],
[4,10,1,-1,"Leave the sun door for later. Give my invitation to Nibbles at the heart.","Pip"],
[4,11,2,-1,"Skipper has a watering can. The friend who needs it has a blossom on the door.","Narrator"],
[4,9,0,-1,"Bramble wrote the letter. Skipper is waiting to read it at the sun door.","Narrator"],
[4,12,1,-1,"I made a card with two round bumps and a point below. Match the shape on a door.","Pip"],
[4,8,2,-1,"Check the picture on each door. Leave this packet where you see petals around a center.","Narrator"],
[4,11,0,-1,"Nibbles wants to send a warm hello. Choose the sign that gives us daylight.","Narrator"],
[5,11,2,-1,"My new garden needs a visitor. A bee flew past a heart and a sun. Where would it look for nectar? Send the bee there.","Pip"],
[5,9,1,-1,"Skipper wrote to Bramble about a party. Bramble already has a ticket. The last ticket belongs to Nibbles at the heart door.","Narrator"],
[5,12,0,-1,"The rain has stopped. A warm light is drying the sails. Bring this weather report to the sign that lights the sky by day.","Narrator"],
[5,11,1,-1,"One sign grows from a seed. Another seems to rise in the morning. My tiny drum belongs at the sign that beats in your chest.","Pip"],
[5,10,2,-1,"First the letter went to the sun door. Then the heart family added a drawing. Deliver it to the only home that has not seen it.","Narrator"]
],
[
[1,13,0,-1,"Strawberry","Narrator"],
[1,13,1,-1,"Lemonade","Narrator"],
[1,13,2,-1,"Sandwich","Narrator"],
[2,8,0,-1,"Get the berry.","Narrator"],
[2,8,1,-1,"Get a drink.","Narrator"],
[2,8,2,-1,"Find the sandwich.","Narrator"],
[3,9,0,-1,"Bring the red fruit with seeds on the outside.","Narrator"],
[3,11,1,-1,"Our duck is thirsty. Find a drink for the picnic.","Pip"],
[3,12,2,-1,"Find a lunch made with two slices of bread.","Narrator"],
[3,8,0,-1,"Look for a berry with a green top. Bring it back.","Narrator"],
[3,9,1,-1,"Pick up the treat made from lemons.","Narrator"],
[3,8,2,-1,"Carry the lunch with layers to the blanket.","Narrator"],
[3,11,1,-1,"I packed a straw. What can I sip through it?","Pip"],
[4,10,0,2,"Pick up the strawberry before you get the sandwich. Leave the drink for Pip.","Narrator"],
[4,8,1,0,"Bring a drink first. Then choose a sweet fruit to share.","Narrator"],
[4,10,2,1,"Start with the food made with bread. Next, pack the lemonade.","Narrator"],
[4,11,0,1,"Our chef wants a berry for a pie. After that, find something to pour.","Pip"],
[4,12,2,0,"Pack a sandwich for lunch and a berry for dessert, in that order.","Narrator"],
[4,8,1,2,"Get the lemon drink. Next, bring the snack with a filling between slices.","Narrator"],
[5,10,1,0,"The chef is hot after cooking. Bring something to sip before you pack dessert. The chef wants fruit for dessert today.","Narrator"],
[5,11,2,1,"We already have strawberries. Pack the other two treats. Put the one you bite in the basket before the one you drink.","Pip"],
[5,12,0,2,"Pip asks for a snack with seeds on its skin. Get that first. His second snack has a filling tucked between slices of bread.","Narrator"],
[5,9,1,2,"A gust blew the list away. I remember a drink at the top. The next line said lunch with bread. The fruit was crossed out.","Pip"],
[5,10,2,0,"Our basket has room for two things. Start with the sandwich so the soft fruit can rest on top. Leave the lemonade here.","Pip"]
],
[
[1,13,0,1,"Star","Narrator"],
[1,13,1,2,"Boat","Narrator"],
[1,13,2,0,"Fish","Narrator"],
[2,8,1,0,"Find a boat.","Narrator"],
[2,8,2,1,"Go to the fish.","Narrator"],
[2,8,0,2,"See the star.","Narrator"],
[3,11,2,0,"Look for the sign with fins and a tail.","Narrator"],
[3,8,0,1,"Find the star in the sand. Look under its sign.","Narrator"],
[3,9,1,2,"Check the picture with a sail.","Narrator"],
[3,12,2,1,"A little swimmer has scales. Find its sign.","Narrator"],
[3,11,0,2,"Go to the shape that twinkles at night.","Narrator"],
[3,8,1,0,"Start your search at the boat on the beach.","Narrator"],
[3,9,2,0,"Follow the creature that can breathe under water.","Narrator"],
[4,11,1,0,"The first sign can carry a crew. It floats but has no fins. Search there.","Narrator"],
[4,9,2,1,"Two pictures belong in the sea. Only one of them is alive. Look there first.","Narrator"],
[4,10,0,2,"Begin at the five points. Save the sign with fins for the second stop.","Narrator"],
[4,12,1,2,"Our vessel has a mast and a sail. Check its sign for a scrap of the map.","Rudder"],
[4,8,0,1,"Read the beach signs and find the shape with five tips. Look for a note there.","Narrator"],
[4,11,2,0,"I move through the waves without a sail or oars. My tail helps me steer.","Narrator"],
[5,11,0,1,"We lost our way in the dark. A bright point in the sky helped us steer the boat. Begin by finding our guide on the beach.","Rudder"],
[5,10,1,2,"The diary lists a sail, a fin and a star. The last page is missing. Follow the first two marks in the order they appear.","Narrator"],
[5,12,2,1,"I saw a school near our boat. It had no desks or books. Its members flashed silver tails as they swam. Find one on a sign.","Rudder"],
[5,9,1,0,"The wind filled a white sail. A fish leaped beside us as we watched a star. Find the thing that carried us on this trip.","Rudder"],
[5,11,2,0,"The boat has an anchor. The star has points. My clue has neither, but it can swim beneath the boat. Start there.","Rudder"]
],
[
[1,13,0,0,"Sun","Pip"],
[1,13,1,1,"Heart","Pip"],
[1,13,2,2,"Flower","Pip"],
[2,8,1,2,"Ask at the heart.","Pip"],
[2,8,2,0,"Try the flower.","Pip"],
[2,8,0,1,"Ask at the sun door.","Pip"],
[3,9,0,2,"I dropped a tool. Skipper saw it from the sun door.","Pip"],
[3,8,2,1,"Ask Bramble at the flower door about my lost thing.","Pip"],
[3,11,1,0,"A friend heard a ring. Find the sign that beats in your chest.","Pip"],
[3,12,2,2,"My helper drew a daisy. Look for a sign like it.","Pip"],
[3,8,1,1,"Visit the heart door. Nibbles found a clue.","Pip"],
[3,9,0,0,"A sound woke Skipper. Look beside the sun sign.","Pip"],
[3,11,2,0,"Look for a friend by a sign that bees would like.","Pip"],
[4,10,1,2,"I fixed the gate at the sun door. Then I lost a tool at the heart door. Ask there.","Pip"],
[4,9,0,1,"Bramble saw a shiny thing. Skipper picked it up. Ask at the sun door where it went.","Pip"],
[4,11,2,1,"A petal stuck to the note. My helper lives behind the sign with a whole bloom.","Pip"],
[4,12,1,0,"A witness is someone who saw it happen. My witness lives at the heart door.","Pip"],
[4,8,2,2,"Skip the house with the heart. Look for petals and speak to Bramble.","Pip"],
[4,11,0,0,"My helper drew a sunrise on the note. Use the picture of the daytime sky to find the door.","Pip"],
[5,10,2,1,"I visited the heart door before lunch and the sun door after lunch. Then I went to the flower door. Ask the last friend I visited.","Pip"],
[5,11,0,2,"I left a trail of nuts and bolts. It ends at a sign with rays. My last helper lives there. Find the sign that shines at noon.","Pip"],
[5,9,1,0,"Skipper saw a flash. Bramble saw a shadow. Only Nibbles heard a chime. Find the friend at the heart door who heard something.","Pip"],
[5,12,2,0,"The note says to look for a blossom. Beside the word is a drawing of a stem and soft petals. Find that sign to meet my helper.","Pip"],
[5,11,1,1,"I drew two signs in my notebook. One was the sun and one was a flower. I forgot to draw my helper’s sign. Find the missing one.","Pip"]
]]
const SECOND=[
["Star","Boat","Fish"],
["Find the star.","Find the boat.","Find the fish."],
["Dig by the five points.","Dig beside the sail.","Dig by the swimming animal."],
["Dig at the sign you might see above the moon.","Seek the craft that rides on waves. Dig there.","Follow the fins to find a place to dig."],
["Look up on a clear night. What sparkles far above the boats? Dig by its sign.","We need to cross the bay without getting wet. What can take us? Dig by its sign.","A net came up full of wriggling tails. Find a creature from the catch and dig there."]]
const WITNESS=[
["Bell","Key","Wrench"],
["Get the bell.","Get the key.","Get the wrench."],
["Find the bell that goes ding.","Bring back the key for a lock.","Find the wrench for a nut."],
["Pip rings it when the fog rolls in. Find the thing that makes a sound.","The box is locked. Find a small tool with teeth to open it.","The wheel is loose. Look for the tool that grips a nut to turn it."],
["Pip needs to warn the boats when the harbor fills with fog. A flash of light can be hard to see. Bring him something he can ring.","Pip shut his toolbox with a click. He tried to lift the lid, but the lock held fast. Find what fits in that lock.","A nut came loose on the little cart. Pip needs something that grips the nut so he can turn it. Bring the right tool."]]
# Each kite carries one word. The first choice in the source is the key.
# The display order is randomized once per discovery and survives reloading.
const WORDS=[
[
[0,"Anchor starts with…","A","M","F"],
[0,"Boat starts with…","B","R","L"],
[0,"Crab starts with…","C","O","A"],
[0,"Duck starts with…","D","P","U"],
[0,"Egg starts with…","E","T","G"],
[0,"Fish starts with…","F","I","K"],
[0,"Goat starts with…","G","Y","T"],
[0,"Hat starts with…","H","J","W"],
[1,"I","i","u","e"],
[1,"J","j","g","f"],
[1,"K","k","h","s"],
[1,"L","l","n","t"],
[1,"M","m","w","r"],
[1,"N","n","h","u"],
[1,"O","o","q","a"],
[1,"P","p","b","d"],
[1,"Q","q","p","g"],
[1,"R","r","v","n"],
[1,"S","s","c","z"],
[1,"T","t","f","l"],
[1,"U","u","n","v"],
[1,"V","v","y","w"],
[1,"W","w","m","u"],
[1,"X","x","k","z"],
[1,"Y","y","v","j"],
[1,"Z","z","s","x"],
[2,"Moon","milk","sun","hat"],
[2,"Sun","sock","bell","kite"],
[2,"Top","tent","fish","bag"],
[2,"Leaf","lamp","nest","pan"],
[2,"Fan","fin","map","log"],
[2,"Nest","net","bun","cap"],
[2,"Pig","pot","dog","rug"],
[2,"Bell","bed","red","tin"],
[2,"Duck","dot","cup","sun"],
[2,"Rock","red","fog","leaf"]
],[
[3,"I purr.","cat","bat","hat"],
[3,"I bark.","dog","fog","log"],
[3,"Spin me on my tip.","top","hop","mop"],
[3,"I shine by day.","sun","bun","run"],
[3,"Put me on your head.","hat","mat","rat"],
[3,"Use me to catch a fish.","net","jet","pet"],
[3,"Look at me to find the way.","map","cap","nap"],
[3,"You sleep in me.","bed","red","fed"],
[3,"Drink from me.","cup","pup","mud"],
[3,"I am a baby dog.","pup","cut","nut"],
[3,"A pig rolls in me.","mud","mug","bud"],
[3,"I cover the top of a jar.","lid","kid","rib"],
[5,"boat","goat","book","ball"],
[5,"fish","dish","fin","shop"],
[5,"red","bread","ride","day"],
[5,"blue","shoe","bird","bell"],
[5,"sand","hand","sun","send"],
[5,"kite","night","kit","coat"],
[5,"sea","tree","sail","sky"],
[5,"hop","top","hip","pet"],
[5,"bee","key","boat","fly"],
[5,"shell","well","hill","tail"],
[4,"I ___ a boat.","see","we","at"],
[4,"We go ___ the bay.","to","he","my"],
[4,"The ducks ___ wet.","are","is","be"],
[4,"Pip ___ a hat.","has","am","by"],
[4,"___ am Pip.","I","She","We"],
[4,"Is ___ a bell?","it","on","me"],
[4,"A cat ___ a dog play.","and","the","go"],
[4,"Put it ___ the bag.","in","of","you"]
],[
[7,"cake","lake","back","clap"],
[7,"light","bright","lift","leaf"],
[7,"ring","swing","rug","rain"],
[7,"rain","train","ran","thin"],
[7,"shell","smell","sailor","sea"],
[7,"coat","float","cot","cart"],
[7,"moon","spoon","mop","mine"],
[7,"clown","town","twin","coat"],
[6,"A place to tie up a boat","dock","deck","roof"],
[6,"Something that keeps rain off your head","umbrella","shovel","basket"],
[6,"A light you can carry","lantern","ladder","ticket"],
[6,"A tall light that guides ships","lighthouse","sail","chimney"],
[6,"A small round stone","pebble","feather","twig"],
[6,"The part of a plant under the soil","root","leaf","bud"],
[6,"A place to cross over water on foot","bridge","bank","pond"],
[6,"A book of maps","atlas","album","menu"],
[6,"A person who steers a plane","pilot","baker","farmer"],
[6,"The edge of the sea","shore","cloud","forest"],
[6,"A baby duck","duckling","kitten","calf"],
[6,"A safe place for boats","harbor","valley","garden"],
[6,"The hard cover on a turtle’s back","shell","scale","claw"],
[6,"A row of steps from one floor to another","stairs","hall","window"],
[6,"A young frog with a tail and no legs yet","tadpole","minnow","chick"],
[6,"A cup of twigs a robin builds for its eggs","nest","burrow","beehive"],
[6,"A boat that takes cars and people across a river","ferry","raft","canoe"],
[6,"A tool with teeth for smoothing hair","comb","brush","clip"],
[6,"A tool for digging a hole in the sand","shovel","towel","ribbon"],
[6,"The meal we eat at the start of the day","breakfast","dinner","supper"],
[6,"A room where people cook meals","kitchen","bedroom","hallway"],
[6,"A person who writes books","author","reader","sailor"],
[6,"A place where bread is baked and sold","bakery","mill","barn"],
[6,"A mark left in the sand by a foot","footprint","shadow","puddle"],
[6,"A piece of land with water all around it","island","hill","plain"],
[6,"A cloth that catches the wind to move a boat","sail","towel","net"],
[6,"A wide flow of water that runs down to the sea","river","pond","lake"],
[6,"A tool that makes tiny things look bigger","magnifier","mirror","ruler"],
[6,"The round hole you look through on a ship","porthole","handle","hatch"],
[6,"A heavy metal tool that holds a boat in place on the seabed","anchor","oar","wheel"],
[6,"A soft white or gray shape in the sky made of tiny water drops","cloud","comet","moon"],
[6,"A set of words you follow to make a dish","recipe","letter","poem"],
[6,"A person who brings in a catch with a net or a line","fisher","tailor","pilot"],
[6,"A wide stretch of sand or pebbles beside the sea","beach","cliff","meadow"],
[6,"A piece of cloth that flies from a pole as a signal","flag","blanket","scarf"],
[6,"A long pole with a flat end for rowing a boat","oar","mast","ladder"]
],[
[6,"A narrow path through the woods","trail","tunnel","field"],
[6,"A person who fixes machines","mechanic","gardener","author"],
[6,"A place where two paths meet","junction","hilltop","puddle"],
[6,"A list of things needed for a dish","ingredients","chapters","tickets"],
[6,"A building where people borrow books","library","bakery","station"],
[6,"A tool that helps you find north","compass","telescope","clock"],
[6,"A tiny drop that splashes up from a wave","droplet","ripple","tide"],
[6,"A safe cover from wind or rain","shelter","stream","shadow"],
[6,"A picture of yourself that you draw","self-portrait","postcard","stamp"],
[6,"A strong rope that holds a boat at a dock","mooring line","ladder","flagpole"]
],[
[6,"The sail hung limp. There was no wind to fill it.","droopy","stiff","full"],
[6,"The tide rose. The rocks vanished under the water.","disappeared","grew","rattled"],
[6,"Our little raft drifted. Nobody was steering it.","floated along","raced home","sank"],
[6,"The gull hovered in the wind above one spot.","stayed in place","dived","landed"],
[6,"The anchor kept our boat steady in the waves.","stable","empty","speedy"],
[6,"A shallow pool barely covered my toes.","not deep","not wet","very wide"],
[6,"A faint light was hard to see through the fog.","dim","bright","flashing"],
[6,"Our map was damp after the light rain.","a bit wet","torn","missing"],
[6,"A gentle breeze just moved the tips of the grass.","light wind","storm","wave"],
[6,"The path split. We paused to decide which way to go.","stopped briefly","ran","turned back"]
]]
const FOCUS=["limp","vanished","drifted","hovered","steady","shallow","faint","damp","breeze","paused"]

static func count(route:int)->int:
	if route!=4: return SCENES[route].size()
	var n=0
	for group in WORDS: n+=group.size()
	return n

static func card(route:int,id:int)->Dictionary:
	if route!=4:
		var row=SCENES[route][id]
		return {"level":row[0],"skill":row[1],"answer":row[2],"next":row[3],"text":row[4],"owner":row[5]}
	for band in WORDS.size():
		if id>=WORDS[band].size():
			id-=WORDS[band].size()
			continue
		var w=WORDS[band][id]
		var title=w[1]
		if w[0]==1: title="Find the little partner for "+title
		if w[0]==2: title="Starts like "+title.to_lower()
		if w[0]==5: title="Rhymes with "+title
		if w[0]==7: title="Match the ending letters in "+title
		if band==4: title+="\nWhat does “"+FOCUS[id]+"” mean here?"
		return {"level":band+1,"skill":w[0],"answer":0,"next":-1,"text":title,"choices":w.slice(2),"owner":"Narrator"}
	return {}

static func speaker(route:int,c:Dictionary,part:int)->String:
	# Witness reports and second map directions are neutral notes.
	return "Narrator" if part==1 and route in [2,3] else c.owner

static func passage(route:int,c:Dictionary,part:int)->String:
	if part==1 and route==2: return SECOND[c.level-1][c.next]
	if part==1 and route==3: return WITNESS[c.level-1][c.next]
	return c.text
