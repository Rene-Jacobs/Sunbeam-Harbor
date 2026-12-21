extends RefCounted
## Installation-wide controls. The hub owns the input state, file and action map.
## A remap swaps two slots and keeps every action reachable, including Back.
const Diagram=preload("res://controller_art.gd")
const TABS=["ctl_main","ctl_guide","ctl_remap","ctl_test"]
const TITLES=["Camera & sticks","Button guide","Swap buttons","Input test"]
const ORDER=["a","b","x","y","ls","rs","lb","rb","lt","rt","view","start"]
const ACTIONS={
	"a":"Jump / choose","b":"Go back","x":"Talk / use","y":"Open bag",
	"ls":"Toggle run","rs":"Recenter","lb":"Previous","rb":"Next",
	"lt":"Remove block","rt":"Place block","view":"Map / hold for help","start":"Pause"
}
const ADJUST={
	"horizontal":["Look left / right",5,100,5], "vertical":["Look up / down",5,100,5],
	"dead_left":["Move deadzone",0,45,1], "dead_right":["Look deadzone",0,45,1],
	"delay":["Recenter delay",0.5,4.0,0.5], "distance":["Camera distance",3.4,7.85,0.25]
}
const TOGGLES={
	"assist":"Camera mode","follow":"Auto follow","auto_run":"Automatic running",
	"invert":"Invert up / down","vibration":"Vibration","prompts":"Button prompts"
}
const FOAM=Color("e5f7f3")
const PALE=Color("e4f0f6")
const CORAL=Color("a43a16")
var g
var u
var pad
var selected:=""
var other:=""
var status:=""
var stamp:=""
var live_art
var live_keys
var bars:=[]
var timer:=0.0

func setup(game):
	g=game
	u=g.ui
	pad=g.pad

func _button(words,x,y,w,h,id,bg,sz=20,first=false):
	var b=u.btn(words,x,y,w,h,"ctl_"+id,bg,sz)
	if first: b.set_meta("first",true)
	return b

func _fit(label,sz:int,width:float):
	while sz>13 and label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:
		sz-=1
	label.add_theme_font_size_override("font_size",sz)
	label.clip_text=true
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS

func _text(words,x,y,w,h,sz,col,center=false):
	var label=u.txt(str(words),x,y,w,h,sz,col,center)
	_fit(label,sz,w-3)
	return label

func _version() -> String:
	# Quick help uses a separate UI layer. Rebuild the live input view after
	# leaving it, even if the active controller has not changed.
	return str(g.ui.get_instance_id())+"|"+pad.device_name+"|"+pad.family+"|"+str(pad.layout_version)

func _show(mode):
	if mode!="ctl_confirm":
		selected=""
		other=""
	status=""
	g.show_mode(mode)

func page(step:int):
	if pad.quick_help or g.mode not in TABS or selected: return
	_show(TABS[posmod(TABS.find(g.mode)+step,TABS.size())])

func back():
	if pad.quick_help:
		pad.close_help()
	elif g.mode=="ctl_confirm":
		_show("ctl_remap" if selected else "ctl_main")
	elif g.mode=="ctl_main":
		var destination=g.parent_menu
		_show("settings")
		g.parent_menu=destination
	elif selected:
		_show("ctl_remap")
	else:
		_show("ctl_main")

func _persist(text:String):
	status=text if pad.save_settings() else "Could not save. Check that this computer has free space."
	u.render(g)

func restore():
	if pad.quick_help: return
	pad.reset_settings()
	selected=""
	other=""
	status="Default controls restored."
	g.show_mode("ctl_main")

func _say_key(key:String):
	# A speech engine can silently skip symbols such as the Switch minus key.
	return pad.text(key).replace("−","minus").replace("+","plus")

