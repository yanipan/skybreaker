extends Node
## Languages (22/11/2026). English text is the translation key everywhere:
## code calls tr("PLAY NOW") and i18n/strings.csv (built by
## scripts/tools/i18n_build.py from i18n/tr/<code>.json) holds the 19 other
## languages. Godot imports the CSV into one .translation file per locale.
##
## The player's choice lives in GameState.language ("" = follow the phone).
## Fonts: the game fonts are Latin only, so Noto fallbacks (trimmed to the
## letters the translations use, assets/fonts/noto/) are chained behind them.
## For Chinese / Japanese / Korean the font of the current language goes first,
## because one character can look different in each.
## Narration: assets/audio/narration/<code>/<beat>.mp3 when it exists, else English.

signal changed(code: String)

const SUPPORTED: Array[String] = [
	"en", "es", "pt_BR", "fr", "de", "it", "ru", "tr", "pl", "nl",
	"ja", "ko", "zh_CN", "zh_TW", "ar", "he", "hi", "id", "th", "vi",
]
## Shown in the picker, each in its own language.
const NATIVE: Dictionary = {
	"en": "English", "es": "Español", "pt_BR": "Português (Brasil)", "fr": "Français",
	"de": "Deutsch", "it": "Italiano", "ru": "Русский", "tr": "Türkçe", "pl": "Polski",
	"nl": "Nederlands", "ja": "日本語", "ko": "한국어", "zh_CN": "简体中文", "zh_TW": "繁體中文",
	"ar": "العربية", "he": "עברית", "hi": "हिन्दी", "id": "Bahasa Indonesia", "th": "ไทย",
	"vi": "Tiếng Việt",
}
const RTL: Array[String] = ["ar", "he"]
const FONT_DIR: String = "res://assets/fonts/noto/"
const BASE_FALLBACKS: Array[String] = ["NotoSans", "NotoSansArabic", "NotoSansHebrew", "NotoSansThai", "NotoSansDevanagari"]
const CJK: Dictionary = {"ja": "NotoSansJP", "ko": "NotoSansKR", "zh_CN": "NotoSansSC", "zh_TW": "NotoSansTC"}
const GAME_FONTS: Array[String] = [
	"res://assets/fonts/Rajdhani-Medium.ttf", "res://assets/fonts/Orbitron.ttf", "res://assets/fonts/Fredoka.ttf",
]

var current: String = "en"
var _original_fallbacks: Dictionary = {}


func _ready() -> void:
	var code: String = GameState.language
	# Look checks / screenshots: godot ... -- --lang=de (not saved).
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			code = a.trim_prefix("--lang=")
	apply(code)


## Phone locale -> one of SUPPORTED (else English).
static func detect(os_locale: String = "") -> String:
	var l: String = os_locale if os_locale != "" else OS.get_locale()
	l = l.replace("-", "_")
	var lang: String = l.split("_")[0].to_lower()
	if lang == "pt":
		return "pt_BR"
	if lang == "zh":
		var u: String = l.to_upper()
		return "zh_TW" if (u.contains("TW") or u.contains("HK") or u.contains("MO") or u.contains("HANT")) else "zh_CN"
	if lang == "iw":
		return "he"
	if lang == "in":
		return "id"
	return lang if SUPPORTED.has(lang) else "en"


func apply(code: String) -> void:
	current = code if SUPPORTED.has(code) else Lang.detect()
	TranslationServer.set_locale(current)
	_install_fonts()
	changed.emit(current)


## Called by the settings picker. "" = follow the phone again.
func set_language(code: String) -> void:
	GameState.language = code
	GameState.save_settings()
	apply(code)


func is_rtl() -> bool:
	return RTL.has(current)


func display_name(code: String) -> String:
	return String(NATIVE.get(code, code))


## Narration file for a story beat in the current language (English fallback).
func narration_path(dir: String, image_file: String) -> String:
	if current != "en":
		var p: String = "%s%s/%s.mp3" % [dir, current, image_file]
		if ResourceLoader.exists(p):
			return p
	return dir + image_file + ".mp3"


func _install_fonts() -> void:
	var names: Array[String] = []
	if CJK.has(current):
		names.append(String(CJK[current]))
	names.append_array(BASE_FALLBACKS)
	for c in CJK.keys():
		if not names.has(String(CJK[c])):
			names.append(String(CJK[c]))
	var extra: Array[Font] = []
	for n in names:
		var p: String = FONT_DIR + n + ".ttf"
		if ResourceLoader.exists(p):
			extra.append(load(p))
	for gp in GAME_FONTS:
		if not ResourceLoader.exists(gp):
			continue
		var f: Font = load(gp)
		if not _original_fallbacks.has(gp):
			_original_fallbacks[gp] = f.fallbacks.duplicate()
		var fb: Array[Font] = []
		fb.assign(_original_fallbacks[gp])
		fb.append_array(extra)
		f.fallbacks = fb
