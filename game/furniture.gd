extends RefCounted
## Compact catalog of island toys, handmade keepsakes and cottage decor.
const P=preload("res://props.gd").Paint
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const V=Vector3.ZERO
const CREAM=Color("ffefcb")
const GOLD=Color("ffbd32")
const BRASS=Color("ce7631")
const OAK=Color("b66840")
const WOOD=Color("efac61")
const TEAL=Color("1ba89f")
const RED=Color("ff634e")
const MINT=Color("80eed5")
const PINK=Color("ff80b3")
const SKY=Color("7bdeff")
const SEA=Color("19768c")
const INK=Color("193966")
const GREEN=Color("70ca46")
const LEAF=Color("339262")
const LILAC=Color("9771d2")
const SUN=Color("ffe883")
const PALETTE=[TEAL,PINK,LILAC,RED]
const SECOND=[GOLD,SKY,SUN,MINT]
const NAMES={
	"rug":"Welcome rug", "lamp":"Daisy light",
	"daisy":"Daisies", "fern":"Fern", "sun_art":"Sunrise",
	"fish_art":"Fish print", "rainbow_rug":"Rainbow", "moon_rug":"Moon rug",
	"stool":"Stool", "chair":"Armchair", "table":"Tea table",
	"toy_box":"Toy chest", "pet_tent":"Pet tent", "floor_lamp":"Tall lamp",
	"music_box":"Music box", "bubble_machine":"Bubbles",
	"bed":"Pet bed","toy":"Beach ball", "treasure":"Treasure",
	"shell_frame":"Shell frame","shell_crown":"Shell crown"
}
const ART=["sun_art","fish_art","shell_frame"]
const RUGS=["rug","rainbow_rug","moon_rug"]
const LAMPS=["lamp","floor_lamp"]
const EFFECTS=["music_box","bubble_machine"]
const USE={"bed":"Call to bed","pet_tent":"Call to tent","music_box":"Play a tune","bubble_machine":"Blow bubbles","stool":"Sit down","chair":"Sit down","toy":"Bounce the ball","toy_box":"Shake the toys","treasure":"Ring the treasure"}
const CAPTIONS={
	"rug":"A gift for your floor", "lamp":"Switch it on or off",
	"daisy":"Flowers for your room","fern":"A little bit of jungle",
	"sun_art":"Hang up a sunrise","fish_art":"A fish for your wall",
	"moon_rug":"A rug with a sleepy moon","rainbow_rug":"Rainbows at your feet",
	"stool":"Take a seat","chair":"A cozy place to sit","table":"Tea for two",
	"toy_box":"Shake the toys","pet_tent":"Call your pet inside",
	"floor_lamp":"A light you can switch on","music_box":"Play a tune",
	"bubble_machine":"Fill your room with bubbles",
	"toy":"Bounce a beach ball","treasure":"Ring the treasure",
	"bed":"Call your pet for a nap","shell_crown":"From the seashore",
	"shell_frame":"A memory for your wall"
}

static func flower(p,at,s,c):
	for i in 6:
		var a=TAU*i/6
		p.ball(at+Vector3(cos(a),sin(a),0)*.17*s,Vector3(.23,.29,.12)*s,c,Z*(a-PI/2),8)
	p.ball(at+Z*.068*s,Vector3(.24,.24,.12)*s,GOLD,V,10)

static func fish(p,at,s,c):
	p.ball(at,Vector3(.72,.43,.092)*s,c)
	for i in [-1,1]:
		p.ball(at+Vector3(-.42,i*.08,0)*s,Vector3(.17,.37,.067)*s,c,Z*(i*.66),10)
	p.ball(at+Vector3(.025,-.04,.06)*s,Vector3(.25,.16,.05)*s,CREAM,Z*.35)
	p.ball(at+Vector3(.19,.04,.06)*s,Vector3.ONE*.083*s,INK)

static func shell(p,at,s,c):
	for i in range(-2,3):
		var d=Y.rotated(Z,i*.4)
		p.ball(at+d*.14*s,Vector3(.14,.395,.16)*s,c if i%2==0 else CREAM,Z*i*.4,8)
	p.ball(at+Z*.045*s,Vector3.ONE*.16*s,Color.WHITE,V,8)

