extends Control
## Tiny catalog drawings remain readable at laptop resolutions.
const F=preload("res://furniture.gd")
const O=Vector2.ZERO
const X=Vector2.RIGHT
const Y=Vector2.DOWN
var id: String

func _init(item: String):
	id=item
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(68,68)

func bar(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func dot(x,y,r,c):
	draw_circle(Vector2(x,y),r,c,true,-1,true)

func poly(points,c):
	draw_colored_polygon(PackedVector2Array(points),c)

func petals(x,y,s):
	for n in 6:
		draw_circle(Vector2(x,y)+Y.rotated(n*TAU/6)*s,s*.732,F.CREAM)
	dot(x,y,s*.77,F.GOLD)

func _draw():
	draw_set_transform(size*.5)
	match id:
		"rug","moon_rug","rainbow_rug":
			for i in range(-2,3):
				bar(-32,8*i-1,64,3,F.BRASS)
			bar(-27,-21,54,42,F.SEA)
			bar(-24,-18,48,36,F.LILAC if id=="moon_rug" else F.TEAL)
			if id=="moon_rug":
				dot(0,0,13,F.SUN);dot(5,-3,11,F.LILAC)
				dot(16,10,2,F.CREAM)
			elif id=="rug":
				bar(-20,-13,40,3,F.CREAM);bar(-20,10,40,3,F.CREAM)
				for i in [-1,0,1]: poly([X*i*13-X*6,X*i*13+Y*6,X*i*13+X*6,X*i*13-Y*6],F.SUN)
			else:
				for i in 4:
					draw_arc(Y*7,18-i*4,PI,TAU,30,[F.RED,F.GOLD,F.CREAM,F.SKY][i],4,true)
		"lamp","floor_lamp":
			bar(-4,-4,8,25,F.OAK)
			bar(-15,19,30,6,F.TEAL)
			var h=6 if id=="lamp" else -2
			dot(0,h,9,F.SUN)
			poly([Vector2(-23,h),Vector2(-15,h-24),Vector2(15,h-24),Vector2(23,h)],F.TEAL if id=="lamp" else F.RED)
			petals(0,h-11,6)
			bar(-22,h,44,3,F.GOLD)
		"daisy","fern":
			for i in range(-1,2):
				var x=i*15
				var y=-16+abs(i)*9
				draw_line(Y*11,Vector2(x,y),F.LEAF,7,true)
				if id=="daisy":
					dot(x,y,11,F.GOLD)
					petals(x,y,6)
				else:
					dot(x,y,10,F.GREEN if i else F.LEAF)
					dot(x/2,y+8,9,F.LEAF)
			poly([Vector2(-17,6),Vector2(17,6),Vector2(12,26),Vector2(-12,26)],F.RED)
			bar(-20,3,40,7,F.OAK)
		"chair","stool":
			if id=="chair":
				bar(-21,-23,42,31,F.TEAL)
				dot(-9,-11,3,F.SUN);dot(9,-11,3,F.SUN)
				bar(-20,0,40,7,F.CREAM)
			for i in [-1,1]:
				bar(i*16-3,12,6,14,F.OAK)
				if id=="chair":bar(i*20-4,-5,8,16,F.SEA)
			bar(-24,6,48,9,F.SEA)
			if id=="stool":bar(-24,4,48,5,F.GOLD)
		"table":
			for i in [-1,1]:bar(i*17-3,6,6,20,F.OAK)
			bar(-29,-3,58,10,F.WOOD)
			dot(-8,-13,10,F.TEAL);dot(-7,-24,3,F.GOLD)
			draw_arc(-X*17-Y*13,6,0,TAU,20,F.SEA,3,true)
			bar(9,-14,12,11,F.RED)
		"bubble_machine":
			dot(0,9,19,F.TEAL);bar(-10,-12,20,7,F.GOLD)
			for i in 3:
				var x=[-12,13,3][i]
				var y=[-18,-19,-28][i]
				dot(x,y,7,[F.PINK,F.SKY,F.LILAC][i])
				dot(x-2,y-1,2,F.CREAM)
			for i in [-1,0,1]:dot(9*i,9,3,F.SUN)
		"music_box":
			bar(-20,6,40,19,F.SEA);bar(-21,3,42,5,F.GOLD)
			dot(-2,-5,10,F.GOLD);dot(6,-10,7,F.GOLD)
			bar(9,-10,8,4,F.RED);dot(8,-12,1.5,F.INK)
			poly([Vector2(-20,-17),Vector2(0,-29),Vector2(20,-17)],F.RED)
			draw_arc(X*22+Y*13,5,-PI*.5,PI*.5,12,F.BRASS,3)
		"treasure","toy_box":
			if id=="treasure":
				bar(-24,-21,48,17,F.OAK);bar(-22,-19,44,13,F.WOOD)
			for i in 3:
				dot(-14+i*14,-3-i%2*6,10,F.GOLD if id=="treasure" else [F.SKY,F.RED,F.GOLD][i])
			bar(-25,-1,50,22,F.OAK if id=="treasure" else F.TEAL)
			bar(-25,-1,50,5,F.GOLD);bar(-5,4,10,10,F.GOLD)
		"bed","pet_tent":
			if id=="pet_tent":
				poly([Vector2(-27,17),Vector2(0,-29),Vector2(27,17)],F.TEAL)
				poly([Vector2(-17,17),Vector2(0,-13),Vector2(17,17)],F.INK)
			draw_set_transform(Vector2(34,48 if id=="pet_tent" else 34),0,Vector2(1.,.56))
			dot(0,3,28,F.SEA);dot(0,-2,27,F.TEAL);dot(0,-3,20,F.CREAM)
			dot(0,0,8,F.OAK)
			for i in [-1,0,1]:dot(9*i,-12+abs(i)*3,4,F.OAK)
		"toy":
			dot(0,0,24,F.RED)
			for i in 3:
				draw_arc(O,12,i*TAU/3,i*TAU/3+1,28,[F.CREAM,F.GOLD,F.TEAL][i],23,true)
			dot(0,0,5,F.CREAM);dot(9,-12,4,F.CREAM)
		"shell_crown":
			for i in [-1,0,1]:
				var c=X*i*16
				poly([c-X*9+Y*16,c-Y*(24-abs(i)*7),c+X*9+Y*16],F.GOLD)
				dot(i*16,-23+abs(i)*7,5,F.PINK)
			bar(-25,11,50,9,F.BRASS);dot(0,9,6,F.PINK)
		"sun_art","fish_art","shell_frame":
			bar(-28,-21,56,42,F.OAK)
			bar(-24,-17,48,34,F.SKY)
			if id=="fish_art":
				dot(4,0,12,F.RED);dot(9,-3,2,F.INK)
				poly([Vector2(-18,-11),Vector2(-4,0),Vector2(-18,11)],F.RED)
			else:
				dot(4,-3,11,F.GOLD)
				bar(-24,1,48,16,F.SEA)
				bar(-13,4,24,2,F.CREAM)
				if id=="shell_frame":
					for i in range(-2,3): dot(i*11,15,6,F.CREAM if i%2 else F.PINK)
