class_name SbTheme
extends RefCounted
## Skybreaker UI design tokens: the ONLY place a UI colour, text size, spacing, radius, outline or touch size
## is written down. Screens and the kit read these; nothing else may hardcode a colour or a size.
## Direction: "Arcade Cel" (docs/quality/audits/art_director_review.md, pick 1): chunky rounded panels with a
## dark outline, a rounded bold face for text, ONE filled yellow primary per screen.
## Values will be retuned once the art style is locked: retune here, never at a call site.
## Display only: nothing in this file reads or writes game state, saves or random numbers.


# ---------------------------------------------------------------- colour (one value per role)
const BG := Color("#0b1433")			## screen background, popup veil
const PANEL := Color("#1d2d63")		## panels, cards, quiet surfaces
const PRIMARY := Color("#ffd23b")		## the one main action per screen (filled yellow)
const SECONDARY := Color("#3aa8ff")	## other actions (the player ship's blue)
const DANGER := Color("#ff4d5e")		## destructive or "leave" actions, errors
const MONEY := Color("#ffae2b")		## money and prices (warmer than PRIMARY so they never read as a button)
const GOOD := Color("#5fe08a")			## success, ON, gains
const WARNING := Color("#ff8f3a")		## low hull, "not yet", cautions
const TEXT := Color("#ffffff")			## text on dark surfaces
const MUTED := Color("#a8b6e6")		## secondary text, disabled text
const OUTLINE := Color("#070b1f")		## cel outline around panels, buttons and text; text on PRIMARY

## How much of the screen behind a popup shows through (0 = none: the art review asked for no ghost screens).
const VEIL_SEE_THROUGH := 0.0
## Leaderboard medals (1st, 2nd, 3rd) and the ribbon behind them.
const MEDAL_GOLD := Color("#ffd23b")		## = PRIMARY
const MEDAL_SILVER := Color("#c6d0ef")
const MEDAL_BRONZE := Color("#cc722e")
const MEDAL_RIBBON_GOLD := Color("#3aa8ff")	## = SECONDARY
const MEDAL_RIBBON := Color("#d94150")		## DANGER, a little darker
## Ranks above this show as "999+" (SbKit.fmt_rank): a longer number does not fit a medal at SMALL.
const RANK_MAX_SHOWN := 999

# ---------------------------------------------------------------- type scale (canvas px, 6 sizes)
const DISPLAY := 72		## one big title per screen (GAME OVER, PAUSED)
const TITLE := 56		## popup / section titles
const HEADING := 44		## primary button text, big numbers
const BUTTON := 40		## other button text
const BODY := 34		## running text
const SMALL := 30		## smallest text a child must read; text-fit never goes below this
const SCALE: Array[int] = [DISPLAY, TITLE, HEADING, BUTTON, BODY, SMALL]

# ---------------------------------------------------------------- spacing, shape, touch
const SPACE_XS := 8
const SPACE_S := 16		## minimum gap between two touch targets
const SPACE_M := 24		## minimum distance from a safe edge
const SPACE_L := 40
const SPACE_XL := 64
const RADIUS := 24			## corner radius of panels and buttons
const OUTLINE_W := 4		## outline of panels and buttons
const TEXT_OUTLINE := 8		## outline_size for light text on busy backgrounds (about 4 px each side)
const LINE_SPACING := -12		## Fredoka's own line gap is loose; wrapped lines sit this much closer
const MIN_TOUCH := Vector2(96, 88)		## no tappable thing is smaller than this
const ICON_BUTTON := Vector2(96, 96)

# ---------------------------------------------------------------- motion (seconds, before motion_scale)
const PRESS_SEC := 0.06		## squash down
const RELEASE_SEC := 0.18	## spring back (back ease)
const PRESS_SQUASH := 0.92
const POP_SEC := 0.22		## popup / card arrive
const LEAVE_SEC := 0.14
const STAGGER_SEC := 0.03	## list arrive: per item, whole list max ARRIVE_MAX_SEC
const ARRIVE_MAX_SEC := 0.15
const COUNT_MIN_SEC := 0.25
const COUNT_MAX_SEC := 0.6
const FLY_SEC := 0.5
const TOAST_SEC := 1.8
## Purchase ceremony (SbCeremony, shop feel pass 27/11): seconds from the tap. "small" = an ordinary upgrade,
## "big" = a milestone (a hire, the last level, a new weapon colour, an expensive buy). Repairs and refills get none.
const CER_CHARGE_SEC := 0.30		## glow and shake build while the coins are in the air
const CER_POP_SMALL_SEC := 0.45		## flash + bounce, the moment the coins land
const CER_POP_BIG_SEC := 0.60
const CER_SETTLE_SEC := 0.32		## bounce back to rest
const CER_HOLD_SMALL_SEC := 1.1		## the gain chip stays this long after the pop
const CER_HOLD_BIG_SEC := 1.4
const CER_FADE_SEC := 0.25
const CER_POP_SMALL := 0.16			## bounce size (scale offset) at the pop
const CER_POP_BIG := 0.5
const CER_SHAKE_SMALL := 0.05		## radians at the top of the charge
const CER_SHAKE_BIG := 0.08
const CER_DIM := 0.5				## big: how dark the rest of the list goes (header and LEAVE stay lit)
const CER_DIM_SEC := 0.15			## dim in, and out again after the pop
const CER_BIG_PRICE := 1500			## a buy at or above this many coins is "big"
const CER_COINS_SMALL := 5
const CER_COINS_BIG := 8

