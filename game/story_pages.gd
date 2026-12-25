extends RefCounted
const Art=preload("res://story_art.gd")
const C=preload("res://reading_cards.gd")
const MARKS=["Mail","Strawberry","Boat","Lens","Kite"]
const TAGS=["LETTER","PICNIC LIST","TREASURE MAP","CASE NOTES","WORD KITES"]
const COLORS=[Color("bce9f3"),Color("ffe6af"),Color("aee8df"),Color("eedcff"),Color("c0e6ff")]
const HINTS=["Carry a letter to the right door.","Pack lunch for a hungry guest.","Dig for a hidden chest.","Help Pip find his lost gear.","Catch a word on the wind."]
const VERBS=["Deliver","Pack","Search","Visit","Fly"]
var body:RichTextLabel
var a
var g
var u
var kites_in_air=[]

class Kite extends Control:
	var tint:Color
	func _draw():
		var top=Vector2(107,-26)
		var left=Vector2(-4,35)
		var right=Vector2(219,35)
		var tip=Vector2(107,88)
		var mid=Vector2(107,35)
		var ink=Color("143754")
		draw_polyline(PackedVector2Array([tip,tip+Vector2(15,8),tip+Vector2(4,17),tip+Vector2(27,23)]),ink,3,true)
		draw_colored_polygon(PackedVector2Array([top,right,tip,left]),tint)
		draw_colored_polygon(PackedVector2Array([top,mid,left]),tint.lightened(.34))
		draw_colored_polygon(PackedVector2Array([tip,mid,right]),tint.darkened(.12))
		draw_polyline(PackedVector2Array([top,right,tip,left,top]),ink,4,true)
		draw_line(top,tip,Color.WHITE,2,true)
		for v in [Vector2(123,96),Vector2(133,111)]:
			draw_line(v-Vector2(8,0),v+Vector2(8,0),tint,5)
		var panel=StyleBoxFlat.new()
		panel.bg_color=Color("fffbed")
		panel.set_corner_radius_all(16)
		draw_style_box(panel,Rect2(9,17,196,42))

func fly(clock:float):
	if a.still or g.pad.controller:return
	for j in kites_in_air.size():
		var kite=kites_in_air[j]
		if is_instance_valid(kite) and not kite.is_hovered() and not kite.has_focus():
			kite.position.y=338.+14.*sin(clock*.75+j*1.81)
			kite.position.x=492.+235.*j+3.*sin(clock*.61+j)
func setup(host):
	a=host
	g=a.g
	u=g.ui

func art(mark,x,y,s):
	return u.place(Art.new(mark),x,y,s,s)

func hud():
	if g.on_bridge() or g.player.ride>=0:return
	if not a.active():u.btn("Stories",1100,174,156,49,"read_open",u.PAPER,20)
	if a.active() and a.job.step in [1,2]:
		u.btn("",23,186,233,76,"read_clue",u.PAPER)
		art(MARKS[a.k],32,196,53)
		u.txt("Journal",96,193,144,29,18,u.TIDE,false)
		u.txt("Check clue",96,220,141,28,20,u.INK,false)

func draw():
	match g.mode:
		"read_hub":hub()
		"read_reward":reward()
		_:note()

func hub():
	u.card(0,0,1280,720,Color("0b354bab"),0,0)
	u.card(78,46,1124,618,u.INK,34)
	u.card(91,59,1098,592,u.PAPER,26)
	u.card(626,66,5,578,Color("dfd5b9"),2,0)
	u.txt("HARBOR   /   STORYBOOK",133,98,454,38,19,u.TIDE,false)
	u.txt("Pick a story",131,147,470,70,47,u.INK,false,true)
	u.txt("Follow a trail or try a word kite.",133,222,475,46,25,u.INK,false)
	u.txt("Your place is saved in each story.",133,264,480,41,22,u.BLUE,false)
	for i in 5:
		var x=135+i*90
		var count=a.r.pages[i].size()
		u.card(x,338,76,76,COLORS[i] if count else Color("e6e5d8"),38,0)
		art(MARKS[i],x+11,349,54)
		u.txt(str(count),x,419,76,31,19,u.INK)
	u.txt("Pages collected",133,308,457,27,19,u.TIDE,false)
	if a.album():u.btn("My discoveries",132,473,439,56,"read_album",u.MINT)
	if a.active():
		u.btn("Wander",132,552,184,56,"read_pause",u.MINT,21)
		u.btn("Back",334,552,236,56,"read_exit",u.INK)
	else:u.btn("Back to the harbor",132,552,439,56,"read_exit",u.INK)
	for i in 5:
		var y=94+i*106
		var b=u.btn("",666,y,480,91,"read_start"+str(i),COLORS[i])
		if i==0:b.set_meta("first",true)
		art(MARKS[i],680,y+12,65)
		u.txt(C.TITLES[i],760,y+9,376,36,24,u.INK,false)
		var busy=a.r.jobs[i]
		var caption="Continue your story   ›" if busy else HINTS[i]
		u.txt(caption,760,y+46,376,31,19,u.INK,false)

