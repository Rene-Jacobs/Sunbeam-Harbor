extends SceneTree
## No game or profile is opened by this script.
func _initialize():
	var path = OS.get_user_data_dir().simplify_path()
	var expected = OS.get_environment("SUNBEAM_EXPECTED_USER").simplify_path()
	if expected.is_empty() or path.to_lower() != expected.to_lower():
		printerr("Unexpected user-data location. Stopping before play.")
		quit(3)
		return
	print("ISOLATED_PATH_OK ", path)
	quit()
