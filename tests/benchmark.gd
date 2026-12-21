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
	for zone in ["Harbor","Cottage"]:
		g.player.position=Vector3(-12,.05,8.9) if zone=="Cottage" else Vector3(0,.05,17.7)
		g.player.velocity=Vector3.ZERO
		g.player.pitch=.37
		g.player.yaw=0
		g.show_mode("play")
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
	quit()