func paragraph(s:String,x,y,w,h,sz):
	body=RichTextLabel.new()
	var label=body
	label.add_theme_font_override("normal_font",u.type)
	label.add_theme_font_size_override("normal_font_size",sz)
	label.add_theme_color_override("default_color",u.INK)
	label.add_theme_constant_override("line_separation",5)
	label.scroll_active=false
	label.mouse_filter=Control.MOUSE_FILTER_STOP if a.r.aloud else Control.MOUSE_FILTER_IGNORE
	label.meta_underlined=false
	label.meta_clicked.connect(func(idx):a.hear_word(int(idx)))
	label.set_meta("passage",true)
	u.place(label,x,y,w,h)
	highlight()

func highlight():
	if not is_instance_valid(body):return
	var label=body
	label.clear()
	var n=0
	for piece in a.passage().split(" "):
		if n:label.add_text(" ")
		var m=0
		for item in piece.split("\n"):
			if m:label.newline()
			var current=a.spoken_word if a.reading_line and a.channel in ["read","sentence"] else a.word
			var selected=n==current and item!="___"
			if selected:label.push_bgcolor(Color("ffbe37"))
			var link=a.r.aloud and g.d.settings.voice and item!="" and item!="___"
			if link:label.push_meta(str(n))
			label.add_text(item)
			if link:label.pop()
			if selected:label.pop()
			if item and item!="___":n+=1
			m+=1

