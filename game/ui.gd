extends CanvasLayer
const INK=Color("143856")
const BLUE=Color("12658a")
const TIDE=Color("117568")
const PAPER=Color("fff9e9")
const GOLD=Color("ffcc4e")
const PEACH=Color("ff8058")
const MILK=Color("ffffff")
const MINT=Color("beefd9")
const DARK=Color("10314ee6")
var g
var d
var base:=Control.new()
var type:=SystemFont.new()
var title:=SystemFont.new()
var prompt
var hint
var aim
var toast
var transport:Array=[]
var thought:Polygon2D
var toast_bg
var meter
var message
var price
var wallet
var deco
var face_button
var pet_button
var arrow
var choices=[]
var prize
var parent_page
var target_pin
func _ready():
	type.font_names=["Arial Rounded MT Bold","Trebuchet MS","Segoe UI"]
	type.font_weight=700
	title.font_names=["Cooper Black","Arial Rounded MT Bold","Trebuchet MS"]
	title.font_weight=900
	base.size=Vector2(1280,720)
	base.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(base)

func style(color:Color,r:=18,shadow:=0):
	var s=StyleBoxFlat.new()
	s.bg_color=color
	s.set_corner_radius_all(r)
	s.shadow_size=shadow
	s.shadow_offset=Vector2(0,shadow*.46)
	s.shadow_color=Color("0a25484d")
	return s

func place(obj,x,y,w,h):
	base.add_child(obj)
	obj.position=Vector2(x,y)
	obj.size=Vector2(w,h)
	return obj

func card(x,y,w,h,col=PAPER,r:=22,sh:=6):
	var p=Panel.new()
	p.add_theme_stylebox_override("panel",style(col,r,sh))
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return place(p,x,y,w,h)

func txt(s,x,y,w,h,sz:=25,color=INK,center:=true,fancy:=false,outline:=0):
	var l=Label.new()
	l.text=s
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",title if fancy else type)
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",sz)
	if outline:
		l.add_theme_color_override("font_outline_color",INK)
		l.add_theme_constant_override("outline_size",outline)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return place(l,x,y,w,h)

func btn(s,x,y,w,h,key,col=GOLD,sz:=23):
	var b=Button.new()
	b.set_meta("action",key)
	b.text=s
	if s=="Read to me":
		b.text="     "+s
		b.draw.connect(func():
			var origin=Vector2(14,b.size.y*.5)
			b.draw_colored_polygon(PackedVector2Array([origin+Vector2(0,-4),origin+Vector2(5,-4),origin+Vector2(11,-10),origin+Vector2(11,10),origin+Vector2(5,4),origin+Vector2(0,4)]),INK)
			for radius in [6.,10.]:b.draw_arc(origin+Vector2(10,0),radius,-.88,.88,14,INK,2.,true)
		)
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",type)
	b.add_theme_font_size_override("font_size",sz)
	for a in ["normal","hover","pressed"]:
		var bg=col
		if a=="hover": bg=col.lightened(.16)
		if a=="pressed": bg=col.darkened(.10)
		b.add_theme_stylebox_override(a,style(bg,mini(h/2,18),0 if a=="pressed" else 5))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,PAPER if col==TIDE or col==BLUE or col==INK else INK)
	b.pressed.connect(func(): g.action(key))
	return place(b,x,y,w,h)

func banner(s,x,y,w):
	card(x,y,w,41,INK,20,3)
	return txt(s,x,y,w,41,19,GOLD)

