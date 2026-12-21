extends SceneTree
func _initialize():
	var credits=FileAccess.open(OS.get_environment("SUNBEAM_PLAY_DIR").path_join("Licenses.txt"),FileAccess.WRITE)
	credits.store_line(ProjectSettings.get_setting("application/config/name")+"  |  "+ProjectSettings.get_setting("application/config/version"))
	credits.store_line("Game artwork and sound are generated locally. System fonts and Windows speech voices are provided by the PC.")
	credits.store_line("Built with Godot Engine 4.8 stable. https://godotengine.org/license/")
	credits.store_line(Engine.get_license_text())
	for entry in Engine.get_copyright_info():
		credits.store_line(entry.name)
		for section in entry.parts:
			credits.store_line("Files: "+", ".join(section.files))
			credits.store_line("Copyright: "+"\n".join(section.copyright))
			credits.store_line("License: "+section.license+"\n")
	var lic=Engine.get_license_info()
	for label in lic: credits.store_line(label+"\n"+lic[label]+"\n")
	credits.close()
	quit()
