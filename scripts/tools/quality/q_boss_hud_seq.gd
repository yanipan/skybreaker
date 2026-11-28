extends Node
## Runs the seeded boss recorder (q_boss_seq.gd) with the HUD's boss mode on or off (QBossHudTest compares the
## two files). Run: godot --headless --fixed-fps 60 --path . res://scenes/tools/quality/QBossHudSeq.tscn -- --boss_seq_out=<file> --boss_hud=on|off

const MainScript := preload("res://scripts/Main.gd")


func _ready() -> void:
	var out: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--boss_seq_out="):
			out = a.trim_prefix("--boss_seq_out=")
		elif a == "--boss_hud=off":
			MainScript.boss_hud_enabled = false
		elif a == "--boss_hud=on":
			MainScript.boss_hud_enabled = true
	if out == "":
		return
	var r := Node.new()
	r.set_script(load("res://scripts/tools/quality/q_boss_seq.gd"))
	r.set("runner", true)
	r.set("out_path", out)
	r.set("sector", 4)
	r.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(r)
