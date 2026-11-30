extends Node
class_name BossComm
## Boss comm window (28/11, display and sound only): a small window that shows WHO drives the boss
## (round portrait in a frame tinted with the boss colour, a name tag) and WHAT it says (the caption,
## with the voice clip when one exists). Lines and slots: docs/art/BOSS_BIBLE.md section 3; clips in
## assets/audio/boss_lines/<lang>/<driver>_<n>.mp3 (player's language first, then en, else caption only).
## 30/11: only en/ exists (Inworld tts-2 emotion voices); native voices per language come later.
##
## Reads the boss (hp, display phase, arrival, defeat) and EventBus.player_died; never writes game
## state, never touches GameRng or the global random numbers, never sends anything over the network.
## Every device runs its own copy (co-op and online included). Main adds it with one call:
## BossComm.on_boss_spawned(main, boss).
##
## Fairness (fix round 28/11): the window lives in the WORLD canvas, right after the background, so every
## enemy, shot, pickup and the ship draw on top of it; its backing is see-through. It sits directly under the
## boss's name line.
##
## Triggers: slot 1 once the boss name card has cleared; 4 at the first phase change; 6 when the
## player loses a life during the fight; 7 at defeat (defeated portrait, plus the bubble gag); 3 on a
## hit at most every HIT_GAP s and never over another line; 2 and 5 once each after QUIET_SECS with no
## line. Mini-bosses: 1 and 7 only. One line at a time; a higher priority line replaces a lower one.
## Slot 8 (the ending cheer) is listed and translated but has no trigger yet: it belongs to the ending scene.

## Test-only switch: false = the comm window never starts (seeded runs compare on and off).
## `-- --boss_comm=off` on the command line turns it off for a child process.
static var enabled: bool = not OS.get_cmdline_user_args().has("--boss_comm=off")

## When the trace switch is on (`-- --boss_comm_trace`), every line shown is printed as "BOSSCOMM <driver>:<slot>"
## (the seeded on/off test reads it from the child process).
static var trace: bool = OS.get_cmdline_user_args().has("--boss_comm_trace")
const HIT_GAP: float = 12.0
const QUIET_SECS: float = 10.0
const CLIP_PAD: float = 0.6
const NO_CLIP_SECS: float = 2.5
const ENTRANCE_MIN_AFTER: float = 0.35  ## Main shows the name card BOSS_NAME_AT (0.25 s) after arrival
const ENTRANCE_MAX_WAIT: float = 4.0
const SLIDE_PX: float = 36.0
const GAG_SECS: float = 1.5
## Slim window (fix round): a 72 px face (kit request: a PORTRAIT_TINY token), see-through backing.
const PORTRAIT_PX: float = 72.0
const BACKING_ALPHA: float = 0.55
## A life-lost line that arrives while a line of equal rank is up waits this long for its turn.
const PENDING_SECS: float = 3.0
const GAG_PX: float = SbTheme.PORTRAIT_CARD
const WINDOW_MAX_W: float = 720.0
## Voice folder (a static so a test can point it at an empty folder: a missing clip = caption only).
static var voice_dir: String = "res://assets/audio/boss_lines/"
const PORTRAIT_PATH: String = "res://assets/sprites/boss/boss_%s_%s.png"

const SLOT_ENTRANCE := 1
const SLOT_TAUNT := 2
const SLOT_HIT := 3
const SLOT_PHASE := 4
const SLOT_TAUNT2 := 5
const SLOT_LIFE := 6
const SLOT_DEFEAT := 7
const SLOT_CHEER := 8		## no trigger yet (ending scene), see the header
## Higher replaces lower. Equal never replaces, except a defeat.
const PRIORITY := {1: 1, 2: 0, 3: 0, 4: 2, 5: 0, 6: 2, 7: 3, 8: 3}

const DRIVER_FOR := {
	Boss.Type.BOSS1: "ZUZU", Boss.Type.BOSS2: "BOLO", Boss.Type.BOSS3: "MIMI", Boss.Type.BOSS4: "LUMI",
	Boss.Type.BOSS5: "DUSTY", Boss.Type.ARCHON: "ARCHON", Boss.Type.HERALD: "TUBA", Boss.Type.FINAL: "SKYBREAKER"}
