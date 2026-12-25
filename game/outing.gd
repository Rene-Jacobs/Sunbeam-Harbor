extends Node3D
## Three independent, resumable neighborhood adventures. Each reward is consumed
## with its final interaction, before the same save that records the new balance.
const Paint=preload("res://props.gd").Paint
const MAIL=Vector3(5.8,0,13.4)
const PICNIC=Vector3(-18,0,16)
const BEACH=Vector3(21,0,12.8)
const PORCHES=[Vector3(-10,0,23.6),Vector3(10,0,23.6),Vector3(-22,0,16.3)]
# Approach to the side of each picture. This keeps the sign in sight beside
# the avatar, especially behind the fruit stall at the heart house.
const DOORS=[Vector3(-10.81,0,23.6),Vector3(8.75,0,23.6),Vector3(-22,0,15.49)]
const SYMBOL=["sun","heart","flower"]
const FRIEND=["Skipper","Nibbles","Bramble"]
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SEA=Color("1c9d96")
const NAVY=Color("173f59")
const RED=Color("f45148")
const GOLD=Color("ffb82c")
const CREAM=Color("fff4ce")
const BLUE=Color("65d3ef")
const PINK=Color("fd63a4")
const WOOD=Color("aa582c")
const BADGE=[GOLD,RED,PINK]
var g
var u
var data:Dictionary
var joy:=-1
var joy_time:=0.0
var age:=0.0
var line:=""
var focus:="mail"

func setup(game):
	g=game
	u=g.ui
	data=g.d.outing
	for k in ["mail_done","picnic_done","beach_done","parcel"]:
		if not data.get(k) is int or data[k]<0: data[k]=0
	data.parcel%=3
	for k in ["mail","last_mail"]:
		if not data.get(k) is int or data[k] not in range(-1,DOORS.size()): data[k]=-1
	_camera_caps()
	_setup_mail()
	_setup_trails()

func near(p:Vector3)->Array:
	var options=[["outing_mail","Pick up mail" if data.mail<0 else "My parcel",MAIL,2.16]]
	if data.mail>=0:
		for i in DOORS.size(): options.append(["outing_door"+str(i),"Deliver parcel",DOORS[i],1.87])
	_candidates(options)
	var best=[]
	for op in options:
		var distance=g.gap(p,op[2])
		if distance<op[3]:
			var score=g.interaction_distance(op[2])
			if best.is_empty() or score<best[2]:best=[op[0],op[1],score,op[2]]
	return best

func target(key:String)->Array:
	if key=="mail":
		if data.mail<0: return ["Visit Pip’s red postbox",MAIL]
		return ["Find the "+SYMBOL[data.mail]+" door",DOORS[data.mail]]
	return _next_stop(key)

func tick(delta):
	age+=delta
	visible=g.mode!="activity"
	if g.mode=="play":
		joy_time=maxf(0,joy_time-delta)
		party_time=maxf(0,party_time-delta)
		dig_time=maxf(0,dig_time-delta)
	_animate_mail()
	_animate_trails()

func _refresh(note:String, happy:=false):
	g.show_mode("play")
	g.save()
	g.announce(note,3.7)
	if happy: g.sound.chime()
	else: g.sound.play(76,.23)

func _begin_mail():
	var avoid=data.mail if data.mail>=0 else data.last_mail
	data.mail=(avoid+randi_range(1,DOORS.size()-1))%DOORS.size() if avoid>=0 else randi_range(0,DOORS.size()-1)
	data.parcel=(data.parcel+randi_range(1,2))%3
	g.route="mail"
	_sync_mail()
	_refresh("Pip’s mail! Find the "+SYMBOL[data.mail]+" door.")

func _deliver(door:int):
	if data.mail<0: return
	g.route="mail"
	if door!=data.mail:
		g.ui.render(g)
		g.announce("Try the "+SYMBOL[data.mail]+" door. Look for the matching sign!",3.5)
		return
	joy=door
	joy_time=5.
	data.last_mail=door
	data.mail=-1
	data.mail_done+=1
	g.route="free"
	g.earn()
	_sync_mail()
	_refresh(FRIEND[door]+" says thanks!   +%d coins"%g.Economy.PAY,true)

func _ask(which:String):
	focus=which
	line=target(which)[0]+". Keep going or start again?"
	g.show_mode("outing_again")

func action(id:String):
	if id=="outing_hear": g.say(line,true); return
	if id=="outing_cancel":
		g.show_mode("play")
		return
	if g.mode=="outing_again":
		if id=="outing_resume": g.guide(focus)
		elif id=="outing_restart":
			if focus=="mail": _begin_mail()
			else: _start_trail(focus)
		return
	if g.mode=="outing_craft": _craft(id); return
	if g.mode!="play": return
	var option=near(g.player.position)
	if option.is_empty() or option[0]!=id: return
	if id=="outing_mail":
		if data.mail<0: _begin_mail()
		else: _ask("mail")
	elif id.begins_with("outing_door"): _deliver(int(id[-1]))
	else: _trail_action(id)