func note():
	var sign=g.mode=="read_sign"
	var album=g.mode=="read_album"
	var kites=g.mode=="read_kites"
	var route=a.album()[a.page][0] if album else a.k
	var col=COLORS[route] if not sign else u.MINT
	var title=C.TITLES[route]
	var tag=TAGS[route]
	if sign:
		title=a.World.SIGNS[a.board][0]
		tag="HARBOR SIGN"
	if album:tag="MY DISCOVERIES     /     %d of %d"%[a.page+1,a.album().size()]
	if not sign and not album and route==3:
		title="Pip Copperbolt" if a.job.step==1 else C.FRIENDS[a.card.answer]
		tag="PIP’S MYSTERY" if a.job.step==1 else "WITNESS NOTES"
	if a.previous_clue:
		title="First clue"
		tag="JOURNAL   /   EVIDENCE"
	var s=a.passage()
	if a.owner()!="Narrator":tag+="   /   "+("WORD HELP" if a.channel=="word" and a.reading_line else "FROM "+a.owner().to_upper())
	var paper=Color("fff1cd") if route==2 and not sign else u.PAPER
	kites_in_air.clear()
	var compact=not a.tools_open and not a.map_open
	var height=(554 if a.reading_line else 495) if compact else 627
	if kites:
		u.card(449,36,788,268,u.INK,32,6)
		u.card(457,44,772,252,paper,26,0)
		u.card(449,431,788,151 if compact and not a.reading_line else 231,u.INK,26,6)
		u.card(457,439,772,135 if compact and not a.reading_line else 215,paper,20,0)
	else:
		u.card(449,36,788,height,u.INK,32,10)
		u.card(457,44,772,height-16,paper,26,0)
	u.card(480,66,726,86,col,17,0)
	if route==0 and not sign:
		for i in 18:u.card(491+39*i,58,25,5,u.BLUE if i%2 else u.PEACH,2,0)
	elif route==1 and not sign:
		for i in 19:u.card(491+37*i,53,12,17,u.INK,5,0)
	elif route==2 and not sign:
		for i in 35:u.card(498+i*20,155,9,3,Color("c88750"),1,0)
	u.txt(tag,505,73,597,27,17,u.TIDE,false)
	u.txt(title,503,97,615,47,31,u.INK,false,true)
	art("Book" if sign or album else MARKS[route],1119,76,63)
	if a.reading_line and a.channel=="read":u.card(487,162,710,127 if kites else 167,Color("fff0ad"),14,0)
	var size=36 if s.length()<48 else (29 if s.length()<105 else 25)
	if kites and s.length()>=48:size=23
	var picture=not sign and not album and not kites and a.card.level==1
	if picture:art(s,514,183,94)
	paragraph(s,629 if picture else 505,202 if s.length()<48 else 169,545 if picture else 680,156,size)
	if sign or album:
		if album:
			u.btn("Previous",500,357,198,62,"read_prev",u.MINT)
			u.btn("Next page",714,357,207,62,"read_next",u.GOLD)
		u.btn("Storybook",938,357,240,62,"read_hub",u.MINT).set_meta("first",true)
	elif kites or a.map_open:
		var names=a.names()
		for j in 3:
			var i=a.job.order[j] if kites else j
			var label=names[i].split(" • ")[0]
			var bright=a.guided and i==a.answer()
			var btn=u.btn(label,492+235*j,339,215,76,("read_kite" if kites else "read_go")+str(i),u.GOLD if bright else [u.MINT,col,u.PEACH][j],21 if label.length()>9 else 26)
			if j==0:btn.set_meta("first",true)
			if kites:
				var sail=Kite.new()
				sail.tint=u.GOLD if bright else [Color("48d7bd"),Color("7ebef7"),Color("ff916d")][j]
				sail.mouse_filter=Control.MOUSE_FILTER_IGNORE
				btn.add_child(sail)
				sail.show_behind_parent=true
				btn.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
				btn.add_theme_stylebox_override("hover",u.style(Color("ffffff66"),16,0))
				btn.add_theme_stylebox_override("pressed",u.style(u.GOLD,16,0))
				kites_in_air.append(btn)
	else:
		u.btn(["Find a door","Find food","Go dig" if a.job.step==2 else "Search","Find a tool" if a.job.step==2 else "Find a friend"][route],496,340,210,63,"read_explore",u.GOLD,22).set_meta("first",true)
		if a.r.aloud and g.d.settings.voice:u.btn("Read to me",720,340,199,63,"read_read",u.MINT,21)
		if a.r.hints:u.btn("Guide me" if a.job.hint>=3 else "Help me",932,340,240,63,"read_help",u.MINT,20)
	var info=a.message
	if not info and not sign and not album:info=a.hint()
	if not info:info=a.instruction()
	if a.previous_clue:info="Open Latest clue when you are ready."
	if a.map_open:info="Pick a landmark to follow. You still decide where to act."
	if not sign and not album and route==1 and a.job.step==2 and not a.message and not a.job.hint:info="Packed "+C.FOODS[a.card.answer]+"   •   Find the second item."
	g.quiz.label(info,483,435 if kites else 407,723,46,21,u.INK)
	if not sign and not album and route in [2,3] and a.job.step==2:
		u.btn("Latest clue" if a.previous_clue else "First clue",960,81,148,47,"read_evidence",u.MINT,18)
	if a.map_open and a.r.aloud and g.d.settings.voice:u.btn("Read to me",1028,518,172,48,"read_read",u.MINT,18)
	if not sign and not album and a.hint() and g.d.settings.voice and compact and not a.reading_line:
		u.btn("Hear hint",496 if not kites else 688,455 if not kites else 535,155,46,"read_hint",u.MINT,19)
	if not a.map_open:
		u.btn("More" if compact else "Less",1043 if kites else 1046,480 if kites else 455,134,50,"read_more",u.MINT,20)
	if sign or album or kites:
		var row=480 if kites else 455
		if a.r.aloud and g.d.settings.voice:u.btn("Read to me",496,row,176,49,"read_read",u.MINT,19)
		if kites:
			if a.r.hints:u.btn("Guide me" if a.job.hint>=3 else "Help me",682,row,162,49,"read_help",u.GOLD,18)
			u.btn("Float" if a.still else "Keep still",854,row,177,49,"read_still",col,18)
		else:u.btn("Explore",690,row,170,49,"read_exit",u.GOLD,19)
	if compact:
		if not kites and not sign and not album and a.r.aloud and not a.hint() and g.d.settings.voice:
			u.txt("Hear a word   •   Tap it or press "+("LB / RB" if g.pad.controller else "[ or ]"),494,454,531,46,20,u.INK,false)
		if kites:u.btn("Leave",496,535,166,42,"read_exit",col,18)
	else:
		if not sign and not album and not kites:
			u.btn("Hide map" if a.map_open else "Landmarks",496,455,165,48,"read_map",col,18)
			u.btn("Instructions",673,455,167,48,"read_instructions",u.MINT,18)
			if a.map_open and a.r.aloud and g.d.settings.voice:u.btn("Hear choices",852,455,166,48,"read_choices",u.MINT,18)
			u.btn("Stories",1043 if a.map_open else 852,455,149,48,"read_hub",col,18)
		var y=536 if kites else 521
		if a.r.aloud and g.d.settings.voice:
			u.btn("‹",496,y,49,48,"read_rewind",col,28)
			u.btn("›",744,y,49,48,"read_forward",col,28)
			var w=a.parts()[a.word] if a.word>=0 else "Pick a word"
			u.btn(w,552,y,185,48,"read_word" if a.word>=0 else "read_first",u.GOLD,19)
			u.btn("Sentence",805,y,154,48,"read_sentence",u.MINT,18)
			if kites:u.btn("Hear choices",971,y,210,48,"read_choices",u.MINT,18)
		if kites or sign or album:u.btn("Instructions",1000,592,181,46,"read_instructions",u.MINT,18)
		if kites:
			u.btn("Stories",812,592,91,46,"read_hub",col,17)
			u.btn("Exit",910,592,79,46,"read_exit",col,17)
		elif not sign and not album:u.btn("Close",986,592,195,46,"read_exit",u.INK,19)
	if a.reading_line:
		var y=592 if not compact or kites else 512
		u.btn("Resume" if g.speech.stream_paused else "Pause",496,y,110,46,"read_hold",u.GOLD,18)
		u.btn("Stop",616,y,86,46,"read_stop",u.MINT,19)
		u.btn("Replay",712,y,96,46,"read_replay",u.MINT,18)
		if compact and a.channel=="word":u.btn("Sentence",820,y,164,46,"read_sentence",u.MINT,18)

