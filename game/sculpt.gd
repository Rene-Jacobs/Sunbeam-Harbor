extends "res://props.gd".Paint
## Cross sections along a spine. Diameters in ball(), radii in loft() and sweep().
## Normals follow changes in both curvature and girth, including at the seam.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO

# Keep the detail budget on outlines. Studs, spots and fingertip pads only
# cover a few pixels at the normal camera distance.
func ball(at:Vector3,size:Vector3,color:Color,rotation:=Vector3.ZERO,segments:=14) -> void:
	var diameter=size[size.max_axis_index()]
	var cap=10 if diameter<.09 else (14 if diameter<.18 else 26)
	super.ball(at,size,color,rotation,mini(segments,cap))

func loft(rows:Array, color:Color, sides:=28, steps:=3) -> void:
	var path: Array[Vector3]=[]
	var widths: Array[Vector2]=[]
	for r in rows:
		path.append(Vector3(r[3] if r.size()>3 else 0,r[0],r[4] if r.size()>4 else 0))
		widths.append(Vector2(r[1],r[2]))
	sweep(path,widths,color,sides,steps,true)

func sweep(path:Array, radii:Array, color:Color, sides:=16, steps:=3, upright:=false) -> void:
	var start=points.size()
	var end=path.size()-1
	var axis=X
	var centers: Array[Vector3]=[]
	var sizes: Array[Vector2]=[]
	for i in end:
		var a=maxi(0,i-1)
		var b=mini(end,i+2)
		for j in steps:
			var f=float(j)/steps
			centers.append(path[i].cubic_interpolate(path[i+1],path[a],path[b],f))
			sizes.append(radii[i].cubic_interpolate(radii[i+1],radii[a],radii[b],f))
	centers.append(path[end])
	sizes.append(radii[end])
	var last=centers.size()-1
	for i in centers.size():
		var tangent=Y if upright else (centers[mini(last,i+1)]-centers[maxi(0,i-1)]).normalized()
		if absf(tangent.dot(axis))>.995: axis=Y if absf(tangent.y)<.9 else Z
		var across=axis.cross(tangent).normalized()
		axis=tangent.cross(across)
		for j in sides:
			var angle=TAU*j/sides
			points.append(centers[i]+axis*cos(angle)*maxf(.0001,sizes[i].x)+across*sin(angle)*maxf(.0001,sizes[i].y))
			colors.append(color)
	for i in centers.size():
		var k=start+i*sides
		for j in sides:
			var a=k+j
			var b=k+(j+1)%sides
			var around=points[b]-points[k+posmod(j-1,sides)]
			var along=points[a+(sides if i<last else 0)]-points[a-(sides if i else 0)]
			normals.append(along.cross(around).normalized())
			if i<last:
				indices.append_array(PackedInt32Array([a,b,a+sides,b,b+sides,a+sides]))

func line(path:Array, width:float, color:Color, tip:=1.0, sides:=8) -> void:
	var radii=[]
	for i in path.size():
		radii.append(Vector2.ONE*width*lerpf(1.,tip,float(i)/(path.size()-1)))
	sweep(path,radii,color,sides,2)
	ball(path[0],Vector3.ONE*width*2.,color,O,sides)
	ball(path[-1],Vector3.ONE*width*tip*2.,color,O,sides)

func buckle(at:Vector3,w:float,h:float,col:Color,thick:=.009) -> void:
	for s in [-1,1]:
		box(at+Y*h*s*.5,Vector3(w+thick,thick*2,thick*2),col,thick)
		box(at+X*w*s*.5,Vector3(thick*2,h,thick*2),col,thick)

func daisy(at:Vector3,r:float) -> void:
	for i in 6:
		var a=i*TAU/6
		ball(at+Y.rotated(Z,a)*r*.65,Vector3(.58,1,.36)*r,Color("fff9ee"),Z*a,10)
	ball(at-Z*r*.2,Vector3.ONE*r*.79,Color("ffb617"))

func star(at:Vector3,r:float,col:Color) -> void:
	for i in 5:
		var axis=Y.rotated(Z,i*TAU/5)
		rod(at,at+axis*r,r*.43,col,.003,8)
	ball(at,Vector3(r,r,.04),col)

## Project a flat marking onto the nearest point of a curved surface.
func marking(target:Vector3, radius:float, color:Color, surface_size:int) -> void:
	var nearest=0
	var distance=INF
	for i in surface_size:
		var d=points[i].distance_squared_to(target)
		if d<distance:
			nearest=i
			distance=d
	var n=normals[nearest]
	var start=points.size()
	ball(points[nearest]-n*.006,Vector3(radius*2,radius*2,.017),color,Quaternion(Z,n).get_euler(),20)
	for i in range(start,points.size()):
		normals[i]=n