# ---------------------------------------------------------------- art (art bible v1, 27/11)
## Painted icons (256 px, art round 2). The kit draws these instead of its shapes for coin, heart, star, shield,
## torpedo and repair when the icon is at least PAINTED_MIN_PX across; smaller ones keep the drawn shape.
const ICON_DIR := "res://assets/sprites/ui/icons_q/"
const PAINTED_MIN_PX := 24.0
## Kai's bust portraits (moods neutral, happy, sad, surprised) and their flat background.
const KAI_PORTRAIT_PATH := "res://assets/sprites/pilot/kai_portrait_%s.png"
const PORTRAIT_BG := Color("#2b2f6b")
## Result-card portrait: at most about 22 percent of a card's height (art integration brief).
const PORTRAIT_CARD := 128.0
const PORTRAIT_SMALL := 88.0
## Start screen key art: one slow drift (seconds, there and back) and how far it zooms in (a soft parallax).
const KEYART_DRIFT_SEC := 7.0
const KEYART_DRIFT := 0.018
## Backing behind text that sits on art (start screen tagline and best score).
const ART_BACKING := Color(BG, 0.78)

# ---------------------------------------------------------------- sound
## UI click. The sound agent drops a file here; until then buttons are silent (haptic tick still comes from
## AudioManager, which wires every BaseButton on node_added).
const CLICK_SOUND_PATH := "res://assets/audio/sfx/ui/ui_click.wav"
const CLICK_DB := -14.0
## A result card plays NEW BEST! this long after it appears (after its own sting has started).
const NEW_BEST_SOUND_SEC := 1.5

# ---------------------------------------------------------------- fonts
## Body face. Fredoka (rounded, heavy, upright zero) has every letter of these languages; it is the same
## FontFile the Lang autoload chains the Noto fallbacks onto, so anything it lacks still renders.
const ROUND_PATH := "res://assets/fonts/Fredoka.ttf"
const FREDOKA_FULL: Array[String] = ["en", "es", "pt_BR", "fr", "de", "it", "nl", "id", "he"]
## Other languages: Fredoka lacks some (pl, tr, vi) or all (ru, ar, hi, th, ja, ko, zh) of their letters, so a
## word would mix Fredoka Bold with Noto Regular. Those get their own Noto face, emboldened to match.
const NOTO_FOR: Dictionary = {
	"pl": "NotoSans", "tr": "NotoSans", "vi": "NotoSans", "ru": "NotoSans",
	"ar": "NotoSansArabic", "hi": "NotoSansDevanagari", "th": "NotoSansThai",
	"ja": "NotoSansJP", "ko": "NotoSansKR", "zh_CN": "NotoSansSC", "zh_TW": "NotoSansTC",
}
const NOTO_DIR := "res://assets/fonts/noto/"
const BODY_WEIGHT := 600
const STRONG_WEIGHT := 700
const NOTO_EMBOLDEN := 0.55

static var _fonts: Dictionary = {}		# "<lang>|<role>" -> Font
static var _fonts_lang := ""
## Held here: nothing else keeps Fredoka loaded, and a FontFile that is freed loses the fallback chain Lang put on it.
static var _round: FontFile = null


## Current language code ("en" when the Lang autoload is missing, as in a bare --script run).
static func lang() -> String:
	var l := _autoload(&"Lang")
	if l != null and "current" in l:
		return str(l.get("current"))
	return TranslationServer.get_locale()


static func is_rtl() -> bool:
	var code := lang()
	return code.begins_with("ar") or code.begins_with("he")


## Body / button face for the current language (Fredoka 600, or an emboldened Noto). Cached per language.
static func body_font() -> Font:
	return _font("body")