## Name tag text (English key, through tr()). THE SKYBREAKER reuses the boss name key.
const DRIVER_NAME := {
	"ZUZU": "ZUZU", "BOLO": "BOLO", "MIMI": "MIMI", "LUMI": "LUMI", "DUSTY": "DUSTY",
	"ARCHON": "ARCHON", "TUBA": "TUBA", "SKYBREAKER": "THE SKYBREAKER"}
## Frame tint = the boss's dominant colour (BOSS_BIBLE section 1 table; Herald teal from rule 1b). Dark hulls
## (Hornet charcoal, Archon slate) use their signature colour instead so the rim reads on the dark panel.
const DRIVER_TINT := {
	"ZUZU": Color("#ffe45c"), "BOLO": Color("#8fb24a"), "MIMI": Color("#c58bef"), "LUMI": Color("#ff8fd0"),
	"DUSTY": Color("#dce3f5"), "ARCHON": Color("#8cff4a"), "TUBA": Color("#14a6b8"), "SKYBREAKER": Color("#d7263d")}
## The English lines are the translation keys (docs/art/bosses/lines/en.json, slots 1 to 8).
const LINES := {
	"ZUZU": ["Bzz! STOP right there! The Hornet Queen is in charge of this lane!",
		"Bzz! Watch my stingers go! Zip, zip, zip!",
		"Bzz! My shiny wing! I just polished it!",
		"Bzz! That's IT! All wings, full speed, NOW!",
		"Bzz! Captain Vex is going to LOVE me!",
		"Bzz! Did Captain Vex see that? Did he?",
		"Bzz... a PRACTICE ship?! That is so not fair!",
		"Bzz! Hooray, hooray! A brand new sky!"],
	"BOLO": ["Hmmm... hello, little ship. Nobody passes the Iron Tortoise.",
		"Hmmm. My shell is very, very thick.",
		"Hmmm? Hee hee... that tickles!",
		"Hmmm?! My shell! My shell is GONE! Hurry, hurry, hurry!",
		"Hmmm. Slow... but very, very strong.",
		"Hmmm. Strong shell wins this time. Try again, little ship.",
		"Hmmm... no shell. Brrr. I feel so cold.",
		"Hmmm... slowly... slowly... HOORAY!"],
	"MIMI": ["Ooh, hello, little egg! Come here and sit with Mama!",
		"Every round thing is my egg! Every single one!",
		"Oof! Gently, little egg, gently!",
		"Now Mama hugs HARDER, little egg! Big squeeze!",
		"Shhh... little egg, time for a nap.",
		"There! Safe in my nest, little egg.",
		"Oh no! My little egg... flew away!",
		"Fly well, my little egg! Mama is so proud!"],
	"LUMI": ["Look, look! It's me, me! Shiny, shiny ME!",
		"Which one is real? Me, me!",
		"My shine! My shine! It's SCRATCHED!",
		"More mirrors! More, more! Everybody look at me!",
		"So pretty. So pretty, pretty me.",
		"The mirror wins! Wins, wins! Thank you, thank you!",
		"Cracked... cracked. But still pretty, pretty.",
		"Shine, shine! A whole new sky to shine in!"],
	"DUSTY": ["Shoo! Shoo! This doorstep is CLEAN, and it stays clean!",
		"Shoo, shoo! No ships on my doorstep!",
		"Ow! Shoo! I JUST swept there!",
		"That's it! Big broom time! SHOO!",
		"Shoo! Wipe your wings first! Honestly!",
		"Shoo! There. Clean doorstep again. Good.",
		"Shoo... fine. I will sweep somewhere else.",
		"Shoo! Hmph... nice party, though."],
	"ARCHON": ["HALT! Rule one: one pilot ONLY!",
		"Rule one: alone. Always, always alone.",
		"Rule one: NO hitting the door!",
		"Rule one... I PRESS HARDER!",
		"Rule one: one is fine. Two is TOO MANY!",
		"Rule one: please... wait outside.",
		"Rule one... was WRONG?",
		"NEW rule: EVERYBODY comes in!"],
	"TUBA": ["Honk! Honk! The locks! The locks! DANGER!",
		"Honk! Nobody touches the locks! Nobody!",
		"Honk?! My bell! My poor bell! Honk!",
		"Honk honk honk honk! BIG ALARM!",
		"Honk! I am very, VERY loud!",
		"Honk! Lock safe! Good job, Tuba!",
		"Hooonk... Okay. Alarm off.",
		"Honk! Happy honk! HONK HONK!"],
	"SKYBREAKER": ["Little stars... the locks... please, help me!",
		"My locks shoot by themselves! I am sorry!",
		"Yes! That lock is looser! Again!",
		"The locks fight back! Hold on, little stars!",
		"So sleepy... hurry, little stars...",
		"Up again, little star! I believe in you!",
		"FREE! I am free! Thank you, little stars!",
		"Now, little stars... BREAK THE SKY!"]}

