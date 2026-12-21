extends Control
## The preview world is independent of the active harbor, camera and save.
const Avatar=preload("res://avatar.gd")
const Roster=preload("res://roster.gd")
const STEP=241
var stage:SubViewport
var models=[]
var draft:Dictionary
var origin:String
var selected:int
var spotlight:=0.
var angle:=0.
var portrait:=false

func setup(game,small:=false):
	origin=game.mode
	draft=game.d.explorer.duplicate(true)
	selected=Roster.IDS.find(draft.id)
	spotlight=selected
	portrait=small
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,720)
	var pane=SubViewportContainer.new()
	pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(pane)
	pane.position=Vector2(212,138) if small else Vector2(0,67)
	stage=SubViewport.new()
	stage.own_world_3d=true
	stage.size=Vector2i(194,205) if small else Vector2i(1280,344)
	stage.transparent_bg=true
	stage.msaa_3d=Viewport.MSAA_2X if game.d.quality else Viewport.MSAA_DISABLED
	pane.add_child(stage)
	var camera=Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=1.06 if small else 2.25
	camera.position=Vector3(0,.99,-6)
	camera.rotation.y=PI
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("fff9fa")
	camera.environment.ambient_light_energy=.48
	camera.environment.background_mode=Environment.BG_COLOR
	for side in [-1,1]:
		var light=DirectionalLight3D.new()
		stage.add_child(light)
		light.rotation_degrees=Vector3(-40,128 if side==1 else -34,0)
		light.light_energy=.48 if side==1 else .29
	if small:
		var a=model_for(selected)
		camera.position.y=a.head.global_position.y+.17 if selected==1 else a.head.global_position.y+.044
		if selected==1: camera.size=1.33
		a.expression="delighted" if game.quiz.finished else "encouraging"
		models=[a]
	else:
		for i in 5: models.append(model_for(i))
		models[selected].signature()

func model_for(i:int):
	var a=Avatar.new()
	a.kind=i
	a.colors=draft.colors.get(Roster.IDS[i],[0,0])
	stage.add_child(a)
	if not portrait:
		a.position.x=(2-i)*STEP*2.25/344.
		a.clock=i*.388
		a.next_idle=8.+i*1.6
	return a

func _process(dt):
	if not portrait and absf(spotlight-selected)>.001:
		spotlight=lerpf(spotlight,selected,1.-exp(-dt*17.))
		queue_redraw()
	for i in models.size():
		var a=models[i]
		if not portrait and i!=selected:
			a.idle=0.
			if a.gesture>=0:
				a.gesture_weight=move_toward(a.gesture_weight,0.,dt*10.)
				if a.gesture_weight<=0.: a.gesture=-1.
		a.pose(dt,0.,false)
		if portrait: continue
		a.expression="happy" if a.gesture<0 else ""
		a.rotation.y=lerp_angle(a.rotation.y,angle if i==selected else 0.,1.-exp(-dt*10.))
		a.scale=Vector3.ONE*lerpf(a.scale.x,1.038 if i==selected else .928,1.-exp(-dt*10.))

func action(game,id:String):
	match id:
		"turn_left","turn_right":
			angle+=PI/4*(1 if id=="turn_left" else -1)
		"gesture":
			angle=0.
			models[selected].signature()
		"intro":
			game.say(Roster.NAMES[selected]+". "+Roster.INTRO[selected],true)
		"coat","accent":
			var pair=draft.colors.get(draft.id,[0,0]).duplicate()
			var index=int(id=="accent")
			pair[index]=(pair[index]+1)%[4,3][index]
			draft.colors[draft.id]=pair
			models[selected].free()
			models[selected]=model_for(selected)
			models[selected].rotation.y=angle
			game.ui.render(game)
		"choose","close":
			if id=="choose":
				var prior=game.d.explorer
				game.d.explorer=draft.duplicate(true)
				game.record.save()
				if game.record.failed:
					game.d.explorer=prior
					game.ui.render(game)
					return
				game.player.wear(draft)
			game.show_mode(origin)
		_:
			if not id.begins_with("pick/"): return
			var i=Roster.IDS.find(id.get_slice("/",1))
			if i<0: return
			selected=i
			draft.id=Roster.IDS[i]
			angle=0.
			models[i].signature()
			game.ui.render(game)