func render(game):
	g=game
	d=g.d
	g.pad.nav.dirty=true
	for n in base.get_children():
		base.remove_child(n)
		n.queue_free()
	choices=[]
	prompt=null
	hint=null
	message=null
	meter=null
	arrow=null
	var mode=g.mode
	if mode.begins_with("ctl_"): g.pad.panel.draw()
	if mode=="pad_confirm":g.pad.draw_buy()
	if g.profiles.active=="testing":
		card(6,2,144,25,INK,10,0).z_index=10
		txt("Testing Mode",6,2,144,25,16,GOLD).z_index=11
	var module=g.module_for(mode)
	if module: module.draw()
	if mode in ["pause","settings","bag","help","atlas"]:
		card(0,0,1280,720,Color("0927448f"),0,0)
	match mode:
		"explorers": g.lineup.draw_menu(self)
		"parents":
			parent_page=preload("res://parents.gd").new()
			base.add_child(parent_page)
			parent_page.setup(g)
			return
		"missions": g.quiz.draw_board()
		"activity":
			g.quiz.draw()
			if g.quiz.tier==0 and (g.quiz.finished or g.quiz.retry_face):
				card(199,124,220,225,PAPER,31,5)
				card(207,132,204,210,MINT,26,0)
				var face=preload("res://lineup.gd").new()
				base.add_child(face)
				face.setup(g,true)
		"title":
			card(931,22,316,43,DARK,15,2)
			txt("0.2.0B   •   "+str(ProjectSettings.get_setting("application/config/version")),935,22,308,43,18,PAPER)
			btn("Parents",1109,644,143,53,"parents",PAPER,20)
			var note=g.profile_notice
			if not note and not g.profiles.pending() and g.profiles.active!="testing": note="Playing as "+g.profiles.label()
			if g.profiles.pending() and note.is_empty():
				note="Parents • Assign the earlier %d-star save in Profiles & saves."%g.profiles.legacy_stars()
			if g.profiles.warning: note=g.profiles.warning
			if g.profiles.blocked: note=g.profiles.error
			if note:
				card(168,646,922,51,DARK,17,2)
				txt(note,175,646,908,51,18,PAPER)
			var title_words=ProjectSettings.get_setting("application/config/name").rsplit(" ",true,1)
			txt(title_words[0],42,83,568,116,90,GOLD,true,true,15)
			if title_words.size()>1: txt(title_words[1],42,187,568,136,107,PAPER,true,true,17)
			banner("THE LIGHTHOUSE THAT HICCUPPED",103,349,446)
			if not g.profiles.blocked:
				btn("Let’s play!",126,425,400,80,"start",GOLD,36)
				btn("How to play",126,524,202,55,"help",PAPER,23)
				btn("Settings",344,524,182,55,"settings",MINT,23)
				btn("Explorers",649,572,211,56,"explorers",GOLD,23)
				if g.profiles.active!="testing" and not g.profiles.pending():
					btn("Switch player",878,572,233,56,"other_player",MINT,22)
			btn("Exit",24,650,113,49,"exit",INK,21)
		"play":
			card(20,18,404,78,DARK,22)
			txt("SUNBEAM HARBOR",41,23,365,24,17,GOLD,false)
			hint=txt("",41,45,371,40,22,PAPER,false)
			card(432,18,545,72,DARK,22,2)
			btn("Hear",438,25,89,56,"hear",MINT,21)
			face_button=btn("Face clue",534,25,121,56,"face",PAPER,20)
			btn("Map",662,25,97,56,"atlas",PAPER,21)
			btn("Math",766,25,100,56,"missions",PAPER,21)
			btn("Bag",873,25,97,56,"bag",PAPER,21)
			card(983,24,159,58,DARK,19)
			coin(1000,35,36)
			txt("COINS",1043,27,85,20,16,GOLD)
			wallet=txt(str(d.coins),1037,45,98,33,23,PAPER)
			btn("Pause",1155,24,104,58,"pause",PAPER,21)
			pet_button=btn(d.pets.get("name","Pet"),1067,103,189,57,"pets_open",GOLD,22)
			deco=btn("Decorate",24,111,210,57,"home_edit",GOLD,23)
			for area in g.areas.values():
				if area.has_method("draw_hud"): area.draw_hud()
			prompt=btn("",372,627,536,65,"use",GOLD,23)
			prompt.visible=false
			arrow=txt("▼",0,0,60,48,40,GOLD,true,false,8)
			target_pin=txt("◆",0,0,48,42,25,MINT,true,false,7)
			target_pin.hide()
			if g.on_bridge() and g.bridge_question:
				var q=g.bridge_question
				card(225,115,830,112,PAPER,22)
				txt("Path "+str(d.rows+1)+" / 3",242,124,123,42,21,TIDE)
				g.quiz.fitted(q.text+" "+q.math+"?",365,122,537,44,26)
				if d.settings.hints: btn("Hint",940,125,96,42,"tip",MINT,19)
				for i in 3:
					choices.append(g.quiz.fitted(q.choices[i],255+260*i,171,249,43,29))
				banner("Walk to a path. Press E to choose.",399,239,482).set_meta("keys",["Walk to a path. Press E to choose.","Walk to a path. Press {a} to choose."])
				if d.lamp: btn("End replay",1080,133,156,51,"skip_replay",MINT,19)
			elif g.first_steps:
				var steps="Move   WASD or arrows       •       Use   E       •       Look   drag mouse"
				banner(steps,286,509,708).set_meta("keys",[steps,"Left stick   Move     •     {x}   Use     •     Right stick   Look"])
		"talk":
			var panel=card(136,451,1008,229)
			var source=g.player.model if g.responding else g.pip
			var anchor=clampf(g.player.cam.unproject_position(source.global_position).x-136.,384.,936.)
			panel.draw.connect(func():
				var tip=Vector2(anchor,-24)
				panel.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-22,28),tip+Vector2(22,28)]),PAPER)
			)
			banner(g.explorer_name() if g.responding else "PIP   /   PUFFIN MECHANIC",166,429,325)
			g.quiz.label(g.response if g.responding else g.line,172,478,933,107,28)
			if d.settings.voice:btn("Read to me",175,594,196,56,"hear",MINT,20)
			if g.response:btn("Back to Pip" if g.responding else g.explorer_name()+"’s reply",405,594,286,56,"talk_reply",MINT,21)
			if g.offer: btn("Keep exploring",404,594,300,56,"close",PAPER)
			var line="Replay" if g.offer else "Let’s go!"
			btn(line+"    E",809,594,291,56,"replay" if g.offer else "close").set_meta("keys",[line+"    E",line+"    {a}"])
		"pause":
			card(931,22,316,43,DARK,15,2)
			txt("0.2.0B   •   "+str(ProjectSettings.get_setting("application/config/version")),935,22,308,43,18,PAPER)
			btn("Parents",1109,644,143,53,"parents",PAPER,20)
			card(375,76,530,567)
			txt("Time for a break",385,101,510,55,40,INK,true,true)
			for i in 6:
				btn(["Keep playing","My bag","How to play","Settings","Back to the square","Save & title"][i],437,181+i*69,406,55,
					["close","bag","help","settings","home","title"][i],GOLD if i==0 else MINT)
			if g.player.ride<0: btn("Storybook",936,260,220,58,"read_open",MINT,22)
			if g.player.ride<0: btn("Explorers",936,180,220,58,"explorers",GOLD,22)
			txt("Saved on this computer" if not g.record.failed else "Could not save",394,596,492,28,17,TIDE)
		"settings":
			card(311,56,658,606)
			txt("Settings",330,79,620,57,42,INK,true,true)
			for i in 5:
				var key=["fx","music","quality","speed","window"][i]
				var what=["Sound effects","Music","Graphics","Camera speed","Window"][i]
				txt(what,368,156+i*62,293,50,24,INK,false)
				var values={"fx":"On" if d.fx else "Off","music":"On" if d.music else "Off","quality":["Low","Sunny"][d.quality],"speed":str(d.speed)+"x","window":"Full screen" if DisplayServer.window_get_mode()!=DisplayServer.WINDOW_MODE_WINDOWED else "Windowed"}
				btn(values[key],663,153+i*62,244,48,key,MINT,21)
			btn("Controls",365,481,542,55,"ctl_main",BLUE,24)
			btn("Back",456,563,368,62,"back")
		"help":
			card(232,72,816,577)
			txt("How to play",251,97,778,58,44,INK,true,true)
			var actions=["Walk around","Run or jump","Look around","Use what’s nearby","Bag or map","Pause or leave an activity"]
			var keys=["WASD or arrow keys","Shift or Space","Drag the mouse","E or the yellow button","Tab or M","Esc"]
			for i in actions.size():
				txt(actions[i],294,185+56*i,344,44,22,INK,false)
				txt(keys[i],658,185+56*i,350,44,22,TIDE,false).set_meta("keys",[keys[i],["Left stick","Full stick or {a}","Right stick","{x} or the yellow button","{y} or {view}","{start} or {b}"][i]])
			btn("Controller guide",289,547,383,65,"ctl_help",MINT,21)
			btn("Back",690,547,294,65,"back")
		"bag":
			card(268,70,744,580)
			txt(g.profiles.label()+"’s bag",280,90,720,66,40,INK,true,true)
			txt(("%d coin" if d.coins==1 else "%d coins")%d.coins+"      •      Math today    %d / %d"%[d.daily.count,d.settings.goal],278,148,720,37,21,TIDE)
			var arr=["Sun gears     %d / 2"%(d.found.size()-d.gears),"Found ducks     %d / 3"%d.ducks.size(),"Pearls     %d / 6"%d.shells.size(),"Stars     %d"%d.stars,"Blocks     Endless","Lamp     "+("At home" if d.lamp else ("Ready!" if d.lit else "Locked"))]
			for i in arr.size():
				card(315+(i%2)*333,190+(i/2)*91,312,74,MINT,17,0)
				txt(arr[i],315+(i%2)*333,190+(i/2)*91,312,74,22)
			txt("Harbor signals      %d / 3"%[int(d.gears==2)+int(d.apples==3)+int(d.fed==2)],281,467,718,43,21,TIDE)
			btn("Map",308,543,179,62,"atlas",MINT)
			if g.player.ride<0:btn("Storybook",505,543,241,62,"read_open",MINT)
			btn("Back",764,543,204,62,"close")
		"atlas":
			map_view()
		"build":
			card(24,29,322,659,PAPER)
			txt("Build yard",43,51,284,61,38,INK,true,true)
			txt("Pick a color",42,117,285,32,22,TIDE)
			for i in 5:
				btn("•" if i==g.paint else "",50+55*i,167,47,48,"color"+str(i),g.toys.PALETTE[i],28)
			txt("Choose a square\nwith arrows or a click.",38,235,294,84,21).set_meta("keys",["Choose a square\nwith arrows or a click.","Move the square\nwith the stick or D-pad."])
			btn("Place    E",54,343,262,64,"place").set_meta("keys",["Place    E","Place    {rt}"])
			btn("Remove",54,422,262,61,"remove",MINT)
			btn("Done",54,604,262,59,"close",BLUE)
			btn("Wall puzzle",54,509,262,62,"wall",MINT,22)
		"finish":
			card(69,483,1142,197)
			txt("The light is on!",111,501,688,63,46,INK,false,true)
			txt("A giant duck in the sky?!\nPip says that’s perfectly normal.",114,569,685,84,26,INK,false)
			banner("YOU EARNED A LIGHTHOUSE LAMP",741,515,427)
			btn("Take it home",787,580,338,68,"close",GOLD,29)
	transport.clear()
	if mode in ["play","activity","talk","read_reward"]:
		var x=468 if mode=="play" else 24
		var y=(293 if g.on_bridge() else 98) if mode=="play" else (25 if mode=="talk" else 87)
		if mode=="activity":y=30 if g.quiz.tier==3 else (659 if g.quiz.tier>0 else 590)
		if mode=="read_reward":y=24
		for i in 3:
			var control=btn(["Pause","Stop","Replay"][i],x+i*114,y,107,43,["voice_hold","voice_stop","voice_replay"][i],MINT,17)
			control.hide()
			transport.append(control)
	toast_bg=card(230,mode_y(mode),820,56,INK,23,5)
	thought=Polygon2D.new()
	thought.color=INK
	thought.polygon=PackedVector2Array([Vector2(-17,2),Vector2(0,-19),Vector2(17,2)])
	toast_bg.add_child(thought)
	toast=txt("",238,mode_y(mode),804,56,21,PAPER)
	set_toast(g.notice if g.notice_time>0 else "")
	prize=null
	if g.celebration>0: celebrate()

