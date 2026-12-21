extends Node3D
## Room ownership never changes when an item moves, rotates, or goes back into storage.
const Economy=preload("res://economy.gd")
const Paint=preload("res://props.gd").Paint
const GIFTS=["bed","toy","treasure","shell_frame","shell_crown"]
const SHOP=Vector3(0,0,23)
const DOOR=Vector3(-12,0,10.7)
const LAMP=Vector3(-10.23,0,4.98)
const F=preload("res://furniture.gd")
const Icon=preload("res://furniture_icon.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const FLOOR=[
	LAMP,Vector3(-8.73,0,4.98),Vector3(-12.54,0,3.81),
	Vector3(-15.24,0,7.08),Vector3(-15.24,0,8.61),Vector3(-13.98,0,10.16),
	Vector3(-10.08,0,9.78),Vector3(-8.69,0,9.78),Vector3(-10.39,0,7.45),Vector3(-13.84,0,7.98)
]
const RUG=[Vector3(-12,.108,7.7),Vector3(-12,.071,5.32),Vector3(-12,.071,10.07)]
const ART=[Vector3(-15.03,2,3.067),Vector3(-13.05,2,3.067),Vector3(-11,2,3.067),Vector3(-9.01,2.32,3.067)]
# These are independent layers. Keep the center aisle and all doorways free.
const SLOTS=FLOOR+RUG+ART
const POSITIONS=Vector3(-12,0,7.7)
var pieces={}
var shop_roof
var display
var stage
var preview
var markers
var selected:=""
var idx:=0
var turn:=0
var finish:=0
var page:=0
var speech:=""
var note:=""
var undo_stack=[]
var seat:=""
var seat_yaw:=0.
var sounds_left:=0
var beat:=0.
var fx_time:=0.
var fx_item:=""
var g
var u
var data:Dictionary

func setup(game):
	g=game
	u=g.ui
	data=g.d.home
	if not (data.get("owned") is Dictionary): data.owned={}
	if not (data.get("placed") is Dictionary): data.placed={"lamp":[0,0,0]}
	if not (data.get("on") is Dictionary): data.on={}
	if not data.get("paint") is Dictionary: data.paint={}
	for k in data.owned.keys():
		if k not in F.NAMES or data.owned[k]<1: data.owned.erase(k)
	data.owned.merge({"rug":1,"lamp":1})
	for k in data.placed.keys():
		var at=data.placed[k]
		if not data.owned.has(k) or not F.NAMES.has(k) or not can_place(k,at[0]) or at[1]>3 or at[2]>3:
			data.placed.erase(k)
			continue
		_spawn(k)
	_storefront()

func grant(id:String):
	if not id in GIFTS: return
	data.owned[id]=int(data.owned.get(id,0))+1

func target(id:String)->Array:
	if id=="shop": return ["Visit the yellow shop",SHOP]
	return ["Decorate your cottage",DOOR]

func bed_pos()->Vector3:
	if data.placed.has("bed"): return SLOTS[data.placed.bed[0]]+Y*.22
	return POSITIONS+Y*.134

func _spot_set(id):
	if id in F.RUGS: return range(10,13)
	if id in F.ART: return range(13,17)
	return range(10)

func can_place(id:String,index:int)->bool:
	if id not in F.NAMES or index not in _spot_set(id): return false
	for key in data.placed:
		if key!=id and data.placed[key][0]==index: return false
	return true

func _in_cottage(p):
	return absf(p.x+12)<4.17 and p.z>=2.94 and p.z<=11.68

func _in_store(p):
	return absf(p.x)<3.1 and p.z>20.66 and p.z<24.9

func near(p:Vector3)->Array:
	if _in_store(p): return ["home_shop","Shop for my room",g.interaction_distance(SHOP),SHOP]
	if not _in_cottage(p): return []
	var best=[]
	var distance=1.58
	for id in data.placed:
		if not id in F.LAMPS and not F.USE.has(id): continue
		var at=SLOTS[data.placed[id][0]]
		var r=g.gap(p,at)
		if r<1.58 and (not best or g.interaction_distance(at)<distance):
			var label=F.USE.get(id,"")
			if id in F.LAMPS: label="Switch off" if data.on.get(id,false) else "Switch on"
			distance=g.interaction_distance(at)
			best=["home_use/"+id,label,distance,at]
	return best if best else ["home_edit","Decorate my room",1.68]