func draw():
	if g.mode=="outing_craft": _draw_craft(); return
	u.card(0,0,1280,720,Color("14385480"),0,0)
	u.card(204,308,872,342,u.PAPER,28)
	u.txt({"mail":"Pip’s mixed-up mail","picnic":"The runaway picnic","beach":"Beachcomber"}[focus],226,334,828,62,39,u.INK,true,true)
	u.txt(target(focus)[0],238,412,814,46,27,u.TIDE)
	u.btn("Hear",239,484,120,63,"outing_hear",u.MINT,22)
	u.btn("Keep going",378,484,231,63,"outing_resume",u.GOLD,25)
	u.btn("Start again",628,484,216,63,"outing_restart",u.MINT,22)
	u.btn("Back",863,484,170,63,"outing_cancel",u.MINT,22)
	u.txt("You keep all your coins.",228,571,824,44,19,u.BLUE)

func key(code):
	if code==KEY_ESCAPE: action("outing_cancel")
	elif code==KEY_H: action("outing_hear")
	elif g.mode=="outing_again" and code in [KEY_E,KEY_ENTER]: action("outing_resume")

func pointer(_event): pass

func draw_hud():
	if g.mode!="play" or g.on_bridge(): return
	if g.route=="mail" and data.mail>=0:
		var symbol=data.mail
		u.card(27,188,223,76,u.PAPER,21)
		u.txt(["☀","♥","✿"][symbol],32,189,75,74,44,BADGE[symbol],true,false,4)
		u.txt("Your parcel",109,193,135,31,17,u.TIDE,false)
		u.txt(SYMBOL[symbol].capitalize(),109,219,135,36,24,u.INK,false)
	else: _trail_hud()

# The same graphic appears on the door, on the parcel, and beside the HUD.
var recipients=[]
var parcel
var shout
var post_flag

func _setup_mail():
	var p=Paint.new()
	# Enamel postbox, striped post and a gold-winged envelope.
	p.rod(Y*.03,Y*.18,.54,SEA,.48,18)
	p.rod(Y*.17,Y*.93,.18,CREAM)
	for i in 3:
		p.rod(Y*(.23+i*.22),Y*(.36+i*.22),.186,RED)
	p.box(Y*1.31,Vector3(1.4,1.07,.88),RED,.2)
	p.box(Y*.82,Vector3(1.46,.16,.95),WOOD,.067)
	p.box(Y*1.605+Z*.444,Vector3(1.03,.14,.061),NAVY,.03)
	p.box(Y*1.19+Z*.45,Vector3(.74,.41,.06),CREAM,.04)
	for side in [-1,1]:
		p.rod(Y*1.375+Z*.49+X*side*.35,Y*1.155+Z*.49,.017,WOOD)
		for i in 2:
			p.ball(Vector3(side*(.85-i*.051),1.33-i*.18,.04),Vector3(.56,.19,.25),GOLD,Z*side*(.65-i*.36),8)
	p.ball(Y*1.15+Z*.51,Vector3(.12,.12,.048),RED)
	var box=p.finish(self,"PipPost")
	box.position=MAIL-Z*1.16
	box.rotation.y=-.65
	g.toys.solid(box.position+Y*.75,Vector3(.74,1.5,.72))
	var flag=Paint.new()
	flag.rod(Vector3.ZERO,Y*.61,.041,NAVY)
	flag.box(Y*.54+X*.155,Vector3(.36,.27,.07),GOLD,.03)
	post_flag=flag.finish(box,"PostFlag")
	post_flag.position=Vector3(.59,1.47,.36)
	g.toys.label3(box,"Pip’s mail",Y*2.50,.0035).visibility_range_begin=2.85
	for i in DOORS.size():
		_porch(i)
	shout=g.toys.label3(self,"Thanks!",Vector3.ZERO,.0038)
	shout.visible=false
	_sync_mail()

