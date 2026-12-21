extends SceneTree
const Avatar=preload("res://avatar.gd")
var folder=OS.get_environment("SUNBEAM_SHOTS")
var camera=Camera3D.new()

func _initialize():
	run.call_deferred()

func take(label):
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(label+".png"))!=OK: quit(1)

func run():
	root.content_scale_size=Vector2i.ZERO
	root.msaa_3d=Viewport.MSAA_4X
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.18
	camera.position=Vector3(0,1.36,-6)
	camera.look_at(Vector3(0,0.93,0))
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("ffeeda")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fffaff")
	env.ambient_light_energy=.34
	camera.environment=env
	for side in [-1,1]:
		var light=DirectionalLight3D.new()
		root.add_child(light)
		light.rotation_degrees=Vector3(-40,128 if side==1 else -34,0)
		light.light_energy=.245 if side==1 else .126
		light.shadow_enabled=side==1
		light.shadow_opacity=.45
		light.directional_shadow_max_distance=12
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.scale=Vector3.ONE*50
	floor_mesh.material_override=StandardMaterial3D.new()
	floor_mesh.material_override.albedo_color=Color("93bac4")
	root.add_child(floor_mesh)
	var standard=camera.transform
	var ids=OS.get_cmdline_user_args()
	if ids.is_empty(): ids=PackedStringArray(["0","1","2","3","4","5"])
	for id in ids:
		camera.transform=standard
		camera.size=2.18
		var a=Avatar.new()
		a.kind=int(id)
		root.add_child(a)
		for side in ["front","side","rear"]:
			a.rotation.y={"front":0,"side":-PI/2,"rear":PI}[side]
			await take("%s-%s"%[id,side])
		a.rotation.y=0.
		a.signature()
		for i in 144:
			a.pose(1./60.,0.,false)
			if i in [51,143]: await take("%s-action%s"%[id,i])
		a.gesture=-1.
		camera.size=1.29 if a.kind==1 else 1.14
		camera.position.y=a.head.global_position.y+(.19 if a.kind==1 else .065)
		camera.rotation=Vector3(0,PI,0)
		for mood in a.Roster.EXPRESSIONS:
			a.clock=.44
			a.expression=mood
			for i in 30: a.pose(1./60.,0.,false)
			await take("%s-%s"%[id,mood])
		a.free()
	print("Studio complete")
	quit()
