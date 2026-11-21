extends Node
## Windowed capture of the solo game over screen (PLAY AGAIN / MAIN MENU).
## Changes GameState in memory only; the death flow saves, so run it on a dev
## machine, not on a profile whose save matters.
## Run: godot --path . res://scenes/tools/GameOverShot.tscn -- --out=/tmp/gameover.png
func _ready() -> void:
	var out := "user://gameover.png"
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
	main._on_player_died()
	main._death_time_left = 0.05
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("GameOverShot saved ", out)
	get_tree().paused = false
	get_tree().quit()