func _storefront():
	var p=Paint.new()
	# Walk beneath the canopy. The center remains open for the original pearl.
	for j in range(-5,6):
		p.box(Vector3(.544*j,.022,22.86),Vector3(.537,.052,4.34),F.WOOD if j%2 else Color("ffcc7b"),.01)
	p.box(Vector3(0,.05,22.31),Vector3(2.39,.013,2.91),F.TEAL)
	for side in [-1,1]:
		p.box(Vector3(1.072*side,.061,22.3),Vector3(.066,.012,2.89),F.CREAM)
		p.box(Vector3(2.69*side,1.52,21.08),Vector3(.181,3.15,.182),F.WOOD,.045)
		for h in [.22,2.75]:
			p.box(Vector3(2.69*side,h,21.08),Vector3(.3,.248,.3),F.RED,.042)
		var a=Vector3(2.19*side,.06,22.56)
		p.rod(a,a+Y*.625,.639,F.TEAL)
		p.rod(a+Y*.61,a+Y*.745,.668,F.CREAM)
		var sample=F.make(self,"chair" if side<0 else "daisy",0 if side>0 else 3)
		sample.position=a+Y*.745
		sample.rotation.y=PI+side*.51
		_solid(a+Y*.34,Vector3(.961,.67,.967))
	for j in 3:
		var z=20.92+j*.294
		for s in [-1,1]:
			p.box(Vector3(.141*s,.071,z+.082),Vector3(.374,.016,.077),F.SUN,.008,Y*s*.61)
	p.finish(self,"SunbeamGoods")
	var roof=Paint.new()
	for i in range(-6,7):
		var shade=F.CREAM if i%2 else F.SEA
		roof.box(Vector3(i*.483,3.183,22.68),Vector3(.487,.151,4.386),shade,.023)
		roof.ball(Vector3(i*.483,3.039,20.5),Vector3(.484,.482,.132),shade)
	roof.box(Vector3(0,3.261,20.469),Vector3(3.882,.859,.149),F.WOOD,.071)
	roof.box(Vector3(0,3.261,20.38),Vector3(3.751,.76,.128),F.INK,.056)
	for s in [-1,1]: F.flower(roof,Vector3(s*1.468,3.263,20.193),.787,F.CREAM)
	shop_roof=roof.finish(self,"ShopShade")
	var sign=Label3D.new()
	sign.text="Cottage Shop"
	sign.modulate=F.CREAM
	sign.font=u.type
	sign.font_size=64
	sign.pixel_size=.0059
	sign.outline_size=0
	sign.position=Vector3(0,3.267,20.297)
	sign.rotation.y=PI
	shop_roof.add_child(sign)
	# A tabletop diorama for the shop's large, rotatable product preview.
	var b=Paint.new()
	b.box(-Y*.45,Vector3(36,.238,20),Color("b4e8dd"))
	b.box(Y*4-Z*2.09,Vector3(36,10,.2),Color("4ca8bb"))
	for i in range(-5,6):
		b.box(Vector3(.93*i,3.,-1.937),Vector3(.31,9.,.05),Color("59b4c4"))
	b.rod(-Y*.314,-Y*.103,1.24,F.WOOD,-1,48)
	b.rod(-Y*.104,-Y*.017,1.257,F.GOLD,-1,48)
	b.rod(-Y*.031,Y*.003,1.208,F.CREAM,-1,48)
	stage=b.finish(self,"Showcase")
	stage.position=Vector3(86,20,54)
	stage.visible=false

func _solid(at,v):
	var body=StaticBody3D.new()
	var col=CollisionShape3D.new()
	var shape=BoxShape3D.new()
	shape.size=v
	col.shape=shape
	body.add_child(col)
	add_child(body)
	body.position=at
	return body

