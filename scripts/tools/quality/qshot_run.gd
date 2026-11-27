extends Node
## Entry scene for the quality-pass screen capture (scripts/tools/quality/capture_screens.sh).
## Mounts the director on the root (so it survives scene changes) and gets out of the way.
## Run: Godot --path . res://scenes/tools/quality/QShotRun.tscn -- --qshot=small --qshot_out=/abs/dir [--qshot_set=main|lang] [--lang=de]

func _ready() -> void:
	var d: Node = load("res://scripts/tools/quality/qshot_director.gd").new()
	d.name = "QShotDirector"
	get_tree().root.add_child.call_deferred(d)