func action(id:String):
	if id in TABS:
		_show(id)
		return
	match id:
		"ctl_back": back()
		"ctl_hear":
			g.say("Move with the left stick. Look with the right stick. Press %s to jump. Press %s to talk or pick things up. Press %s for your bag. Press %s for the map."%[_say_key("a"),_say_key("x"),_say_key("y"),_say_key("view")],true)
		"ctl_defaults":
			selected=""
			other=""
			_show("ctl_confirm")
		"ctl_apply":
			if g.mode!="ctl_confirm": return
			if not selected:
				restore()
			elif selected in ORDER and other in ORDER and selected!=other:
				var key=pad.bindings[selected]
				pad.bindings[selected]=pad.bindings[other]
				pad.bindings[other]=key
				selected=""
				other=""
				g.show_mode("ctl_remap")
				_persist("Swapped. Choose two actions to swap again.")
		_:
			var key=id.get_slice("/",1)
			if id.begins_with("ctl_tab/") and key in TABS:
				_show(key)
			elif id.begins_with("ctl_swap/") and key in ORDER:
				if selected=="" or selected==key:
					selected=key if selected=="" else ""
					status=""
					u.render(g)
				else:
					other=key
					_show("ctl_confirm")
			elif id.begins_with("ctl_toggle/") and key in TOGGLES:
				pad.prefs[key]=not pad.prefs[key]
				var note="Saved on this computer."
				if key=="vibration" and pad.prefs.vibration: note="Vibration works on supported controllers."
				if key in ["assist","follow"] and not pad.prefs.assist: note="Manual camera uses the right stick. Auto follow waits until assisted mode."
				_persist(note)
			elif (id.begins_with("ctl_less/") or id.begins_with("ctl_more/")) and key in ADJUST:
				var range_info=ADJUST[key]
				var diff=range_info[3]*(-1 if id.begins_with("ctl_less/") else 1)
				var next=clamp(pad.prefs[key]+diff,range_info[1],range_info[2])
				pad.prefs[key]=snappedf(next,.01) if key in ["delay","distance"] else int(next)
				_persist("A higher deadzone ignores more small stick movements." if key.begins_with("dead") else "Saved on this computer.")

func draw():
	u=g.ui
	stamp=_version()
	bars.clear()
	live_art=null
	live_keys=null
	u.card(0,0,1280,720,Color("08233da9"),0,0)
	if g.mode=="ctl_confirm":
		_confirmation()
		return
	u.card(52,34,1176,625,u.PAPER,30,8)
	u.txt("Controller guide" if pad.quick_help else "Controls",86,46,417,61,37,u.INK,false,true)
	u.card(512,54,497,44,u.INK,22,0)
	u.card(529,69,14,14,u.MINT if pad.device_name else u.GOLD,7,0)
	var name="Connected   •   "+pad.device_name if pad.device_name else "No controller connected   •   Xbox layout"
	_text(name,553,54,438,44,17,u.PAPER)
	_button("Back",1040,51,154,48,"back",u.GOLD,21)
	if pad.quick_help:
		u.card(86,119,1108,51,u.INK,18,0)
		_text("Use the left stick or direction pad to move the yellow outline. Choose the button you want.",102,119,1076,51,20,u.PAPER,true)
	else:
		for i in TABS.size():
			# Keep the test tab selected so the confirm button can light up
			# safely without closing the input test.
			_button(TITLES[i],86+i*281,119,265,50,"tab/"+TABS[i],u.TIDE if g.mode==TABS[i] else u.MINT,20,g.mode=="ctl_test" and TABS[i]=="ctl_test")
	match g.mode:
		"ctl_main": _settings()
		"ctl_guide": _guide()
		"ctl_remap": _remap()
		"ctl_test": _test()

func tick(delta):
	if not g.mode.begins_with("ctl_"): return
	timer-=delta
	if timer>0: return
	timer=.04
	if _version()!=stamp:
		u=g.ui
		u.render(g)
	elif g.mode=="ctl_test" and is_instance_valid(live_art):
		_live()

func _settings():
	var left=["assist","horizontal","vertical","invert","distance","delay"]
	var right=["follow","auto_run","dead_left","dead_right","prompts","vibration"]
	for column in 2:
		var x=86+column*562
		u.card(x,194,546,379,u.MILK,21,0)
		_text("Camera & sensitivity" if column==0 else "Movement & feedback",x+20,198,505,46,22,u.TIDE)
		for row in 6:
			var key=left[row] if column==0 else right[row]
			var y=247+row*53
			if key in TOGGLES:
				_text(TOGGLES[key],x+20,y,285,43,20,u.INK)
				var on=pad.prefs[key]
				var word=("Assisted" if on else "Manual") if key=="assist" else ("On" if on else "Off")
				_button(word,x+309,y,217,42,"toggle/"+key,u.MINT if on else PALE,19,key=="assist")
			else:
				_text(ADJUST[key][0],x+20,y,273,43,20,u.INK)
				_button("−",x+309,y,54,42,"less/"+key,FOAM,25)
				_button("+",x+472,y,54,42,"more/"+key,FOAM,24)
				var value=pad.prefs[key]
				var label="%d%%"%value
				if key=="delay": label="%.1f s"%value
				if key=="distance": label="%.2f"%value
				_text(label,x+365,y,105,43,20,u.INK,true)
	_text(status if status else "You can switch between the controller and keyboard at any time.",91,587,744,51,18,u.BLUE)
	_button("Restore defaults   •   F9",849,588,345,47,"defaults",u.GOLD)

func _legend(key:String,description:String,x,y):
	var is_pair=key in ["lb","lt"]
	var label=pad.text(key) if key in ORDER else key
	if is_pair: label+=" / "+pad.text("rb" if key=="lb" else "rt")
	u.card(x,y,111,40,FOAM,15,0)
	_text(label,x+5,y,101,40,18,u.TIDE,true)
	_text(description,x+123,y,172,40,19,u.INK)