func _spawn(id):
	if id in pieces:
		var old=pieces[id]
		remove_child(old)
		old.queue_free()
		pieces.erase(id)
	if not data.placed.has(id): return
	var spec=data.placed[id]
	var pos=SLOTS[spec[0]]
	var n=Node3D.new()
	add_child(n)
	pieces[id]=n
	n.position=pos+(Y*.057 if spec[0]<10 else Vector3.ZERO)
	var body=F.make(n,id,spec[2],bool(data.on.get(id,false)))
	_orient(body,id,spec[1])
	if id in F.ART: _rails(n.position,n)
	if spec[0]<10 and id not in ["bed","pet_tent","toy"]:
		var solid=_solid(n.position+Y*.22,Vector3(.78,.44,.78))
		solid.reparent(n)
	if id=="bubble_machine":
		for i in 8:
			var part=Paint.new()
			part.ball(Vector3.ZERO,Vector3.ONE*.147,[F.PINK,F.SKY,F.MINT][i%3])
			part.ball(Vector3(.023,.038,.051),Vector3.ONE*.051,Color.WHITE,Vector3.ZERO,8)
			part.finish(body,"Bubble").visible=false

# Walls lift off with the cottage roof. Two brass picture rails stay up
# independently when rotating a print.
func _rails(at,parent):
	var bars=Paint.new()
	for s in [-1,1]:
		bars.rod(X*s*.38-Y*(at.y-.78)-Z*.09,X*s*.38+Y*.25-Z*.09,.036,F.BRASS)
	bars.finish(parent,"PictureRails")

func _orient(n,id,rot):
	if id in F.ART: n.rotation.z=-rot*PI*.5
	else: n.rotation.y=rot*PI*.5

func _release(n):
	if is_instance_valid(n):
		n.get_parent().remove_child(n)
		n.queue_free()

func _light_preview():
	_release(preview)
	_release(markers)
	preview=null
	markers=null
	stage.visible=g.mode=="home_store"
	for n in pieces: pieces[n].visible=true
	if g.mode=="home_store":
		display=stage.position
		preview=F.make(self,selected,finish,false)
		preview.position=display+(Y*.818 if selected in F.ART else Vector3.ZERO)
		preview.rotation.y=-.52+turn*PI*.5
		if selected in F.ART:
			var bars=Paint.new()
			for s in [-1,1]: bars.rod(X*s*.391-Y*.818,X*s*.391,.035,F.BRASS)
			bars.finish(preview,"Easel")
		if selected in F.RUGS:
			preview.scale=Vector3.ONE*.875
			preview.rotation.y=turn*PI*.5
	elif g.mode=="home_decor" and selected!="":
		markers=Node3D.new()
		add_child(markers)
		var spots=Paint.new()
		for i in _spot_set(selected):
			var free=can_place(selected,i)
			var at=SLOTS[i]
			var is_art=i>=13
			var color=F.RED if not free else (F.GOLD if idx==i else Color("19c771"))
			var marker=at+(Z*.23 if is_art else Y*.129)
			var r=.712 if idx==i else (.334 if free else .211)
			if idx==i and selected in F.RUGS:
				for sign in [-1,1]:
					var length_a=X.rotated(Y,turn*PI*.5)*1.216
					var length_b=Z.rotated(Y,turn*PI*.5)*.804
					spots.rod(marker+length_a*sign-length_b,marker+length_a*sign+length_b,.034,color)
					spots.rod(marker+length_b*sign-length_a,marker+length_b*sign+length_a,.034,color)
			else: spots.ring(marker,r,.052,color,X*PI/2 if is_art else Vector3.ZERO,24)
			if idx!=i and free:
				var v=(Y if is_art else Z)*.147
				spots.rod(marker-v,marker+v,.033,color)
				spots.rod(marker-X*.147,marker+X*.147,.033,color)
		spots.finish(markers,"Placement",.075)
		if can_place(selected,idx):
			if selected in pieces: pieces[selected].visible=false
			preview=F.make(self,selected,finish,false)
			preview.position=SLOTS[idx]+(Y*.054 if idx<10 else Vector3.ZERO)
			_orient(preview,selected,turn)