func _symbol(p,a,s,i):
	p.rod(a-Z*.03,a,s,NAVY,s,24)
	p.rod(a,a+Z*.019,s*.9,CREAM,s*.9,24)
	a+=Z*.039
	match i:
		0:
			p.rod(a,a+Z*.019,s*.39,GOLD,s*.39,18)
			for j in 8:
				var v=Vector3(cos(TAU*j/8),sin(TAU*j/8),0.)
				p.rod(a+v*s*.48,a+v*s*.76,.065*s,GOLD)
		1:
			p.box(a-Y*s*.115,Vector3(.92*s,.92*s,.043),RED,.02,Z*PI/4)
			for sign_x in [-1,1]:
				p.rod(a+(X*sign_x+Y)*s*.324-Z*.02,a+(X*sign_x+Y)*s*.324+Z*.022,s*.325,RED,s*.325,18)
		2:
			for j in 5:
				var v=Vector3(sin(TAU*j/5),cos(TAU*j/5),0.)
				p.rod(a+v*s*.456,a+v*s*.456+Z*.018,s*.31,PINK)
			p.rod(a+Z*.025,a+Z*.049,s*.24,GOLD)

func _porch(i):
	var p=Paint.new()
	var base=PORCHES[i]+(Z if i<2 else -X)*1.18
	if i==2:
		# This shore neighbor lives in a tiny, flower-trimmed beach hut.
		p.box(Y*1.11-Z*1.08,Vector3(2.83,2.28,2.08),SEA,.16)
		p.box(Y*1.04-Z*.022,Vector3(1.51,2.13,.18),CREAM,.08)
		p.box(Y*1.01+Z*.025,Vector3(1.25,2.05,.15),WOOD,.065)
		p.ball(Vector3(.4,.8,.13),Vector3.ONE*.15,GOLD)
		for side in [-1,1]:
			p.box(Vector3(side*.76,2.57,-1.06),Vector3(1.91,.23,2.56),RED,.097,Z*-side*.46)
			p.rod(X*side*1.23,X*side*1.23+Y*2.16,.088,CREAM)
		p.box(Y*2.37-Z*1.08,Vector3(1.31,.49,2.01),GOLD,.09)
		p.box(Y*2.67-Z*1.08,Vector3(.62,.34,2.01),CREAM,.071)
		g.toys.solid(base-X*1.08+Y*1.12,Vector3(2.08,2.24,2.83))
	_symbol(p,Y*1.49+Z*.135,.55,i)
	var porch=p.finish(self,"Porch")
	porch.position=base
	porch.rotation.y=PI if i<2 else PI*.5
	var neighbor=Paint.new()
	var tint=[BLUE,RED,Color("a55d45")][i]
	var c=Y*.52
	if i==2:
		neighbor.ball(c-Z*.19,Vector3(.89,.87,.75),WOOD)
		for j in 12:
			var spur=Vector3(cos(j*TAU/12),sin(j*TAU/12),-.36)
			neighbor.rod(c+spur*.34,c+spur*.59,.119,WOOD,.019,7)
	neighbor.ball(c,Vector3(.91,.78,.76),tint)
	neighbor.ball(c+Z*.275-Y*.052,Vector3(.697,.52,.26),CREAM)
	for side in [-1,1]:
		var eye=c+Vector3(.147*side,.044,.38)
		neighbor.ball(eye,Vector3(.087,.14,.08),NAVY)
		neighbor.ball(eye+Y*.03+Z*.036,Vector3.ONE*.033,Color.WHITE,Vector3.ZERO,8)
		neighbor.ball(Vector3(side*.19,.093,.076),Vector3(.27,.16,.41),GOLD if i==0 else tint)
		var hand=c+X*.445*side
		neighbor.ball(hand+Z*.113,Vector3(.226,.35,.22),tint,Z*side*(.56 if i==0 else -.44))
		if i==1:
			for j in 2:
				neighbor.ball(hand+Vector3((j-.5)*.15,.23,.12),Vector3(.14,.25,.16),RED,Z*(-.2+j*.4))
	neighbor.ball(c+Z*.451-Y*.038,Vector3(.21,.104,.19) if i==0 else Vector3(.124,.116,.102),GOLD if i==0 else NAVY)
	if i==0: neighbor.ball(Y*.83-Z*.07,Vector3(.17,.35,.17),BLUE,X*-.7)
	if i==1: neighbor.ring(Y*.883,.084,.058,GOLD)
	var friend=neighbor.finish(porch,FRIEND[i])
	friend.position=Vector3(0. if i==1 else -.98,0,1.03)
	friend.rotation.y=.51 if i!=1 else .32
	recipients.append(friend)

func _sync_mail():
	if is_instance_valid(parcel): parcel.queue_free()
	if data.mail<0: return
	var p=Paint.new()
	var tint=[BLUE,PINK,Color("8fe179")][data.parcel]
	p.box(Vector3.ZERO,Vector3(.62,.52,.54),tint,.083)
	p.box(Y*.157,Vector3(.652,.134,.573),tint.lightened(.18),.04)
	p.box(Vector3.ZERO,Vector3(.102,.546,.585),GOLD,.021)
	p.box(Vector3.ZERO,Vector3(.656,.546,.107),GOLD,.021)
	for side in [-1,1]:
		p.ring(Y*.327+X*side*.078,.089,.023,RED,Vector3(PI/2,0,-side*.5),12)
	_symbol(p,Z*.296,.198,data.mail)
	parcel=p.finish(self,"RibbonParcel")
	parcel.scale=Vector3.ONE*.76

