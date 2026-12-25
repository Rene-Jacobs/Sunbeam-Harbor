extends Control
## Ink illustrations for the journal, signs and matching seals.
const INK=Color("143856")
const SEA=Color("10877f")
const SKY=Color("61ccf3")
const GOLD=Color("ffbf28")
const RED=Color("ea5144")
const WHITE=Color("fffdf4")
const LEAF=Color("64b540")
const BREAD=Color("df8c3d")
var mark:String
func _init(icon:String):
	mark=icon
	mouse_filter=MOUSE_FILTER_IGNORE

func line(points,col:=INK,width:=5.):
	draw_polyline(PackedVector2Array(points),col,width,true)
func shape(points,col):
	draw_colored_polygon(PackedVector2Array(points),col)
func ring(at,r,c):
	draw_circle(at,r,c,true,-1,true)
func _draw():
	draw_set_transform(Vector2.ZERO,0,size/100.)
	match mark:
		"Sun":
			for i in 10:
				var v=Vector2.UP.rotated(TAU*i/10)
				line([Vector2(50,50)+v*32,Vector2(50,50)+v*45],GOLD,7.)
			ring(Vector2(50,50),25,GOLD)
		"Heart":
			for x in [31,69]:ring(Vector2(x,37),23,RED)
			shape([Vector2(11,48),Vector2(89,48),Vector2(50,91)],RED)
		"Flower":
			for i in 6:ring(Vector2(50,50)+Vector2.UP.rotated(i*PI/3)*27,18,Color("ed629b"))
			ring(Vector2(50,50),16,GOLD)
		"Strawberry":
			ring(Vector2(50,46),32,RED)
			shape([Vector2(18,47),Vector2(82,47),Vector2(50,94)],RED)
			for i in 3:
				line([Vector2(50,28),Vector2(25+i*23,11+i%2*5)],LEAF,10)
				ring(Vector2(34+16*i,45+i%2*19),3,WHITE)
		"Lemonade":
			shape([Vector2(19,28),Vector2(81,28),Vector2(70,89),Vector2(30,89)],GOLD)
			line([Vector2(50,74),Vector2(65,13),Vector2(90,13)],RED)
			line([Vector2(17,28),Vector2(83,28)],INK)
			ring(Vector2(27,28),16,LEAF)
			ring(Vector2(27,28),11,GOLD)
		"Sandwich":
			for j in 5:
				draw_rect(Rect2(15-j%2*5,20+j*12,70+j%2*10,12),[BREAD,LEAF,RED,GOLD,BREAD][j])
		"Star":
			var points=[]
			for j in 10:points.append(Vector2(50,52)+Vector2.UP.rotated(PI*j/5)*(45 if j%2==0 else 21))
			shape(points,GOLD)
		"Boat":
			shape([Vector2(46,6),Vector2(46,58),Vector2(9,58)],RED)
			shape([Vector2(54,20),Vector2(54,58),Vector2(88,58)],GOLD)
			shape([Vector2(5,65),Vector2(95,65),Vector2(75,87),Vector2(25,87)],INK)
		"Fish":
			shape([Vector2(5,20),Vector2(44,50),Vector2(5,80)],GOLD)
			ring(Vector2(59,48),31,SEA)
			ring(Vector2(71,43),6,WHITE)
			ring(Vector2(72,43),3,INK)
		"Bell":
			ring(Vector2(50,79),11,INK)
			ring(Vector2(50,39),24,GOLD)
			shape([Vector2(26,37),Vector2(74,37),Vector2(86,75),Vector2(14,75)],GOLD)
		"Key":
			ring(Vector2(31,35),24,GOLD)
			ring(Vector2(31,35),11,WHITE)
			line([Vector2(39,42),Vector2(81,84),Vector2(92,73)],GOLD,11.)
			line([Vector2(63,67),Vector2(75,55)],GOLD,10.)
		"Wrench":
			line([Vector2(19,85),Vector2(69,35)],SEA,16.)
			line([Vector2(55,7),Vector2(47,31),Vector2(69,52),Vector2(91,41)],INK,12.)
		"Mail":
			draw_rect(Rect2(5,20,90,62),WHITE)
			line([Vector2(7,23),Vector2(50,54),Vector2(93,23)],BREAD)
			ring(Vector2(50,56),10,RED)
		"Lens":
			line([Vector2(58,58),Vector2(89,91)],BREAD,15.)
			ring(Vector2(41,39),34,INK)
			ring(Vector2(41,39),25,SKY)
			ring(Vector2(33,30),8,WHITE)
		"Kite":
			line([Vector2(48,65),Vector2(50,84),Vector2(78,91)],INK,3.)
			shape([Vector2(50,3),Vector2(89,32),Vector2(50,77),Vector2(11,32)],RED)
			shape([Vector2(50,3),Vector2(50,77),Vector2(11,32)],GOLD)
			line([Vector2(11,32),Vector2(89,32)],WHITE,3.)
		_:
			for i in 2:
				draw_rect(Rect2(6+i*45,15,43,71),WHITE)
				for j in 4:line([Vector2(14+i*45,30+j*12),Vector2(42+i*45,30+j*12)],SEA,3.)