func _process(_dt):
	if is_instance_valid(thought) and thought.visible:
		var source=g.pip if g.caption_role=="Pip" else g.player.model
		var p=g.player.cam.unproject_position(source.global_position)
		thought.position.x=clampf(p.x-230.,32.,788.)
	if not transport:return
	var active=g.speech.busy() and not g.speech.fading
	if active!=transport[0].visible:
		for item in transport:item.visible=active
		g.pad.nav.dirty=true
	if active:transport[0].text="Resume" if g.speech.stream_paused else "Pause"

func mode_y(mode):
	return 565 if mode=="play" else (15 if mode=="build" else 81)

func set_toast(s):
	toast_bg.visible=not s.is_empty()
	toast.visible=toast_bg.visible
	thought.visible=g.mode=="play" and g.caption!="" and s.ends_with(g.caption)
	toast.add_theme_font_size_override("font_size",17 if s.length()>62 else 21)
	toast.text=s

func celebrate():
	if is_instance_valid(prize): prize.queue_free()
	prize=card(28,462 if g.mode=="play" and g.on_bridge() else 105,535,65,GOLD,21)
	var l=txt("★   Daily goal reached!   ★",0,0,535,65,27,INK)
	l.reparent(prize,false)

func coin(x,y,s):
	card(x,y,s,s,Color("e79322"),s/2,1)
	card(x+1,y,s-2,s-4,GOLD,s/2,0)
	card(x+6,y+4,s-12,s-12,Color("f1a227"),s/2,0)
	card(x+9,y+7,s-18,s-18,Color("ffdf67"),s/2,0)