func _process(_dt):
	# Follow the current physics pose, including the last turn of the frame.
	if is_instance_valid(parcel):
		parcel.visible=data.mail>=0 and g.mode=="play" and g.reading.carried()<0 and g.player.model.visible and not g.on_bridge() and g.player.ride<0
		if parcel.visible:
			var rig=g.player.model
			var chest=rig.torso.global_transform
			var size=.76*smoothstep(.0,.8,rig.carry)
			parcel.visible=size>.001
			if parcel.visible:
				var frame=chest.basis.orthonormalized()*Basis(Y,PI)
				parcel.global_transform=Transform3D(frame.scaled(Vector3.ONE*size),chest*rig.parcel_center())

func _animate_mail():
	post_flag.rotation.z=-1.5 if data.mail>=0 else sin(age*2.5)*.10
	for i in recipients.size():
		var friend=recipients[i]
		var jumping=i==joy and joy_time>0.
		friend.position.y=absf(sin(joy_time*5.))*.52 if jumping else 0.03*sin(age*2.9+i)+.035
		friend.rotation.z=sin(age*7.)*.25 if jumping else sin(age*1.45+i)*.063
		if jumping: shout.position=friend.global_position+Y*1.34
	shout.visible=joy_time>0 and g.mode=="play"

# Persistent stage = -1 for idle, 0..2 for a find, 3 for the final hand-in.
# Save the spot ids too, so even a cold launch shows exactly the same trail.
const STOPS={
	"picnic":[
		Vector3(-21,0,8.9),Vector3(-18.2,0,21.1),Vector3(-22,0,21.3),
		Vector3(-3.4,0,18),Vector3(-3.4,0,7.4),Vector3(1.8,0,18.8),
		Vector3(8.4,0,16.3),Vector3(8.1,0,10.6),Vector3(15.7,0,13.4)],
	"beach":[
		Vector3(24.6,0,5.1),Vector3(22.1,0,6.4),Vector3(23.5,0,2.6),
		Vector3(24.55,0,15.5),Vector3(23.8,0,11.5),Vector3(25,0,9.55),
		Vector3(22.4,0,21.7),Vector3(24.7,0,24.8),Vector3(22.23,0,17.85)]
}
const BASES={"picnic":PICNIC,"beach":BEACH}
const CLUES={
	"picnic":["Find the strawberry","Look for the lemonade","Find the sandwich","Set the picnic blanket"],
	"beach":["Find a blue shell","Dig in sparkling sand","Find a pink shell","Make a keepsake"]}
const ACTIONS={
	"picnic":["Catch the strawberry","Grab the lemonade","Catch the sandwich"],
	"beach":["Collect blue shell","Dig for sea glass","Collect pink shell"]}
const GUESTS=["Chef Quack brought a snack!","Queen Quack’s royal picnic!","Captain Quack sails in!"]
const HATS=[RED,PINK,BLUE]

func _setup_trails():
	if data.get("guest") not in [0,1,2]: data.guest=0
	if data.get("design") not in ["shell_frame","shell_crown"]: data.design="shell_frame"
	for k in BASES:
		var picks=data.get(k+"_spots",[])
		var valid=picks is Array and picks.size()==3
		if valid:
			for n in picks:
				if not n is int or n not in range(STOPS[k].size()) or picks.count(n)>1: valid=false
		if not valid: data[k+"_spots"]=[]
		if not valid or data.get(k) not in [0,1,2,3]: data[k]=-1
	_build_picnic()
	_build_beach()
	_sync_picnic()
	_sync_beach()

func _next_stop(which:String):
	var step=data[which]
	if step<0: return ["Find the picnic blanket" if which=="picnic" else "Visit the shell stand",BASES[which]]
	var spot=BASES[which] if step==3 else STOPS[which][data[which+"_spots"][step]]
	return [CLUES[which][step],spot]

func _candidates(options):
	for k in BASES:
		var step=data[k]
		var call="Start a picnic" if k=="picnic" else "Go beachcombing"
		if step==3: call=CLUES[k][3]
		elif step>=0:
			call="Picnic basket" if k=="picnic" else "My shells"
			options.append(["outing_take_"+k,ACTIONS[k][step],_next_stop(k)[1],1.96])
		options.append(["outing_"+k,call,BASES[k],2.04])

