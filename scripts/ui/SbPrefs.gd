class_name SbPrefs
extends RefCounted
## Display preferences in their OWN file (user://ui_prefs.cfg). Never settings.cfg, never the run save:
## the run save is reset by NEW GAME and frozen during co-op, settings.cfg is rebuilt from a fixed key list.
## - reduce_motion: every kit animation becomes instant (SbKit.motion_scale() == 0).
## - tips_on: one-time guides (SbCoach) on or off.
## - seen guides: one PackedStringArray, so a new guide never needs a schema change.
## Writes are atomic (temp file, then rename). A missing or corrupt file reads as defaults; a corrupt file is
## kept as .corrupt the first time we write over it. Keys this version does not know are kept as they are.


const DEFAULT_PATH := "user://ui_prefs.cfg"
const SEC := "ui"
const SEEN_KEY := "seen_guides"

## File in use (tests point it at their own file).
static var file_path := DEFAULT_PATH
static var _cfg: ConfigFile = null
static var _loaded_from := ""
static var _was_corrupt := false
## Number of successful writes (tests read it).
static var writes := 0


static func reduce_motion() -> bool:
	return bool(_read("reduce_motion", false))


static func set_reduce_motion(on: bool) -> void:
	_store("reduce_motion", on)


static func tips_on() -> bool:
	return bool(_read("tips_on", true))


static func set_tips_on(on: bool) -> void:
	_store("tips_on", on)


static func is_seen(guide_id: String) -> bool:
	return seen().has(guide_id)


static func seen() -> PackedStringArray:
	var v: Variant = _read(SEEN_KEY, PackedStringArray())
	if v is PackedStringArray:
		return v as PackedStringArray
	if v is Array:
		return PackedStringArray(v as Array)
	return PackedStringArray()


static func mark_seen(guide_id: String) -> void:
	var s := seen()
	if s.has(guide_id):
		return
	s.append(guide_id)
	_store(SEEN_KEY, s)


## "Show tips again" and tests: forget every seen guide.
static func reset_seen() -> void:
	_store(SEEN_KEY, PackedStringArray())


## Generic access for later display options (text size, flash reduction...). Unknown keys survive saves.
static func get_value(key: String, default: Variant = null) -> Variant:
	return _read(key, default)


static func set_value(key: String, value: Variant) -> void:
	_store(key, value)


## Drop the in-memory copy: the next read loads the file again (tests, and after `file_path` changes).
## (Not called reload: SbPrefs.reload() would reach the native Script.reload(), recompile this script and
## reset every static, which is what happened on 27/11.)
static func reread() -> void:
	_cfg = null
	_loaded_from = ""


## The file in use (as SbPrefs itself sees it).
static func current_file() -> String:
	return file_path


static func was_corrupt() -> bool:
	_ensure()
	return _was_corrupt


# ---------------------------------------------------------------- internals

static func _ensure() -> void:
	if _cfg != null and _loaded_from == file_path:
		return
	_cfg = ConfigFile.new()
	_loaded_from = file_path
	_was_corrupt = false
	if not FileAccess.file_exists(file_path):
		return
	var err := _cfg.load(file_path)
	if err != OK:
		_was_corrupt = true
		_cfg = ConfigFile.new()		# defaults; the bad file stays until the next write moves it aside


static func _read(key: String, default: Variant) -> Variant:
	_ensure()
	return _cfg.get_value(SEC, key, default)


static func _store(key: String, value: Variant) -> void:
	_ensure()
	if _cfg.has_section_key(SEC, key) and _cfg.get_value(SEC, key) == value:
		return
	_cfg.set_value(SEC, key, value)
	_write()


static func _write() -> bool:
	var tmp := file_path + ".tmp"
	if _cfg.save(tmp) != OK:
		push_warning("SbPrefs: could not write %s" % tmp)
		return false
	var abs_path := ProjectSettings.globalize_path(file_path)
	if _was_corrupt and FileAccess.file_exists(file_path):
		DirAccess.rename_absolute(abs_path, abs_path + ".corrupt")
		_was_corrupt = false
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path)
	if err != OK:
		# some platforms refuse to rename over an existing file: remove, then move
		DirAccess.remove_absolute(abs_path)
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path)
	if err != OK:
		push_warning("SbPrefs: could not move %s into place (%d)" % [tmp, err])
		return false
	writes += 1
	return true
