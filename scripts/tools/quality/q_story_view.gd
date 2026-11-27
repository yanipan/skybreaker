extends Node
## Look capture of the story cutscenes ("The Sky Race", 28/11/2026): every beat of the 7 cutscenes, caption and
## speaker tag on screen, at 750x1334, 1290x2796 and 2048x2732. Re-run it when the new stills, clips and voices land.
## Saves JPGs into docs/quality/after/story/<size>[-<lang>]/<nn>_<image_file>.jpg.
## Run (needs a window, not --headless; the window is made borderless and sized at runtime):
##   HOME=<private> godot --path . res://scenes/tools/quality/QStoryView.tscn [-- --lang=de] [--qv=750x1334] [--qv_out=/abs/dir]
## No save is written (only the Cutscene node is used); prefs go to their own file.

const SIZES := {"750x1334": Vector2i(750, 1334), "1290x2796": Vector2i(1290, 2796), "2048x2732": Vector2i(2048, 2732)}
const INSETS := {"750x1334": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"1290x2796": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"2048x2732": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
## Time after a beat starts before the picture is taken (crossfade 0.7 s + caption pop).
const SETTLE_SEC := 1.1

var director := false
var lang_code := "en"
var only_size := ""
var out_root := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not director:
		var d: Node = get_script().new()
		d.director = true
		d.name = "QStoryViewDirector"
		get_tree().root.add_child.call_deferred(d)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			lang_code = a.trim_prefix("--lang=")
		elif a.begins_with("--qv="):
			only_size = a.trim_prefix("--qv=")
		elif a.begins_with("--qv_out="):
			out_root = a.trim_prefix("--qv_out=")
	if out_root == "":
		out_root = ProjectSettings.globalize_path("res://docs/quality/after/story")
	AudioServer.set_bus_mute(0, true)
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	_run.call_deferred()


func _run() -> void:
	SbPrefs.file_path = "user://q_story_view_prefs.cfg"
	SbPrefs.reread()
	SbPrefs.set_tips_on(false)
	SbKit.motion_override = 1.0
	Lang.apply(lang_code)
	var shots := 0
	for size_name in SIZES.keys():
		if only_size != "" and size_name != only_size:
			continue
		await _setup_window(SIZES[size_name])
		SbKit.fake_insets = INSETS[size_name]
		SbKit.refresh_safe(get_tree())
		var dir := out_root.path_join(size_name + ("" if lang_code == "en" else "-" + lang_code))
		DirAccess.make_dir_recursive_absolute(dir)
		var n := 0
		for key in CutsceneData.ALL_KEYS:
			var beats: Array = CutsceneData.beats_for(key)
			var cs: Cutscene = load("res://scripts/Cutscene.gd").new()
			get_tree().root.add_child(cs)
			cs.play(beats)
			for i in beats.size():
				if i > 0:
					cs._advance_to_beat(i, false)
				cs._advance_timer = -999.0		# hold the beat while the picture is taken
				await _wait(SETTLE_SEC)
				n += 1
				await _snap(dir.path_join("%02d_%s.jpg" % [n, beats[i]["image_file"]]))
				shots += 1
			cs.queue_free()
			AudioManager.end_cutscene_music()
			get_tree().paused = false
			await _frames(2)
	print("QSTORYVIEW_DONE %d pictures in %s" % [shots, out_root])
	get_tree().quit(0)


func _setup_window(want: Vector2i) -> void:
	var win: Window = get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	for attempt in 3:
		win.size = want
		win.position = Vector2i(0, 0)
		await _frames(6)
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().get_size() == want:
			return
	push_warning("framebuffer never matched %s" % want)


func _snap(path: String) -> void:
	await _frames(1)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(path, 0.88)
	print("QSTORYVIEW_SNAP ", path.get_file(), " ", img.get_size())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout
