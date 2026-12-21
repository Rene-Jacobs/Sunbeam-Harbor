extends SceneTree
var g
func _initialize(): run.call_deferred()
func run():
	g=load("res://main.gd").new()
	var base=OS.get_cmdline_user_args()[0]
	g.testing_path=base.path_join("perf-%d-%d/"%[OS.get_process_id(),Time.get_ticks_usec()])
	g.muted=true
	root.add_child(g)
	for i in 6: await process_frame
	var args=OS.get_cmdline_user_args()
	if args.size()>1:
		g.action("explorers")
		g.action("pick/"+args[1])
		g.action("choose")
		if g.d.explorer.id!=args[1]: quit(1);return
	print("Explorer ",g.d.explorer.id)
	g.action("start")
	var fresh="harbor_version" in g.d
	if fresh:
		g.player.position=g.outing.MAIL
		g.action("use")
		g.d.coins=20
		g.player.position=g.pets.CORNER
		for id in ["pets_meet","pets_pick_kitten","pets_adopt","pets_name_2","pets_confirm"]:g.action(id)
		g.player.position=Vector3(-12,.03,9.6)
		g.show_mode("play")
		for i in 5: await physics_frame
		for id in ["home_edit","home_place","home_item/bed","home_spot/3","home_place","home_exit"]:g.action(id)
		var extras={"daisy":4,"chair":1,"table":2,"fern":5,"music_box":6,"floor_lamp":7,"pet_tent":8,"toy_box":9,"rainbow_rug":12,"moon_rug":11,"sun_art":13,"fish_art":14}
		for key in extras:
			g.d.home.owned[key]=1
			g.d.home.placed[key]=[extras[key],0,0]
			g.home._spawn(key)
		print("Furniture ",g.d.home.placed," pet ",g.d.pets.kind," mode ",g.mode)
	print("1280x720? ",root.size," Sunny=",g.d.quality," msaa=",root.msaa_3d," cap=",Engine.max_fps)
	var extended=args.has("extended")
	var zones=["Harbor","Cottage"]
	if extended: zones.append("Chooser")
	for zone in zones:
		g.player.position=Vector3(-12,.05,8.9) if zone=="Cottage" else Vector3(0,.05,17.7)
		g.player.velocity=Vector3.ZERO
		g.player.pitch=.37
		g.player.yaw=0
		g.show_mode("play")
		if zone=="Chooser":
			g.action("pause")
			g.action("explorers")
		for i in 48: await process_frame
		var t=Time.get_ticks_usec()
		var prev=t
		var sample=[]
		for i in 210:
			g.player.yaw=sin(i*TAU/210)*.8
			await process_frame
			var now=Time.get_ticks_usec()
			sample.append((now-prev)*.001)
			prev=now
		sample.sort()
		print(zone," avg %.2f FPS, p95 %.2f ms, calls %d"%[210.0*1e6/(prev-t),sample[199],int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
		if extended:
			var rigs=g.lineup.models if zone=="Chooser" else [g.player.model,g.pip]
			profile(zone,rigs)
	if args.has("sustain"):
		g.action("close")
		g.action("close")
		g.player.position=Vector3(0,.05,5.5)
		g.player.yaw=0
		for i in 48: await process_frame
		var start=Time.get_ticks_usec()
		var prev=start
		var times=[]
		for i in 3600:
			g.player.steer=Vector2.RIGHT.rotated(i*.04)
			if i%310==280: g.player.jump=true
			await process_frame
			var tick=Time.get_ticks_usec()
			times.append((tick-prev)*.001)
			prev=tick
		times.sort()
		print("Sustained avg %.2f FPS, p95 %.2f ms, mode %s"%[3600.*1e6/(prev-start),times[3419],g.mode])
	quit()

# Compare the same mix of calls after each timed window. No rendering in this loop.
func profile(zone:String,rigs:Array):
	var triangles=0
	for a in rigs:
		for item in a.find_children("*","MeshInstance3D",true,false):
			if item.mesh is ArrayMesh:
				triangles+=item.mesh.surface_get_array_index_len(0)/3
	var static_mb=Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.
	var vram=Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.
	var primitives=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var samples=[]
	for k in 5:
		var start=Time.get_ticks_usec()
		for j in 240:
			for a in rigs:
				a.pose(1./60.,4.25 if a==g.player.model else 0.,false)
		samples.append((Time.get_ticks_usec()-start)/240.)
	samples.sort()
	print("%s geometry %d, primitives %d, static %.2f MiB, video %.2f MiB, pose %.2f us"%[zone,triangles,primitives,static_mb,vram,samples[2]])
