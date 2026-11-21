extends Node
## Headless check: death sequence scene changes must not leave Main._process
## calling get_nodes_in_group on a null SceneTree.
## Parent this to the tree root; the DeathReloadTest scene is freed on load.

func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("user_data=", OS.get_user_data_dir())
	var fails: int = 0
	fails += await _run_death_path(false)
	fails += await _run_death_path(true, false)
	fails += await _run_death_path(true, true)
	# Still pumping frames after both scene changes.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	print("PASS  process survived both death paths" if fails == 0 else "FAIL  a death path did not complete")
	print("DONE")
	get_tree().quit(fails)


## game_over_path: lives=1 so _finish_death_sequence shows the game over
## screen (21/11); `again` presses PLAY AGAIN there, otherwise MAIN MENU.
## Without game_over_path lives>1 and it reload_current_scene's the stage.
func _run_death_path(game_over_path: bool, again: bool = false) -> int:
	var label: String = ("game over, play again" if again else "game over, main menu") if game_over_path else "reload path"
	GameState.has_active_run = true
	GameState.current_level = 4
	GameState.intro_seen = true
	GameState.resume_pending = false
	GameState.pending_warp_entry = false
	GameState.lives = 1 if game_over_path else 3
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var main: Node = get_tree().current_scene
	if main == null or not main.has_method("_on_player_died"):
		print("FAIL  %s: Main.tscn did not become current_scene" % label)
		return 1
	var spawner: Node = main.get("_spawner")
	if spawner == null:
		print("FAIL  %s: no EnemySpawner on Main" % label)
		return 1
	spawner._mission_time = spawner.get_level_duration() + 10.0
	var fake_boss := Node2D.new()
	fake_boss.add_to_group(&"bosses")
	main.add_child(fake_boss)
	main._on_player_died()
	main._death_time_left = 0.05
	var frames: int = 180
	if game_over_path:
		while main.get("_game_over_layer") == null and frames > 0:
			await get_tree().process_frame
			frames -= 1
		if main.get("_game_over_layer") == null or not get_tree().paused:
			print("FAIL  %s: no game over screen, or the game kept running under it" % label)
			return 1
		if GameState.has_active_run:
			print("FAIL  %s: the lost run is still marked active" % label)
			return 1
		if again:
			main._on_play_again()
		else:
			main._on_game_over_menu()
		frames = 180
	while is_instance_valid(main) and main.is_inside_tree() and frames > 0:
		await get_tree().process_frame
		frames -= 1
	# Reload/change_scene should have freed Main. If it is still the current
	# scene after 180 frames, the death sequence never finished.
	var still_same: bool = is_instance_valid(main) and main.is_inside_tree()
	if still_same:
		print("FAIL  %s: Main still in tree after death sequence" % label)
		return 1
	await get_tree().process_frame
	await get_tree().process_frame
	if get_tree() == null:
		print("FAIL  %s: SceneTree gone after death sequence" % label)
		return 1
	if game_over_path:
		var now: Node = get_tree().current_scene
		var in_game: bool = now != null and now.has_method("_on_player_died")
		if get_tree().paused or in_game != again:
			print("FAIL  %s: wrong scene after the choice, or still paused" % label)
			return 1
		if again and not (GameState.has_active_run and GameState.current_level == 1 and GameState.lives == GameState.STARTING_LIVES and GameState.run_score == 0 and GameState.challenge_code == ""):
			print("FAIL  %s: PLAY AGAIN did not start a clean run at sector 1" % label)
			return 1
	print("PASS  %s survived" % label)
	return 0
