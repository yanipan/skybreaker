extends Node
## Headless check of the vibration gate (21/11). Never saves settings.
## Run: godot --headless --path . res://scenes/tools/HapticsTest.tscn

var _fails: int = 0
var _checks: int = 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	var am: Node = AudioManager
	var was: bool = GameState.haptics_enabled
	GameState.haptics_enabled = true
	var t: int = 1000000
	var n: int = am.haptic_count

	# 1. the gate
	_check(am.haptic(20, 0.5, t), "a first vibration plays")
	_check(not am.haptic(20, 0.5, t + 10), "an equal one right after is dropped")
	_check(not am.haptic(12, 0.35, t + 10), "a weaker one right after is dropped")
	_check(am.haptic(95, 1.0, t + 20), "a stronger one cuts in")
	_check(not am.haptic(45, 0.75, t + 20 + 80), "nothing weaker while a long one still runs")
	_check(am.haptic(12, 0.35, t + 20 + 95), "a weak one plays once the long one is over")
	_check(am.haptic_count == n + 3, "the counter counts only what played")

	# 2. the setting
	GameState.haptics_enabled = false
	_check(not am.haptic(95, 1.0, t + 5000), "off means off, even for the heavy one")
	GameState.haptics_enabled = true
	_check(am.haptic(95, 1.0, t + 5000), "and back on")

	# 3. every button ticks, wherever it is made
	var b := Button.new()
	add_child(b)
	_check(b.pressed.is_connected(am.haptic_tick), "a new Button is wired to the tick")
	var tb := TextureButton.new()
	add_child(tb)
	_check(tb.pressed.is_connected(am.haptic_tick), "a new TextureButton too")
	remove_child(b)
	add_child(b)
	_check(b.pressed.get_connections().size() == 1, "re-adding a button does not wire it twice")
	var before: int = am.haptic_count
	am._last_haptic_ms = -100000
	am._last_haptic_until_ms = -100000
	b.pressed.emit()
	_check(am.haptic_count == before + 1, "pressing it vibrates once")

	GameState.haptics_enabled = was
	print("HapticsTest: ", _checks, " checks, ", _fails, " failed")
	get_tree().quit(1 if _fails > 0 else 0)