func map_view():
	card(136,43,1008,634)
	txt("Sunbeam Harbor",146,64,611,71,42,INK,true,true)
	card(183,152,558,478,Color("7ad6e1"),27,0)
	card(218,349,486,261,Color("abe28f"),46,0)
	card(388,169,148,106,Color("abe28f"),32,0)
	card(444,255,36,110,MILK,5,0)
	var sand=Color("f6e3a5")
	card(448,357,28,221,sand,12,0)
	card(338,470,301,18,sand,9,0)
	card(344,415,21,101,sand,9,0)
	for i in 3:
		for j in 3: card(446+j*11,259+32*i,10,29,MINT if i<d.rows else Color("27bfc8"),3,0)
	for tree in [[258,394],[282,410],[644,410],[667,435],[257,550],[287,566],[655,556],[627,574]]:
		card(tree[0]-4,tree[1],8,21,Color("a55836"),2,0)
		card(tree[0]-14,tree[1]-13,28,29,TIDE,14,0)
		card(tree[0]-14,tree[1]-13,24,22,Color("60be61"),11,0)
	card(448,199,28,40,MILK,4,0)
	card(448,208,28,9,PEACH,0,0)
	card(448,224,28,9,PEACH,0,0)
	card(443,192,38,9,INK,3,0)
	card(453,179,18,14,GOLD,3,0)
	card(448,174,28,7,PEACH,3,0)
	card(333,420,47,29,BLUE,4,0)
	card(328,412,57,13,PEACH,6,0)
	card(350,430,13,19,GOLD,4,0)
	card(548,532,42,20,BLUE,4,0)
	for i in 5: card(544+10*i,523,10,16,PEACH if not i%2 else MILK,4,0)
	for i in 3: card([341,357,357][i],[515,515,499][i],15,15,[TIDE,GOLD,PEACH][i],3,0)
	card(618,488,45,32,BLUE,16,0)
	card(621,488,39,27,Color("6edbef"),14,0)
	card(631,494,18,16,GOLD,8,0)
	card(556,419,10,26,INK,3,0)
	card(554,409,22,11,PEACH,3,0)
	for i in 5: card(567+5*i,416+5*i,11,10,GOLD,3,0)
	card(415,361,30,17,TIDE,5,0)
	for i in 3: card(418+i*9,365,7,7,GOLD,3,0)
	card(466,440,23,26,INK,11,0)
	card(469,444,17,17,MILK,8,0)
	card(472,450,12,8,PEACH,4,0)
	var keys=["home","pets","mail","shop","picnic","beach","story","free"]
	var names=["Cottage","Pet corner","Pip’s mail","Shop","Picnic","Beach","Lighthouse","Wander"]
	var markers=[[g.player.position,PEACH]]
	if g.route!="free": markers.push_front([g.goal_pos(),GOLD])
	var positions=[Vector2(354,430),Vector2(406,498),Vector2(514,482),Vector2(462,560),Vector2(295,502),Vector2(657,477)]
	for p in [["Slide",568,410],["Blocks",353,548],["Pip",478,427],["Market",565,571],["Pond",643,537],["Lighthouse",462,250],["Gears",377,366]]:
		txt(p[0],p[1]-56,p[2]-13,112,26,16,INK)
	for i in 6:
		var center=positions[i]
		var b=btn("",center.x-23,center.y-23,46,46,"go_"+keys[i],PAPER,16)
		var pin=preload("res://pins.gd").new(keys[i])
		b.add_child(pin)
		pin.position=Vector2(5,5)
		pin.size=Vector2(36,36)
	for p in markers:
		var cx=462+p[0].x*8.8
		var cy=379+p[0].z*7.7
		card(cx-10,cy-10,20,20,INK,10,0)
		card(cx-7,cy-7,14,14,p[1],7,0)
	txt("Pick a place",762,79,339,52,31,TIDE,true,true)
	for i in keys.size():
		var x=760+(i%2)*178
		var y=152+(i/2)*99
		var b=btn("",x,y,165,87,"go_"+keys[i],GOLD if g.route==keys[i] else MINT,21)
		var pin=preload("res://pins.gd").new(keys[i])
		b.add_child(pin)
		pin.position=Vector2(61,7)
		pin.size=Vector2(43,43)
		txt(names[i],x,y+47,165,33,20,INK)
	btn("Back",760,558,343,67,"close",INK)
	card(229,643,18,18,PEACH,9,0)
	txt("You",254,633,113,38,18,INK,false)
	card(384,643,18,18,GOLD,9,0)
	txt("Next stop",409,633,164,38,18,INK,false)
	btn("Hear",591,633,108,37,"map_hear",MINT,17)