func _list():
	return Economy.PRICES.keys() if g.mode=="home_store" else data.owned.keys()

func _choose(id):
	selected=id
	var have=data.placed.get(id,[])
	finish=clampi(int(data.paint.get(id,0)),0,3)
	turn=0
	idx=-1
	if have:
		idx=have[0]
		turn=have[1]
		finish=have[2]
	else:
		for spot in _spot_set(id):
			if can_place(id,spot):
				idx=spot
				break
		if idx<0: idx=_spot_set(id)[0]
	note=""

func _redraw(line=""):
	g.ui.render(g)
	if line!="": speech=line
	if speech!="": g.say(speech)

func _open(buy):
	if g.mode!="play": return
	if buy and not _in_store(g.player.position): return
	if not buy and not g.inside: return
	_end_effect()
	page=0
	if buy:
		_choose("daisy")
	else:
		_choose("rug")
		for id in data.owned:
			if not data.placed.has(id):
				_choose(id)
				break
		page=data.owned.keys().find(selected)/9
	g.show_mode("home_store" if buy else "home_decor")
	g.say(speech)

func _exit():
	if g.mode=="home_sit": _stand()
	if g.mode=="home_decor":
		# If the player stands on a newly furnished spot, return them
		# to the central aisle before restoring movement and collisions.
		for key in data.placed:
			var i=data.placed[key][0]
			if i<10 and g.gap(g.player.position,SLOTS[i])<.99:
				g.player.position=Vector3(-12,.105,8.63)
				break
	stage.visible=false
	_release(markers)
	_release(preview)
	markers=null;preview=null
	for n in pieces: pieces[n].visible=true
	g.show_mode("play")

func _change(put):
	if not data.owned.has(selected): return
	if put and not can_place(selected,idx):
		note="Try a free spot"
		_redraw("Try one of the green spots.")
		return
	if not put and not data.placed.has(selected): return
	if put and data.placed.get(selected,[])==[idx,turn,finish]:
		note="Already in place"
		_redraw("It is right there.")
		return
	undo_stack.append([selected,data.placed.get(selected,[]),data.paint.get(selected,0)])
	if undo_stack.size()>32: undo_stack.pop_front()
	if put:
		data.placed[selected]=[idx,turn,finish]
		data.paint[selected]=finish
	else:
		data.placed.erase(selected)
	_spawn(selected)
	g.save()
	g.sound.play(78 if put else 69)
	note="Placed!" if put else "Back in your box"
	selected=""
	_redraw("There it is!" if put else "Safe in your box.")

func _undo():
	if not undo_stack: return
	var prev=undo_stack.pop_back()
	if prev[1]: data.placed[prev[0]]=prev[1]
	else: data.placed.erase(prev[0])
	data.paint[prev[0]]=prev[2]
	_spawn(prev[0])
	g.save()
	selected=""
	note="Undone"
	_redraw("Back the way it was.")

func _buy():
	if selected not in Economy.PRICES or data.owned.has(selected): return
	if not g.pay(Economy.PRICES[selected]):
		note="Need more coins"
		_redraw("You need more coins. Take a parcel to earn ten.")
		return
	data.owned[selected]=1
	data.paint[selected]=finish
	g.save()
	g.sound.chime()
	note="In your box!"
	_redraw("It's yours! Find it in your cottage.")

