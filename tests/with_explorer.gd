extends RefCounted
## Optional second pass of the existing gameplay drivers, using the normal chooser.
static func select(game):
	var args=OS.get_cmdline_user_args()
	if not args or not args[0].begins_with("explorer="): return
	var id=args[0].trim_prefix("explorer=")
	game.action("explorers")
	game.action("pick/"+id)
	game.action("choose")
	var a=game.player.model
	if game.mode!="title" or id!=game.d.explorer.id or id!=a.Roster.IDS[a.kind] or game.record.failed:
		print("FAIL explorer setup ",id)
		game.get_tree().quit(1)
	else:
		print("Using explorer ",id)
