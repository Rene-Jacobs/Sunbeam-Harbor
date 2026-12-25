extends RefCounted
## Focus follows the live buttons. No action is synthesized for hover or navigation.
## D-pad steps use the visible layout; bumpers can scan even sparse panels.
var pad
var g
var buttons={}
var selected=""
var screen=""
var memory={}
var dirty=true
var ring:Panel
var rim:Panel
var hint:Label
var legend:Panel
var tagged=[]
var stamp=""
var keyboard_nav=false

func setup(router):
	pad=router
	g=pad.g
	var layer=CanvasLayer.new()
	layer.layer=45
	pad.add_child(layer)
	rim=Panel.new()
	ring=Panel.new()
	legend=Panel.new()
	hint=Label.new()
	for node in [rim,ring,legend,hint]:
		layer.add_child(node)
		node.mouse_filter=Control.MOUSE_FILTER_IGNORE
		node.visible=false
	for node in [rim,ring]:
		var style=StyleBoxFlat.new()
		style.set_corner_radius_all(19)
		style.draw_center=false
		style.set_border_width_all(8 if node==rim else 5)
		style.border_color=g.ui.INK if node==rim else Color("ffbf18")
		node.add_theme_stylebox_override("panel",style)
	legend.add_theme_stylebox_override("panel",g.ui.style(Color("0d304bed"),16,2))
	hint.add_theme_font_override("font",g.ui.type)
	hint.add_theme_color_override("font_color",g.ui.PAPER)
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

func key():
	var m=g.mode
	if m=="parents":
		var p=g.ui.parent_page
		return "parents/%s/%s/%s"%[p.section,p.panel,p.profile_page.dialog if p.profile_page else ""]
	if m=="activity":
		return "quiz/%s/%s/%s"%[g.quiz.q.id,g.quiz.tier,g.quiz.finished]
	if m=="home_store" or m=="home_decor": return m+str(g.home.page)
	return m

func rebuild():
	if not dirty and (not selected or (is_instance_valid(buttons.get(selected)) and buttons[selected].is_visible_in_tree())): return
	dirty=false
	var page=key()
	if screen!=page:
		if screen and selected and not screen.begins_with("quiz/"): memory[screen]=selected
		selected="" if page=="explorers" else memory.get(page,"")
		if page.contains("confirm") or page.contains("unlock") or page.contains("/reset/") or page.contains("/restore/"): selected=""
		screen=page
		pad.menu_changed()
	buttons.clear()
	tagged.clear()
	var first=""
	var base=g.ui.parent_page if g.mode=="parents" else g.ui.base
	for node in base.get_children():
		if node.has_meta("keys"): tagged.append(node)
		if not node is Button or not node.is_visible_in_tree() or node.disabled or not node.has_meta("action"): continue
		var id=node.get_meta("action")
		buttons[id]=node
		if node.get_meta("first",false): first=id
	if g.mode=="play" or (g.mode=="build" and not pad.build_options):
		selected=""
	elif not buttons.has(selected):
		selected=first if first else logical_first()
		if not buttons.has(selected): selected=buttons.keys()[0] if buttons else ""
	stamp=""
	refresh()

func logical_first():
	match g.mode:
		"title": return "start"
		"settings": return "ctl_main"
		"pad_confirm": return "pad_cancel"
		"pause","bag","help","finish","talk": return "close" if buttons.has("close") else "back"
		"missions": return "q_mix"
		"atlas": return "go_"+g.route if buttons.has("go_"+g.route) else "go_home"
		"activity":
			if g.quiz.finished: return "q_exit"
			if g.quiz.tier==3: return "q_fresh"
			if g.quiz.tier==2: return "q_n1"
			if g.quiz.tier==1: return "q_tools"
			return "q_select0" if buttons.has("q_select0") else "q_digit1"
		"home_decor","home_store": return "home_item/"+g.home.selected
		"home_sit": return "home_exit"
		"pets_meet": return "pets_pick_puppy"
		"pets_name": return "pets_name_0"
		"pets_visit","pets_friend": return "pets_pet"
		"pets_short": return "pets_mail"
		"outing_again": return "outing_resume"
		"outing_craft": return "outing_frame"
		"parents":
			var p=g.ui.parent_page
			if p.panel in ["unlock","number","change","confirm"]: return "digit/1"
			if p.panel!="" or p.profile_page.dialog=="confirm": return "back"
			if p.profile_page.dialog=="nickname": return "profile/letter/A"
			if p.profile_page.dialog=="list": return "profile/file/0" if buttons.has("profile/file/0") else "back"
			if p.profile_page.dialog: return "back"
			return "tab/"+str(p.section)
	return ""