## Heavier face for numbers and emphasis.
static func strong_font() -> Font:
	return _font("strong")


## Title face: the heavy rounded family (the strong body face) for every title in every language. Kids misread
## the thin square Orbitron (Fonts.HEADLINE), so it stays only in the game logo, which is an image. `text` is
## kept so old call sites still compile.
static func title_font(_text: String = "") -> Font:
	return strong_font()


## Largest size of the scale that is <= `px` (sizes outside the scale snap down to it, never below SMALL).
static func snap_size(px: int) -> int:
	for s in SCALE:
		if s <= px:
			return s
	return SMALL


## The next smaller size of the scale, or -1 below SMALL.
static func smaller(px: int) -> int:
	for s in SCALE:
		if s < px:
			return s
	return -1


## A Theme for a screen root: default font, size and text colours, so plain Labels already look right.
static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = BODY
	t.set_color(&"font_color", &"Label", TEXT)
	t.set_color(&"font_outline_color", &"Label", OUTLINE)
	t.set_constant(&"outline_size", &"Label", 0)
	return t


static func _font(role: String) -> Font:
	var code := lang()
	if code != _fonts_lang:
		_fonts.clear()
		_fonts_lang = code
	var key := code + "|" + role
	if _fonts.has(key):
		return _fonts[key] as Font
	var weight := STRONG_WEIGHT if role == "strong" else BODY_WEIGHT
	var f: Font = null
	var round := _round_file()
	var noto_name := ""
	for k in NOTO_FOR.keys():
		if code == str(k) or (str(k).length() == 2 and code.begins_with(str(k))):
			noto_name = str(NOTO_FOR[k])
	var embolden: float = NOTO_EMBOLDEN + (0.2 if role == "strong" else 0.0)
	# 27/11 (sim pass r1, finding 6): a letter the main face lacks used to come from plain Fredoka (its file
	# default is wght 300, Light) or a plain Noto: a Hebrew, Korean or Thai word inside another language (the
	# language list, names) looked thin. The fallbacks are now the same Fredoka weight, then every Noto of the
	# Lang chain emboldened like the main Noto faces, so every script gets a bold face of the same weight.
	var round_w: FontVariation = null
	if round != null:
		round_w = FontVariation.new()
		round_w.base_font = round
		round_w.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	if noto_name != "" and ResourceLoader.exists(NOTO_DIR + noto_name + ".ttf"):
		var v := FontVariation.new()
		v.base_font = load(NOTO_DIR + noto_name + ".ttf") as Font
		v.variation_embolden = embolden
		if round_w != null:
			var fb: Array[Font] = [round_w]
			fb.append_array(_bold_chain(round, embolden, v.base_font))
			v.fallbacks = fb		# Fredoka then the bold Noto chain: nothing is ever tofu, nothing thin
		f = v
	elif round_w != null:
		round_w.fallbacks = _bold_chain(round, embolden, null)
		f = round_w
	if f == null:
		f = ThemeDB.fallback_font
	_fonts[key] = f
	return f


## The Lang-installed Noto chain behind Fredoka (same fonts, same order), each emboldened by `embolden` (the
## subsets are instanced at weight 600; the main Noto faces get the same embolden). `skip` is left out.
static func _bold_chain(round: FontFile, embolden: float, skip: Font) -> Array[Font]:
	var out: Array[Font] = []
	if round == null:
		return out
	for fb in round.fallbacks:
		var ff := fb as Font
		if ff == null or ff == skip:
			continue
		var bv := FontVariation.new()
		bv.base_font = ff
		bv.variation_embolden = embolden
		out.append(bv)
	return out


## Fredoka with the current language's Noto chain. The chain is copied from Fonts.HEADLINE (Orbitron, kept alive
## by the Fonts autoload), which Lang re-chains on every language change: same fonts, same order.
static func _round_file() -> FontFile:
	if _round == null and ResourceLoader.exists(ROUND_PATH):
		_round = load(ROUND_PATH) as FontFile
	if _round == null:
		return null
	var fonts := _autoload(&"Fonts")
	if fonts != null and fonts.get("HEADLINE") is Font:
		var chain: Array[Font] = (fonts.get("HEADLINE") as Font).fallbacks
		if _round.fallbacks != chain:
			_round.fallbacks = chain.duplicate()
	return _round


static func _has_digit(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 48 and c <= 57:
			return true
	return false


static func _autoload(n: StringName) -> Node:
	var ml := Engine.get_main_loop()
	if ml is SceneTree and (ml as SceneTree).root != null:
		return (ml as SceneTree).root.get_node_or_null(NodePath(String(n)))
	return null