static func orb(p,at):
	p.ball(at,Vector3.ONE*.66,CREAM)
	for i in 3:
		var d=Z.rotated(Y,TAU*i/3)
		for j in range(-3,4):
			var angle=j*.43
			var q=d*cos(angle)+Y*sin(angle)
			p.ball(at+q*.296,Vector3(.299*maxf(.42,cos(angle)),.19,.115),[RED,TEAL,GOLD][i],Vector3(-angle,TAU*i/3,0),10)
	p.ball(at+Y*.324,Vector3(.17,.047,.17),SUN)

static func make(parent,id,finish=0,lit=false):
	var p=P.new()
	var c=PALETTE[finish]
	var b=SECOND[finish]
	if id in RUGS:
		p.box(Y*.012,Vector3(2.14,.035,1.51),c,.017)
		p.box(Y*.026,Vector3(2.01,.019,1.38),CREAM,.008)
		p.box(Y*.036,Vector3(1.89,.014,1.27),c,.006)
		for s in [-1,1]:
			for i in range(-4,5):
				p.box(Vector3(1.11*s,.012,i*.153),Vector3(.114,.034,.073),CREAM,.012)
		if id=="rainbow_rug":
			for i in 4:
				for j in 23:
					var a=j*PI/22
					p.ball(Vector3(cos(a)*(.72-i*.12),.05,-sin(a)*(.72-i*.12)+.31),Vector3(.178,.024,.156),[RED,GOLD,LEAF,SKY][i],V,8)
			for s in [-1,1]:
				p.ball(Vector3(s*.55,.059,.31),Vector3(.63,.03,.32),CREAM)
		elif id=="moon_rug":
			p.rod(Y*.046,Y*.06,.46,SUN,-1,24)
			p.rod(Y*.061+X*.22-Z*.11,Y*.067+X*.22-Z*.11,.38,c,-1,24)
			for s in [-1,1]:
				p.box(Y*.06+X*.71*s+Z*.23*s,Vector3(.18,.02,.18),CREAM,.01,Y*.78)
		else:
			for i in range(-2,3):
				p.box(Y*.056+X*.32*i,Vector3(.19,.014,.19),b if i%2 else CREAM,.006,Y*.78)
			for s in [-1,1]:
				p.box(Y*.05+Z*.36*s,Vector3(1.64,.012,.049),CREAM)
	elif id in ART:
		p.box(V,Vector3(1.53,1.05,.14),OAK,.06)
		p.box(Z*.045,Vector3(1.44,.98,.11),CREAM,.04)
		p.box(Z*.09,Vector3(1.325,.83,.065),c,.03)
		if id=="sun_art":
			p.rod(Z*.12+Y*.027,Z*.152+Y*.027,.29,GOLD,-1,24)
			p.box(Z*.151-Y*.2,Vector3(1.28,.355,.036),SKY,.012)
			for i in range(3):
				p.box(Vector3(.27-i*.28,-.11-i*.086,.18),Vector3(.42,.035,.036),CREAM,.015)
		elif id=="fish_art":
			fish(p,Z*.15,1.,b)
			for i in 2: p.ring(Vector3(.47+.1*i,.12+.128*i,.16),.051,.018,CREAM,X*PI/2)
		else:
			p.box(Z*.135,Vector3(1.07,.614,.03),SKY)
			p.box(Y*.34+Z*.15,Vector3(1.18,.035,.04),GOLD)
			for j in range(-2,3):
				shell(p,X*.31*j-Y*.39+Z*.15,.54,[PINK,MINT,SUN][(j+2)%3])
			p.rod(Vector3(.27,.117,.149),Vector3(.27,.117,.174),.122,GOLD)
			p.box(Vector3(-.163,-.101,.167),Vector3(.425,.089,.03),RED,.014)
			p.rod(Vector3(-.137,-.103,.176),Vector3(-.137,.236,.176),.021,OAK)
			p.panel(Vector3(-.13,-.034,.187),Vector3(.071,-.034,.187),Vector3(-.115,.205,.187),Vector3(-.13,.205,.187),CREAM)
	elif id in LAMPS:
		var h=1.51 if id=="floor_lamp" else 1.01
		p.rod(Y*.011,Y*.12,.36,c,.32,20)
		p.ring(Y*.11,.294,.036,GOLD)
		p.rod(Y*.12,Y*h,.066,BRASS)
		p.ball(Y*(h-.21),Vector3(.26,.28,.26),b)
		p.rod(Y*(h-.14),Y*(h+.421),.433,SUN if lit else c,.26,24)
		p.ring(Y*(h-.14),.421,.035,CREAM)
		p.ring(Y*(h+.421),.251,.03,CREAM)
		p.ball(Y*(h+.475),Vector3.ONE*.143,b)
		flower(p,Y*(h+.105)+Z*.368,.46,CREAM)
		p.rod(Y*(h-.12)+X*.301,Y*(h-.41)+X*.301,.018,OAK)
		p.ball(Y*(h-.43)+X*.301,Vector3.ONE*.095,GOLD)
	elif id in ["daisy","fern"]:
		p.rod(Y*.02,Y*.481,.27,c,.393,20)
		p.ring(Y*.454,.373,.046,b)
		p.rod(Y*.445,Y*.487,.348,OAK)
		for i in 7:
			var a=TAU*i/7
			var d=X.rotated(Y,a)
			p.ball(d*.28+Y*(.68+.081*(i%2)),Vector3(.22,.76,.24),LEAF if i%2 else GREEN,Vector3(0,a,-.75))
		if id=="daisy":
			for i in [-1,0,1]:
				var tip=Vector3(i*.32,1.23-abs(i)*.21,.081)
				p.rod(Y*.455,tip,.034,LEAF)
				flower(p,tip,.751,CREAM if i else PINK)
		else:
			for i in 4:
				p.ball(Y*.938+X.rotated(Y,PI*i*.5)*.14,Vector3(.25,1.18,.31),GREEN if i%2 else LEAF,Vector3(0,PI*i*.5,-.32))
	elif id in ["stool","chair","table"]:
		for i in [-1,1]:
			for j in [-1,1]:
				var base=Vector3(i*.33,.01,j*.31)
				p.rod(base,base*.8+Y*.57,.075,OAK,.09)
		if id=="table":
			p.rod(Y*.506,Y*.629,.589,WOOD,-1,24)
			p.ring(Y*.55,.57,.039,c)
			for i in [-1,1]:
				var a=Vector3(i*.287,.63,.107)
				p.rod(a,a+Y*.06,.167,CREAM)
				p.rod(a+Y*.06,a+Y*.211,.095,c,.129)
				p.rod(a+Y*.19,a+Y*.215,.097,OAK)
				p.ring(a+X*i*.122+Y*.145,.059,.024,c,X*PI*.5)
			p.ball(Y*.758-Z*.2,Vector3(.36,.25,.36),b)
			p.ring(Y*.78-Z*.2-X*.19,.106,.022,b,X*PI*.5)
			p.rod(Y*.75-Z*.2+X*.09,Y*.86-Z*.2+X*.277,.053,b,.045)
			p.rod(Y*.858-Z*.2,Y*.914-Z*.2,.101,c)
		elif id=="stool":
			p.rod(Y*.397,Y*.55,.451,c,-1,20)
			p.ring(Y*.466,.444,.028,b)
		else:
			p.box(Y*.441,Vector3(.98,.255,.92),c,.103)
			p.box(Y*.57,Vector3(.772,.19,.802),CREAM,.08)
			p.box(Y*.823-Z*.383,Vector3(.991,.958,.262),c,.113)
			for i in [-1,1]:
				p.box(Y*.674+X*i*.443,Vector3(.191,.352,.811),c,.09)
				p.ball(Y*1.105+X*i*.186-Z*.24,Vector3.ONE*.097,b)
	elif id=="pet_tent":
		p.rod(Y*.031,Y*.181,.582,c,-1,22)
		for i in [-1,1]:
			p.box(X*.302*i+Y*.652,Vector3(.119,1.488,1.04),c,.045,Z*i*.51)
			for s in [-1,1]: p.rod(X*i*.61+Z*.521*s,X*i*-.094+Y*1.391+Z*.521*s,.051,WOOD)
		p.box(Y*1.26,Vector3(.241,.234,1.14),b,.112)
		p.ball(Y*.18,Vector3(.952,.183,.944),CREAM)
		flower(p,Y*1.222+Z*.564,.576,b)
	elif id=="bed":
		p.rod(Y*.026,Y*.156,.548,c,-1,24)
		p.ring(Y*.183,.493,.111,c,V,28)
		p.ball(Y*.153,Vector3(.865,.116,.865),CREAM)
		p.ball(Y*.263-Z*.333,Vector3(.691,.258,.36),b)
	elif id=="toy_box":
		p.box(Y*.354,Vector3(1.081,.61,.747),c,.08)
		p.box(Y*.594,Vector3(1.132,.141,.811),b,.05)
		p.box(Y*.338+Z*.352,Vector3(.376,.256,.11),CREAM,.041)
		p.ball(X*.236+Y*.679,Vector3.ONE*.461,RED)
		p.ball(-X*.146+Y*.69,Vector3.ONE*.313,SUN)
		p.box(-X*.297+Y*.705,Vector3.ONE*.387,SKY,.049,Z*.349)
		p.box(-X*.297+Y*.705+Z*.19,Vector3(.193,.193,.04),CREAM,.019,Z*.349)
	elif id=="toy":
		orb(p,Y*.33)
		p.ring(Y*.068,.209,.052,c)
	elif id=="treasure":
		p.box(Y*.267,Vector3(.96,.512,.651),OAK,.06)
		p.box(Y*.742-Z*.338,Vector3(.969,.601,.246),c,.089,X*-.34)
		for i in [-1,1]: p.box(Y*.265+X*i*.301,Vector3(.13,.528,.659),GOLD,.04)
		p.box(Y*.357+Z*.335,Vector3(.251,.223,.052),GOLD,.023)
		p.ball(Y*.354+Z*.365,Vector3.ONE*.106,INK)
		for i in 9:
			p.ball(Vector3(i%3*.282-.282,.488+.044*sin(i*7),i/3*.206-.206),Vector3(.312,.214,.235),GOLD)
		p.box(Y*.699,Vector3.ONE*.288,PINK,.031,Z*.789)
	elif id=="shell_crown":
		p.rod(Y*.011,Y*.24,.443,c,-1,24)
		p.rod(Y*.23,Y*.361,.434,GOLD,-1,24)
		p.ring(Y*.309,.447,.04,BRASS)
		for i in 9:
			var a=TAU*i/9
			var d=Z.rotated(Y,a)
			p.rod(Y*.321+d*.381,Y*(.571+.081*(i%2))+d*.452,.131,GOLD,.026)
			p.ball(Y*(.571+.081*(i%2))+d*.452,Vector3.ONE*.119,CREAM)
		shell(p,Y*.356+Z*.461,.985,PINK)
	elif id=="music_box":
		p.box(Y*.221,Vector3(.837,.426,.713),c,.098)
		p.box(Y*.424,Vector3(.846,.087,.729),b,.033)
		p.rod(Y*.464,Y*.51,.272,BRASS)
		p.rod(Y*.502,Y*1.027,.048,WOOD)
		p.ring(X*.492+Y*.293,.115,.029,GOLD,X*PI*.5)
		p.ball(Y*.697,Vector3(.473,.306,.343),GOLD)
		p.ball(X*.169+Y*.827,Vector3.ONE*.276,SUN)
		p.ball(X*.248+Y*.813+Z*.071,Vector3.ONE*.071,INK)
		p.ball(X*.317+Y*.776,Vector3(.198,.069,.137),RED)
		p.ball(Y*.676+Z*.132,Vector3(.263,.155,.115),CREAM)
		p.rod(Y*.996,Y*1.213,.369,RED,.031,14)
		p.ring(Y*.987,.349,.04,CREAM)
		p.ball(Y*1.218,Vector3.ONE*.112,GOLD)
	else:
		p.rod(Y*.012,Y*.182,.394,BRASS)
		p.ball(Y*.492,Vector3(.951,.854,.888),c)
		p.rod(Y*.692,Y*.991,.216,b,.261,22)
		p.rod(Y*.91,Y*.993,.183,INK)
		for i in [0,1,2]:
			p.ball(Vector3((i-1)*.214,.491,.418),Vector3.ONE*.116,[MINT,SUN,PINK][i])
		p.ring(Y*.268,.394,.052,CREAM)
	var item=p.finish(parent,id)
	if id in LAMPS and lit:
		var bulb=OmniLight3D.new()
		bulb.position=Y*(1.44 if id=="floor_lamp" else 1.04)
		bulb.light_color=Color("ffcf6a")
		bulb.omni_range=3.44
		bulb.light_energy=2.64
		item.add_child(bulb)
		var glow=P.new()
		glow.ball(bulb.position-Y*.175,Vector3(.44,.37,.44),SUN)
		glow.finish(item,"Glow",.75)
	return item
