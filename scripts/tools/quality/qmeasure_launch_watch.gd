extends Node
## Helper for qmeasure_launch.gd: survives the scene change, waits for the
## start screen's first drawn frame, prints one QLAUNCHREL line and quits.

var first_frame_unix: float = 0.0
var load_ms: float = 0.0


func _ready() -> void:
	while get_tree().current_scene == null or String(get_tree().current_scene.name) != "StartScreen":
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var ready := Time.get_unix_time_from_system()
	print("QLAUNCHREL ", JSON.stringify({"first_frame_unix": first_frame_unix, "start_drawn_unix": ready,
		"startscreen_load_ms": load_ms, "ticks_ms": Time.get_ticks_msec()}))
	get_tree().quit()
