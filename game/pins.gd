extends Control
## One set of handmade map symbols doubles as a picture key for early readers.
var which:String
const RED=Color("f45147")
const TIDE=Color("139384")
const INK=Color("173857")
const MILK=Color("fffaf1")
const HONEY=Color("ffb12b")
const BLUE=Color("297bac")
const PINK=Color("f6639b")

func _init(icon):
	which=icon
	mouse_filter=MOUSE_FILTER_IGNORE
func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)
func line(x,y,w,h,c,r=3):
	draw_line(Vector2(x,y),Vector2(w,h),c,r,true)
func dot(x,y,r,c):
	draw_circle(Vector2(x,y),r,c,true,-1,true)
func tri(a,b,c,color):
	draw_colored_polygon(PackedVector2Array([a,b,c]),color)
func _draw():
	draw_set_transform(Vector2.ZERO,0.,size/40.)
	match which:
		"pets":
			for p in [Vector2(5,17),Vector2(14,9),Vector2(25,8),Vector2(34,16)]: dot(p.x,p.y,4.6,INK)
			dot(20,24,8,INK);dot(14,29,7,INK);dot(25,29,7,INK)
			dot(17,26,3,PINK);dot(23,26,3,PINK)
			tri(Vector2(14,27),Vector2(26,27),Vector2(20,33),PINK)
		"mail":
			box(2,7,36,27,RED);box(4,10,32,21,MILK)
			line(3,10,20,23,RED);line(37,10,20,23,RED)
			dot(20,23,5,HONEY)
		"story":
			box(12,14,16,23,MILK);box(12,19,16,6,RED);box(12,30,16,6,RED)
			box(9,13,22,4,INK);box(14,6,12,7,HONEY)
			tri(Vector2(8,7),Vector2(20,0),Vector2(32,7),RED)
			line(4,9,10,10,HONEY);line(30,10,36,9,HONEY)
		"shop":
			box(5,11,30,25,BLUE);box(9,16,22,12,MILK);box(5,31,30,4,INK)
			for i in 5:
				var fill=RED if i%2==0 else MILK
				box(2.5+7*i,5,7.1,9,fill);dot(6+7*i,14,3.5,fill)
		"home":
			box(6,16,28,20,TIDE);box(16,23,8,13,MILK);dot(20,16,4,HONEY)
			tri(Vector2(1,16),Vector2(20,1),Vector2(39,16),RED)
		"picnic":
			draw_arc(Vector2(20,16),11,PI,TAU,16,INK,3,true)
			box(5,16,30,19,Color("bf6533"));box(3,14,34,6,HONEY)
			for i in 3:
				for j in 2:box(12+5*i,17+5*j,5,5,RED if (i+j)%2 else MILK)
			line(8,31,32,31,HONEY,2)
		"beach":
			for i in range(-2,3):
				var a=Vector2(20,30)
				var b=a+Vector2(sin(i*.4),-cos(i*.4))*19.
				line(20,30,b.x,b.y,PINK,9)
				dot(b.x,b.y,5.3,PINK)
				line(a.x,a.y,b.x,b.y,Color("ffced1"),1.8)
			dot(20,31,6,MILK);dot(20,30,4,Color("86defb"))
		"free":
			dot(20,20,18,INK);dot(20,20,14,MILK)
			tri(Vector2(29,8),Vector2(15,17),Vector2(25,23),RED)
			tri(Vector2(11,32),Vector2(15,17),Vector2(25,23),BLUE)
			dot(20,20,3,HONEY)