## What the window did, in order (tests): "<DRIVER>:<slot>" per line shown, "drop:<slot>" when refused.
var comm_log: Array = []

var _main: Node = null
var _boss: Boss = null
var _driver: String = ""
var _mini: bool = false
var _clock: float = 0.0
var _arrived_at: float = -1.0
var _entrance_done: bool = false
var _phase_said: bool = false
var _taunts_left: Array = []
var _last_hp: int = -1
var _last_shell: float = -1.0
var _hit_ready_at: float = 0.0
var _last_line_end: float = 0.0

var _cur_slot: int = 0
var _cur_until: float = 0.0
var _cur_stream: AudioStream = null

## World-canvas holder (child of Main, right after the background) for the window and the defeat bubble.
var _holder: Node2D = null
var _pending_slot: int = 0
var _pending_until: float = 0.0
var _window: PanelContainer = null
var _portrait: Control = null
var _name_label: Label = null
var _line_label: Label = null
var _row: HBoxContainer = null
var _window_y: float = 0.0
var _slide_until: float = 0.0
var _anchor_y: float = -1.0
var _reveal_next: bool = false
var _slide_tw: Tween = null
const GLIDE_RATE: float = 10.0


# ------------------------------------------------------------------ entry point

## The one call Main makes (EventBus.boss_spawned). Display only; a no-op when the switch is off.
static func on_boss_spawned(main: Node, boss: Node) -> void:
	if not enabled or main == null or not is_instance_valid(main) or not main.is_inside_tree():
		return
	if boss == null or not is_instance_valid(boss) or not (boss is Boss):
		return
	if OS.has_feature("dedicated_server"):
		return
	var c: BossComm = main.get_node_or_null(^"BossComm") as BossComm
	if c == null:
		c = BossComm.new()
		c.name = "BossComm"
		main.add_child(c)
	c._main = main
	c.track(boss as Boss)


static func driver_for(t: int) -> String:
	return String(DRIVER_FOR.get(t, "ZUZU"))


static func line_text(driver: String, slot: int) -> String:
	var arr: Array = LINES.get(driver, [])
	return String(arr[slot - 1]) if slot >= 1 and slot <= arr.size() else ""


## Voice clip for a line: the player's language folder, then English; null when neither exists.
static func voice_path(driver: String, slot: int, lang: String = "") -> String:
	if lang == "":
		lang = _lang()
	var file: String = "%s_%d.mp3" % [driver.to_lower(), slot]
	for code in [lang, "en"]:
		var p: String = voice_dir + String(code) + "/" + file
		if ResourceLoader.exists(p):
			return p
	return ""


static func portrait_path(driver: String, mood: String) -> String:
	return PORTRAIT_PATH % [driver.to_lower(), mood]


static func _lang() -> String:
	var l: Node = Engine.get_main_loop().root.get_node_or_null(^"/root/Lang") if Engine.get_main_loop() is SceneTree else null
	return String(l.get("current")) if l != null else "en"


# ------------------------------------------------------------------ life cycle

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if not EventBus.player_died.is_connected(_on_player_died):
		EventBus.player_died.connect(_on_player_died)


func _exit_tree() -> void:
	_stop_my_voice()
	if EventBus.player_died.is_connected(_on_player_died):
		EventBus.player_died.disconnect(_on_player_died)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		# the pause menu (or a game over card) froze the game: no voice under it, the line ends
		_end_line()


