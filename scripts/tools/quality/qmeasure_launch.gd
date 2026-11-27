extends Node
## Release-template launch probe (quality baseline). Reached through Boot's
## smoke hook: `<template> -- --smoke=quality/QMeasureLaunch` (feature "smoke"
## only). Prints the engine's first drawn frame, then loads StartScreen.tscn
## on a worker thread exactly like Boot does and prints when the start
## screen's first frame is drawn. Boot's splash timers are not part of this.

const START := "res://scenes/main/StartScreen.tscn"


func _ready() -> void:
	await RenderingServer.frame_post_draw
	var first := Time.get_unix_time_from_system()
	var t_req := Time.get_ticks_usec()
	ResourceLoader.load_threaded_request(START)
	while ResourceLoader.load_threaded_get_status(START) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var packed := ResourceLoader.load_threaded_get(START) as PackedScene
	var load_ms := (Time.get_ticks_usec() - t_req) / 1000.0
	var w: Node = load("res://scripts/tools/quality/qmeasure_launch_watch.gd").new()
	w.set("first_frame_unix", first)
	w.set("load_ms", load_ms)
	get_tree().root.add_child(w)
	get_tree().change_scene_to_packed(packed)
