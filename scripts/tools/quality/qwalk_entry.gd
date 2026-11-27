extends Node
## Quality pass walkthrough entry (dev only, never shipped: scripts/tools is excluded
## from store presets). Sizes the window, mounts the observer/driver under the
## root, then opens the game's real first scene (Boot.tscn) exactly as a launch.
##   godot --path . res://scenes/tools/quality/QWalk.tscn -- --qwalk=walk|launch|menus [--qsize=1179x2556] [--qout=/abs/dir]
## Never use --shots= / --beats= (ShotDirector).

func _ready() -> void:
	var mode := "walk"
	var size := Vector2i(1179, 2556)
	var resize := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qwalk="):
			mode = a.trim_prefix("--qwalk=")
		elif a.begins_with("--qmeasure="):
			mode = a.trim_prefix("--qmeasure=")
		elif a.begins_with("--qsize="):
			var p := a.trim_prefix("--qsize=").split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a == "--qnosize":
			resize = false
	print("QWALK user_data_dir=", OS.get_user_data_dir())
	if resize:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_position(Vector2i(0, 0))
		DisplayServer.window_set_size(size)
	# Another window on top can stop this one from drawing (frames go stale while the game runs):
	# bring it to the front once at launch (the driver does it again after every focus pause).
	DisplayServer.window_move_to_foreground()
	var d: Node = load("res://scripts/tools/quality/qwalk_driver.gd").new()
	d.name = "QWalkDriver"
	d.set("mode", mode)
	get_tree().root.add_child.call_deferred(d)
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/Boot.tscn")