func _start_trail(which:String):
	var past=data[which+"_spots"]
	var picks=[]
	# Choose one in each part of the island. Exclude the previous options,
	# even after reloading. Beach days alternate which end we visit first.
	for zone in 3:
		var choices=[]
		for i in 3:
			var n=zone*3+i
			if n not in past: choices.append(n)
		picks.append(choices.pick_random())
	if which=="beach" and (data.beach_done%2==1): picks.reverse()
	data[which+"_spots"]=picks
	data[which]=0
	g.route=which
	if which=="picnic": _sync_picnic()
	else: _sync_beach()
	_refresh("Whoosh! Follow the crumbs to our strawberry." if which=="picnic" else "Let’s make a gift! Look for a blue shell.")

func _trail_action(id):
	var k=id.get_slice("_",id.get_slice_count("_")-1)
	if not k in BASES: return
	var step=data[k]
	if id.begins_with("outing_take_"):
		if step<0 or step>=3: return
		data[k]+=1
		g.route=k
		if k=="picnic": _sync_picnic()
		else:
			if step==1:
				dig_time=1.35
				dig_spot=STOPS.beach[data.beach_spots[1]]
				g.sound.play(64,.27)
			_sync_beach()
		var note="Got it! "
		if k=="beach" and step==1: note="Sea glass! "
		_refresh(note+CLUES[k][step+1]+".")
	elif step<0: _start_trail(k)
	elif step<3: _ask(k)
	elif k=="picnic":
		data.picnic=-1
		data.picnic_done+=1
		data.guest=(data.guest+randi_range(1,2))%3
		g.route="free"
		g.earn()
		_sync_picnic()
		party_time=5.2
		g.sound.quack()
		_refresh(GUESTS[data.guest]+"   +%d coins"%g.Economy.PAY,true)
	else:
		line="Make a picture frame or a crown for home."
		g.route="beach"
		g.show_mode("outing_craft")

func _craft(id):
	if data.beach!=3 or id not in ["outing_frame","outing_crown"]: return
	data.beach=-1
	data.beach_done+=1
	data.design="shell_frame" if id=="outing_frame" else "shell_crown"
	g.home.grant(data.design)
	g.route="free"
	g.earn()
	_sync_beach()
	var gift="Frame" if id=="outing_frame" else "Crown"
	_refresh(gift+" saved in Decorate!   +%d coins"%g.Economy.PAY,true)

func _draw_craft():
	u.card(0,0,1280,720,Color("14385470"),0,0)
	u.card(185,94,910,535,u.PAPER,27)
	u.txt("A gift for home",220,116,840,70,44,u.INK,true,true)
	u.txt("What shall we make?",235,186,810,45,26,u.TIDE)
	for i in 2:
		var x=240+415*i
		u.btn("",x,254,385,228,["outing_frame","outing_crown"][i],u.MINT,26)
		u.txt(["Shell frame","Shell crown"][i],x,408,385,60,28,u.INK)
		_preview(i,x+192,334)
	u.btn("Hear",241,522,179,65,"outing_hear",u.GOLD,22)
	u.txt("+%d coins for either gift"%g.Economy.PAY,432,517,420,74,22,u.BLUE)
	u.btn("Cancel",864,522,176,65,"outing_cancel",u.MINT,22)

func _trail_hud():
	var k=g.route
	if not k in BASES or data[k]<0: return
	u.card(27,188,223,76,u.PAPER,21)
	u.txt("Picnic basket" if k=="picnic" else "Shell basket",36,191,205,33,20,u.TIDE)
	for j in 3:
		var x=77+j*62
		u.card(x-12,229,24,24,u.GOLD if j<data[k] else Color("d1e5e6"),12,0)
		if j<data[k]: u.txt("✓",x-12,225,24,31,18,u.INK)

var crumbs
var picnic_things=[]
var dishes
var guest
var hats=[]
var party_time:=0.
var sea_things=[]
var sparks
var dig_spot=Vector3.ZERO
var dig_time:=0.
var glass
var prize