func action(id:String):
	if g.mode=="play":
		if id in ["home_edit","home_shop"]: _open(id=="home_shop")
		elif id.begins_with("home_use/"):
			var item=id.get_slice("/",1)
			if item in pieces and _in_cottage(g.player.position) and g.gap(g.player.position,pieces[item].position)<1.61: _use(item)
		return
	if id=="home_hear":
		g.say(speech)
		return
	if id=="home_exit" or g.mode=="home_sit":
		_exit()
		return
	if g.mode not in ["home_decor","home_store"]: return
	var store=g.mode=="home_store"
	if id=="home_cancel":
		if store: _exit()
		else:
			selected=""
			note=""
			_redraw()
		return
	if id=="home_mail" and store:
		_exit()
		g.guide("mail")
		return
	if id in ["home_shop_walk","home_return"]:
		_exit()
		g.guide("home" if store else "shop")
		return
	var all=_list()
	if id.begins_with("home_item/"):
		var item=id.get_slice("/",1)
		if item not in all: return
		page=all.find(item)/9
		_choose(item)
		_redraw()
	elif id in ["home_left","home_right"]:
		page=posmod(page+(-1 if id=="home_left" else 1),ceili(all.size()/9.0))
		_choose(all[page*9])
		_redraw()
	elif id=="home_undo" and not store: _undo()
	elif selected=="" or not selected in all: return
	elif id=="home_buy" and store: _buy()
	elif id=="home_place" and not store: _change(true)
	elif id=="home_away" and not store: _change(false)
	elif id in ["home_color","home_rotate","home_turn"]:
		if id=="home_color": finish=(finish+1)%4
		else: turn=(turn+1)%4
		note=""
		g.ui.render(g)
		g.sound.play(67+.8*finish,.162)
	elif not store and (id.begins_with("home_spot/") or id in ["home_prev","home_next"]):
		var spots=_spot_set(selected)
		var pos=int(id.get_slice("/",1)) if id.begins_with("home_spot/") else spots[posmod(spots.find(idx)+(1 if id=="home_next" else -1),spots.size())]
		if pos not in spots:
			note="Keep the path clear"
			_redraw("That spot is blocked. Try a green circle.")
			return
		idx=pos
		note=""
		g.ui.render(g)
		if not can_place(selected,idx): g.say("Someone is here already. Try a green circle.")

func pointer(event):
	if event.button_index!=MOUSE_BUTTON_LEFT or g.mode!="home_decor" or event.position.x<462: return
	var cam=g.player.cam
	var best=-1
	var radius=51.
	if selected:
		for i in _spot_set(selected):
			var p=cam.unproject_position(SLOTS[i])
			if p.distance_to(event.position)<radius:
				best=i
				radius=p.distance_to(event.position)
		if best!=-1:
			action("home_spot/"+str(best))
			return
	for id in data.placed:
		var pos=cam.unproject_position(SLOTS[data.placed[id][0]]+Y*.35)
		if pos.distance_to(event.position)<42:
			action("home_item/"+id)
			return

func key(code):
	match code:
		KEY_ESCAPE: action("home_exit")
		KEY_H: action("home_hear")
		KEY_E,KEY_ENTER,KEY_SPACE:
			if g.mode=="home_sit": action("home_exit")
			elif g.mode=="home_decor": action("home_place")
		KEY_LEFT,KEY_A,KEY_UP,KEY_W: action("home_prev" if g.mode=="home_decor" else "home_left")
		KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S: action("home_next" if g.mode=="home_decor" else "home_right")
		KEY_R: action("home_rotate")
		KEY_C: action("home_color")
		KEY_Z: action("home_undo")
		KEY_DELETE,KEY_BACKSPACE: action("home_away")
		_:
			if code>=KEY_1 and code<=KEY_9:
				var n=page*9+code-KEY_1
				if n<_list().size(): action("home_item/"+str(_list()[n]))

func _use(id):
	if id in F.LAMPS:
		data.on[id]=not data.on.get(id,false)
		_spawn(id)
		g.save()
		g.sound.play(82 if data.on[id] else 69)
		g.announce("Light on!" if data.on[id] else "Light off!",1.35)
	elif id in ["bed","pet_tent"]:
		if g.d.pets.get("kind","")=="": g.guide("pets")
		else: g.pets.call_bed(pieces[id].position+Y*.188)
	elif id in ["chair","stool"]:
		seat=id
		seat_yaw=g.player.model.rotation.y
		g.show_mode("home_sit")
		g.say(speech)
	elif id=="music_box" or id=="treasure":
		sounds_left=12 if id=="music_box" else 4
		beat=0.
		g.announce("A song for the sea!" if id=="music_box" else "A little treasure tune!",2,false)
	elif id in ["bubble_machine","toy_box","toy"]:
		_end_effect()
		fx_item=id
		fx_time=6.
		g.sound.play(77,.246)
		g.announce({"bubble_machine":"Bubble time!","toy_box":"Wiggle, wiggle!","toy":"Boing!"}[id],2,false)