func _guide():
	u.place(Diagram.new(pad,u.type),389,188,502,338)
	var left=[["Left stick","Move"],["Right stick","Look around"],["ls","Toggle run"],["rs","Recenter"],["view","Open map"],["start","Pause"]]
	var right=[["a","Jump / choose"],["x","Talk / use"],["b","Go back"],["y","Open bag"],["lb","Previous / next"],["lt","Remove / build"]]
	for i in 6:
		_legend(left[i][0],left[i][1],86,200+i*54)
		_legend(right[i][0],right[i][1],905,200+i*54)
	u.card(86,530,1108,51,u.INK,16,0)
	_text("Direction pad       ↑   Math            ↓   Pets            ←   Hear            →   Face clue",110,530,1060,51,21,u.PAPER,true)
	_text("For help anywhere, hold %s on the controller or press F1."%pad.text("view"),90,592,812,45,19,u.BLUE)
	_button("Hear guide",924,592,270,46,"hear",u.GOLD,20,true)

func _remap():
	var words="Pick two actions to trade their buttons."
	if status: words=status
	if selected: words="Now choose an action to swap with “"+ACTIONS[selected]+"”."
	_text(words,95,184,1090,47,21,u.INK,true)
	for i in ORDER.size():
		var key=ORDER[i]
		var y=243+int(i/3)*78
		var x=86+(i%3)*376
		var caption=pad.text(key)+"     "+ACTIONS[key]
		var b=_button(caption,x,y,356,61,"swap/"+key,u.GOLD if selected==key else u.MINT,20,i==0)
		_fit(b,20,322)
	if selected:
		_text("Both actions will still have a button. You can review the swap first.",91,576,776,51,18,u.BLUE)
		_button("Cancel swap",905,578,289,47,"back",u.GOLD)
	else:
		_text("The sticks and direction pad stay in place. Restore the original buttons at any time.",91,576,781,51,18,u.BLUE)
		_button("Restore defaults",905,578,289,47,"defaults",u.GOLD)

func _confirmation():
	u.card(221,142,838,416,u.PAPER,27,8)
	var swap=selected!=""
	u.txt("Swap two buttons?" if swap else "Restore default controls?",249,174,782,63,36,u.INK,true,true)
	if swap:
		for i in 2:
			var key=selected if i==0 else other
			var x=265+392*i
			u.card(x,254,358,112,FOAM,20,0)
			_text(ACTIONS[key],x+5,263,348,41,23,u.INK,true)
			_text(pad.text(key)+"   →   "+pad.text(other if i==0 else selected),x+5,305,348,42,24,u.TIDE,true)
		_text("These buttons change in menus and during play.",268,382,744,39,20,u.BLUE,true)
	else:
		_text("Camera, stick and button settings will return to their original values.",257,270,766,41,20,u.INK,true)
		_text("Your game and learning progress stay the same.",257,330,766,41,20,u.TIDE,true)
	_button("Cancel",285,452,330,64,"back",u.GOLD,22,true)
	_button("Swap buttons" if swap else "Restore defaults",665,452,330,64,"apply",u.MINT,22)

func _test():
	live_art=u.place(Diagram.new(pad,u.type,true),94,207,505,343)
	u.card(614,193,580,374,u.MILK,22,0)
	_text("Stick and trigger movement",639,211,532,42,23,u.TIDE)
	var captions=["Left stick","Right stick","Left trigger","Right trigger"]
	for i in 4:
		var y=275+i*57
		_text(captions[i],639,y,155,37,19,u.INK)
		u.card(796,y+9,276,21,PALE,10,0)
		var meter=u.card(796,y+9,0,21,u.TIDE,10,0)
		var num=_text("100%",1080,y,91,37,20,u.INK,true)
		bars.append([meter,num])
	live_keys=_text("Press a button",636,505,534,42,21,u.BLUE,true)
	_text("Move the sticks or press a button. The picture lights up as you play.",91,579,1098,57,20,u.BLUE,true)
	_live()

func _live():
	live_art.queue_redraw()
	var samples=[pad.raw_left.length(),pad.raw_right.length(),pad.raw_lt,pad.raw_rt]
	for i in 4:
		var ratio=clampf(samples[i],0.,1.)
		bars[i][0].size.x=276.*ratio
		bars[i][1].text="%d%%"%roundi(ratio*100.)
	var down=[]
	for key in pad.held:
		if pad.held[key]:
			down.append(pad.physical(key) if key in ORDER else str(key).capitalize())
	live_keys.text="   •   ".join(down) if down else ("Ready" if pad.device_name else "Connect a controller to try it.")
	_fit(live_keys,21,528)
