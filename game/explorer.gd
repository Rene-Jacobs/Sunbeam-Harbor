extends CharacterBody3D

var model=preload("res://avatar.gd").new()
var cam=Camera3D.new()
var yaw:=0.0
var pitch:=.39
var distance:=5.55
var zoom:=5.55
var grace:=0.0
var loft:=0.0
var jump:=false
var steer:=Vector2.ZERO
var ride:=-1.0
var aim_height:=1.24
var lean:=0.0
var turn_rate:=0.
var once:=false
var pad

func wear(selection:Dictionary):
	var index=model.Roster.IDS.find(selection.id)
	var colors=selection.colors.get(selection.id,[0,0])
	if index==model.kind and colors==model.colors: return
	var next=preload("res://avatar.gd").new()
	next.kind=index
	next.colors=colors.duplicate()
	next.rotation.y=model.rotation.y
	next.visible=model.visible
	model.free()
	model=next
	if is_inside_tree(): add_child(model)

func _ready():
	add_child(model)
	var shape=CapsuleShape3D.new()
	shape.radius=.36
	shape.height=1.77
	var col=CollisionShape3D.new()
	col.shape=shape
	col.position.y=.886
	add_child(col)
	floor_snap_length=.36
	cam.top_level=true
	cam.near=.04
	cam.fov=56
	cam.far=260
	add_child(cam)
	cam.current=true
	position=Vector3(0,.01,14)

func turn(dx,dy):
	yaw-=dx
	pitch=clampf(pitch+dy,.06,1.05)

func face(target):
	var dir=target-position
	yaw=atan2(-dir.x,-dir.z)
	pitch=.39

func walk(dt):
	var v=steer
	var analog=false
	if v==Vector2.ZERO:
		v=Input.get_vector("island_left","island_right","island_up","island_down") if pad else Vector2.ZERO
		if pad and not v:
			v=pad.move_stick()
			analog=true
		if Input.is_key_pressed(KEY_Q): yaw+=dt*2.25
		if Input.is_key_pressed(KEY_R): yaw-=dt*2.25
	var dir=Vector3(v.x,0,v.y).normalized().rotated(Vector3.UP,yaw)
	var speed=7.25 if Input.is_key_pressed(KEY_SHIFT) else 4.25
	if analog:
		var amount=v.length()
		speed=7.25*amount if pad.prefs.auto_run else 4.25*amount
		if pad.running:speed=7.25*minf(1.,amount*1.6)
	if position.z< -3 and position.z> -16.3 and absf(position.x)<3.1:
		speed=3.75*minf(v.length()*1.32,1.) if analog else 3.75
	var accel=48. if not v else 38.
	if v and is_on_floor() and absf(angle_difference(model.rotation.y,atan2(-dir.x,-dir.z)))>1.4:
		speed*=.73
	velocity.x=move_toward(velocity.x,dir.x*speed,dt*accel)
	velocity.z=move_toward(velocity.z,dir.z*speed,dt*accel)
	velocity.y-=dt*23
	grace=.13 if is_on_floor() else maxf(0,grace-dt)
	if jump and grace>0:
		velocity.y=8.6
		grace=0
	jump=false
	move_and_slide()
	var before=model.rotation.y
	var actual=get_real_velocity()
	# Turn only the visible rig. The player capsule keeps its original response.
	if v.length()>.05:
		var angle=angle_difference(before,atan2(-dir.x,-dir.z))
		var response=18.7 if model.kind==2 else 16.
		var wanted=clampf(angle*response,-14.,14.)
		turn_rate=move_toward(turn_rate,wanted,dt*(138. if model.kind==2 else 116.))
		var amount=clampf(turn_rate*dt,-absf(angle),absf(angle))
		if angle*amount>0.:model.rotation.y=before+amount
	else:turn_rate=move_toward(turn_rate,0.,dt*144.)
	model.turning=lerpf(model.turning,clampf(turn_rate*.115,-1.,1.),1.-exp(-dt*10.))
	var local_floor=model.basis.inverse()*get_floor_normal() if is_on_floor() else Vector3.UP
	model.slope=model.slope.lerp(Vector2(local_floor.x,local_floor.z).limit_length(.34),1.-exp(-dt*22.))
	var travelled=Vector2(actual.x,actual.z).length()
	model.pose(dt,travelled if travelled>.025 else 0.,not is_on_floor())

func look(eye:Vector3,at:Vector3):
	cam.position=eye
	cam.look_at(at)

func follow(delta,inside,bridge):
	var focus=position+Vector3.UP*aim_height
	var elevation=clampf(pitch,.52,.97) if bridge else pitch
	var dir=Vector3(0,sin(elevation),cos(elevation)).rotated(Vector3.UP,yaw)
	var far=minf(zoom,3.75) if inside else zoom
	var cast=PhysicsRayQueryParameters3D.create(focus,focus+dir*(far+.28),129,[get_rid()])
	var hit=get_world_3d().direct_space_state.intersect_ray(cast)
	if hit: far=clampf(focus.distance_to(hit.position)-.25,.46,far)
	distance=minf(far,lerpf(distance,far,1-exp(-delta*9.0)))
	model.visible=distance>1.42
	look(focus+dir*distance,focus)

func sliding(delta):
	ride+=delta
	var t=clampf((ride-1.07)/1.6,0,1)
	if ride<1.07:
		position=Vector3(11.5,2.4*minf(ride/.78,1),lerpf(2.6,5.6,ride/1.07))
	elif t<1:
		position=Vector3(11.5,.1+1.15*(1+cos(t*PI)),5.6+5*t)
	else:
		position=Vector3(11.5,.1,10.6+3.25*(ride-2.67))
	model.rotation.y=PI
	model.pose(delta,3.0 if ride<1 else 0.0,ride>=1)
	look(Vector3(16,3.3,position.z+3.2),position+Vector3.UP*.94)
	if ride>2.97:
		ride=-1.0
		yaw=PI
		velocity=Vector3.ZERO
		return true
	return false