## Start following a boss (a new one replaces the old one).
func track(b: Boss) -> void:
	_card_fade = false
	_untrack()
	_boss = b
	_driver = driver_for(int(b.type))
	_mini = b.mini
	_entrance_done = false
	_phase_said = false
	_taunts_left = [] if _mini else [SLOT_TAUNT, SLOT_TAUNT2]
	_last_hp = b.hp
	_last_shell = b.shell_fraction()
	_hit_ready_at = 0.0
	_arrived_at = _clock if b.shown_arrived else -1.0
	if not b.arrived.is_connected(_on_arrived):
		b.arrived.connect(_on_arrived)
	if not b.defeated.is_connected(_on_defeated):
		b.defeated.connect(_on_defeated)


## Stop following the boss: its signals are disconnected, its pending line dropped.
func _untrack() -> void:
	if _boss != null and is_instance_valid(_boss):
		if _boss.arrived.is_connected(_on_arrived):
			_boss.arrived.disconnect(_on_arrived)
		if _boss.defeated.is_connected(_on_defeated):
			_boss.defeated.disconnect(_on_defeated)
	_boss = null
	_pending_slot = 0


## The boss left without a defeat (network despawn, co-op end, disconnect, run over): the line and its
## voice end now and nothing more is said. A defeat line already up stays.
func _lose_boss() -> void:
	_untrack()
	if _cur_slot != SLOT_DEFEAT:
		_end_line()


func _on_arrived(b: Boss) -> void:
	if b == _boss and _arrived_at < 0.0:
		_arrived_at = _clock


func _on_defeated(b: Boss) -> void:
	if not is_inside_tree() or not is_instance_valid(b) or b != _boss:
		return		# only the boss this window follows
	var drv: String = driver_for(int(b.type))
	var at: Vector2 = b.global_position
	_untrack()
	say(SLOT_DEFEAT, drv)
	_defeat_gag(drv, at)


func _on_player_died() -> void:
	if not is_inside_tree() or _mini or not _boss_live() or _arrived_at < 0.0:
		return
	if not say(SLOT_LIFE):
		_pending_slot = SLOT_LIFE
		_pending_until = _clock + PENDING_SECS


func _boss_live() -> bool:
	return _boss != null and is_instance_valid(_boss) and _boss.is_inside_tree() and not _boss.is_queued_for_deletion() and _boss.hp > 0


# ------------------------------------------------------------------ per frame

func _process(delta: float) -> void:
	# real seconds: the death slow-mo and hit-stop never stretch a line
	var dt: float = delta / maxf(Engine.time_scale, 0.0001)
	_clock += dt
	if _cur_slot != 0 and _clock >= _cur_until:
		_end_line()
	if _boss != null and (not is_instance_valid(_boss) or not _boss.is_inside_tree() or _boss.is_queued_for_deletion()):
		_lose_boss()
	if _boss_live():
		if _pending_slot != 0 and _cur_slot == 0:
			if _clock <= _pending_until:
				say(_pending_slot)
			_pending_slot = 0
		_watch_boss()
	if _window != null and is_instance_valid(_window) and _window.visible:
		_place_window(false)
		if _reveal_next:
			_reveal_next = false
			_window.modulate.a = 1.0
		_yield_to_end_card()


## Display only (last round 28/11, kid panel): the end card (BOSS DEFEATED! / THE GIANT IS FREE!) never sits on
## the window: the window fades out when the card would touch it (the voice line plays on).
func _yield_to_end_card() -> void:
	if _card_fade or _main == null or not is_instance_valid(_main):
		return
	var hud: Variant = _main.get("_hud_root")
	if not (hud is Node) or not is_instance_valid(hud):
		return
	var card: Control = (hud as Node).find_child("BossDefeatedCard", true, false) as Control
	if card == null or not card.is_visible_in_tree():
		return
	var xf: Transform2D = _window.get_global_transform_with_canvas()
	var wr := Rect2(xf.origin, _window.size * xf.get_scale())
	if not card.get_global_rect().grow(SbTheme.SPACE_S).intersects(wr):
		return
	_card_fade = true
	var tw := SbKit.tween(_window)
	if tw == null:
		_window.modulate.a = 0.0
	else:
		tw.tween_property(_window, "modulate:a", 0.0, 0.2)


