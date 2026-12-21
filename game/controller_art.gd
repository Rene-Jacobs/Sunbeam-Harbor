extends Control
## A resolution-independent diagram. It uses physical positions even when the
## player has swapped two actions. The input test lights up raw hardware inputs.
const NAVY=Color("123852")
const TEAL=Color("12847d")
const SHADOW=Color("337993")
const SEA=Color("55d5c4")
const SKY=Color("a0eee0")
const CREAM=Color("fffbed")
const YELLOW=Color("ffcf4b")
const KEYS=["a","b","x","y"]
const COLORS=[Color("70e6ae"),Color("ff947e"),Color("7fc9fc"),YELLOW]
const POSITIONS=[Vector2(0,43),Vector2(43,0),Vector2(-43,0),Vector2(0,-43)]
var pad
var font: Font
var live=false

func _init(controller,face,interactive=false):
	pad=controller
	font=face
	live=interactive
	mouse_filter=MOUSE_FILTER_IGNORE

func _pressed(key:String) -> bool:
	return live and pad.held.get(key,false)

func _pill(center:Vector2,w:float,h:float,col:Color):
	var style=StyleBoxFlat.new()
	style.bg_color=col
	style.set_corner_radius_all(int(minf(w,h)*.5))
	draw_style_box(style,Rect2(center-Vector2(w,h)*.5,Vector2(w,h)))

func _disc(center:Vector2,r:float,col:Color):
	draw_circle(center,r,col,true,-1,true)

func _caption(center:Vector2,words:String,col:Color,sz:int,width:float):
	while sz>11 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:
		sz-=1
	draw_string(font,center+Vector2(-width*.5,(font.get_ascent(sz)-font.get_descent(sz))*.5),words,HORIZONTAL_ALIGNMENT_CENTER,width,sz,col)

func _piece(points:PackedVector2Array,col:Color):
	# Round the silhouette using two short segments per corner.
	for pass_index in 3:
		var next=PackedVector2Array()
		for i in points.size():
			var p=points[i]
			var q=points[(i+1)%points.size()]
			next.append(p.lerp(q,.25))
			next.append(p.lerp(q,.75))
		points=next
	draw_colored_polygon(points,col)
	points.append(points[0])
	draw_polyline(points,col,1.2,true)

func _shell():
	_piece(PackedVector2Array([Vector2(62,70),Vector2(438,70),Vector2(473,148),
		Vector2(498,303),Vector2(459,338),Vector2(411,328),Vector2(342,243),
		Vector2(158,243),Vector2(89,328),Vector2(41,338),Vector2(2,303),Vector2(27,148)]),NAVY)
	_piece(PackedVector2Array([Vector2(68,73),Vector2(432,73),Vector2(469,145),
		Vector2(492,301),Vector2(457,331),Vector2(415,322),Vector2(345,235),
		Vector2(155,235),Vector2(85,322),Vector2(43,331),Vector2(8,301),Vector2(31,145)]),TEAL)
	_piece(PackedVector2Array([Vector2(68,71),Vector2(432,71),Vector2(468,144),
		Vector2(487,280),Vector2(454,317),Vector2(415,309),Vector2(345,220),
		Vector2(155,220),Vector2(85,309),Vector2(46,317),Vector2(13,280),Vector2(32,144)]),SEA)
	_piece(PackedVector2Array([Vector2(70,71),Vector2(430,71),Vector2(466,144),
		Vector2(449,216),Vector2(389,207),Vector2(337,230),Vector2(163,230),
		Vector2(111,207),Vector2(51,216),Vector2(34,144)]),SKY)
	for x in [65,435]:
		for i in 3:
			for j in 2:
				_disc(Vector2(x+10*j-5,250+10*i),2.55,TEAL)
	_disc(Vector2(250,166),22,NAVY)
	_disc(Vector2(250,166),18,CREAM)
	var pivot=Vector2(250,166)
	for i in 8:
		var ray=Vector2.UP.rotated(PI*i/4.0)
		draw_line(pivot+10*ray,pivot+14*ray,YELLOW,2.4,true)
	_disc(pivot,8,YELLOW)

