extends Node3D
## Props reused by the reading routes. Markers exist only for the active hunt.
const Paint=preload("res://props.gd").Paint
const O=preload("res://outing.gd")
const C=preload("res://reading_cards.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SEA=O.SEA
const INK=O.NAVY
const RED=O.RED
const GOLD=O.GOLD
const PAPER=O.CREAM
const WOOD=O.WOOD
const FOOD=[Vector3(-21,0,9),Vector3(-18,0,21),Vector3(-3.4,0,18)]
const BEACH=[Vector3(23.9,0,4.8),Vector3(24.7,0,10),Vector3(22.4,0,21.7)]
const TOOLS=[Vector3(-3.4,0,7.4),Vector3(7.6,0,16.3),Vector3(15.7,0,13.4)]
const BOARDS=[Vector3(-3.5,0,12.3),Vector3(6.2,0,6.),Vector3(-6.5,0,23.2),Vector3(16.5,0,9.6)]
const SIGNS=[
	["Harbor post","Letters go in the red box. Check the seal before you set out. Each door has a different picture."],
	["Lookout slide","Climb up at the ladder. Sit down at the top. Keep your flippers in until you stop!"],
	["Market kitchen","Picnic recipe\nLayer bread, lettuce and cheese. Cut two triangles. Share them with a friend."],
	["Beach code","Watch for shells on the sand. Leave living things in the sea. Take your litter home."]]
var g
var trail=Node3D.new()
var group=""
var hand=[]
var treasure
var show_time:=0.
var party
var bottle
var uncork:=0.
var snacks=[]
var cork
var lamp
var notebook
var flying
var flight:=0.
var start:Vector3
var end:Vector3
var glow_time:=0.
var lunch:=0.

func setup(game):
	g=game
	add_child(trail)
	for i in BOARDS.size():
		var p=Paint.new()
		p.rod(Y*.03,Y*1.36,.078,WOOD)
		p.box(Y*1.1,Vector3(1.08,.74,.15),SEA,.065)
		for s in [-1,1]:
			for f in [-1,1]:
				p.box(Vector3(.204*s,1.1,.08*f),Vector3(.39,.46,.058),PAPER,.021,Z*.13*s)
				for n in 2:p.box(Vector3(.21*s,1.05+n*.105,.118*f),Vector3(.215,.027,.018),INK)
		var board=p.finish(self,"OpenBook")
		board.position=BOARDS[i]
		board.rotation.y=[.61,.13,PI,1.4][i]
		var mark=g.toys.label3(board,"Read",Y*1.77,.003)
		mark.visibility_range_end=4.2
	# A cork and rolled paper peek out of the tide bottle.
	var b=Paint.new()
	b.rod(Y*.06,Y*.64,.18,Color("28bdb5"),.17)
	b.rod(Y*.64,Y*.79,.17,SEA,.09)
	b.rod(Y*.79,Y*.99,.096,SEA)
	var lid=Paint.new()
	lid.rod(Vector3.ZERO,Y*.129,.075,WOOD)
	b.box(Y*.4,Vector3(.362,.32,.33),PAPER,.114)
	b.ball(Y*.4-X*.185,Vector3(.04,.12,.12),RED)
	bottle=b.finish(self,"Message")
	cork=lid.finish(bottle,"Cork")
	cork.position=Y*.949
	bottle.position=O.BEACH+Vector3(1.22,.95,-.06)
	var t=Paint.new()
	t.box(Y*.24,Vector3(1.08,.48,.72),WOOD,.08)
	t.box(Y*.48,Vector3(1.14,.096,.79),GOLD,.04)
	t.box(Y*.32+Z*.37,Vector3(.16,.21,.056),GOLD,.02)
	t.box(Y*.81-Z*.48,Vector3(1.06,.62,.19),RED,.07,X*-.39)
	for i in 7:t.ball(Vector3((i%4-1.5)*.22,.55+.12*(i%3),(i%2-.5)*.24),Vector3.ONE*.27,GOLD if i%2 else O.BLUE)
	treasure=t.finish(self,"Treasure")
	treasure.hide()
	party=g.outing.dishes.duplicate()
	add_child(party)
	party.position=O.PICNIC
	party.hide()
	var a=Paint.new()
	a.rod(Y*.05,Y*1.23,.072,WOOD)
	a.ball(Y*1.53,Vector3(.43,.54,.43),GOLD)
	a.rod(Y*1.76,Y*1.94,.31,SEA,.048)
	lamp=a.finish(self,"PipLamp",.24)
	lamp.position=g.PIP+X*1.07-Z*.46
	lamp.visible=g.d.reading.done[3]>0
	for i in 4:
		var p=Paint.new()
		if i==0:
			p.box(Vector3.ZERO,Vector3(.57,.39,.078),PAPER,.03)
			for s in [-1,1]:
				p.rod(X*.265*s+Y*.17-Z*.05,-Z*.05,.014,WOOD)
			p.ball(-Z*.059,Vector3(.133,.133,.049),RED)
			p.box(Y*.125+X*.196-Z*.044,Vector3(.081,.084,.019),SEA,.009)
		elif i==1:
			p.box(Vector3.ZERO,Vector3(.57,.31,.37),WOOD,.06)
			for j in 3:p.box(Y*(j*.092-.11),Vector3(.58,.037,.38),GOLD,.017)
			p.box(Y*.167,Vector3(.56,.05,.355),PAPER,.02)
		else:
			for s in [-1,1]:
				p.box(X*.145*s,Vector3(.295,.414,.069),SEA if i==3 else GOLD,.03,Y*.22*s)
				p.box(X*.144*s-Z*.028,Vector3(.28,.38,.056),PAPER,.025,Y*.22*s)
				for j in 3:p.box(X*.145*s-Z*.068+Y*(.098*j-.09),Vector3(.18,.018,.014),INK,0.,Y*.22*s)
			p.box(Y*.016-X*.117-Z*.083,Vector3(.083,.042,.023),RED)
		var held=p.finish(self,"FieldKit")
		held.hide()
		hand.append(held)
	for i in 3:
		var snack=g.outing.picnic_things[i].duplicate()
		hand[1].add_child(snack)
		snack.scale=Vector3.ONE*.34
		snack.hide()
		snacks.append(snack)
	notebook=hand[3].duplicate()
	add_child(notebook)
	flying=hand[0].duplicate()
	add_child(flying)

func show_group(key:String,places:Array,names:Array):
	if group==key:return
	group=key
	for node in trail.get_children():
		trail.remove_child(node)
		node.queue_free()
	for i in places.size():
		var pos=places[i]
		if key=="food":
			var item=g.outing.picnic_things[i].duplicate()
			trail.add_child(item)
			item.visible=true
			item.position=pos+Y*.63
		if key=="tool" or key=="sand":
			var p=Paint.new()
			if key=="sand":
				p.ball(Y*.08,Vector3(1.25,.34,1.15),Color("f5c675"))
				p.rod(Y*.16,Y*1.33,.061,WOOD)
				p.box(Y*1.03,Vector3(1.02,.81,.112),INK,.05)
				var at=Y*1.03+Z*.076
				if i==0:
					for j in 5:
						var v=Y.rotated(Z,TAU*j/5)
						p.rod(at,at+v*.355,.147,GOLD,.009,8)
				elif i==1:
					p.box(at-Y*.16,Vector3(.63,.156,.064),RED,.027)
					p.rod(at-Y*.13,at+Y*.31,.026,PAPER)
					p.panel(at,at+Y*.287,at+X*.25,at,PAPER)
				else:
					p.ball(at,Vector3(.52,.34,.11),O.BLUE)
					p.rod(at-X*.18,at-X*.35,.02,GOLD,.176,6)
					p.ball(at+X*.13+Z*.05,Vector3.ONE*.07,INK)
			else:
				if i==0:
					p.rod(-Y*.26,Y*.21,.32,GOLD,.154)
					p.ring(Y*.27,.093,.031,WOOD,X*PI/2)
					p.ball(-Y*.294,Vector3.ONE*.135,INK)
				elif i==1:
					p.ring(Y*.21,.162,.064,GOLD,X*PI/2)
					p.rod(-Y*.36,Y*.1,.061,GOLD)
					for n in 2:p.box(-Y*(.17+.14*n)+X*.09,Vector3(.19,.065,.08),GOLD)
				else:
					p.box(-Y*.083,Vector3(.14,.65,.12),O.BLUE,.05)
					p.box(Y*.22,Vector3(.39,.14,.15),INK,.042)
					for s in [-1,1]:p.box(Y*.31+X*.15*s,Vector3(.12,.24,.15),INK,.04)
			var sign=p.finish(trail,"Landmark")
			sign.position=pos+(Y*.77 if key=="tool" else Vector3.ZERO)
			sign.rotation.y=-PI/2 if key=="sand" else 0.
		var l=g.toys.label3(trail,names[i],pos+Y*(2.49 if key=="doors" else 1.81),.00365)
		l.visibility_range_end=13.

func deliver(i:int):
	flight=.9
	start=g.player.model.torso.global_transform*g.player.model.parcel_center()
	end=g.outing.recipients[i].global_position+Y*.62
	flying.global_position=start
	flying.show()

func present(c):
	lunch=6.
	for i in 3:party.get_child(i).visible=i in [c.answer,c.next]

func tick(dt:float):
	uncork=maxf(0.,uncork-dt)
	cork.position=Y*(.949+.54*sin(uncork*PI))
	bottle.rotation.z=.09*sin(g.elapsed*2.)+.21*uncork
	if flight>0:
		flight=maxf(0.,flight-dt)
		var t=smoothstep(0.,1.,1.-flight/.9)
		flying.global_position=start.lerp(end,t)+Y*.57*sin(PI*t)
		flying.rotation=Vector3(.28,t*PI,0.)
		flying.scale=Vector3.ONE*(1.-smoothstep(.8,1.,t))
		flying.visible=flight>0.
	if lunch>0:
		lunch=maxf(0.,lunch-dt)
		var guest=party.get_child(3)
		guest.position.y=.12+.43*absf(sin(lunch*4.))
		guest.rotation.z=sin(lunch*5.)*.17
	if glow_time>0:
		glow_time=maxf(0.,glow_time-dt)
		lamp.scale=Vector3.ONE*(1.+.16*sin(glow_time*TAU))
	show_time=maxf(0.,show_time-dt)
	if treasure.visible:
		treasure.position.y=-.58+.66*smoothstep(0.,.85,6.-show_time)
		treasure.visible=show_time>0.
	var packing=g.reading.active() and g.reading.k==1
	party.visible=(not packing and g.d.reading.done[1]>0 and not g.outing.dishes.visible and g.outing.data.picnic<0)
	for i in snacks.size():
		var packed=packing and g.reading.job.step>=2
		var second=packed and g.reading.card.next==i and g.reading.job.step==3
		snacks[i].visible=packed and (second or g.reading.card.answer==i)
		if snacks[i].visible:snacks[i].position=Vector3(.13 if second else -.105,.274,0)
		if lunch>0. and party.get_child(i).visible:
			party.get_child(i).scale=Vector3.ONE*smoothstep(.0,.42,6.-lunch-.12*i)
	lamp.visible=g.d.reading.done[3]>0

func hold(index:int):
	notebook.visible=g.pip.carrying and g.pip.carry>.02
	if notebook.visible:
		var body=g.pip.torso.global_transform
		var cover=body.basis.orthonormalized()*Basis(X,-.4)
		notebook.global_transform=Transform3D(cover.scaled(Vector3.ONE*.94*g.pip.carry),body*g.pip.parcel_center())
	for i in hand.size():
		var node=hand[i]
		var rig=g.player.model
		node.visible=i==index and rig.visible and rig.carry>.01 and g.player.ride<0 and not g.on_bridge()
		if node.visible:
			var chest=rig.torso.global_transform
			var frame=chest.basis.orthonormalized()*Basis(X,-.39 if i!=1 else 0.)
			node.global_transform=Transform3D(frame.scaled(Vector3.ONE*smoothstep(.0,.74,rig.carry)*(1.12 if i==0 else 1.)),chest*rig.parcel_center())
