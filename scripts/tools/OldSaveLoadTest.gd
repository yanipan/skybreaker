extends Node
## Headless: a save from before the UI rebuild must load unchanged.
## Reads user://savegame.dat the same way SaveSystem does, checks GameState,
## saves once through GameState.save_run_state(), then checks display prefs
## stay in user://ui_prefs.cfg. Never writes the real home directory.

const SAVE_PATH := "user://savegame.dat"
const SETTINGS_PATH := "user://settings.cfg"
const PILOT_PATH := "user://pilot.cfg"
const TELEMETRY_PATH := "user://telemetry.cfg"

const FLOAT_KEYS: Array[String] = ["carry_shield", "respawn_shield", "run_secs"]
const BOOL_KEYS: Array[String] = [
	"has_active_run", "intro_seen", "won_once", "beam_gift_given",
	"carry_active", "carry_sidekick", "respawn_pending",
]
const STRING_KEYS: Array[String] = ["run_token", "challenge_code", "challenge_name"]
const WEAPON_KEYS: Array[String] = ["carry_weapon_levels", "respawn_weapon_levels"]
const ARRAY_KEYS: Array[String] = ["run_sectors"]

const FIELD_LABELS: Dictionary = {
	"high_score": "high_score (best)",
	"carry_weapon_levels": "carry weapon levels",
	"respawn_weapon_levels": "respawn weapon levels",
	"carry_shield": "carry shield",
	"respawn_shield": "respawn shield",
	"carry_energy_cells": "carry energy cells",
	"respawn_energy_cells": "respawn energy cells",
	"carry_torpedo_count": "carry torpedoes",
	"respawn_torpedo_count": "respawn torpedoes",
	"carry_max_torpedoes": "carry max torpedoes",
	"respawn_max_torpedoes": "respawn max torpedoes",
	"carry_torpedo_tier": "carry torpedo tier",
	"respawn_torpedo_tier": "respawn torpedo tier",
	"carry_sidekick": "carry sidekick",
	"run_seed": "run seed",
	"run_token": "run token",
	"challenge_code": "challenge code",
	"challenge_target": "challenge target",
	"challenge_name": "challenge name",
	"won_once": "won_once",
}

var _passed: int = 0
var _fails: int = 0


