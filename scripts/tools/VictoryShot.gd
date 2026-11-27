extends Node
## Windowed capture of the 22/11 victory card (no gameplay; card data passed in).
## Changes GameState in memory only; the death flow saves, so run it on a dev
## machine, not on a profile whose save matters.
## Run: godot --path . res://scenes/tools/VictoryShot.tscn -- --out=/tmp/victory.png [--lang=he]
func _ready() -> void:
	var out := "user://victory.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	get_window().size = Vector2i(720, 1560)
	GameState.has_active_run = true
	GameState.current_level = 3
	GameState.intro_seen = true
	GameState.lives = 1
	GameState.run_score = 12840
	var main: Node = load("res://scenes/main/Main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().process_frame
	main._show_victory({"score": 346993, "best": true, "secs": 3014.0, "deaths": 2})
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("VictoryShot saved ", out)
	get_tree().paused = false
	get_tree().quit()