var _card_fade: bool = false


func _watch_boss() -> void:
	var b: Boss = _boss
	if _arrived_at < 0.0:
		if b.shown_arrived:
			_arrived_at = _clock
		return
	if not _entrance_done:
		var since: float = _clock - _arrived_at
		if since >= ENTRANCE_MIN_AFTER and (not _banner_up() or since >= ENTRANCE_MAX_WAIT):
			_entrance_done = say(SLOT_ENTRANCE)		# refused (a higher line is up): try again next frame
		_last_hp = b.hp
		_last_shell = b.shell_fraction()
		return
	if _mini:
		return
	# first phase change (display phase: a co-op puppet's share works too)
	if not _phase_said and b.display_phase() >= 1:
		_phase_said = say(SLOT_PHASE)		# refused (a life-lost line is up): said when it ends
	# a hit: the core lost hull or the shell did
	var shell: float = b.shell_fraction()
	var hit: bool = b.hp < _last_hp or shell < _last_shell - 0.0001
	_last_hp = b.hp
	_last_shell = shell
	if hit and _cur_slot == 0 and _clock >= _hit_ready_at:
		say(SLOT_HIT)
	# quiet stretch taunts
	if _cur_slot == 0 and not _taunts_left.is_empty() and _clock - _last_line_end >= QUIET_SECS:
		say(int(_taunts_left[0]))


## True while Main's boss warning or name card is on screen.
func _banner_up() -> bool:
	if _main == null or not is_instance_valid(_main):
		return false
	var hud: Node = _main.get("_hud_root")
	if hud == null or not is_instance_valid(hud):
		return false
	return hud.find_child("BossNameCard", true, false) != null or hud.find_child("BossWarning", true, false) != null


# ------------------------------------------------------------------ lines

## Show a line (and play its clip). Returns false when a line of equal or higher priority is up.
func say(slot: int, driver: String = "") -> bool:
	if not is_inside_tree():
		return false
	if driver == "":
		driver = _driver
	if driver == "" or line_text(driver, slot) == "":
		return false
	if _cur_slot != 0:
		var mine: int = int(PRIORITY.get(slot, 0))
		var cur: int = int(PRIORITY.get(_cur_slot, 0))
		if mine < cur or (mine == cur and slot != SLOT_DEFEAT):
			comm_log.append("drop:%d" % slot)
			return false
	_taunts_left.erase(slot)
	if slot == SLOT_HIT:
		_hit_ready_at = _clock + HIT_GAP
	var stream: AudioStream = null
	var path: String = voice_path(driver, slot)
	if path != "":
		stream = load(path) as AudioStream
	var secs: float = NO_CLIP_SECS
	if stream != null:
		secs = stream.get_length() + CLIP_PAD
	_stop_my_voice()
	_cur_stream = null
	if stream != null and _sound_allowed():
		AudioManager.play_voice(stream)
		_cur_stream = stream
	_cur_slot = slot
	_cur_until = _clock + secs
	comm_log.append("%s:%d" % [driver, slot])
	if trace:
		print("BOSSCOMM %s:%d" % [driver, slot])
	_show_window(driver, slot)
	return true


func _sound_allowed() -> bool:
	if get_tree().paused:
		return false
	if AudioManager.get_sfx_volume() <= AudioManager.VOLUME_OFF:
		return false
	for bus in [&"Master", &"SFX"]:
		var i: int = AudioServer.get_bus_index(bus)
		if i >= 0 and AudioServer.is_bus_mute(i):
			return false
	return true


func _stop_my_voice() -> void:
	if _cur_stream == null:
		return
	var vp: Variant = AudioManager.get("_voice_player")
	if vp is AudioStreamPlayer and is_instance_valid(vp) and (vp as AudioStreamPlayer).stream == _cur_stream and (vp as AudioStreamPlayer).playing:
		AudioManager.stop_voice()
	_cur_stream = null


## A slide-in still running from the line before must not move or fade the new one.
func _kill_slide() -> void:
	if _slide_tw != null and _slide_tw.is_valid():
		_slide_tw.kill()
	_slide_tw = null
	_slide_until = 0.0