func _end_effect():
	if fx_item in pieces:
		var n=pieces[fx_item]
		match fx_item:
			"toy": n.position.y=.057
			"toy_box": n.rotation.z=0.
			"bubble_machine":
				for bubble in n.get_child(0).get_children(): bubble.visible=false
	fx_item=""
	fx_time=0.

func _stand():
	var model=g.player.model
	model.position=Vector3.ZERO
	model.rotation.y=seat_yaw
	model.pose(.5,0.,false)
	seat=""

func _sit(dt):
	var m=g.player.model
	var pos=pieces[seat].position
	var yaw=data.placed[seat][1]*PI*.5
	var f=Z.rotated(Y,yaw)
	m.global_position=pos+f*.125-Y*(.064 if seat=="stool" else -.043)
	m.rotation.y=yaw+PI
	m.sit(dt)
	var eye=pos+f*2.095+Y*2.475-X.rotated(Y,yaw)*.792
	g.player.look(eye,pos+Y*1.057)

func tick(delta):
	if not is_instance_valid(shop_roof): return
	var p=g.player.position
	shop_roof.visible=not _in_store(p) and (g.mode=="title" or absf(p.x)>4.2 or p.z<18.14)
	if g.mode=="home_sit": _sit(delta)
	if g.mode!="play": return
	if sounds_left>0:
		beat-=delta
		if beat<=0.:
			g.sound.play([72,76,79,84,86,84,79,76,74,77,79,84][12-sounds_left],.42)
			beat=.245
			sounds_left-=1
	if fx_time>0.:
		fx_time=maxf(0.,fx_time-delta)
		var elapsed=6.-fx_time
		if fx_item=="toy" and pieces.has("toy"): pieces.toy.position.y=.057+absf(sin(elapsed*TAU))*minf(fx_time*.32,1.)
		if fx_item=="toy_box" and pieces.has("toy_box"): pieces.toy_box.rotation.z=sin(elapsed*17)*.18*clampf(fx_time-.45,0.,1.)
		if fx_item=="bubble_machine" and pieces.has("bubble_machine"):
			var n=pieces.bubble_machine.get_child(0)
			for i in n.get_child_count():
				var b=n.get_child(i)
				var t=fposmod(elapsed*.473+i*.127,1.)
				b.visible=fx_time>.02 and elapsed>i*.14
				b.scale=Vector3.ONE*(.39+t*2.)
				b.position=Vector3(sin(elapsed*2+i*5)*.71*t,1.+1.81*t,cos(i*4)*.671*t)