func _build_picnic():
	var p=Paint.new()
	# A checked blanket with scalloped edges, a wicker hamper and three plates.
	p.box(Y*.027,Vector3(3.31,.05,2.78),CREAM,.023)
	for x in 9:
		for z in 7:
			var tint=[RED,Color("ffb293"),CREAM][x%2+z%2]
			p.box(Vector3((x-4)*.35,.054,(z-3)*.37),Vector3(.35,.021,.37),tint)
		for s in [-1,1]:
			p.ball(Vector3((x-4)*.35,.038,s*1.385),Vector3(.36,.06,.226),CREAM if x%2 else RED,Vector3.ZERO,8)
	var basket=Vector3(-.97,.083,-.7)
	p.rod(basket,basket+Y*.61,.43,WOOD,.56)
	for j in 4:
		p.ring(basket+Y*(j*.143+.13),.46+.03*j,.044,Color("e29e4d"))
	p.ring(basket+Y*.54,.46,.049,WOOD,X*PI/2)
	for i in 3:
		var at=Vector3((i-1)*.84,.078,.69)
		p.rod(at,at+Y*.052,.354,SEA,.389,18)
		p.ring(at+Y*.063,.373,.032,CREAM)
		p.rod(at+Y*.04,at+Y*.057,.294,CREAM)
	var blanket=p.finish(self,"Picnic")
	blanket.position=PICNIC
	g.toys.label3(blanket,"Picnic",basket+Y*1.73,.0039).visibility_range_begin=2.85
	var fruit=Paint.new()
	fruit.rod(-Y*.36,Y*.088,.055,RED,.345,16)
	fruit.ball(Y*.106,Vector3(.69,.47,.69),RED)
	for j in 6:
		var a=TAU*j/6
		var v=Vector3(sin(a),0,cos(a))
		fruit.ball(v*.161+Y*.304,Vector3(.143,.095,.39),Color("5cb638"),Y*a)
		fruit.ball(v*.344+Y*.093,Vector3(.052,.095,.052),GOLD,Vector3.ZERO,8)
		fruit.ball(v*.169-Y*.167,Vector3(.052,.088,.052),GOLD,Vector3.ZERO,8)
	picnic_things.append(fruit.finish(self,"Strawberry"))
	var jug=Paint.new()
	jug.ring(X*.27-Y*.012,.223,.049,SEA,X*PI/2)
	jug.rod(-Y*.398,Y*.33,.326,GOLD,.233,16)
	jug.ring(Y*.326,.232,.044,CREAM)
	jug.ring(-Y*.36,.316,.041,SEA)
	jug.rod(Y*.25-X*.061,Y*.63-X*.143,.036,RED)
	jug.rod(Y*.045+Z*.247,Y*.045+Z*.31,.145,CREAM)
	jug.rod(Y*.045+Z*.305,Y*.045+Z*.316,.104,GOLD)
	picnic_things.append(jug.finish(self,"Lemonade"))
	var snack=Paint.new()
	for i in 5:
		var food=[Color("df7d33"),Color("6acd47"),RED,GOLD,Color("ebab57")][i]
		var thick=.2 if i in [0,4] else .113
		snack.box(Y*(i-2)*.138,Vector3(.816,thick,.687),food,thick*.48,Y*(.27 if i%2 else .08))
	for i in 5:
		snack.ball(Vector3((i%3-1)*.19,.37,(i/3-.5)*.234),Vector3(.079,.034,.041),CREAM,Vector3.ZERO,8)
	picnic_things.append(snack.finish(self,"Sandwich"))
	dishes=Node3D.new()
	add_child(dishes)
	dishes.position=PICNIC
	for i in picnic_things.size():
		var item=picnic_things[i].duplicate()
		dishes.add_child(item)
		item.position=Vector3((i-1)*.84,.38,.69)
		item.scale=Vector3.ONE*.64
	guest=g.toys.duck(PICNIC+Vector3(.36,.1,-.59))
	guest.reparent(dishes)
	guest.scale=Vector3.ONE*1.18
	for i in 3:
		var hat=Paint.new()
		hat.rod(Y*.94,Y*1.097,.276,HATS[i],.296,18)
		hat.ring(Y*.959,.283,.036,GOLD)
		if i==0:
			for j in 3: hat.ball(Vector3((j-1)*.19,1.17,.14),Vector3(.366,.34,.36),CREAM)
		elif i==1:
			for j in 6:
				var at=Vector3(sin(TAU*j/6),0.,cos(TAU*j/6))*.23
				hat.rod(at+Y*1.045,at+Y*1.32,.118,GOLD,.011)
				hat.ball(at+Y*1.30,Vector3.ONE*.065,PINK)
		else:
			hat.ball(Y*1.12,Vector3(.716,.288,.71),CREAM)
			hat.ball(Y*.97+Z*.34,Vector3(.46,.064,.231),NAVY)
			hat.rod(Y*1.105+Z*.30,Y*1.105+Z*.384,.096,GOLD)
		var topper=hat.finish(guest,"PicnicHat")
		topper.position=Z*.157
		hats.append(topper)