func _end_line() -> void:
	_stop_my_voice()
	_kill_slide()
	if _cur_slot != 0:
		_last_line_end = _clock
	_cur_slot = 0
	if _window != null and is_instance_valid(_window):
		_window.visible = false


## Slot on screen now (0 = none). Tests.
func current_slot() -> int:
	return _cur_slot


func window() -> Control:
	return _window


# ------------------------------------------------------------------ the window

func _ensure_window() -> void:
	if _window != null and is_instance_valid(_window):
		return
	_ensure_holder()
	_window = PanelContainer.new()
	_window.name = "BossCommWindow"
	_window.theme = SbTheme.make_theme()
	_holder.add_child(_window)
	var m := MarginContainer.new()
	m.name = "Margin"
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, SbTheme.SPACE_XS)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, SbTheme.SPACE_XS / 4)
	_window.add_child(m)
	_row = HBoxContainer.new()
	_row.name = "Row"
	_row.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	m.add_child(_row)
	var col := VBoxContainer.new()
	col.name = "Text"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	# the font's own line box is loose (about 65 px for a 30 px line): the name and the caption sit closer
	col.add_theme_constant_override(&"separation", -SbTheme.SPACE_M)
	_row.add_child(col)
	_name_label = SbKit.label("", SbTheme.SMALL, SbTheme.PRIMARY, "start", "line")
	_name_label.name = "DriverName"
	_name_label.add_theme_font_override(&"font", SbTheme.strong_font())
	col.add_child(_name_label)
	_line_label = SbKit.label("", SbTheme.SMALL, SbTheme.TEXT, "start", "para")
	_line_label.name = "Line"
	_line_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_line_label)
	# slim window: no label padding (as the HUD's LIVES word)
	for l in [_name_label, _line_label]:
		(l as Label).add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
	_window.visible = false


## The holder sits in Main's world canvas right after the background (ParallaxBg, Starfield): enemies, shots,
## pickups, the boss and the ship come later in the tree at the same or a higher z, so they draw over it.
func _ensure_holder() -> void:
	if _holder != null and is_instance_valid(_holder):
		return
	_holder = Node2D.new()
	_holder.name = "BossCommWorld"
	var host: Node = _main if _main != null and is_instance_valid(_main) else self
	host.add_child(_holder)
	if host == _main:
		var after: int = -1
		for c in _main.get_children():
			if c is Starfield or (c.get_script() != null and String((c.get_script() as Script).resource_path).ends_with("ParallaxBg.gd")):
				after = maxi(after, c.get_index())
		_main.move_child(_holder, after + 1)


func holder() -> Node2D:
	return _holder


func _show_window(driver: String, slot: int) -> void:
	_ensure_window()
	var tint: Color = DRIVER_TINT.get(driver, SbTheme.SECONDARY)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(SbTheme.BG, BACKING_ALPHA)		# see-through: shots behind still read
	sb.border_color = tint
	sb.set_border_width_all(SbTheme.OUTLINE_W)
	sb.set_corner_radius_all(SbTheme.RADIUS)
	sb.anti_aliasing = true
	_window.add_theme_stylebox_override(&"panel", sb)
	var mood: String = "hit" if slot == SLOT_HIT else ("defeated" if slot == SLOT_DEFEAT else "taunt")
	if _portrait != null and is_instance_valid(_portrait):
		_portrait.free()
	_portrait = _make_portrait(driver, mood, PORTRAIT_PX, tint)
	_portrait.name = "Portrait"
	_row.add_child(_portrait)
	# RTL: the face sits on the reading side, the caption runs toward it
	var rtl: bool = SbTheme.is_rtl()
	_row.move_child(_portrait, _row.get_child_count() - 1 if rtl else 0)
	_name_label.add_theme_color_override(&"font_color", tint.lightened(0.25) if tint.get_luminance() < 0.5 else tint)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	_line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	SbKit.set_text(_name_label, tr(String(DRIVER_NAME.get(driver, driver))))
	SbKit.set_text(_line_label, line_text(driver, slot))		## English on purpose (30/11): captions match the English boss voices
	_window.set_meta(&"driver", driver)
	_window.set_meta(&"slot", slot)
	_window.set_meta(&"mood", mood)
	_window.set_meta(&"clip", _cur_stream != null)
	_ignore_mouse(_window)
	_window.visible = true
	_window.modulate.a = 1.0
	_kill_slide()
	_place_window(true)
	var tw := SbKit.tween(_window)
	_slide_tw = tw
	if tw != null:
		_slide_until = _clock + SbTheme.POP_SEC
		var end_y: float = _window.position.y
		_window.position.y = end_y - SLIDE_PX
		_window.modulate.a = 0.0
		tw.tween_property(_window, "position:y", end_y, SbTheme.POP_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_window, "modulate:a", 1.0, SbTheme.POP_SEC * 0.6)
	else:
		# reduce motion: no slide; shown from the next frame, once the caption has its real height
		_window.modulate.a = 0.0
		_reveal_next = true


