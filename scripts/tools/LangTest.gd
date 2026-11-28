extends Node
## Headless (22/11): language detection, switching, translations loaded for
## every language, placeholders intact, narration path fallback, fonts chained.
var _fails: int = 0

func _check(ok: bool, label: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		_fails += 1

func _ready() -> void:
	var state = preload("res://scripts/tools/BossTestState.gd").new()
	state.capture()
	var old_locale := TranslationServer.get_locale()
	_check(Lang.detect("pt_PT") == "pt_BR", "pt_PT -> pt_BR")
	_check(Lang.detect("zh_HK") == "zh_TW" and Lang.detect("zh_Hans_CN") == "zh_CN", "Chinese variants")
	_check(Lang.detect("iw_IL") == "he" and Lang.detect("in_ID") == "id", "old Android codes iw / in")
	_check(Lang.detect("sv_SE") == "en", "unsupported -> English")
	_check(Lang.detect("de_AT") == "de", "de_AT -> de")
	var keys: Array = ["PLAY NOW", "SETTINGS", "BACK"]
	var src: Array = JSON.parse_string(FileAccess.get_file_as_string("res://i18n/source.json"))
	var re := RegEx.new()
	re.compile("%[0-9]*[ds%]")
	for code in Lang.SUPPORTED:
		Lang.apply(code)
		_check(TranslationServer.get_locale() == code, "%s: locale set" % code)
		if code == "en":
			continue
		var changed: int = 0
		var bad_ph: Array = []
		for e in src:
			var k: String = e["key"]
			var t: String = tr(k)
			if t != k:
				changed += 1
			var a: Array = re.search_all(k).map(func(m): return m.get_string())
			var b: Array = re.search_all(t).map(func(m): return m.get_string())
			if a != b:
				bad_ph.append(k)
		_check(changed >= int(src.size() * 0.8), "%s: %d of %d strings translated" % [code, changed, src.size()])
		_check(bad_ph.is_empty(), "%s: placeholders intact %s" % [code, str(bad_ph.slice(0, 3))])
	Lang.apply("ja")
	var f: Font = load("res://assets/fonts/Rajdhani-Medium.ttf")
	_check(f.fallbacks.size() >= 5, "game font has Noto fallbacks (%d)" % f.fallbacks.size())
	_check(f.fallbacks.size() > 0 and f.fallbacks[0].resource_path.ends_with("NotoSansJP.ttf"), "Japanese font first in Japanese")
	_check(Lang.narration_path("res://assets/audio/narration/", "nope").ends_with("narration/nope.mp3"), "missing translation narration falls back to English")
	Lang.apply(old_locale)
	state.restore()
	print("LangTest done, fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
