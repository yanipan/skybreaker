extends RefCounted
## Preserve test-home files and mutable autoload fields around boss tests.

var files: Dictionary = {}
var states: Dictionary = {}
var static_state: Array = []
var prefs_text: String = ""
var rng_seed: int
var rng_state: int

func capture() -> void:
	files = _snapshot("user://")
	rng_seed = GameRng._rng.seed
	rng_state = GameRng._rng.state
	prefs_text = SbPrefs._cfg.encode_to_text() if SbPrefs._cfg != null else ""
	static_state = [SbPrefs.file_path, SbPrefs._cfg, SbPrefs._loaded_from, SbPrefs._was_corrupt, SbPrefs.writes,
		SbKit.motion_override, SbKit.fake_insets, BossComm.enabled, BossComm.voice_dir, TranslationServer.get_locale(), Engine.time_scale]
	for node in [GameState, SaveSystem, Online, Lang, AudioManager, Dda, Juice, Engine.get_main_loop().root.get_node("Telemetry")]:
		var values := {}
		for p in node.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var value: Variant = node.get(p.name)
				if value is Array or value is Dictionary:
					value = value.duplicate(true)
				values[p.name] = value
		states[node] = values

func _snapshot(dir: String) -> Dictionary:
	var result := {}
	var d := DirAccess.open(dir)
	if d == null:
		return result
	for f in d.get_files():
		result[dir.path_join(f)] = FileAccess.get_file_as_bytes(dir.path_join(f))
	for sub in d.get_directories():
		if sub in ["logs", "shader_cache", "vulkan"]:
			continue
		result.merge(_snapshot(dir.path_join(sub)))
	return result

func restore() -> void:
	var now := _snapshot("user://")
	for f in now:
		if not files.has(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	for f in files:
		if not now.has(f) or now[f] != files[f]:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(f.get_base_dir()))
			var w := FileAccess.open(f, FileAccess.WRITE)
			if w != null:
				w.store_buffer(files[f])
				w.close()
	for node in states:
		for field in states[node]:
			node.set(field, states[node][field])
	GameRng._rng.seed = rng_seed
	GameRng._rng.state = rng_state
	SbPrefs.file_path = static_state[0]
	if static_state[1] != null:
		var cfg := ConfigFile.new()
		cfg.parse(prefs_text)
		SbPrefs._cfg = cfg
	else:
		SbPrefs._cfg = null
	SbPrefs._loaded_from = static_state[2]
	SbPrefs._was_corrupt = static_state[3]
	SbPrefs.writes = static_state[4]
	SbKit.motion_override = static_state[5]
	SbKit.fake_insets = static_state[6]
	BossComm.enabled = static_state[7]
	BossComm.voice_dir = static_state[8]
	TranslationServer.set_locale(static_state[9])
	Engine.time_scale = static_state[10]
	var after := _snapshot("user://")
	print("STATE ", "restored" if after == files else "NOT restored")