func _sync_picnic():
	var n=data.picnic
	for i in picnic_things.size():
		picnic_things[i].visible=i==n
		if i==n: picnic_things[i].position=_next_stop("picnic")[1]+Y*.78
	dishes.visible=n<0 and data.picnic_done>0
	for i in hats.size(): hats[i].visible=i==data.guest
	if is_instance_valid(crumbs): crumbs.queue_free()
	if n<0: return
	# A breadcrumb trail bends through the main path to bypass the cottage,
	# playground and construction plot. Each stage starts at the previous find.
	var start=PICNIC if n==0 else STOPS.picnic[data.picnic_spots[n-1]]
	var finish=_next_stop("picnic")[1]
	var bends=[start]
	if n==0:
		bends.append(Vector3(-18.1,0,13.65 if finish.z<13 else 18.9))
	else:
		bends.append(Vector3(maxf(start.x,-17.72),0,13.65))
		bends.append(Vector3(maxf(finish.x,-17.72),0,13.65))
	bends.append(finish)
	var path=Paint.new()
	for j in bends.size()-1:
		var a=bends[j]
		var b=bends[j+1]
		var direction=a.direction_to(b)
		var tangent=Y.cross(direction)
		var count=roundi(a.distance_to(b)/1.13)
		for i in count:
			var at=a.lerp(b,(float(i)+.5)/count)
			path.ball(at+Y*.053,Vector3(.195,.122,.191),GOLD,Vector3.ZERO,8)
			path.ball(at+Y*.046+tangent*.112-direction*.188,Vector3(.103,.092,.123),RED,Vector3.ZERO,8)
			path.ball(at+Y*.046-tangent*.112-direction*.188,Vector3(.103,.092,.123),RED,Vector3.ZERO,8)
	crumbs=path.finish(self,"PicnicCrumbs",.17)

func _preview(i,x,y):
	var icon=preload("res://furniture_icon.gd").new(["shell_frame","shell_crown"][i])
	u.base.add_child(icon)
	icon.scale=Vector2.ONE*2.1
	icon.position=Vector2(x-71,y-71)

func _shell(tint):
	var p=Paint.new()
	for j in range(-3,4):
		var a=j*.327
		var v=Vector3(sin(a),cos(a),0.)
		p.ball(v*.322-Y*.177,Vector3(.196,.701,.182),tint if j%2==0 else tint.lightened(.48),-Z*a,10)
	p.ball(-Y*.134,Vector3(.266,.251,.27),CREAM)
	return p.finish(self,"Scallop",.072)

func _build_beach():
	var p=Paint.new()
	for i in [-1,1]:
		p.box(X*i*.789+Y*.416,Vector3(.183,.832,.723),WOOD,.042)
	p.box(Y*.84,Vector3(2.23,.163,1.),SEA,.06)
	p.box(Y*.948,Vector3(2.32,.104,.893),Color("ffcb67"),.045)
	var pot=Y*1.04+X*.697
	p.rod(pot,pot+Y*.35,.158,RED,.243)
	p.ring(pot+Y*.35,.245,.039,CREAM)
	for j in [-1,0,1]:
		var end=pot+Y*.729+X*j*.212
		p.rod(pot+Y*.18,end,.032,WOOD)
		p.ball(end+Y*.025,Vector3(.108,.211,.118),[PINK,SEA,BLUE][j+1],Z*-j*.2)
	var bench=p.finish(self,"Seashells")
	bench.position=BEACH+X*1.27
	bench.rotation.y=-PI/2
	g.toys.solid(bench.position+Y*.44,Vector3(.79,.88,2.01))
	g.toys.label3(bench,"Beachcomber",Y*2.31,.00364).visibility_range_begin=2.85
	var sign_shell=_shell(PINK)
	sign_shell.reparent(bench)
	sign_shell.position=Vector3(-.66,1.26,0.)
	sign_shell.scale=Vector3.ONE*.766
	sign_shell.rotation=Vector3(-.16,0.,.14)
	sea_things.append(_shell(BLUE))
	var sand=Paint.new()
	sand.ball(Vector3.ZERO,Vector3(1.47,.584,1.22),Color("f6bd58"))
	for j in 7:
		var a=TAU*j/7
		var v=Vector3(sin(a),0.,cos(a))
		sand.ball(v*.58+Y*.048,Vector3(.275,.205,.293),GOLD if j%2==0 else CREAM,Vector3.ZERO,8)
	var spade=Vector3(.28,.62,.18)
	sand.rod(spade-X*.205-Y*.48,spade+X*.044+Y*.131,.046,WOOD)
	sand.ring(spade+Y*.207+X*.075,.118,.042,RED,X*PI/2)
	sand.box(spade-Y*.411-X*.16,Vector3(.29,.348,.125),RED,.061,-Z*.37)
	sea_things.append(sand.finish(self,"SparklingSand"))
	sea_things.append(_shell(PINK))
	var spark=Paint.new()
	for j in 5:
		var at=Vector3(sin(TAU*j/5)*.41,.234*(j%2),cos(TAU*j/5)*.41)
		spark.ball(at,Vector3(.043,.281,.051),CREAM,Vector3.ZERO,8)
		spark.ball(at,Vector3(.173,.073,.142),GOLD,Vector3.ZERO,8)
	sparks=spark.finish(self,"Shine",1.4)
	var gem=Paint.new()
	gem.rod(-Y*.339,Vector3.ZERO,.023,SEA,.313,7)
	gem.rod(Vector3.ZERO,Y*.23,.313,BLUE,.136,7)
	glass=gem.finish(self,"SeaGlass",.17)
	glass.visible=false
	prize=Node3D.new()
	bench.add_child(prize)
	prize.position=Y*1.02

