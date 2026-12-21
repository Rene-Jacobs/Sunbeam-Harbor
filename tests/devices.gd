extends SceneTree
func _initialize():
	for i in 100: await process_frame
	var pads=Input.get_connected_joypads()
	print("Attached gamepads ",pads.size())
	for id in pads: print("Model ",Input.get_joy_name(id)," mapped ",Input.is_joy_known(id))
	quit()
