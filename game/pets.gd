extends Node3D
## Harbor pets share one non-blocking companion, three adoption portraits and a trail.
const Paint = preload("res://props.gd").Paint
const CORNER = Vector3(-6,0,15.5)
const HOME = Vector3(-12,.08,7.65)
const Model=preload("res://pet_model.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const KINDS = ["puppy","kitten","bunny"]
const NAMES = ["Sunny","Coco","Biscuit","Poppy","Mochi","Pipkin"]
const SPOTS = [
	Vector3(-20.8,0,13.2),Vector3(17.3,0,15.8),Vector3(7.3,0,2.1),
	Vector3(-17.7,0,1.5),Vector3(-8.1,0,21.6),Vector3(15.3,0,23.9)]
const LANDMARKS = ["west beach", "duck pond", "playground", "cottage garden", "build yard", "market"]
const CREAM=Color("fff9e9")
const GOLD=Color("ffcc4e")
const SEA=Color("117568")
const MINT=Color("beefd9")
const NAVY=Color("143856")
const PINK=Color("fc7596")
var g
var u
var d:Dictionary
var selected:="puppy"
var chosen:=-1
var speech:=""
var corner_sign:Label3D
var companions:={}
var friend:Node3D
var elapsed:=0.
var react:=""
var reaction:=0.
var ready_to_dig:=false
var trail:=false
var blocked:=0.
var discover:=0.
var toy:MeshInstance3D
var biscuit:MeshInstance3D
var hearts:MeshInstance3D
var sand:MeshInstance3D
var perked:MeshInstance3D
var surprise:MeshInstance3D
var steps=[]
var puff:=0.
var quote=["Woof!","Mew!","Boing!"]
var check_timer:=0.
var follower_goal:=HOME

func setup(game):
	g=game
	u=game.ui
	d=g.d.pets
	d.merge({"kind":"","name":"","follow":true,"spot":randi_range(0,SPOTS.size()-1),"digs":0,"rest":[]})
	if d.kind not in KINDS: d.kind=""
	if d.spot is not int or d.spot<0 or d.spot>=SPOTS.size(): d.spot=0
	if d.follow is not bool: d.follow=true
	if d.name is not String or d.name not in NAMES: d.name=NAMES[0] if d.kind else ""
	if d.digs is not int or d.digs<0: d.digs=0
	if d.rest is not Array or d.rest.size()!=2 or not str(d.rest[0]).is_valid_float() or not str(d.rest[1]).is_valid_float(): d.rest=[]
	if d.kind: selected=d.kind
	for i in 3:
		var pet=animal(KINDS[i])
		pet.position=CORNER+Vector3((i-1)*2.,.06,0)
		companions[KINDS[i]]=pet
	if d.kind: spawn()
	build_corner()

func spawn():
	friend=animal(d.kind)
	friend.position=HOME if d.follow or d.rest.size()!=2 else Vector3(d.rest[0],0,d.rest[1])
	if not d.follow and d.get("asleep",false):
		friend.position=g.home.bed_pos()
	friend.visible=false

func target(key:String)->Array:
	if key=="hunt" and d.kind:
		if ready_to_dig: return ["Dig with "+d.name,SPOTS[d.spot]]
		if trail: return ["Follow "+d.name+"!",friend.position]
		return ["Sniff by the "+LANDMARKS[d.spot],SPOTS[d.spot].move_toward(Vector3(0,0,13),2.7)]
	return ["Meet the pets",CORNER]

func near(p:Vector3)->Array:
	if not g.on_bridge() and d.follow and ready_to_dig and g.gap(p,SPOTS[d.spot])<2.1:
		return ["pets_dig","Dig with "+d.name,g.interaction_distance(SPOTS[d.spot]),SPOTS[d.spot]]
	var dist=g.gap(p,CORNER)
	if dist<2.55: return ["pets_meet","Meet the pets",g.interaction_distance(CORNER),CORNER]
	return []

func call_bed(pos:Vector3):
	if not d.kind: return
	friend.position=pos
	set_follow(false,true)

func set_follow(on:bool,asleep:=false):
	trail=false
	ready_to_dig=false
	d.asleep=asleep
	d.follow=on
	check_timer=0.
	if not on and g.route=="hunt": g.route="free"
	d.rest=[] if on else [friend.position.x,friend.position.z]
	g.save()

func action(id:String):
	var mode=g.mode
	if id=="pets_meet" and mode=="play" and g.gap(g.player.position,CORNER)<2.55:
		panel("meet","Choose a friend to play with.")
	elif id=="pets_open" and mode=="play":
		if not d.kind: g.guide("pets")
		elif g.on_bridge(): g.announce(d.name+" waits safely on shore.")
		else:
			selected=d.kind
			panel("friend","Want to play with "+d.name+"?")
	elif id=="pets_dig" and mode=="play" and d.follow and ready_to_dig and g.gap(g.player.position,SPOTS[d.spot])<2.1:
		dig()
	elif not mode.begins_with("pets_"): return
	elif id=="pets_exit": g.show_mode("play")
	elif id=="pets_hear": g.say(speech,true)
	elif id=="pets_back": panel("meet","Choose a friend to play with.")
	elif id.begins_with("pets_pick_") and mode=="pets_meet":
		var kind=id.trim_prefix("pets_pick_")
		if kind not in KINDS: return
		selected=kind
		panel("visit","Hello, little "+kind+"! Let's play.")
	elif id=="pets_adopt" and mode=="pets_visit" and not d.kind:
		if g.d.coins<g.Economy.ADOPT:
			panel("short","Help Pip deliver mail to earn coins.")
		else:
			chosen=-1
			panel("name","Choose a name. Tap Hear to listen.")
	elif id=="pets_mail" and mode=="pets_short": g.guide("mail")
	elif id.begins_with("pets_name_") and mode=="pets_name":
		chosen=clampi(int(id.trim_prefix("pets_name_")),0,NAMES.size()-1)
		speech=NAMES[chosen]
		g.ui.render(g)
	elif id=="pets_confirm" and mode=="pets_name" and chosen>=0 and not d.kind:
		if not g.pay(g.Economy.ADOPT):
			panel("short","Help Pip deliver mail to earn coins.")
			return
		d.kind=selected
		d.name=NAMES[chosen]
		d.follow=true
		spawn()
		friend.position=g.player.position+Vector3.BACK
		g.home.grant("bed")
		g.home.grant("toy")
		g.route="home"
		g.show_mode("play")
		g.save()
		g.sound.chime()
		g.announce("Come home, "+d.name+"! A bed and toy are yours.",4)
	elif id in ["pets_pet","pets_treat","pets_toss"] and mode in ["pets_visit","pets_friend"]:
		play_with(id.trim_prefix("pets_"))
	elif mode=="pets_friend" and d.kind:
		match id:
			"pets_follow","pets_stay":
				set_follow(id=="pets_follow")
				g.show_mode("play")
				g.announce(d.name+(" is following you!" if d.follow else " is staying here."))
			"pets_home":
				call_bed(g.home.bed_pos())
				g.guide("home")
			"pets_hunt":
				set_follow(true)
				g.guide("hunt")

func panel(name_:String,line:String):
	react=""
	reaction=0.
	speech=line
	g.show_mode("pets_"+name_)

func pointer(event):
	if event.button_index!=MOUSE_BUTTON_LEFT or not event.pressed: return
	if g.mode=="pets_meet":
		for k in KINDS:
			var center=g.player.cam.unproject_position(companions[k].position+Y*.675)
			if absf(event.position.x-center.x)<146 and absf(event.position.y-center.y)<166:
				action("pets_pick_"+k)
				break
	elif g.mode in ["pets_visit","pets_friend"] and Rect2(120,148,435,471).has_point(event.position):
		action("pets_pet")

func key(code):
	if g.mode=="pets_meet" and code in [KEY_1,KEY_2,KEY_3]: action("pets_pick_"+KINDS[code-KEY_1])
	elif g.mode=="pets_name" and code>=KEY_1 and code<=KEY_6: action("pets_name_"+str(code-KEY_1))
	match code:
		KEY_ESCAPE: action("pets_exit")
		KEY_H: action("pets_hear")

func button(label:String,x:int,y:int,w:int,cmd:String,col=MINT,size:=22):
	return u.btn(label,x,y,w,57,"pets_"+cmd,col,size)

func draw():
	g.player.model.visible=false
	var mode=g.mode
	button("Explore",30,30,150,"exit",CREAM)
	button("Hear",1112,30,138,"hear",CREAM)
	if mode=="pets_meet":
		g.player.look(CORNER+Vector3(0,1.59,4.05),CORNER+Vector3(0,.61,0))
		u.card(355,30,570,100,CREAM)
		u.txt("Pet corner",355,35,570,51,37,NAVY,true,true)
		u.txt(speech,355,86,570,33,22,SEA)
		for i in 3:
			button(KINDS[i].capitalize(),501+(i-1)*319,523,278,"pick_"+KINDS[i],GOLD,26)
		return
	var animal_pos=companions[selected].position
	g.player.look(animal_pos+Vector3(.35,1.07,2.37),animal_pos+Vector3(1.,.73,0))
	u.card(673,110,563,566,CREAM,27)
	u.txt(d.name if mode=="pets_friend" else selected.capitalize(),685,125,539,67,38,NAVY,true,true)
	u.txt(speech,682,188,546,61,20,SEA)
	if mode in ["pets_visit","pets_friend"]:
		button("Pet",701,264,155,"pet")
		button("Treat",873,264,155,"treat")
		button("Toss toy",1045,264,160,"toss")
	if mode=="pets_friend":
		button("Stay here" if d.follow else "Follow me",701,355,246,"stay" if d.follow else "follow")
		button("Go home",963,355,242,"home")
		button("Sniff out treasure",701,443,504,"hunt",GOLD,25)
		button("Done",701,584,504,"exit")
	elif mode=="pets_visit":
		if not d.kind:
			u.txt("You have %d coins"%g.d.coins,701,350,504,42,23,NAVY)
			button("Adopt for %d coins"%g.Economy.ADOPT,701,405,504,"adopt",GOLD,25)
			u.txt("Includes a bed and a toy",701,474,504,47,21,SEA)
		else: u.txt("Your friend at home is "+d.name+".",697,368,518,78,24,NAVY)
		button("Meet another friend",701,584,504,"back")
	elif mode=="pets_name":
		for i in NAMES.size(): button(NAMES[i],701+(i%2)*262,263+(i/2)*80,242,"name_"+str(i),GOLD if chosen==i else MINT)
		if chosen>=0: button("Adopt "+NAMES[chosen]+" for %d coins"%g.Economy.ADOPT,701,510,504,"confirm",GOLD,24)
		button("Cancel",701,587,504,"back")
	elif mode=="pets_short":
		u.txt("You have %d coins\nAdoption costs %d coins"%[g.d.coins,g.Economy.ADOPT],695,287,519,126,26,NAVY)
		button("Find Pip’s mail",701,463,504,"mail",GOLD,24)
		button("Cancel",701,587,504,"back")


func play_with(action_:String):
	g.player.model.react("happy" if action_=="pet" else "curious",1.45)
	react=action_
	reaction=2.
	var i=KINDS.find(selected)
	speech=quote[i]+" "+{"pet":["Tail wags!","Listen to that purr!","A happy hop!"],"treat":["Crunch, crunch!","Tiny nibbles!","Carrot time!"],"toss":["Fetch!","Pounce!","Catch!"]}[react][i]
	g.ui.render(g)
	g.sound.play([72,81,89][i],.15,true)
	if action_=="pet" and g.elapsed>=g.chatter.get("pet",0.):
		g.chatter.pet=g.elapsed+65.
		g.gesture_for(g.explorer_name())

func animal(kind):
	var pet=Model.new()
	add_child(pet)
	pet.make(kind)
	return pet

# The models in the corner are the pictures on the selection screen.
# For one-on-one play, move the toy on a short arc to meet the moving pet.
func play_animation(delta):
	corner_sign.visible=not g.mode.begins_with("pets_")
	var close_up=g.mode.begins_with("pets_") and g.mode!="pets_meet"
	toy.visible=false
	biscuit.visible=false
	hearts.visible=false
	for i in 3:
		var kind=KINDS[i]
		var body=companions[kind]
		body.visible=(selected==kind if close_up else (kind!=d.kind or g.mode=="pets_meet"))
		if not body.visible: continue
		var origin=CORNER+Vector3((i-1)*2.,.06,0)
		var t=clampf(1.-reaction/2.,0.,1.) if close_up else 0.
		var now=react if close_up and reaction>0. else ""
		body.position=origin
		body.rotation.y=-.09*(i-1)
		var moving=false
		if now=="toss":
			var chase=smoothstep(.20,.48,t)-smoothstep(.57,.87,t)
			var turn=smoothstep(.18,.43,t)-smoothstep(.49,.73,t)
			body.rotation.y=turn*.95-.18*sin(t*TAU)
			body.position+=Vector3(.24*chase,0.,.08*chase)
			moving=chase>.05 and chase<.98
			toy.visible=t<.96
			toy.rotation.z=t*9.
		elif now=="treat":
			biscuit.visible=t<.55
			biscuit.rotation.z=t*4.
			biscuit.scale=Vector3.ONE*maxf(.01,1.-smoothstep(.42,.55,t))
		if now and (now=="pet" or t>.46):
			hearts.visible=true
			var heart_t=t if now=="pet" else (t-.46)/.54
			hearts.position=origin+Vector3(.07*sin(t*TAU),.77+heart_t*.58,.15)
			hearts.scale=Vector3.ONE*maxf(.005,sin(heart_t*PI))
		body.animate(elapsed+i*1.27,delta,moving,now,t)
		# Catch and release follow the animated muzzle, including the turn.
		if now=="toss" or now=="treat":
			var muzzle=to_local(body.head.to_global(Vector3(0,-.138,.424)))
			if now=="toss":
				var flight=minf(t*2.,1.)
				var at=(origin+Vector3(-.39,.23,.86)).lerp(muzzle,flight)+Y*sin(flight*PI)*.79
				toy.position=at.lerp(origin+Vector3(0,.089,.74),smoothstep(.81,.95,t))
			else:
				biscuit.position=(origin+Vector3(.34,.22,1.)).lerp(muzzle,smoothstep(.0,.43,t))

func tick(delta):
	elapsed+=delta
	reaction=maxf(0.,reaction-delta)
	play_animation(delta)
	if not d.kind: return
	var player=g.player
	var p=player.position
	# A companion never walks on an unsolved or active bridge, even during
	# replays. No collision or input surface can submit a path on its behalf.
	var bridge=g.on_bridge() or (p.z< -2.6 and p.z> -17.2 and absf(p.x)<3.85)
	var visible_now=g.mode=="play" and not bridge and player.ride<0.
	friend.visible=visible_now
	perked.visible=false
	sand.visible=false
	for print_ in steps: print_.visible=false
	puff=maxf(0.,puff-delta)
	surprise.visible=visible_now and puff>0
	if surprise.visible:
		surprise.position.y=.38+sin((1.-puff/2.)*PI)*2.37
		surprise.rotation.y=elapsed*3.1
	if not visible_now: return
	if not d.follow:
		friend.animate(elapsed,delta,false)
		return
	var point=SPOTS[d.spot]
	var dist=g.gap(p,point)
	if not trail and dist<4.65 and absf(p.y)<.58:
		trail=true
		check_timer=0.
		discover=0.
		g.sound.play(83,.27)
		if g.notice_time<=0: g.announce(d.name+" caught a scent! Follow the paws.",3.2)
	elif trail and dist>6.8:
		trail=false
		ready_to_dig=false
		check_timer=0.
	if trail: discover+=delta
	var start=friend.position
	var searching=trail and discover>.47
	var movement_goal=point+Vector3(.62,0.,-.21) if searching else follow_position(p,delta)
	var distance_before=g.gap(start,movement_goal)
	if distance_before>7.4 or blocked>.68:
		friend.position=movement_goal
		blocked=0.
	elif distance_before>.065:
		var speed=5.9 if searching else clampf(distance_before*3.8,2.,8.1)
		var dest=start.move_toward(movement_goal,delta*speed)
		# A body can be blocked by a wall or a stack of blocks. Catch up to
		# a checked landing instead of pushing the player through it.
		if path_clear(start,dest+(movement_goal-start).normalized()*.25):
			friend.position=dest
			blocked=0.
		else: blocked+=delta
	else: blocked=0.
	var moving=g.gap(friend.position,start)>.003
	var face=movement_goal if distance_before>.17 else (point if searching else p)
	var v=face-friend.position
	if v.length_squared()>.001:
		friend.rotation.y=lerp_angle(friend.rotation.y,atan2(v.x,v.z),1.-exp(-delta*10.))
	ready_to_dig=searching and g.gap(friend.position,point)<1.04
	if trail:
		perked.visible=true
		perked.position=friend.position+Y*(1.68+.055*sin(elapsed*6.))
		perked.rotation.y=g.player.yaw
		perked.scale=Vector3.ONE*(1.+.10*cos(elapsed*8.))
		var delta_p=point-p
		var angle=atan2(delta_p.x,delta_p.z)
		for i in steps.size():
			if i*.59+.48>dist or discover<.24+i*.06: break
			var print_=steps[i]
			print_.position=point.move_toward(p,.57*i+.25)
			print_.position.y=.039
			print_.rotation.y=angle+PI
			print_.position+=X.rotated(Y,angle)*(.127 if i%2 else -.127)
			print_.visible=true
		if ready_to_dig:
			sand.position=point
			sand.visible=true
			sand.rotation.y=sin(elapsed*4.)*.09
	var motion="sniff" if ready_to_dig else ("pet" if trail and not searching else "")
	friend.animate(elapsed,delta,moving,motion,fposmod(discover,.88)/.88 if searching else clampf(discover/.47,0.,1.))

func ray(a:Vector3,b:Vector3)->Dictionary:
	var q=PhysicsRayQueryParameters3D.create(a,b,1,[g.player.get_rid()])
	q.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(q)

func path_clear(a:Vector3,b:Vector3)->bool:
	return ray(a+Y*.31,b+Y*.31).is_empty()

func follow_position(p:Vector3,delta:float)->Vector3:
	check_timer-=delta
	if check_timer<=0.:
		check_timer=.13
		var yaw=g.player.model.rotation.y
		var base=Vector3(p.x,.025,p.z)
		var doorway=absf(p.x+12)<1.87 and p.z>10. and p.z<12.5
		# Sample beside, behind and on either flank for a dry, unobstructed
		# perch. The last option is the player's own safe floor.
		for shift in [Vector3(1.,0,.71),Vector3(-1.,0,.71),Z*1.14,X*.82,-X*.82,Vector3.ZERO]:
			var candidate=base+shift.rotated(Y,yaw)
			if doorway and absf(candidate.x+12.)<1.87 and absf(candidate.z-11.3)<.62: continue
			if not path_clear(base,candidate): continue
			var ground=ray(candidate+Y*.78,candidate-Y*.39)
			if ground and ground.position.y<.25 and ground.normal.y>.62:
				follower_goal=ground.position+Y*.025
				break
	return follower_goal

func dig():
	ready_to_dig=false
	trail=false
	puff=2.
	surprise.position=SPOTS[d.spot]+X.rotated(Y,g.player.yaw)*.91
	d.digs+=1
	d.spot=(d.spot+randi_range(1,SPOTS.size()-1))%SPOTS.size()
	g.home.grant("treasure")
	if g.route in ["hunt","pets","free","home"]: g.route="home"
	g.save()
	g.sound.chime()
	g.announce("A treasure for your room! Well done, "+d.name+"!",3.8)

func paw(p,point:Vector3,angle:float,scale_:float,color:Color):
	var rotation=Y*angle
	p.ball(point,Vector3(.23,.024,.18)*scale_,color,rotation)
	for i in 4:
		var a=(i-1.5)*.598
		p.ball(point+Vector3(sin(a),0,-cos(a)).rotated(Y,angle)*.155*scale_,Vector3(.073,.022,.091)*scale_,color,rotation+Y*a,8)

func build_corner():
	var p=Paint.new()
	var teal=Color("1a827f")
	var accent=Color("ffc65c")
	for i in 3:
		var pt=CORNER+X*(i-1)*2.
		var color=[Color("ff9c46"),Color("fd75a3"),Color("a485ea")][i]
		p.rod(pt,pt+Y*.068,.736,color,.747,28)
		p.ring(pt+Y*.09,.725,.069,color,Vector3.ZERO,24)
		p.ring(pt+Y*.099,.657,.018,CREAM,Vector3.ZERO,24)
		for j in 11:
			var a=j*TAU/11
			p.ball(pt+Vector3(cos(a)*.563,.07,sin(a)*.563),Vector3(.066,.015,.066),CREAM,Vector3.ZERO,6)
	# A low, open fence and pennants frame the 3D selection portraits.
	var fence=CORNER-Z*.89
	for i in [-1,1]:
		var post=fence+X*i*2.83
		p.rod(post,post+Y*1.82,.066,teal,.066,10)
		p.ball(post+Y*1.84,Vector3.ONE*.223,accent)
	for i in 18:
		var pt=fence+X*(i-8.5)*.316
		p.box(pt+Y*.291,Vector3(.266,.658,.063),MINT if i%2 else CREAM,.03)
		p.ball(pt+Y*.609,Vector3(.257,.231,.065),MINT if i%2 else CREAM)
	p.box(fence+Y*.177+Z*.05,Vector3(5.78,.17,.074),teal,.032)
	for j in 12:
		var tip=fence+Vector3(j*.47-2.82,1.833-.117*sin(j*PI/12.),0.)
		var end=fence+Vector3(j*.47-2.35,1.833-.117*sin((j+1)*PI/12.),0.)
		p.rod(tip,end,.012,teal)
		if j in [0,1,2,3,8,9,10,11]:
			var key=[accent,PINK,Color("42cccb"),Color("a889ed")][j%4]
			var l=tip.lerp(end,.09)
			var r=tip.lerp(end,.91)
			var bottom=l.lerp(r,.5)-Y*.31
			p.panel(l,r,bottom, bottom-X*.016,key)
			p.panel(r,l,bottom-X*.016,bottom,key)
	# Installed stage is decoration only. It never blocks the footpath.
	for i in 11:
		var t=float(i)/10.
		var pt=Vector3(-.86-4.98*t,.035,14.43+1.92*sin(t*1.6))
		pt.z+=.116 if i%2 else -.116
		paw(p,pt,1.35,1.16,Color("623f59"))
	p.finish(self,"PawPrintLane")
	corner_sign=g.toys.label3(self,"PET CORNER",fence+Y*1.387,.0041)
	corner_sign.modulate=Color("fff7cf")
	corner_sign.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	var f=Paint.new()
	f.ball(Vector3.ZERO,.226*Vector3.ONE,Color("35bada"))
	f.ring(Vector3.ZERO,.108,.014,accent)
	f.ring(Vector3.ZERO,.108,.01,CREAM,X*.8)
	toy=f.finish(self,"FetchBall")
	var c=Paint.new()
	c.rod(-Z*.035,Z*.035,.111,Color("e2a053"),.111,18)
	for v in [Vector3(.013,.072,.04),Vector3(-.05,0,.04),Vector3(.059,-.04,.04)]:
		c.ball(v,.041*Vector3.ONE,Color("975330"))
	biscuit=c.finish(self,"FreeBiscuit")
	var h=Paint.new()
	for i in [-1,1]:
		for j in [-1,1]:
			h.ball(Vector3(.59*i+.047*j,.083*i,0),Vector3(.161,.266,.086),Color("ff5678"),Z*(-.59*j))
	hearts=h.finish(self,"Hearts",.24)
	var mound=Paint.new()
	mound.ball(Vector3.ZERO,Vector3(.98,.218,.9),Color("f7b651"))
	mound.ring(Y*.06,.518,.032,CREAM)
	for j in 6:
		var center=Vector3(.34*cos(j),.235+.15*sin(j*2),.34*sin(j))
		mound.ball(center,Vector3(.06,.238,.06),GOLD)
		mound.ball(center,Vector3(.147,.056,.056),GOLD)
	sand=mound.finish(self,"SparklingDig",.27)
	var sign_=Paint.new()
	sign_.ball(Vector3.ZERO,Vector3(.424,.433,.411),GOLD)
	for i in [-1,1]:
		sign_.rod(Vector3(0,-.031,.19*i),Vector3(0,.127,.19*i),.03,NAVY,.041,8)
		sign_.ball(Vector3(0,-.112,.18*i),Vector3.ONE*.073,NAVY)
	perked=sign_.finish(self,"FoundIt")
	var chest=Paint.new()
	chest.box(Vector3.ZERO,Vector3(.46,.36,.33),Color("d57448"),.057)
	for i in [-1,1]:
		chest.box(X*.144*i,Vector3(.055,.386,.36),accent,.016)
	chest.box(Z*.189,Vector3(.124,.109,.043),GOLD,.02)
	chest.ball(Vector3(0,0,.218),Vector3.ONE*.061,PINK)
	surprise=chest.finish(self,"KeepsakeChest",.22)
	for item in [hearts,toy,biscuit,sand,perked,surprise]: item.visible=false
	for i in 8:
		var print_=Paint.new()
		paw(print_,Vector3.ZERO,0.,1.18,Color("ffdc68"))
		var mark=print_.finish(self,"Trail",.32)
		mark.visible=false
		steps.append(mark)