func _check(ok: bool, label: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", label])
	if ok:
		_passed += 1
	else:
		_fails += 1


func _ready() -> void:
	var user_dir := OS.get_user_data_dir()
	var private_home := user_dir.contains("qa_home_S") and user_dir.ends_with("Skybreaker")
	_check(private_home, "user data dir is the private copy (%s)" % user_dir)
	if not private_home:
		_finish()
		return

	var parsed: Variant = _read_save_file(SAVE_PATH)
	_check(parsed is Dictionary, "savegame.dat decodes as a JSON object")
	if parsed is Dictionary:
		_check_loaded(parsed as Dictionary)
	else:
		_finish()
		return

	var settings_before := _settings_map()
	_check_settings(settings_before)
	_check_pilot_and_telemetry()

	var save_before: Dictionary = (parsed as Dictionary).duplicate(true)
	GameState.save_run_state()
	var resaved: Variant = _read_save_file(SAVE_PATH)
	_check(resaved is Dictionary, "savegame.dat still decodes after save_run_state()")
	if resaved is Dictionary:
		_check_resave(save_before, resaved as Dictionary)
	_check_settings_kept(settings_before, _settings_map())

	var save_bytes := FileAccess.get_file_as_bytes(SAVE_PATH)
	var settings_bytes := FileAccess.get_file_as_bytes(SETTINGS_PATH)
	var pilot_bytes := FileAccess.get_file_as_bytes(PILOT_PATH)
	var telemetry_bytes := FileAccess.get_file_as_bytes(TELEMETRY_PATH)
	SbPrefs.set_reduce_motion(true)
	SbPrefs.set_tips_on(false)
	_check(save_bytes == FileAccess.get_file_as_bytes(SAVE_PATH), "savegame.dat is byte-identical after display prefs")
	_check(settings_bytes == FileAccess.get_file_as_bytes(SETTINGS_PATH), "settings.cfg is byte-identical after display prefs")
	_check(pilot_bytes == FileAccess.get_file_as_bytes(PILOT_PATH), "pilot.cfg is byte-identical after display prefs")
	_check(telemetry_bytes == FileAccess.get_file_as_bytes(TELEMETRY_PATH), "telemetry.cfg is byte-identical after display prefs")
	_check_prefs_file()
	_finish()


func _finish() -> void:
	print("%d passed, %d failed" % [_passed, _fails])
	get_tree().quit(_fails)


## Same steps as SaveSystem._read_save_file.
func _read_save_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return parsed


func _check_loaded(data: Dictionary) -> void:
	var keys: Array = data.keys()
	keys.sort()
	for key in keys:
		var name := str(key)
		if name == "version":
			_check(int(data[key]) == SaveSystem.SAVE_VERSION, "save version = %s (SAVE_VERSION %s)" % [data[key], SaveSystem.SAVE_VERSION])
			continue
		var label := str(FIELD_LABELS.get(name, name))
		if _field_matches(name, data[key]):
			_check(true, "%s = %s" % [label, _show(GameState.get(name))])
		else:
			_check(false, "%s saved %s but GameState is %s" % [label, _show(data[key]), _show(GameState.get(name))])


func _field_matches(key: String, raw: Variant) -> bool:
	var gs: Variant = GameState.get(key)
	if WEAPON_KEYS.has(key):
		return gs is Dictionary and (gs as Dictionary) == _weapon_dict(raw)
	if ARRAY_KEYS.has(key):
		return gs is Array and raw is Array and (gs as Array) == (raw as Array)
	if FLOAT_KEYS.has(key):
		return gs is float and is_equal_approx(float(gs), float(raw))
	if STRING_KEYS.has(key):
		return gs is String and str(gs) == str(raw)
	if BOOL_KEYS.has(key):
		return gs is bool and bool(gs) == bool(raw)
	return typeof(gs) == TYPE_INT and int(gs) == int(raw)


func _weapon_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for k in (raw as Dictionary).keys():
		var ks := str(k)
		if not ks.is_valid_int():
			continue
		var ki := int(ks)
		if ki < 0:
			continue
		out[ki] = int(raw[k])
	return out


func _check_settings(saved: Dictionary) -> void:
	if bool(saved.get("__load_error", false)):
		_check(false, "settings.cfg loads")
		return
	_check(true, "settings.cfg loads")
	var seen: Dictionary = {}
	for path in saved.keys():
		var id := str(path)
		seen[id] = true
		var raw: Variant = saved[path]
		match id:
			"controls/fire_mode_v2":
				_check(GameState.fire_mode == int(raw), "settings fire mode = %s" % GameState.fire_mode)
			"controls/joystick":
				_check(GameState.joystick_enabled == bool(raw), "settings joystick = %s" % GameState.joystick_enabled)
			"controls/side":
				_check(GameState.controls_side == int(raw), "settings controls side = %s" % GameState.controls_side)
			"feel/haptics":
				_check(GameState.haptics_enabled == bool(raw), "settings vibration = %s" % GameState.haptics_enabled)
			"ui/language":
				_check(GameState.language == str(raw), "settings language = \"%s\"" % GameState.language)
			_:
				_check(false, "settings.cfg key %s is not applied (%s)" % [id, _show(raw)])
	for required in ["controls/fire_mode_v2", "controls/joystick", "controls/side", "feel/haptics", "ui/language"]:
		if not seen.has(required):
			_check(false, "settings.cfg missing %s" % required)


func _check_pilot_and_telemetry() -> void:
	var pilot := ConfigFile.new()
	var pilot_ok := pilot.load(PILOT_PATH) == OK
	var pilot_name := str(pilot.get_value("p", "name", ""))
	_check(pilot_ok and Online.pilot_name == pilot_name, "pilot name = \"%s\"" % Online.pilot_name)
	var tel := ConfigFile.new()
	var tel_ok := tel.load(TELEMETRY_PATH) == OK
	var enabled := bool(tel.get_value("t", "enabled", false))
	_check(tel_ok and tel.has_section_key("t", "enabled") and Telemetry.enabled == enabled, "telemetry enabled = %s" % Telemetry.enabled)


func _check_resave(before: Dictionary, after: Dictionary) -> void:
	var dropped: PackedStringArray = []
	var changed: PackedStringArray = []
	var added: PackedStringArray = []
	for key in before.keys():
		var name := str(key)
		if not after.has(key):
			dropped.append(name)
		elif not _json_same(before[key], after[key]):
			changed.append("%s (%s -> %s)" % [name, _show(before[key]), _show(after[key])])
	for key in after.keys():
		if not before.has(key):
			added.append(str(key))
	_check(dropped.is_empty(), "resave drops no save key%s" % _suffix(dropped))
	_check(changed.is_empty(), "resave changes no save value%s" % _suffix(changed))
	_check(added.is_empty(), "resave adds no save key%s" % _suffix(added))


func _check_settings_kept(before: Dictionary, after: Dictionary) -> void:
	var dropped: PackedStringArray = []
	var changed: PackedStringArray = []
	for key in before.keys():
		var name := str(key)
		if name == "__load_error":
			continue
		if not after.has(key):
			dropped.append(name)
		elif not _json_same(before[key], after[key]):
			changed.append("%s (%s -> %s)" % [name, _show(before[key]), _show(after[key])])
	_check(dropped.is_empty() and changed.is_empty(), "settings.cfg keeps every key and value%s" % _suffix(_join(dropped, changed)))


func _check_prefs_file() -> void:
	_check(SbPrefs.current_file() == SbPrefs.DEFAULT_PATH and SbPrefs.DEFAULT_PATH == "user://ui_prefs.cfg", "display prefs file is user://ui_prefs.cfg")
	_check(SbPrefs.reduce_motion() and not SbPrefs.tips_on(), "reduce motion on and tips off in SbPrefs")
	var cfg := ConfigFile.new()
	var ok := cfg.load(SbPrefs.DEFAULT_PATH) == OK
	_check(ok and bool(cfg.get_value("ui", "reduce_motion", false)) and not bool(cfg.get_value("ui", "tips_on", true)), "ui_prefs.cfg stores reduce_motion and tips_on")
	var save_text := FileAccess.get_file_as_string(SAVE_PATH)
	var settings_text := FileAccess.get_file_as_string(SETTINGS_PATH)
	_check(not save_text.contains("reduce_motion") and not save_text.contains("tips_on"), "savegame.dat has no display pref keys")
	_check(not settings_text.contains("reduce_motion") and not settings_text.contains("tips_on"), "settings.cfg has no display pref keys")


func _settings_map() -> Dictionary:
	var cfg := ConfigFile.new()
	var map: Dictionary = {}
	if cfg.load(SETTINGS_PATH) != OK:
		map["__load_error"] = true
		return map
	for sec in cfg.get_sections():
		for key in cfg.get_section_keys(sec):
			map["%s/%s" % [str(sec), str(key)]] = cfg.get_value(sec, key)
	return map


func _json_same(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		var da := a as Dictionary
		var db := b as Dictionary
		if da.size() != db.size():
			return false
		for k in da.keys():
			if not db.has(k) or not _json_same(da[k], db[k]):
				return false
		return true
	if typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY:
		var aa := a as Array
		var bb := b as Array
		if aa.size() != bb.size():
			return false
		for i in aa.size():
			if not _json_same(aa[i], bb[i]):
				return false
		return true
	if (typeof(a) == TYPE_INT or typeof(a) == TYPE_FLOAT) and (typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT):
		return float(a) == float(b)
	return typeof(a) == typeof(b) and a == b


func _show(v: Variant) -> String:
	if v == null:
		return "null"
	return str(v)


func _suffix(items: PackedStringArray) -> String:
	if items.is_empty():
		return ""
	return ": " + ", ".join(items)


func _join(a: PackedStringArray, b: PackedStringArray) -> PackedStringArray:
	var out := a.duplicate()
	out.append_array(b)
	return out