func draw():
	if g.mode=="home_sit":
		_sit(.2)
		u.btn("Stand up    E",453,618,372,69,"home_exit").set_meta("keys",["Stand up    E","Stand up    {a}"])
		u.btn("Hear",36,34,136,56,"home_hear",u.MINT)
		speech="Comfy! Choose Stand up when you're ready."
		return
	var store=g.mode=="home_store"
	g.player.model.visible=false
	_light_preview()
	if store:
		var focus=stage.position-X*1.185+Y*.602
		if selected in F.RUGS: focus-=Y*.396
		if selected in F.LAMPS: focus+=Y*.178
		g.player.look(focus+Y*(2.92 if selected in F.RUGS else 1.463)+Z*3.26,focus)
	else:
		g.props.cutaway(true)
		g.player.look(Vector3(-15.55,10.22,13.2),Vector3(-15.55,0,6.71))
	# Inventory on the left, selected model on the right. The same controls
	# work in the cottage and in the shop, with no purchase on selection.
	u.card(19,17,441,685,u.PAPER,25)
	u.txt("Cottage Shop" if store else "My room",41,34,390,57,35,u.INK,false,true)
	u.txt("Choose what to buy" if store else "Pick a picture to move it",44,89,381,35,20,u.TIDE,false)
	var all=_list()
	var pages=ceili(all.size()/9.)
	for i in mini(9,all.size()-page*9):
		var id=all[i+9*page]
		var x=39+136*(i%3)
		var y=134+140*(i/3)
		var b=u.btn("",x,y,128,130,"home_item/"+id,u.GOLD if id==selected else Color("d3f3e6"))
		var icon=Icon.new(id)
		b.add_child(icon)
		icon.position=Vector2(30,3)
		u.txt(F.NAMES[id],x+1,y+70,126,28,17,u.INK)
		var line="Placed" if data.placed.has(id) else "In box"
		if data.owned.get(id,0)>1: line+=" ×"+str(data.owned[id])
		if store: line="Yours" if data.owned.has(id) else "%d coins"%Economy.PRICES[id]
		u.txt(line,x+1,y+97,126,26,16,u.TIDE)
	if pages>1:
		u.btn("◀",44,561,97,50,"home_left",u.MINT,22)
		u.txt("%d / %d"%[page+1,pages],148,563,177,42,21,u.INK)
		u.btn("▶",335,561,97,50,"home_right",u.MINT,22)
	if store:
		u.card(43,631,391,46,u.INK,16,0)
		u.txt("Your coins     "+str(g.d.coins),45,631,387,46,23,u.GOLD)
	else:
		u.btn("Undo",43,629,145,48,"home_undo",u.MINT if undo_stack else Color("e9e8dd"),19)
		u.btn("Find the shop",198,629,237,48,"home_shop_walk",u.MINT,19)
	u.btn("Hear",488,24,119,51,"home_hear",u.MINT,20)
	u.btn("Exit shop" if store else "Done",1084,24,169,51,"home_exit",u.PAPER,22)
	if selected=="":
		u.banner(note if note else "Pick a picture from your box.",642,29,414)
		speech="Tap a picture from your box."
		return
	u.card(629,19,433,86,u.INK,21)
	u.txt(F.NAMES[selected],635,22,421,43,27,u.GOLD,true,true)
	var caption=F.CAPTIONS[selected]
	if not store: caption="Choose a green spot" if can_place(selected,idx) else "Try another spot"
	u.txt(caption if note.is_empty() else note,636,62,419,34,19,u.PAPER)
	if store:
		var price=Economy.PRICES[selected]
		var owned=data.owned.has(selected)
		var short=g.d.coins<price and not owned
		u.btn("Rotate",548,512,164,48,"home_rotate",u.PAPER,19)
		u.btn("Color",984,512,164,48,"home_color",u.PAPER,19)
		u.card(486,580,769,119,u.PAPER,24)
		u.txt("Yours" if owned else "%d coins"%price,503,593,188,93,28,u.TIDE)
		u.btn("Cancel",704,607,161,65,"home_cancel",u.MINT,21)
		if owned:
			u.btn("Go decorate",878,607,351,65,"home_return",u.GOLD,23)
			speech="You own this one. Take it home to decorate."
		elif short:
			u.btn("Earn coins with mail",878,607,351,65,"home_mail",u.GOLD,22)
			speech=F.NAMES[selected]+". You have %d coins. It costs %d. Deliver mail to earn more."%[g.d.coins,price]
		else:
			u.btn("Buy for %d coins"%price,878,607,351,65,"home_buy",u.GOLD,23)
			speech=F.NAMES[selected]+". It costs %d coins. Do you want to buy it?"%price
	else:
		u.card(481,581,775,119,u.PAPER,24)
		u.btn("◀",499,610,64,62,"home_prev",u.MINT,21)
		u.btn("▶",571,610,64,62,"home_next",u.MINT,21)
		u.btn("Rotate",645,610,105,62,"home_rotate",u.MINT,18)
		u.btn("Color",757,610,94,62,"home_color",u.MINT,19)
		u.btn("Cancel",858,610,107,62,"home_cancel",Color("ffe2bf"),18)
		if data.placed.has(selected):
			u.btn("Put away",972,610,119,62,"home_away",Color("ffd3c5"),18)
		u.btn("Place",1098,610,139,62,"home_place",u.GOLD,22)
		speech=F.NAMES[selected]+". Tap a green spot or use the arrows. Then tap Place."