func center(id):
	return buttons[id].get_global_rect().get_center()

func neighbor(id:String,dir:Vector2):
	rebuild()
	if not buttons.has(id): return selected
	var start=center(id)
	var best=""
	var low=INF
	# Prefer the same row or column. Horizontal edges lead into the
	# next row in reading order, so even isolated corner buttons work.
	for other in buttons:
		if other==id: continue
		var to=center(other)-start
		var along=to.dot(dir)
		if along<4: continue
		var cross=absf(to.cross(dir))
		if dir.x and cross>29: continue
		var score=along+cross*2.36
		if score<low:
			best=other
			low=score
	if not best and dir.x:
		var list=buttons.keys()
		list.sort_custom(func(a,b):
			var axy=center(a)
			var bxy=center(b)
			var ar=roundi(axy.y/30.)
			var br=roundi(bxy.y/30.)
			return ar<br if ar!=br else axy.x<bxy.x)
		best=list[posmod(list.find(id)+int(dir.x),list.size())]
	return best if best else id

func move(dir:Vector2):
	rebuild()
	select(neighbor(selected,dir))

func cycle(amount:int):
	rebuild()
	if buttons: select(buttons.keys()[posmod(buttons.keys().find(selected)+amount,buttons.size())])

func select(id:String):
	if buttons.has(id):
		selected=id
		refresh()

func activate():
	rebuild()
	if not buttons.has(selected): return
	var button=buttons[selected]
	if is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled:
		if pad.controller and selected=="home_buy":
			pad.confirm_buy()
			return
		button.pressed.emit()
		dirty=true
		rebuild()

func refresh():
	var show=(pad.controller or keyboard_nav) and not pad.disconnected
	var box=buttons.get(selected)
	var on=show and is_instance_valid(box) and box.is_visible_in_tree()
	rim.visible=on
	ring.visible=on
	if on:
		var rect=box.get_global_rect()
		if g.mode=="explorers":
			# Keep the focused control distinct from the gold confirmed candidate.
			rect=rect.grow(1.5)
		var color=Color("43efec") if g.mode=="explorers" else Color("ffbf18")
		ring.get_theme_stylebox("panel").border_color=color
		rim.position=rect.position-Vector2(7,7)
		rim.size=rect.size+Vector2(14,14)
		ring.position=rect.position-Vector2(5.5,5.5)
		ring.size=rect.size+Vector2(11,11)
	var marker=str([pad.controller,pad.family,pad.prefs.prompts,pad.disconnected,pad.build_options,pad.running,g.mode,g.nearby,g.d.rows,g.inside,g.first_steps,pad.layout_version,g.notice_time>0,g.bridge_hud,g.player.ride>=0])
	if marker==stamp: return
	stamp=marker
	for widget in tagged:
		if is_instance_valid(widget):
			var pair=widget.get_meta("keys")
			widget.text=pad.expand(pair[1]) if pad.controller else pair[0]
	var message=pad.tips() if pad.controller and pad.prefs.prompts and not pad.disconnected else ""
	legend.visible=message!=""
	hint.visible=legend.visible
	if not message: return
	var x=640.
	var limit=1060.
	var y=682.
	match g.mode:
		"title": y=596.;x=330.;limit=590.
		"play": y=684. if not g.ui.prompt or not g.ui.prompt.visible else 581.
		"home_store","home_decor": x=868.;limit=790.
		"build": x=799.;limit=872.
		"parents": x=751.;limit=964.;y=685.
		"pause": limit=847.
		"activity": y=685.
	var sz=18
	while g.ui.type.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>limit-36 and sz>14: sz-=1
	var width=minf(limit,g.ui.type.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x+36)
	hint.add_theme_font_size_override("font_size",sz)
	hint.text=message
	hint.size=Vector2(width,32)
	hint.position=Vector2(x-width*.5,y)
	legend.position=hint.position
	legend.size=hint.size