func _sync_beach():
	var n=data.beach
	for i in sea_things.size():
		sea_things[i].visible=i==n
		if i==n:
			sea_things[i].position=_next_stop("beach")[1] if i==1 else _next_stop("beach")[1]+Y*.75
	sparks.visible=n in [0,1,2]
	if sparks.visible: sparks.position=sea_things[n].position+Y*.667
	prize.visible=n<0 and data.beach_done>0
	if prize.visible:
		for child in prize.get_children(): child.queue_free()
		var gift=preload("res://furniture.gd").make(prize,data.design)
		gift.scale=Vector3.ONE*(.42 if data.design=="shell_frame" else .71)
		gift.position=Y*(.31 if data.design=="shell_frame" else .0)

func _hover(thing):
	var distance=g.gap(thing.position,g.player.position)
	return 1.05+smoothstep(3.75,1.24,distance)*.72

func _animate_trails():
	if g.mode!="play": return
	var n=data.picnic
	if n in [0,1,2]:
		var piece=picnic_things[n]
		piece.position.y=_hover(piece)+sin(age*3.25)*.104
		piece.rotation=Vector3(.13*sin(age*1.9),age*1.44,.25*cos(age*2.6))
	if is_instance_valid(crumbs): crumbs.visible=(g.route=="picnic")
	if dishes.visible:
		guest.position.y=.105+absf(sin(age*5.))*(.48 if party_time>0 else .08)
		guest.rotation.y=(party_time*3.8 if party_time>0 else 0.)+sin(age*1.89)*.34
		guest.rotation.z=sin(age*5.)*.19
	n=data.beach
	if n in [0,1,2]:
		sparks.rotation.y=age*1.68
		sparks.position.y=(1.21 if n==1 else 1.84)+sin(age*4.)*.102
		if n!=1:
			sea_things[n].position.y=_hover(sea_things[n])+sin(age*3.17)*.09
			sea_things[n].rotation.y=age*1.35
	glass.visible=dig_time>0
	if glass.visible:
		var t=1.-dig_time/1.35
		glass.position=dig_spot+Y*(.21+1.93*sin(t*PI))
		glass.scale=Vector3.ONE*clampf((1.-t)*3.,.06,1.)
		glass.rotation.y=t*TAU

# Foliage, umbrella tops and the fruit counter extend beyond their floor
# colliders. Only the follow camera sees these caps, never the player or pet.
func _camera_caps():
	var guard=StaticBody3D.new()
	guard.name="Canopies"
	guard.collision_layer=128
	guard.collision_mask=0
	add_child(guard)
	var stall=BoxShape3D.new()
	stall.size=Vector3(4.63,2.57,1.80)
	_cap(guard,stall,g.toys.MARKET+Y*2.28)
	for post in g.harbor.terrain.get_children():
		if not post is CollisionShape3D or not post.shape is CylinderShape3D: continue
		var s=post.shape
		var p=Vector3(post.position.x,0,post.position.z)
		var shape=CylinderShape3D.new()
		var low=2.08
		var high=2.71
		if is_equal_approx(s.radius,.09): # Parasol
			shape.radius=1.52
		elif is_equal_approx(s.radius,.25): # Palm
			var factor=s.height/2.6
			p.x+=.62*factor
			shape.radius=2.24
			low=maxf(1.97,3.25*factor-.41)
			high=3.25*factor+1.2
		elif is_equal_approx(s.radius/float(s.height),.43/3.7): # Fruit tree
			var factor=s.height/3.7
			p.x-=.22*factor
			shape.radius=3.19*factor
			low=maxf(1.94,2.39*factor)
			high=5.68*factor
		else: continue
		shape.height=high-low
		_cap(guard,shape,p+Y*(low+high)*.5)

func _cap(guard,shape,where):
	var cap=CollisionShape3D.new()
	cap.position=where
	cap.shape=shape
	guard.add_child(cap)