## Width, then the top (window_top).
func _place_window(now: bool) -> void:
	if _window == null or not is_instance_valid(_window) or not _window.is_inside_tree():
		return
	var vp: Vector2 = _window.get_viewport().get_visible_rect().size
	var ins: Dictionary = SbKit.safe_insets(_window.get_viewport())
	var w: float = minf(WINDOW_MAX_W, vp.x - float(ins.left) - float(ins.right) - 2.0 * SbTheme.SPACE_M)
	_window.custom_minimum_size = Vector2(w, 0)
	_window.size = Vector2(w, _window.get_combined_minimum_size().y)
	var y: float = window_top(vp, _window.size.y)
	var x: float = float(ins.left) + (vp.x - float(ins.left) - float(ins.right) - w) * 0.5
	_window_y = y
	if now or not SbKit.animating():
		_window.position = Vector2(x, y)
		return
	_window.position.x = x
	if _clock < _slide_until:
		return		# the slide-in tween owns position.y for its POP_SEC
	# the boss bar moved (a bigger name label, a new boss): glide instead of jumping
	_window.position.y = lerpf(_window.position.y, y, clampf(get_process_delta_time() * GLIDE_RATE, 0.0, 1.0))


## Top edge of the window for a window `h` tall: directly under the boss's name line (its lowest point while
## the boss bobs), never on the HUD rows or the pause button. With no boss left (the defeat line) it keeps
## the place it had, so it never jumps up over the HUD-side cards.
func window_top(vp: Vector2, h: float) -> float:
	var y: float = float(SbKit.safe_insets(get_viewport()).top) + SbTheme.SPACE_S
	for r in avoid_rects_above():
		y = maxf(y, (r as Rect2).end.y + SbTheme.SPACE_S)
	var any_boss: bool = false
	for b in get_tree().get_nodes_in_group(&"bosses"):
		if b is Boss and is_instance_valid(b) and not b.is_queued_for_deletion() and b.is_inside_tree():
			any_boss = true
			y = maxf(y, bar_band_bottom(b as Boss, vp) + SbTheme.SPACE_XS)
	if not any_boss and _anchor_y >= 0.0:
		y = maxf(y, _anchor_y)
	elif any_boss:
		_anchor_y = y
	return y


## Lowest canvas y the boss's bar and name label reach while it bobs (Boss._update_hp_bar maths).
static func bar_band_bottom(b: Boss, vp: Vector2) -> float:
	var target: float = float(b.get("_target_y")) if b.get("_target_y") != null else b.global_position.y
	var cy: float = maxf(target, b.global_position.y) + 18.0
	var y: float = clampf(cy + b.boss_size * 0.5 + 10.0, 70.0, vp.y * 0.62)
	var lab_h: float = 40.0
	if b._hp_label != null and is_instance_valid(b._hp_label):
		lab_h = maxf(lab_h, b._hp_label.size.y)
	return y + Boss.HP_BAR_H + 3.0 + 4.0 + lab_h


## HUD rows and the pause button (canvas rects).
func avoid_rects_above() -> Array:
	var out: Array = []
	if _main == null or not is_instance_valid(_main):
		return out
	for key in ["_hud_left", "_hud_right"]:
		var c: Variant = _main.get(key)
		if c is Control and is_instance_valid(c) and (c as Control).is_visible_in_tree():
			out.append((c as Control).get_global_rect())
	if _main.has_method("_touch_layer") and _main.has_method("_pause_rect"):
		var mc: Variant = _main.call("_touch_layer")
		if mc != null:
			var pr: Rect2 = _main.call("_pause_rect", mc)
			if pr.size.x > 0.0:
				out.append(pr)
	return out