func _shoulders(left:bool):
	var trigger="lt" if left else "rt"
	var bumper="lb" if left else "rb"
	var value=(pad.raw_lt if left else pad.raw_rt) if live else 0.0
	var a=Vector2(132 if left else 368,25)
	_pill(a,91,39,NAVY)
	_pill(a,82,31,YELLOW if value>.4 or _pressed(trigger) else SHADOW)
	_caption(a,pad.physical(trigger),NAVY if value>.4 or _pressed(trigger) else CREAM,20,70)
	var b=Vector2(126 if left else 374,62)
	_pill(b,136,41,NAVY)
	_pill(b,125,32,YELLOW if _pressed(bumper) else CREAM)
	_caption(b,pad.physical(bumper),NAVY,19,108)

func _stick(at:Vector2,id:String):
	var v=Vector2.ZERO
	if live: v=pad.raw_left if id=="ls" else pad.raw_right
	_disc(at,46,TEAL)
	_disc(at,42,NAVY)
	_disc(at,36,SHADOW)
	var pos=at+v.limit_length(1)*12.5
	_disc(pos,30,NAVY)
	_disc(pos,26,YELLOW if _pressed(id) else Color("335d78"))
	draw_arc(pos,22,0,TAU,40,Color("729db0"),1.5,true)
	_caption(pos,("L3" if id=="ls" else "R3") if pad.family=="PlayStation" else id.to_upper(),NAVY if _pressed(id) else CREAM,17,42)

func _direction(at:Vector2):
	_disc(at,47,SEA)
	_pill(at,85,32,NAVY)
	_pill(at,32,85,NAVY)
	for i in 4:
		var v=Vector2.UP.rotated(i*PI/2)
		var side=v.orthogonal()
		var down=_pressed(["up","right","down","left"][i])
		var p=at+v*27
		if down: _disc(p,12,YELLOW)
		draw_colored_polygon(PackedVector2Array([p+v*7,p+side*7-v*5,p-side*7-v*5]),NAVY if down else CREAM)

func _face(at:Vector2,id:String,color:Color):
	_disc(at+Vector2(0,3),22,TEAL)
	_disc(at,22,NAVY)
	_disc(at,18,CREAM if _pressed(id) else color)
	if _pressed(id): draw_arc(at,23,0,TAU,36,YELLOW,4,true)
	if pad.family!="PlayStation":
		_caption(at,pad.physical(id),NAVY,24,31)
		return
	match id:
		"a":
			draw_line(at-Vector2(8,8),at+Vector2(8,8),NAVY,3.6,true)
			draw_line(at-Vector2(8,-8),at+Vector2(8,-8),NAVY,3.6,true)
		"b": draw_arc(at,10,0,TAU,32,NAVY,3.6,true)
		"x": draw_rect(Rect2(at-Vector2(9,9),Vector2(18,18)),NAVY,false,3.5,true)
		"y": draw_polyline(PackedVector2Array([at+Vector2.UP*11,at+Vector2(10,8),at+Vector2(-10,8),at+Vector2.UP*11]),NAVY,3.4,true)

func _draw():
	var scale_factor=minf(size.x/500.,size.y/340.)
	draw_set_transform((size-Vector2(500,340)*scale_factor)*.5,0,Vector2.ONE*scale_factor)
	_shoulders(true)
	_shoulders(false)
	_shell()
	var ps=pad.family=="PlayStation"
	var top=Vector2(107,151)
	var bottom=Vector2(176,209)
	_direction(top if ps else bottom)
	_stick(bottom if ps else top,"ls")
	_stick(Vector2(324,209),"rs")
	for id in ["view","start"]:
		var p=Vector2(205 if id=="view" else 295,113)
		_pill(p,78,33,NAVY)
		if _pressed(id): _pill(p,72,27,YELLOW)
		_caption(p,pad.physical(id),NAVY if _pressed(id) else CREAM,16,68)
	for i in 4:
		var color=[COLORS[2],COLORS[1],Color("fbabcf"),COLORS[0]][i] if ps else COLORS[i]
		_face(Vector2(397,151)+POSITIONS[i],KEYS[i],color)