func reward():
	var i=a.result.route
	var c=C.card(i,a.result.id)
	var endings=[C.FRIENDS[c.answer]+" got the letter!","The picnic is ready!","You found the chest!","Pip’s lamp is shining!","Your kite took flight!"]
	var lines=["“Thank you for finding my door!”","Chef Quack saved you a seat.","The map led you to the gold.","“It works! Thanks, partner.”","You caught “"+(c.choices[0] if i==4 else "")+"” on the wind."]
	if i==4:
		var kite=Kite.new()
		kite.tint=u.GOLD
		kite.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u.place(kite,708,229,215,76)
		var word=u.txt(c.choices[0],708,243,215,49,22,u.INK,true,true)
		if not a.still and not g.pad.controller:
			var tween=kite.create_tween().set_parallel()
			tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tween.tween_property(kite,"position:y",110.,.85)
			tween.tween_property(word,"position:y",124.,.85)
	u.card(122,421,1036,233,u.PAPER,28)
	u.card(157,453,115,115,COLORS[i],58,0)
	art(MARKS[i],171,467,86)
	u.txt(endings[i],297,442,795,54,34,u.INK,false,true)
	u.txt((g.caption_role+"  •  "+g.caption) if g.caption else lines[i],298,498,875,42,19,u.TIDE,false)
	if g.caption and g.d.settings.voice:u.btn("Read to me",560,562,164,60,"read_again",u.MINT,17)
	u.coin(302,571,42)
	u.txt("+%d   •   Saved"%(1 if i==4 else g.Economy.PAY),355,563,201,60,21,u.INK,false)
	u.btn("Stories",739,562,158,60,"read_hub",u.MINT,22)
	u.btn("Explore",911,562,206,60,"read_exit",u.GOLD,24).set_meta("first",true)