func draw_menu(u):
	u.txt("Choose Your Explorer",130,1,1020,80,51,u.INK,true,true)
	for i in 5:
		var x=640+(i-2)*STEP
		var names=Roster.NAMES[i].split(" ")
		var key="pick/"+Roster.IDS[i]
		var b=u.btn("",x-103,404,206,72,key,u.GOLD if i==selected else u.PAPER)
		if i==selected: b.set_meta("first",true)
		if i==selected:
			u.card(x-18,472,36,6,u.TIDE,3,0)
		u.txt(names[0],x-103,405,206,38,28,u.INK,true,true)
		u.txt(names[1],x-103,442,206,29,19,u.INK)
		var hit=Control.new()
		hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		hit.gui_input.connect(_hit.bind(u.g,key))
		u.place(hit,x-109,91,218,308)
	u.card(40,495,1200,168,u.PAPER,25,5)
	var desc=Roster.ROLES[selected]+"    •    "+Roster.INTRO[selected]
	u.txt(desc if not u.g.record.failed else "Could not save here. Try again or go back.",60,501,1160,49,26,u.INK,true,true)
	var pair=draft.colors.get(draft.id,[0,0])
	u.btn("Turn left",63,555,135,64,"turn_left",u.MINT,20)
	u.btn("Turn right",209,555,135,64,"turn_right",u.MINT,20)
	u.btn("Show me!",355,555,154,64,"gesture",u.BLUE,21)
	u.btn("Hear",520,555,104,64,"intro",u.MINT,21)
	swatch(u,635,"Body" if selected==4 else "Fur","coat",Roster.FUR[selected],pair[0])
	swatch(u,801,Roster.TRIM[selected],"accent",Roster.ACCENT[selected],pair[1])
	u.btn("Choose "+Roster.NAMES[selected].get_slice(" ",0),967,555,250,64,"choose",u.GOLD,22)
	u.btn("Back",38,18,116,49,"close",u.PAPER,20)
	u.txt("Pick a friend, try a color, then choose. Your adventure stays with you.",95,624,1090,31,19,u.TIDE)

func swatch(u,x,label,key,palette,index):
	u.btn("",x,555,155,64,key,u.MINT)
	u.txt(label,x,557,155,30,18,u.INK)
	for i in palette.size():
		var cx=x+77+(i-(palette.size()-1)*.5)*26
		u.card(cx-11,588,22,22,u.INK if i==index else u.PAPER,11,0)
		u.card(cx-8,591,16,16,Color(palette[i]),8,0)

func _hit(event,game,key):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		game.action(key)

func _draw():
	if portrait: return
	# Sunny horizon, sails and a gently scalloped waterline behind the 3D cast.
	for y in range(0,272,2):
		draw_rect(Rect2(0,y,1280,2),Color("67c9fc").lerp(Color("e1f8ff"),y/272.))
	for cloud in [Vector2(86,126),Vector2(334,87),Vector2(943,98),Vector2(1206,123)]:
		for j in [-1,0,1]:
			draw_circle(cloud+Vector2(32*j,9*abs(j)),31-10*abs(j),Color("ffffffad"))
	for side in [-1,1]:
		var x=640+side*455
		draw_circle(Vector2(x,338),133,Color("7cc9c1"))
		draw_circle(Vector2(x+side*122,342),164,Color("61b8af"))
		draw_circle(Vector2(x+side*22,370),151,Color("47a897"))
	draw_rect(Rect2(0,255,1280,115),Color("28b9cb"))
	for i in 32:
		draw_rect(Rect2((i*177)%1280,261+(i*31)%72,40+i%5*14,3),Color("89e5ed"))
	for x in [278,1004]:
		draw_colored_polygon(PackedVector2Array([Vector2(x-37,268),Vector2(x+37,268),Vector2(x+24,278),Vector2(x-23,278)]),Color("bd6450"))
		draw_colored_polygon(PackedVector2Array([Vector2(x,198),Vector2(x,263),Vector2(x-28,263)]),Color("fffcde"))
		draw_colored_polygon(PackedVector2Array([Vector2(x+4,211),Vector2(x+4,263),Vector2(x+31,263)]),Color("ff9972"))
	draw_rect(Rect2(0,350,1280,370),Color("ffd798"))
	for x in range(0,1320,60):
		draw_circle(Vector2(x,373+sin(.02*x)*6),46,Color("ffedc6"))
		draw_circle(Vector2(x,383+sin(.02*x)*6),46,Color("ffd798"))
	var center=640+(spotlight-2)*STEP
	var light=StyleBoxFlat.new()
	light.set_corner_radius_all(92)
	light.bg_color=Color("fffde657")
	light.set_border_width_all(3)
	light.border_color=Color("fff5bdcc")
	draw_style_box(light,Rect2(center-112,79,224,318))
	draw_set_transform(Vector2(center,387),0.,Vector2(1,.14))
	draw_circle(Vector2.ZERO,109,Color("ffba38"))
	draw_circle(Vector2.ZERO,99,Color("fff1b6"))
	for i in 5:
		draw_set_transform(Vector2(640+(i-2)*STEP,390),0.,Vector2(1,.134))
		for j in 7: draw_circle(Vector2.ZERO,88-j*6,Color("86422915"))
	draw_set_transform(Vector2.ZERO)