func _make_portrait(driver: String, mood: String, px: float, tint: Color) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(px, px)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.set_meta(&"mood", mood)
	var disc := Panel.new()
	disc.name = "Disc"
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := StyleBoxFlat.new()
	bg.bg_color = SbTheme.PORTRAIT_BG
	bg.set_corner_radius_all(int(px * 0.5))
	bg.anti_aliasing = true
	disc.add_theme_stylebox_override(&"panel", bg)
	disc.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	holder.add_child(disc)
	var path: String = portrait_path(driver, mood)
	if not ResourceLoader.exists(path):
		path = portrait_path(driver, "taunt")
	if ResourceLoader.exists(path):
		var pic := TextureRect.new()
		pic.name = "Picture"
		pic.texture = load(path) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		disc.add_child(pic)
	var ring := Panel.new()
	ring.name = "Ring"
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.border_color = tint
	rs.set_border_width_all(SbTheme.OUTLINE_W)
	rs.set_corner_radius_all(int(px * 0.5))
	rs.anti_aliasing = true
	ring.add_theme_stylebox_override(&"panel", rs)
	holder.add_child(ring)
	_ignore_mouse(holder)
	return holder


static func _ignore_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse(c)


# ------------------------------------------------------------------ defeat gag (bible rule 8)

## The driver's defeated face in a clear bubble floats up from the wreck and off the top of the screen.
## Pure decoration on the comm layer: no collision, no effect on the reward or the sector flow. Frees itself.
func _defeat_gag(driver: String, at: Vector2) -> void:
	_ensure_window()
	if _holder == null or not is_instance_valid(_holder):
		return
	var bubble := Control.new()
	bubble.name = "BossDefeatBubble"
	bubble.custom_minimum_size = Vector2(GAG_PX, GAG_PX)
	bubble.size = Vector2(GAG_PX, GAG_PX)
	var face := _make_portrait(driver, "defeated", GAG_PX * 0.86, Color(0.85, 0.95, 1.0, 0.0))
	face.position = Vector2(GAG_PX * 0.07, GAG_PX * 0.07)
	face.size = Vector2(GAG_PX * 0.86, GAG_PX * 0.86)
	bubble.add_child(face)
	var shell := _Bubble.new()
	shell.name = "Shell"
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bubble.add_child(shell)
	_ignore_mouse(bubble)
	_holder.add_child(bubble)
	bubble.pivot_offset = bubble.size * 0.5
	bubble.position = at - bubble.size * 0.5
	var wr: WeakRef = weakref(bubble)
	var free_it := func() -> void:
		var n: Variant = wr.get_ref()
		if n != null and is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
			(n as Node).queue_free()
	var tw := SbKit.tween(bubble)
	if tw != null:
		var end := Vector2(at.x - bubble.size.x * 0.5, -bubble.size.y * 1.2)
		bubble.scale = Vector2(0.5, 0.5)
		tw.tween_property(bubble, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(bubble, "position", end, GAG_SECS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(free_it)
	# safety net (and the whole show with reduce motion: it just sits there, then goes)
	if is_inside_tree():
		get_tree().create_timer(GAG_SECS + 0.1, false, false, true).timeout.connect(free_it)


## The clear bubble: a pale rim, a soft fill and a white shine (drawn, no texture).
class _Bubble extends Control:
	func _draw() -> void:
		var r: float = minf(size.x, size.y) * 0.5
		var c: Vector2 = size * 0.5
		draw_circle(c, r, Color(0.75, 0.9, 1.0, 0.14))
		draw_arc(c, r - 2.0, 0.0, TAU, 48, Color(0.85, 0.95, 1.0, 0.85), 4.0, true)
		draw_arc(c, r * 0.78, PI * 1.08, PI * 1.42, 16, Color(1, 1, 1, 0.8), 5.0, true)
		draw_circle(c + Vector2(-r * 0.42, -r * 0.5), r * 0.07, Color(1, 1, 1, 0.9))
