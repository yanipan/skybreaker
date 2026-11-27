extends Node
## Audio manager singleton.
## Handles SFX pooling, music crossfade, and haptic feedback.
##
## 27/11 SOUND PASS (docs/AUDIO_PASS.md has the API and the call sites):
##   ui(name) / event(name)       named interface and moment sounds, with cooldowns
##   set_music_volume / set_sfx_volume (0..1, saved in SbPrefs) + getters
##   voices in pools by role (weapons, impacts, rewards, ui, big moments) with
##   priorities, so gunfire never cuts a reward or a boss death
##   the game track loops body to body (no 3 s hole) and alternates with section B
##   music ducks under big moments; weapons dip under the player's own hits
##
## IMPORTANT: every audio asset is loaded LAZILY (on first access via the
## SFX_*() helper functions) instead of `preload()`'d at script-parse time.
##
## Why: this script is an autoload, so its constants are evaluated BEFORE
## the very first scene (Boot.tscn) gets to draw a single frame. Preloading
## ten MP3s here was costing the player 2-3 seconds of dark screen on every
## launch — Godot was sitting in the audio importer while nothing was on
## screen yet. Lazy loading drops the boot cost to ~0 ms; each clip pays
## its own decode the first time it actually plays, which is invisible.
##
## Other scripts call e.g. AudioManager.SFX_BEAM today as a property; we
## keep that exact spelling working by exposing each clip as a function
## call dressed up as the same name. Existing call sites stay untouched.

## Size of the old single round-robin pool (before 27/11). Kept: the test's
## mutation check rebuilds that pool to prove the role pools fix it.
const SFX_POOL_SIZE: int = 16

# Asset paths — kept as constants so the file is the single source of
# truth, but the actual AudioStream resources are loaded on demand.
const _PATH_BG_MUSIC: String = "res://assets/audio/music/basic-bg-music.mp3"
## Story cutscenes (28/11, "The Sky Race"): bright G major race cue made by
## scripts/tools/make_cutscene_race.py (16 bars, pre-roll + tail like the boss
## loops). Crossfaded in while the slides play, back to the game track when
## they end. The old dark loop cutscene_mystery.mp3 stays on disk, unused.
const _PATH_CUTSCENE_MUSIC: String = "res://assets/audio/music/cutscene_race.mp3"
## Loop point of the race cue: pre-roll 0.25 s + tail 0.45 s (seamless wrap).
const CUTSCENE_LOOP_OFFSET_SEC: float = 0.70
## Narration clips live here as <beat image_file>.mp3 (scripts/tools/narration_tts.mjs).
const NARRATION_DIR: String = "res://assets/audio/narration/"
const _PATH_PLAYER_SHOT: String = "res://assets/audio/sfx/playershot1.mp3"
const _PATH_COIN_PICKUP: String = "res://assets/audio/sfx/coinpickup.mp3"
const _PATH_TORPEDO_FIRE: String = "res://assets/audio/sfx/torpedofire.mp3"
const _PATH_TORPEDO_EXPLOSION: String = "res://assets/audio/sfx/torpedoexplosion.mp3"
const _PATH_TAKING_IMPACT: String = "res://assets/audio/sfx/takingimpact.mp3"
const _PATH_SPACESHIP_EXPLODING: String = "res://assets/audio/sfx/spaceship_exploding.mp3"
const _PATH_POWERUP_ZAP: String = "res://assets/audio/sfx/electric_powerup_zap.mp3"
const _PATH_BEAM: String = "res://assets/audio/sfx/beamsound.mp3"
const _PATH_MISSILE_LAUNCH: String = "res://assets/audio/sfx/missilelaunch.mp3"
const _PATH_RED_ALERT: String = "res://assets/audio/sfx/red_alert.mp3"   ## scripts/tools/make_alert_sfx.py
## 27/11 sound pass (scripts/tools/make_ui_sfx.py, make_music_b.py). The old files stay on disk.
## Section B of the game track: 16 bars in the same key and tempo, alternates with the body.
const _PATH_BG_MUSIC_B: String = "res://assets/audio/music/bg_music_b.mp3"
## 0.3 s whoosh that replaces missilelaunch.mp3 (3 s at full scale, up to 5 a second).
const _PATH_MISSILE_LAUNCH_SHORT: String = "res://assets/audio/sfx/weapons/missile_launch.wav"
const UI_DIR: String = "res://assets/audio/sfx/ui/"
const EVENT_DIR: String = "res://assets/audio/sfx/events/"
const _PATH_SHIELD_HIT: String = EVENT_DIR + "shield_hit.wav"
const _PATH_HULL_HIT: String = EVENT_DIR + "hull_hit.wav"
## SbKit's button click (SbTheme.CLICK_SOUND_PATH) is this file: every kit button
## clicks through play_sfx, which hands it to ui(&"tap").
const _PATH_UI_TAP: String = UI_DIR + "ui_click.wav"

# Cached AudioStreams keyed by path. First access populates the cache;
# every subsequent call is a dictionary hit.
var _stream_cache: Dictionary = {}

var BG_MUSIC: AudioStream:
	get:
		return _get_stream(_PATH_BG_MUSIC)
var CUTSCENE_MUSIC: AudioStream:
	get:
		return _get_stream(_PATH_CUTSCENE_MUSIC)

# These look like properties to call sites (AudioManager.SFX_BEAM) but are
# actually getters that route through the lazy cache. Drop-in compatible
# with the previous `const SFX_X = preload(...)` pattern — no other file
# needs to change.
var SFX_PLAYER_SHOT: AudioStream:
	get: return _get_stream(_PATH_PLAYER_SHOT)
var SFX_COIN_PICKUP: AudioStream:
	get: return _get_stream(_PATH_COIN_PICKUP)
var SFX_TORPEDO_FIRE: AudioStream:
	get: return _get_stream(_PATH_TORPEDO_FIRE)
var SFX_TORPEDO_EXPLOSION: AudioStream:
	get: return _get_stream(_PATH_TORPEDO_EXPLOSION)
## 27/11: the hull-hit crunch (events/hull_hit.wav). Player.gd plays this on a
## hull hit; play_sfx turns it into event(&"hull_hit"). takingimpact.mp3 stays on disk.
var SFX_TAKING_IMPACT: AudioStream:
	get: return _get_stream(_PATH_HULL_HIT)
var SFX_SPACESHIP_EXPLODING: AudioStream:
	get: return _get_stream(_PATH_SPACESHIP_EXPLODING)
var SFX_POWERUP_ZAP: AudioStream:
	get: return _get_stream(_PATH_POWERUP_ZAP)
var SFX_BEAM: AudioStream:
	get: return _get_stream(_PATH_BEAM)
## 27/11: the short whoosh (weapons/missile_launch.wav), at most one per 150 ms.
var SFX_MISSILE_LAUNCH: AudioStream:
	get: return _get_stream(_PATH_MISSILE_LAUNCH_SHORT)
var SFX_RED_ALERT: AudioStream:
	get: return _get_stream(_PATH_RED_ALERT)
## 27/11: a real shield sound (was a null constant). Player._take_damage plays it
## when a pip blocks; play_sfx turns it into event(&"shield_hit"), which plays
## the shield BREAK instead when that hit took the last pip (Player.shield < 1).
var SFX_SHIELD_HIT: AudioStream:
	get: return _get_stream(_PATH_SHIELD_HIT)
var BG_MUSIC_B: AudioStream:
	get:
		return _get_stream(_PATH_BG_MUSIC_B) if ResourceLoader.exists(_PATH_BG_MUSIC_B) else null

## ── Arcade one-shots (20/11) ────────────────────────────────────────────────
## Synthesized by scripts/tools/make_arcade_sfx.py into this folder; the file
## names below are the contract with that script. Call play_pickup() and
## play_explosion() instead of play_sfx() for these: they pick a variant that
## is not the one just played, nudge the pitch, and keep a pile of kills from
## turning into one loud smear.
const ARCADE_DIR: String = "res://assets/audio/sfx/arcade/"
## kind -> [file names without extension, volume dB]
const PICKUP_SFX: Dictionary = {
	## One bell, nine notes: the same sound for every coin, a step higher each time.
	&"coin": [["coin_step_0", "coin_step_1", "coin_step_2", "coin_step_3", "coin_step_4",
		"coin_step_5", "coin_step_6", "coin_step_7", "coin_step_8"], -6.0],
	&"coin_big": [["coin_big"], -4.0],
	&"power_phaser": [["power_phaser"], -4.0],
	&"power_beam": [["power_beam"], -4.0],
	&"power_missile": [["power_missile"], -4.0],
	&"power_generic": [["power_generic"], -4.0],
	&"weapon_change": [["weapon_change"], -9.0],
	&"health_small": [["health_small"], -5.0],
	&"health_medium": [["health_medium"], -5.0],
	&"health_full": [["health_full"], -3.0],
	&"torpedo_ammo": [["torpedo_ammo"], -4.0],
	&"extra_life": [["extra_life"], -2.0],
	&"sidekick_join": [["sidekick_join"], -2.0],
	&"shop_buy": [["shop_buy"], -4.0],
	&"combo_up": [["combo_up"], -5.0],
	&"combo_max": [["combo_max"], -3.0],
}
const EXPLOSION_SFX: Dictionary = {
	&"small": [["explosion_small_1", "explosion_small_2", "explosion_small_3", "explosion_small_4"], -8.0],
	&"medium": [["explosion_medium_1", "explosion_medium_2", "explosion_medium_3"], -6.0],
	&"large": [["explosion_large_1", "explosion_large_2", "explosion_large_3"], -4.0],
	&"rock": [["rock_break_1", "rock_break_2", "rock_break_3"], -8.0],
	&"part": [["part_break"], -4.0],
	&"boss": [["explosion_boss"], 0.0],
}
## EnemyExplosion.burst_radius below these values counts as small / medium;
## anything larger is large. Enemy bursts are enemy_size * 0.65, so grunts and
## dodgers (size under 80) are small, tanks and lancers (over 115) are large.
const EXPLOSION_SMALL_BELOW: float = 52.0
const EXPLOSION_MEDIUM_BELOW: float = 75.0
## A money pickup worth at least this much plays the big-coin sound.
const COIN_BIG_VALUE: int = 30
## Coins picked up within this gap of each other climb in pitch; the next
## lone coin starts with the chime again.
const COIN_STREAK_GAP_MS: int = 650
## The climb is nine files, coin_step_0 .. coin_step_8 (G5 A5 B5 D6 E6 G6 A6 B6
## D7: the pentatonic of the music's key, G major). The first coin of a streak
## is step 0, the same bell as all the others. After the top the streak keeps
## turning over the last three notes: still rising, never shrill.
const COIN_TOP_LOOP: int = 3
## Kill-combo callout: the same climb played on G, then C, then D (I, IV, V
## of G major), in semitones.
const COMBO_TIER_SEMITONES: Array[int] = [0, 5, 7]
## At most this many explosion sounds may start inside one window; the rest
## of a chain kill is skipped (the screen shake and the bursts still show it).
const EXPLOSION_WINDOW_MS: int = 70
const EXPLOSION_MAX_PER_WINDOW: int = 3

var _last_variant: Dictionary = {}       ## kind -> index played last
var _coin_streak: int = 0
var _coin_last_ms: int = -100000
var _explosion_window_start_ms: int = -100000
var _explosion_in_window: int = 0

## Every SFX player, all pools (flat list).
var _sfx_players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
## Second music deck so a cutscene track can crossfade over the game track
## and hand back without a gap. `_music_player` is always the live deck.
var _music_player_alt: AudioStreamPlayer
## Narration deck: one line at a time, music ducks while it speaks.
var _voice_player: AudioStreamPlayer
var _voice_req_db: float = 2.0
var _cutscene_music_on: bool = false
## Counts every sound that started (was the round-robin index before 27/11;
## SfxTest reads it to see that something played).
var _sfx_index: int = 0
var _pending_music: bool = true   ## Music boot is deferred — see _ready


# ── voice pools by role (27/11) ──────────────────────────────────────────────────
# Before: one pool of 16, round robin, no priority, so the phaser (up to 12
# shots a second) cut off boss deaths and the extra life after about a second.
# Now each role has its own voices. Inside a pool a new sound takes a free
# voice, else the least important (then oldest) one, and only if that one is
# not more important than itself; otherwise the new sound is dropped. Gunfire
# can therefore only ever cut gunfire. Total polyphony = sum of POOL_SIZES.
const POOL_WEAPON: int = 0    ## player and enemy fire
const POOL_IMPACT: int = 1    ## explosions, rocks, boss parts, the player's own hits
const POOL_REWARD: int = 2    ## coins, pickups, combos, shop, menu rewards
const POOL_UI: int = 3        ## taps and interface answers
const POOL_BIG: int = 4       ## boss death, player death, extra life, stings, warnings
const POOL_SHARED: int = 5    ## test only: the old single 16-voice round robin
const POOL_SIZES: Array[int] = [6, 6, 6, 3, 5]
const POOL_NAMES: Array[String] = ["weapon", "impact", "reward", "ui", "big", "shared"]
## Priorities inside a pool: higher wins a voice.
const PRIO_LOW: int = 0       ## count ticks
const PRIO_NORMAL: int = 1
const PRIO_HIGH: int = 2
const PRIO_TOP: int = 3       ## hits on the player, boss death, extra life, stings
## Test switch: route every sound through the old shared round-robin pool. The
## test turns it on to prove (by mutation) that the role pools are what keeps a
## reward alive under gunfire. Never on in the game.
var shared_pool_for_test: bool = false
## pool index -> Array of voice records {p, until, prio, start, stream, db}
var _voices: Array = []
var _shared_rr: int = 0
## Sounds dropped because their pool was full of more important ones.
var voices_dropped: int = 0
var _last_play_ms: Dictionary = {}       ## stream path -> ms (per-stream minimum gap)
var _route_cache: Dictionary = {}

## Missile launch: with this trim one launch sits 11.8 dB under the old file
## (phone band, as played at Player.gd's -4 dB) and a salvo wash at 2.8-5.2 a
## second is 17-19 dB under the old one, 3-5 dB under the phaser's (docs/AUDIO_PASS.md).
const MISSILE_TRIM_DB: float = -1.5
## Beam start (3 s, also the enemy beam): its level already matches the phaser
## wash (-15 dB phone band); this only takes its decoded peak (+0.2 dBFS) under full scale.
const BEAM_TRIM_DB: float = -1.5
## Legacy streams played through play_sfx: path -> [pool, priority, min gap ms, trim dB].
## The trim keeps call sites in other files untouched while levels are fixed here.
const STREAM_ROUTES: Dictionary = {
	"res://assets/audio/sfx/playershot1.mp3": [POOL_WEAPON, PRIO_NORMAL, 40, 0.0],
	"res://assets/audio/sfx/missilelaunch.mp3": [POOL_WEAPON, PRIO_NORMAL, 150, -12.0],
	"res://assets/audio/sfx/weapons/missile_launch.wav": [POOL_WEAPON, PRIO_NORMAL, 150, MISSILE_TRIM_DB],
	"res://assets/audio/sfx/beamsound.mp3": [POOL_WEAPON, PRIO_HIGH, 120, BEAM_TRIM_DB],
	"res://assets/audio/sfx/torpedofire.mp3": [POOL_WEAPON, PRIO_HIGH, 0, 0.0],
	"res://assets/audio/sfx/fire1.mp3": [POOL_WEAPON, PRIO_NORMAL, 45, 0.0],
	"res://assets/audio/sfx/fire2.mp3": [POOL_WEAPON, PRIO_NORMAL, 45, 0.0],
	"res://assets/audio/sfx/fire3.mp3": [POOL_WEAPON, PRIO_NORMAL, 45, 0.0],
	"res://assets/audio/sfx/fire4.mp3": [POOL_WEAPON, PRIO_NORMAL, 45, 0.0],
	"res://assets/audio/sfx/torpedoexplosion.mp3": [POOL_IMPACT, PRIO_HIGH, 0, 0.0],
	"res://assets/audio/sfx/takingimpact.mp3": [POOL_IMPACT, PRIO_TOP, 60, 0.0],
	"res://assets/audio/sfx/spaceship_exploding.mp3": [POOL_BIG, PRIO_TOP, 0, 0.0],
	"res://assets/audio/sfx/red_alert.mp3": [POOL_BIG, PRIO_TOP, 500, 0.0],
	"res://assets/audio/sfx/coinpickup.mp3": [POOL_REWARD, PRIO_NORMAL, 0, 0.0],
	"res://assets/audio/sfx/electric_powerup_zap.mp3": [POOL_REWARD, PRIO_NORMAL, 0, 0.0],
}
## Arcade files that must never be cut: they go to the big-moments pool.
const BIG_ARCADE: Array[String] = ["explosion_boss", "extra_life", "sidekick_join", "health_full", "combo_max"]

## While the player's own hit plays, every weapon voice dips by this much.
const WEAPON_DUCK_DB: float = -6.0
const WEAPON_DUCK_MS: int = 280
var _weapon_duck_until_ms: int = -100000
var _weapon_ducked: bool = false


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added_for_haptics)
	# Music keeps playing under the pause screen and the (tree-paused)
	# story cutscenes, and narration must run while the tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_buses()
	_load_volume_prefs()
	# Music players (two decks, see _music_player_alt)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	add_child(_music_player)
	_music_player_alt = AudioStreamPlayer.new()
	_music_player_alt.bus = &"Music"
	add_child(_music_player_alt)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = &"SFX"
	_voice_player.finished.connect(_on_voice_finished)
	add_child(_voice_player)

	# SFX pools by role
	for pool in POOL_SIZES.size():
		var list: Array = []
		for i in POOL_SIZES[pool]:
			var p := AudioStreamPlayer.new()
			p.bus = &"SFX"
			p.name = "Sfx_%s_%d" % [POOL_NAMES[pool], i]
			add_child(p)
			_sfx_players.append(p)
			list.append(_new_voice(p))
		_voices.append(list)
	# The test-only shared pool reuses the first 16 players.
	var shared: Array = []
	for i in mini(SFX_POOL_SIZE, _sfx_players.size()):
		shared.append(_new_voice(_sfx_players[i]))
	_voices.append(shared)

	# Defer music boot to the next frame so the BG_MUSIC decode (which is
	# the heaviest single asset in the project) doesn't block the very
	# first paint of Boot.tscn. The player sees the loader instantly and
	# the music quietly fades in a frame later.
	call_deferred("_boot_music")


func _new_voice(p: AudioStreamPlayer) -> Dictionary:
	return {"p": p, "until": -1, "prio": 0, "start": -1, "stream": null, "db": 0.0}


func _boot_music() -> void:
	if not _pending_music:
		return
	_pending_music = false
	var stream: AudioStream = BG_MUSIC
	if stream == null:
		return
	_prepare_game_track(stream)
	play_music(stream)


## Lazy resource fetch. Hits the cache; first miss does the actual load.
func _get_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path]
	var s: AudioStream = load(path) as AudioStream
	_stream_cache[path] = s
	return s


## Optional warm-up hook — Boot.gd can call this AFTER the loader has
## drawn its first frame to populate the cache in the background, so the
## first in-game shot doesn't pay a one-off decode hitch.
func warm_assets() -> void:
	for path in [
		# 27/11: coinpickup / zap / takingimpact / missilelaunch are no longer played.
		_PATH_PLAYER_SHOT, _PATH_TORPEDO_FIRE,
		_PATH_TORPEDO_EXPLOSION, _PATH_HULL_HIT, _PATH_SHIELD_HIT, _PATH_SPACESHIP_EXPLODING,
		_PATH_BEAM, _PATH_MISSILE_LAUNCH_SHORT, _PATH_UI_TAP,
		ARCADE_DIR + "coin_step_0.wav", ARCADE_DIR + "coin_step_1.wav", ARCADE_DIR + "coin_step_2.wav",
		ARCADE_DIR + "coin_step_3.wav", ARCADE_DIR + "coin_step_4.wav",
		ARCADE_DIR + "explosion_small_1.wav", ARCADE_DIR + "explosion_small_2.wav",
		ARCADE_DIR + "explosion_small_3.wav", ARCADE_DIR + "explosion_small_4.wav",
		ARCADE_DIR + "explosion_medium_1.wav", ARCADE_DIR + "explosion_medium_2.wav",
		ARCADE_DIR + "explosion_medium_3.wav",
		ROCK_DIR + "rock_tick_1.wav", ROCK_DIR + "rock_tick_2.wav", ROCK_DIR + "rock_tick_3.wav",
		ROCK_DIR + "rock_crunch_1.wav", ROCK_DIR + "rock_crunch_2.wav", ROCK_DIR + "rock_crunch_3.wav",
		ROCK_DIR + "rock_step_0.wav", ROCK_DIR + "rock_step_1.wav", ROCK_DIR + "rock_step_2.wav",
	]:
		if not _stream_cache.has(path):
			_stream_cache[path] = load(path)


func play_player_shot() -> void:
	play_sfx(SFX_PLAYER_SHOT, -6.0)


## Index of the variant to play for `kind` out of `count`: random, but never
## the one that just played (with two or more variants).
func pick_variant(kind: StringName, count: int) -> int:
	if count <= 1:
		return 0
	var last: int = _last_variant.get(kind, -1)
	var i: int = randi() % count
	if i == last:
		i = (i + 1 + randi() % (count - 1)) % count
	_last_variant[kind] = i
	return i


func _arcade_stream(file_name: String) -> AudioStream:
	return _get_stream(ARCADE_DIR + file_name + ".wav")


## Playback speed that raises a sound by a whole number of semitones.
func semitone_ratio(semitones: int) -> float:
	return pow(2.0, float(semitones) / 12.0)


## Which of the coin files plays for the coin at this place in a streak
## (0 = the first coin). `steps` is how many files there are.
func coin_step_for_streak(streak: int, steps: int) -> int:
	if streak < steps:
		return maxi(streak, 0)
	var loop: int = mini(COIN_TOP_LOOP, steps)
	return steps - loop + (streak - steps) % loop


## Advances the coin streak and returns its new length minus one (0 = this
## coin starts a streak). `now_ms` is a parameter so the test can drive the clock.
func next_coin_streak(now_ms: int) -> int:
	if now_ms - _coin_last_ms <= COIN_STREAK_GAP_MS:
		_coin_streak += 1
	else:
		_coin_streak = 0
	_coin_last_ms = now_ms
	return _coin_streak


## Pickup and shop sounds. `value` matters only for &"coin" (money amount).
## Returns false when `kind` is unknown, so a typo shows up in the test.
func play_pickup(kind: StringName, value: int = 0) -> bool:
	if kind == &"coin" and value >= COIN_BIG_VALUE:
		kind = &"coin_big"
	if not PICKUP_SFX.has(kind):
		return false
	# 27/11: the shop's purchase and the extra life are also ui(&"buy") /
	# event(&"extra_life"); one shared cooldown, so a screen calling both is heard once.
	if kind == &"shop_buy" and not cooldown_allows(&"buy", 80, Time.get_ticks_msec()):
		return true
	if kind == &"extra_life" and not cooldown_allows(&"extra_life", 500, Time.get_ticks_msec()):
		return true
	var files: Array = PICKUP_SFX[kind][0]
	var volume: float = PICKUP_SFX[kind][1]
	if kind == &"coin" or kind == &"coin_big":
		var streak: int = next_coin_streak(Time.get_ticks_msec())
		# Every coin is the same bell; each one in a streak is the next note up.
		# A big coin plays its own flourish (and still counts toward the streak).
		if kind == &"coin":
			var step: int = coin_step_for_streak(streak, files.size())
			play_sfx(_arcade_stream(files[step]), volume - 0.25 * float(step), 1.0)
			return true
	play_sfx(_arcade_stream(files[pick_variant(kind, files.size())]), volume, 1.0)
	return true


## Kill-combo callout sound. tier 0..2 = the same blip, higher each tier;
## tier 3 = the flourish.
func play_combo(tier: int) -> void:
	if tier >= 3:
		play_sfx(_arcade_stream("combo_max"), PICKUP_SFX[&"combo_max"][1])
	else:
		var semis: int = COMBO_TIER_SEMITONES[clampi(tier, 0, COMBO_TIER_SEMITONES.size() - 1)]
		play_sfx(_arcade_stream("combo_up"), PICKUP_SFX[&"combo_up"][1], semitone_ratio(semis))


## small / medium / large from the size of the burst that goes with it.
func explosion_kind_for_radius(radius: float) -> StringName:
	if radius < EXPLOSION_SMALL_BELOW:
		return &"small"
	if radius < EXPLOSION_MEDIUM_BELOW:
		return &"medium"
	return &"large"


## True when one more explosion sound may start now. Boss and part sounds
## always may; they are rare and the player must hear them.
func explosion_allowed(now_ms: int) -> bool:
	if now_ms - _explosion_window_start_ms > EXPLOSION_WINDOW_MS:
		_explosion_window_start_ms = now_ms
		_explosion_in_window = 0
	if _explosion_in_window >= EXPLOSION_MAX_PER_WINDOW:
		return false
	_explosion_in_window += 1
	return true


## Explosion sound. kind: &"small" / &"medium" / &"large" / &"rock" / &"part" /
## &"boss", or &"auto" to choose by `radius`. `gain_db` is added to the kind's
## volume (a partner's kill in co-op passes a negative value). Returns whether
## a sound started.
func play_explosion(kind: StringName = &"auto", radius: float = 40.0, gain_db: float = 0.0) -> bool:
	if kind == &"auto":
		kind = explosion_kind_for_radius(radius)
	if not EXPLOSION_SFX.has(kind):
		return false
	var rare: bool = kind == &"boss" or kind == &"part"
	if not rare and not explosion_allowed(Time.get_ticks_msec()):
		return false
	var files: Array = EXPLOSION_SFX[kind][0]
	var volume: float = EXPLOSION_SFX[kind][1] + gain_db
	# Later blasts in the same window sit a little lower so the first one leads.
	if not rare:
		volume -= 2.0 * float(_explosion_in_window - 1)
	var pitch: float = 1.0 if kind == &"boss" else randf_range(0.92, 1.08)
	play_sfx(_arcade_stream(files[pick_variant(kind, files.size())]), volume, pitch)
	return true


# ── rocks (27/11, rock feel pass) ─────────────────────────────────────────────────
# Files from scripts/tools/make_rock_sfx.py, each normalised to -10 dB phone level
# (the sound pass rule); the volumes below set the played level. Measured numbers in
# docs/AUDIO_PASS.md ("Rock sounds"). None of these touch the explosion window or the
# global RNG: variants rotate, the streak climbs by rule, so a seeded run's random
# draws (explosion pitch and variant included) stay exactly as before.
const ROCK_DIR: String = "res://assets/audio/sfx/rocks/"
## Dry tick on a rock hit: very quiet, unpitched click with a short stone body.
const ROCK_TICK_FILES: Array[String] = ["rock_tick_1", "rock_tick_2", "rock_tick_3"]
const ROCK_TICK_DB: float = -11.5          ## played about -27 dB, 13 dB under a rock break (-14)
## A rock may tick at most once per this gap (Asteroid keeps the clock per rock) ...
const ROCK_TICK_GAP_MS: int = 70
## ... and all rocks together at most once per this gap.
const ROCK_TICK_ALL_GAP_MS: int = 35
## Crunch when a crack stage is crossed (MEDIUM and LARGE rocks). Unpitched.
const ROCK_CRUNCH_FILES: Array[String] = ["rock_crunch_1", "rock_crunch_2", "rock_crunch_3"]
const ROCK_CRUNCH_DB: float = -6.0         ## played about -16 dB
const ROCK_CRUNCH_GAP_MS: int = 60
## Last hit on a MEDIUM or LARGE rock: a stone note on top of the break sound,
## one step up the G major pentatonic for every rock broken within
## ROCK_STREAK_GAP_MS of the one before (G4 A4 B4 D5 E5 G5 A5 B5 D6), then the
## top three turn over, like the coin ladder.
const ROCK_STEP_COUNT: int = 9
const ROCK_STEP_DB: float = -6.0           ## played about -16 dB
const ROCK_STREAK_GAP_MS: int = 900
const ROCK_LAST_GAP_MS: int = 50
var _rock_tick_i: int = 0
var _rock_crunch_i: int = 0
var _rock_streak: int = 0
var _rock_streak_ms: int = -100000
## Counters read by the tests: sounds the rate limits let through.
var rock_ticks_played: int = 0
var rock_crunches_played: int = 0
var rock_last_hits_played: int = 0


func rock_stream(file_name: String) -> AudioStream:
	return _get_stream(ROCK_DIR + file_name + ".wav")


## Rock hit tick (low priority: it never takes a voice from an explosion or a hit).
func play_rock_tick(now_ms: int = -1) -> bool:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if not cooldown_allows(&"rock_tick", ROCK_TICK_ALL_GAP_MS, now_ms):
		return false
	rock_ticks_played += 1
	_rock_tick_i = (_rock_tick_i + 1) % ROCK_TICK_FILES.size()
	play_on(rock_stream(ROCK_TICK_FILES[_rock_tick_i]), ROCK_TICK_DB, 1.0, POOL_IMPACT, PRIO_LOW, now_ms)
	return true


## Crack-stage crunch.
func play_rock_crunch(now_ms: int = -1) -> bool:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if not cooldown_allows(&"rock_crunch", ROCK_CRUNCH_GAP_MS, now_ms):
		return false
	rock_crunches_played += 1
	_rock_crunch_i = (_rock_crunch_i + 1) % ROCK_CRUNCH_FILES.size()
	play_on(rock_stream(ROCK_CRUNCH_FILES[_rock_crunch_i]), ROCK_CRUNCH_DB, 1.0, POOL_IMPACT, PRIO_NORMAL, now_ms)
	return true


## Advances the rock streak; returns the step file index for this break.
func next_rock_step(now_ms: int) -> int:
	if now_ms - _rock_streak_ms <= ROCK_STREAK_GAP_MS:
		_rock_streak += 1
	else:
		_rock_streak = 0
	_rock_streak_ms = now_ms
	return coin_step_for_streak(_rock_streak, ROCK_STEP_COUNT)


## Last-hit note of a MEDIUM / LARGE rock (the break sound itself still comes from
## EnemyExplosion through play_explosion, unchanged).
func play_rock_last_hit(now_ms: int = -1) -> bool:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	var step: int = next_rock_step(now_ms)
	if not cooldown_allows(&"rock_last", ROCK_LAST_GAP_MS, now_ms):
		return false
	rock_last_hits_played += 1
	play_on(rock_stream("rock_step_%d" % step), ROCK_STEP_DB - 0.25 * float(step), 1.0, POOL_IMPACT, PRIO_NORMAL, now_ms)
	return true


## Plays any stream. Call sites that predate the 27/11 API keep working: the
## shield, hull and kit-click files are handed to event() / ui(), everything else
## goes to the pool its file belongs to (STREAM_ROUTES, route_for).
func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if stream == null:
		return
	var path: String = stream.resource_path
	if path == _PATH_SHIELD_HIT:
		event(&"shield_hit")
		return
	if path == _PATH_HULL_HIT:
		event(&"hull_hit")
		return
	if path == _PATH_UI_TAP:
		ui(&"tap")
		return
	play_routed(stream, volume_db, pitch, Time.get_ticks_msec())


## play_sfx without the redirects, with the clock as a parameter (the test drives it).
func play_routed(stream: AudioStream, volume_db: float, pitch: float, now_ms: int) -> bool:
	if stream == null:
		return false
	var path: String = stream.resource_path
	var r: Array = route_for(path)
	var gap: int = r[2]
	if gap > 0 and path != "":
		if now_ms - int(_last_play_ms.get(path, -100000)) < gap:
			return false
		_last_play_ms[path] = now_ms
	return play_on(stream, volume_db + float(r[3]), pitch, r[0], r[1], now_ms)


## [pool, priority, min gap ms, trim dB] for a stream path.
func route_for(path: String) -> Array:
	if _route_cache.has(path):
		return _route_cache[path]
	var r: Array = [POOL_IMPACT, PRIO_NORMAL, 0, 0.0]
	if STREAM_ROUTES.has(path):
		r = STREAM_ROUTES[path]
	elif path.begins_with(ARCADE_DIR):
		var n: String = path.get_file().get_basename()
		if BIG_ARCADE.has(n):
			r = [POOL_BIG, PRIO_TOP, 0, 0.0]
		elif n.begins_with("explosion_") or n.begins_with("rock_"):
			r = [POOL_IMPACT, PRIO_NORMAL, 0, 0.0]
		elif n == "part_break":
			r = [POOL_IMPACT, PRIO_HIGH, 0, 0.0]
		elif n.begins_with("coin_"):
			r = [POOL_REWARD, PRIO_NORMAL, 0, 0.0]
		else:
			r = [POOL_REWARD, PRIO_HIGH, 0, 0.0]
	elif path.begins_with(UI_DIR):
		r = [POOL_UI, PRIO_NORMAL, 0, 0.0]
	elif path.begins_with(EVENT_DIR):
		r = [POOL_BIG, PRIO_HIGH, 0, 0.0]
	_route_cache[path] = r
	return r


## Finds a voice in `pool` for a sound of priority `prio` lasting `dur_ms`, or -1
## when it must stay silent. Pure bookkeeping (no audio), so the test can run it.
func claim_voice(pool: int, prio: int, dur_ms: int, now_ms: int) -> int:
	var vs: Array = _voices[pool]
	if pool == POOL_SHARED:
		var j: int = _shared_rr
		_shared_rr = (_shared_rr + 1) % vs.size()
		return j
	var victim: int = -1
	for i in vs.size():
		var v: Dictionary = vs[i]
		if int(v["until"]) <= now_ms:
			return i
		if victim < 0:
			victim = i
			continue
		var w: Dictionary = vs[victim]
		if int(v["prio"]) < int(w["prio"]) or (int(v["prio"]) == int(w["prio"]) and int(v["start"]) < int(w["start"])):
			victim = i
	if victim >= 0 and int(vs[victim]["prio"]) <= prio:
		return victim
	return -1


## Starts `stream` on a voice of `pool`. volume_db is before the player's SFX volume.
func play_on(stream: AudioStream, volume_db: float, pitch: float, pool: int, prio: int, now_ms: int) -> bool:
	if stream == null or _voices.is_empty():
		return false
	if _sfx_vol <= VOLUME_OFF:
		return false
	var used_pool: int = POOL_SHARED if shared_pool_for_test else pool
	var dur_ms: int = int(stream.get_length() * 1000.0 / maxf(pitch, 0.05)) + 20
	var i: int = claim_voice(used_pool, prio, dur_ms, now_ms)
	if i < 0:
		voices_dropped += 1
		return false
	var v: Dictionary = _voices[used_pool][i]
	v["until"] = now_ms + dur_ms
	v["prio"] = prio
	v["start"] = now_ms
	v["stream"] = stream
	v["db"] = volume_db
	v["pool"] = pool
	var player: AudioStreamPlayer = v["p"]
	player.stream = stream
	player.volume_db = _voice_db(v)
	player.pitch_scale = pitch   # pooled players: always set, 1.0 unless asked
	player.play()
	_sfx_index += 1
	return true


func _voice_db(v: Dictionary) -> float:
	var d: float = float(v["db"]) + volume_to_db(_sfx_vol)
	if int(v.get("pool", -1)) == POOL_WEAPON and _weapon_ducked:
		d += WEAPON_DUCK_DB
	return d


## True while some voice of `pool` (any pool when -1) is holding `stream` at `now_ms`.
func voice_holding(stream: AudioStream, now_ms: int, pool: int = -1) -> bool:
	for pi in _voices.size():
		if pool >= 0 and pi != pool:
			continue
		for v in _voices[pi]:
			if v["stream"] == stream and int(v["until"]) > now_ms:
				return true
	return false


## Voices busy at `now_ms` in one pool.
func busy_voices(pool: int, now_ms: int) -> int:
	var n: int = 0
	for v in _voices[pool]:
		if int(v["until"]) > now_ms:
			n += 1
	return n


## Forget every voice (tests).
func reset_voices_for_test() -> void:
	for list in _voices:
		for v in list:
			v["until"] = -1
			v["stream"] = null
			v["start"] = -1
			v["prio"] = 0
	_shared_rr = 0
	_last_play_ms.clear()
	_cooldown_until.clear()
	_sting_duck_db = 0.0
	_sting_duck_until_ms = -100000
	_weapon_duck_until_ms = -100000
	_set_weapon_duck(false)
	_refresh_music_level(0.1)


# ── named sounds for screens and moments (27/11) ────────────────────────────────
# Files come from scripts/tools/make_ui_sfx.py. Each file is normalised to the same
# phone level (-10 dB, loudest 100 ms above 300 Hz); "db" here sets the class level.
# Classes (played level, phone band): taps -17, answers -14, rewards -11,
# warnings -12, hits -8 (plus a 6 dB weapon dip), stings -10. Measured in docs/AUDIO_PASS.md and SfxTest.
#   file    path; "db" volume; "cd" cooldown ms (a repeat inside it is ignored);
#   "key"   cooldown shared by names that are the same moment; "pool", "prio";
#   "duck"  [music dB, ms] for big moments (music dips, then comes back)
const V_TAP: float = -7.0
const V_ANSWER: float = -4.0
const V_REWARD: float = -1.0
const V_WARN: float = -2.0
const V_HIT: float = 2.0
const V_STING: float = 0.0
const UI_SFX: Dictionary = {
	&"tap": {"file": UI_DIR + "ui_click.wav", "db": V_TAP, "cd": 40, "pool": POOL_UI, "prio": PRIO_NORMAL},
	&"back": {"file": UI_DIR + "ui_back.wav", "db": V_TAP, "cd": 60, "pool": POOL_UI, "prio": PRIO_NORMAL, "key": &"nav"},
	&"open": {"file": UI_DIR + "ui_open.wav", "db": V_TAP, "cd": 60, "pool": POOL_UI, "prio": PRIO_NORMAL, "key": &"nav"},
	&"close": {"file": UI_DIR + "ui_close.wav", "db": V_TAP, "cd": 60, "pool": POOL_UI, "prio": PRIO_NORMAL, "key": &"nav"},
	&"toggle_on": {"file": UI_DIR + "ui_toggle_on.wav", "db": V_TAP, "cd": 60, "pool": POOL_UI, "prio": PRIO_NORMAL, "key": &"toggle"},
	&"toggle_off": {"file": UI_DIR + "ui_toggle_off.wav", "db": V_TAP, "cd": 60, "pool": POOL_UI, "prio": PRIO_NORMAL, "key": &"toggle"},
	&"count_tick": {"file": UI_DIR + "ui_count_tick.wav", "db": V_TAP, "cd": 45, "pool": POOL_UI, "prio": PRIO_LOW},
	&"error": {"file": UI_DIR + "ui_error.wav", "db": V_ANSWER, "cd": 250, "pool": POOL_UI, "prio": PRIO_HIGH, "key": &"deny"},
	&"cannot_afford": {"file": UI_DIR + "ui_cannot_afford.wav", "db": V_ANSWER, "cd": 300, "pool": POOL_UI, "prio": PRIO_HIGH, "key": &"deny"},
	&"maxed": {"file": UI_DIR + "ui_maxed.wav", "db": V_ANSWER, "cd": 300, "pool": POOL_UI, "prio": PRIO_HIGH, "key": &"deny"},
	&"buy": {"file": ARCADE_DIR + "shop_buy.wav", "db": -4.0, "cd": 80, "pool": POOL_REWARD, "prio": PRIO_HIGH, "key": &"buy"},
	&"reward": {"file": UI_DIR + "ui_reward.wav", "db": V_REWARD, "cd": 400, "pool": POOL_REWARD, "prio": PRIO_TOP, "duck": [-4.0, 900]},
	&"new_badge": {"file": UI_DIR + "ui_new_badge.wav", "db": V_REWARD, "cd": 400, "pool": POOL_REWARD, "prio": PRIO_TOP, "duck": [-4.0, 1000]},
}
const EVENT_SFX: Dictionary = {
	&"shield_hit": {"file": EVENT_DIR + "shield_hit.wav", "db": V_HIT, "cd": 90, "pool": POOL_IMPACT, "prio": PRIO_TOP, "key": &"shield", "wduck": true},
	&"shield_break": {"file": EVENT_DIR + "shield_break.wav", "db": V_HIT, "cd": 90, "pool": POOL_IMPACT, "prio": PRIO_TOP, "key": &"shield", "wduck": true},
	&"hull_hit": {"file": EVENT_DIR + "hull_hit.wav", "db": V_HIT, "cd": 90, "pool": POOL_IMPACT, "prio": PRIO_TOP, "wduck": true},
	&"low_hull_on": {"file": EVENT_DIR + "low_hull_on.wav", "db": V_WARN, "cd": 1500, "pool": POOL_BIG, "prio": PRIO_HIGH},
	&"boss_arrive": {"file": EVENT_DIR + "boss_arrive.wav", "db": V_STING, "cd": 3000, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-5.0, 2600]},
	&"boss_phase": {"file": EVENT_DIR + "boss_phase.wav", "db": V_STING, "cd": 1500, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-3.0, 1000]},
	&"sector_clear": {"file": EVENT_DIR + "sector_clear.wav", "db": V_STING, "cd": 2000, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-5.0, 2100]},
	&"warp": {"file": EVENT_DIR + "warp.wav", "db": V_STING, "cd": 2000, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-3.0, 1500]},
	&"countdown_3": {"file": EVENT_DIR + "countdown_3.wav", "db": V_WARN, "cd": 300, "pool": POOL_BIG, "prio": PRIO_HIGH},
	&"countdown_2": {"file": EVENT_DIR + "countdown_2.wav", "db": V_WARN, "cd": 300, "pool": POOL_BIG, "prio": PRIO_HIGH},
	&"countdown_1": {"file": EVENT_DIR + "countdown_1.wav", "db": V_WARN, "cd": 300, "pool": POOL_BIG, "prio": PRIO_HIGH},
	&"countdown_go": {"file": EVENT_DIR + "countdown_go.wav", "db": V_WARN, "cd": 300, "pool": POOL_BIG, "prio": PRIO_HIGH, "duck": [-3.0, 600]},
	&"death": {"file": EVENT_DIR + "death.wav", "db": V_STING, "cd": 1500, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-4.0, 1500]},
	&"game_over": {"file": EVENT_DIR + "game_over.wav", "db": V_STING, "cd": 3000, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-8.0, 3700]},
	&"new_best": {"file": EVENT_DIR + "new_best.wav", "db": V_STING, "cd": 3000, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-6.0, 2600]},
	&"victory": {"file": EVENT_DIR + "victory.wav", "db": V_STING, "cd": 5000, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-8.0, 5100]},
	&"extra_life": {"file": ARCADE_DIR + "extra_life.wav", "db": -2.0, "cd": 500, "pool": POOL_BIG, "prio": PRIO_TOP, "key": &"extra_life", "duck": [-3.0, 1000]},
	&"coach_show": {"file": UI_DIR + "ui_coach_show.wav", "db": V_ANSWER, "cd": 500, "pool": POOL_UI, "prio": PRIO_HIGH},
}
## count_tick climbs the pentatonic when ticks come close together (a counter
## rolling up): G5 A5 B5 D6 E6 G6 A6 in whole semitones, then turns over the top three.
const COUNT_TICK_SEMITONES: Array[int] = [0, 2, 4, 7, 9, 12, 14]
const COUNT_TICK_GAP_MS: int = 300
var _tick_streak: int = 0
var _tick_last_ms: int = -100000
var _cooldown_until: Dictionary = {}     ## cooldown key -> ms
## Low hull: at or below this share of max hull (Main.LOW_HULL_FRAC) a soft warning plays, then repeats a few times.
const LOW_HULL_SHARE: float = 0.3
const LOW_HULL_REPEAT_MS: int = 2400
const LOW_HULL_REPEATS: int = 2
var _low_hull_on: bool = false
var _low_hull_left: int = 0
## Ceiling of the limiter on Master (dBFS): stacked hits and kills in a heavy fight peak at about +3.6 dBFS
## without it (docs/AUDIO_PASS.md), which clips on a phone.
const MASTER_LIMIT_DB := -1.0


## There is no bus layout file: make the Music and SFX buses the players name (both into Master, 0 dB, so the
## mix is unchanged) and put one hard limiter at MASTER_LIMIT_DB at the end of Master. Safe to call again.
func ensure_buses() -> void:
	for bus_name in [&"Music", &"SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, &"Master")
	if master_limiter() == null:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = MASTER_LIMIT_DB
		lim.pre_gain_db = 0.0
		AudioServer.add_bus_effect(0, lim)


## The limiter on Master, or null.
func master_limiter() -> AudioEffectHardLimiter:
	for i in AudioServer.get_bus_effect_count(0):
		var e := AudioServer.get_bus_effect(0, i)
		if e is AudioEffectHardLimiter:
			return e as AudioEffectHardLimiter
	return null


var _low_hull_next_ms: int = 0
var _low_hull_poll_ms: int = 0


## Interface sound by name (see UI_SFX). Unknown names do nothing. Returns whether it played.
func ui(name: StringName) -> bool:
	return play_named(UI_SFX, name, Time.get_ticks_msec())


## Moment sound by name (see EVENT_SFX). Unknown names do nothing. Returns whether it played.
func event(name: StringName) -> bool:
	if name == &"shield_hit" and _player_shield_gone():
		name = &"shield_break"
	if name == &"low_hull_on":
		if _low_hull_on:
			return false
		_start_low_hull(Time.get_ticks_msec())
		return true
	if BOSS_SFX.has(name):
		return boss_event(name, Time.get_ticks_msec())
	return play_named(EVENT_SFX, name, Time.get_ticks_msec())


## Every name the two APIs know (docs, tests).
func ui_names() -> Array:
	return UI_SFX.keys()


func event_names() -> Array:
	return EVENT_SFX.keys()


## The stream behind a ui() or event() name, or null.
func named_stream(name: StringName) -> AudioStream:
	var e: Dictionary = UI_SFX.get(name, EVENT_SFX.get(name, BOSS_SFX.get(name, {})))
	if e.is_empty():
		return null
	if BOSS_SFX.has(name):
		return boss_stream(String(e["file"]))
	return _get_stream(String(e["file"]))


## True when the cooldown `key` lets a sound start now (and starts the cooldown).
func cooldown_allows(key: StringName, cd_ms: int, now_ms: int) -> bool:
	if now_ms < int(_cooldown_until.get(key, -100000)):
		return false
	_cooldown_until[key] = now_ms + cd_ms
	return true


func play_named(table: Dictionary, name: StringName, now_ms: int) -> bool:
	if not table.has(name):
		return false
	var e: Dictionary = table[name]
	if not cooldown_allows(e.get("key", name), int(e["cd"]), now_ms):
		return false
	var stream: AudioStream = _get_stream(String(e["file"]))
	var pitch: float = 1.0
	if name == &"count_tick":
		pitch = semitone_ratio(COUNT_TICK_SEMITONES[count_tick_step(next_count_tick(now_ms))])
	var ok: bool = play_on(stream, float(e["db"]), pitch, int(e["pool"]), int(e["prio"]), now_ms)
	if ok and e.has("duck"):
		duck_music(float(e["duck"][0]), int(e["duck"][1]), now_ms)
	if ok and e.get("wduck", false):
		_weapon_duck_until_ms = now_ms + WEAPON_DUCK_MS
		_set_weapon_duck(true)
	return ok


func next_count_tick(now_ms: int) -> int:
	if now_ms - _tick_last_ms <= COUNT_TICK_GAP_MS:
		_tick_streak += 1
	else:
		_tick_streak = 0
	_tick_last_ms = now_ms
	return _tick_streak


func count_tick_step(streak: int) -> int:
	var steps: int = COUNT_TICK_SEMITONES.size()
	if streak < steps:
		return maxi(streak, 0)
	return steps - 3 + (streak - steps) % 3


## The local ship (not a partner or a server copy), or null.
func _local_ship() -> Node:
	if not is_inside_tree():
		return null
	for n in get_tree().get_nodes_in_group(&"player"):
		if is_instance_valid(n) and "max_hp" in n and "hp" in n and "shield" in n:
			return n
	return null


func _player_shield_gone() -> bool:
	var s: Node = _local_ship()
	return s != null and float(s.get("shield")) < 1.0


func _set_weapon_duck(on: bool) -> void:
	if _weapon_ducked == on:
		return
	_weapon_ducked = on
	for v in _voices[POOL_WEAPON]:
		var p: AudioStreamPlayer = v["p"]
		if p.playing:
			p.volume_db = _voice_db(v)


func _start_low_hull(now_ms: int) -> void:
	_low_hull_on = true
	_low_hull_left = LOW_HULL_REPEATS
	_low_hull_next_ms = now_ms + LOW_HULL_REPEAT_MS
	play_named(EVENT_SFX, &"low_hull_on", now_ms)


## Polled 4 times a second: the low-hull warning needs no call from Player or the HUD.
func _poll_low_hull(now_ms: int) -> void:
	var s: Node = _local_ship()
	var low: bool = false
	if s != null:
		var mx: float = maxf(1.0, float(s.get("max_hp")))
		var hp: float = float(s.get("hp"))
		low = hp > 0.0 and hp / mx <= LOW_HULL_SHARE
	if not low:
		_low_hull_on = false
		return
	if not _low_hull_on:
		_start_low_hull(now_ms)
	elif _low_hull_left > 0 and now_ms >= _low_hull_next_ms:
		_low_hull_left -= 1
		_low_hull_next_ms = now_ms + LOW_HULL_REPEAT_MS
		_cooldown_until.erase(&"low_hull_on")
		play_named(EVENT_SFX, &"low_hull_on", now_ms)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	if _weapon_ducked and now >= _weapon_duck_until_ms:
		_set_weapon_duck(false)
	if _sting_duck_db < 0.0 and now >= _sting_duck_until_ms:
		_sting_duck_db = 0.0
		_refresh_music_level(0.6)
	_music_loop_tick()
	_boss_music_tick(now)
	if now >= _low_hull_poll_ms:
		_low_hull_poll_ms = now + 250
		if not OS.has_feature("dedicated_server"):
			_poll_low_hull(now)


# ── volume settings (27/11), saved in SbPrefs (user://ui_prefs.cfg) ─────────────
const PREF_MUSIC_VOLUME: String = "music_volume"
const PREF_SFX_VOLUME: String = "sfx_volume"
## At or below this a channel counts as off (sounds are not even started).
const VOLUME_OFF: float = 0.001
var _music_vol: float = 1.0
var _sfx_vol: float = 1.0


## Slider position 0..1 -> dB. Squared, so the middle of a slider sounds like half
## (0.5 = -12 dB). 1.0 = the levels as designed, 0 = silent.
static func volume_to_db(v: float) -> float:
	if v <= VOLUME_OFF:
		return -80.0
	return linear_to_db(clampf(v, 0.0, 1.0) * clampf(v, 0.0, 1.0))


func get_music_volume() -> float:
	return _music_vol


func get_sfx_volume() -> float:
	return _sfx_vol


func set_music_volume(v: float, save: bool = true) -> void:
	_music_vol = clampf(v, 0.0, 1.0)
	if save:
		SbPrefs.set_value(PREF_MUSIC_VOLUME, _music_vol)
	_refresh_music_level(0.15)


## Effects AND narration.
func set_sfx_volume(v: float, save: bool = true) -> void:
	_sfx_vol = clampf(v, 0.0, 1.0)
	if save:
		SbPrefs.set_value(PREF_SFX_VOLUME, _sfx_vol)
	for list in _voices:
		for vc in list:
			var p: AudioStreamPlayer = vc["p"]
			if p.playing and vc["stream"] == p.stream:
				p.volume_db = _voice_db(vc)
	if _voice_player != null and _voice_player.playing:
		_voice_player.volume_db = _voice_req_db + volume_to_db(_sfx_vol)


func _load_volume_prefs() -> void:
	_music_vol = clampf(float(SbPrefs.get_value(PREF_MUSIC_VOLUME, 1.0)), 0.0, 1.0)
	_sfx_vol = clampf(float(SbPrefs.get_value(PREF_SFX_VOLUME, 1.0)), 0.0, 1.0)


## Target playback volume for music once fully faded in (at music volume 1.0)
const MUSIC_TARGET_DB: float = -8.0
const MUSIC_SILENT_DB: float = -60.0

var _music_tween: Tween

# ── game track loop (27/11) ──────────────────────────────────────────────────────
# basic-bg-music.mp3 (90 s, G major, 129.995 bpm, first downbeat at 0.0115 s) has
# an 8-bar soft intro and a 3 s fade to silence. Looping the whole file put a
# 3 s hole and a quiet restart into every 90 s. Now the file plays once from the
# top, and from then on only its body (bars 8 to 46, 72 s) repeats, handed over
# between the two music decks on a bar line: the next deck starts LOOP_LEAD_SEC
# early and is at full level on the downbeat, the old one fades out. The body
# alternates with section B (bg_music_b.mp3, 16 bars, made from the track itself
# by scripts/tools/make_music_b.py). No file is re-encoded; bar 47 (Am) and bar 8
# (Am) are the same chord, so the hand-over follows the song's own harmony.
const MUSIC_BPM: float = 129.995
const MUSIC_BAR_SEC: float = 240.0 / MUSIC_BPM
const BG_FIRST_DOWNBEAT_SEC: float = 0.0115
const BG_LOOP_START_BAR: int = 8
const BG_LOOP_END_BAR: int = 47
const BG_B_FIRST_DOWNBEAT_SEC: float = 0.25
const BG_B_BARS: int = 16
const LOOP_LEAD_SEC: float = 0.15
const LOOP_FADE_OUT_SEC: float = 0.30
## Which part of the game track the live deck plays: 0 body/intro, 1 section B, -1 not the game track.
var _music_section: int = -1
## Hand-overs done (tests, and a look at how often it happens).
var music_loops: int = 0


func bg_loop_start_sec() -> float:
	return BG_FIRST_DOWNBEAT_SEC + BG_LOOP_START_BAR * MUSIC_BAR_SEC


func bg_loop_end_sec() -> float:
	return BG_FIRST_DOWNBEAT_SEC + BG_LOOP_END_BAR * MUSIC_BAR_SEC


func bg_b_end_sec() -> float:
	return BG_B_FIRST_DOWNBEAT_SEC + BG_B_BARS * MUSIC_BAR_SEC


## Pure plan: with the live deck in `section` at `pos` seconds, is it time to hand
## over? Returns {} or {"section": next, "from": seconds into the next file}.
## `has_b` false = the body repeats on its own.
func music_loop_plan(section: int, pos: float, has_b: bool = true) -> Dictionary:
	if section < 0:
		return {}
	var end: float = bg_loop_end_sec() if section == 0 else bg_b_end_sec()
	if pos < end - LOOP_LEAD_SEC:
		return {}
	var over: float = clampf(pos - (end - LOOP_LEAD_SEC), 0.0, 0.5)
	var next: int = 1 if (section == 0 and has_b) else 0
	var start: float = BG_B_FIRST_DOWNBEAT_SEC if next == 1 else bg_loop_start_sec()
	return {"section": next, "from": start - LOOP_LEAD_SEC + over}


func _section_for(stream: AudioStream) -> int:
	if stream == null:
		return -1
	if stream.resource_path == _PATH_BG_MUSIC:
		return 0
	if stream.resource_path == _PATH_BG_MUSIC_B:
		return 1
	return -1


## Safety net if a hand-over is ever missed (app suspended): the stream itself
## loops into the body, never into the intro.
func _prepare_game_track(stream: AudioStream) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
		(stream as AudioStreamMP3).loop_offset = bg_loop_start_sec()
	var b: AudioStream = BG_MUSIC_B
	if b is AudioStreamMP3:
		(b as AudioStreamMP3).loop = true
		(b as AudioStreamMP3).loop_offset = BG_B_FIRST_DOWNBEAT_SEC


func _music_loop_tick() -> void:
	if _music_section < 0 or _music_player == null or not _music_player.playing:
		return
	if _music_tween != null and _music_tween.is_valid() and _music_tween.is_running():
		return
	var plan: Dictionary = music_loop_plan(_music_section, _music_player.get_playback_position(), BG_MUSIC_B != null)
	if plan.is_empty():
		return
	var next_stream: AudioStream = BG_MUSIC_B if int(plan["section"]) == 1 else BG_MUSIC
	if next_stream == null:
		return
	var old: AudioStreamPlayer = _music_player
	var fresh: AudioStreamPlayer = _music_player_alt
	_music_player = fresh
	_music_player_alt = old
	_music_section = int(plan["section"])
	music_loops += 1
	fresh.stream = next_stream
	fresh.volume_db = MUSIC_SILENT_DB
	fresh.play(maxf(0.0, float(plan["from"])))
	var top: float = _music_target_db()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	# equal-power: in on a sine quarter, out on a cosine quarter
	_music_tween.tween_method(func(x: float) -> void: fresh.volume_db = top + linear_to_db(maxf(sin(x * PI * 0.5), 0.001)), 0.0, 1.0, LOOP_LEAD_SEC)
	_music_tween.tween_method(func(x: float) -> void: old.volume_db = top + linear_to_db(maxf(cos(x * PI * 0.5), 0.001)), 0.0, 1.0, LOOP_FADE_OUT_SEC)
	_music_tween.set_parallel(false)
	_music_tween.tween_callback(old.stop)
	_music_tween.tween_callback(_refresh_music_level.bind(0.1))


func play_music(stream: AudioStream, fade_in: float = 2.0) -> void:
	if stream == null:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_section = _section_for(stream)
	_music_player.stream = stream
	_music_player.volume_db = MUSIC_SILENT_DB
	_music_player.play()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", _music_target_db(), fade_in)
	_music_tween.tween_callback(_refresh_music_level.bind(0.1))


func stop_music(fade_out: float = 1.0) -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_section = -1
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", MUSIC_SILENT_DB, fade_out)
	_music_tween.tween_callback(_music_player.stop)


## Crossfade the live deck to `stream`: the old deck fades out on the alt
## player while the new one fades in. Both tweens run while the tree is
## paused (this node is PROCESS_MODE_ALWAYS).
func crossfade_music(stream: AudioStream, duration: float = 1.5) -> void:
	if stream == null:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	var old: AudioStreamPlayer = _music_player
	var fresh: AudioStreamPlayer = _music_player_alt
	_music_player = fresh
	_music_player_alt = old
	_music_section = _section_for(stream)
	fresh.stream = stream
	fresh.volume_db = MUSIC_SILENT_DB
	fresh.play()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(fresh, "volume_db", _music_target_db(), duration)
	_music_tween.tween_property(old, "volume_db", MUSIC_SILENT_DB, duration)
	_music_tween.set_parallel(false)
	_music_tween.tween_callback(old.stop)
	_music_tween.tween_callback(_refresh_music_level.bind(0.1))


## Story slides: swap to the race cue.
func play_cutscene_music() -> void:
	if _cutscene_music_on:
		return
	var stream: AudioStream = CUTSCENE_MUSIC if ResourceLoader.exists(_PATH_CUTSCENE_MUSIC) else null
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
		(stream as AudioStreamMP3).loop_offset = CUTSCENE_LOOP_OFFSET_SEC
	_cutscene_music_on = true
	_pending_music = false
	crossfade_music(stream, 1.2)


## Slides over: back to the game track (no-op if the slides never swapped).
func end_cutscene_music() -> void:
	stop_voice()
	if not _cutscene_music_on:
		return
	_cutscene_music_on = false
	var stream: AudioStream = BG_MUSIC
	_prepare_game_track(stream)
	crossfade_music(stream, 1.8)


# ── boss sounds and boss music (27/11, boss feel pass) ───────────────────────────
# Files from scripts/tools/make_boss_audio.py (docs/audio_preview/boss/README.md has the
# measurements and the suggested volumes used below). Display and sound only: nothing
# here draws a random number or reads the game, so a seeded run is unchanged. Every
# file is optional: a missing one is skipped without an error (boss_stream).
const BOSS_SFX_DIR: String = "res://assets/audio/sfx/boss/"
const _PATH_BOSS_INTRO: String = "res://assets/audio/music/boss_intro.wav"
const _PATH_BOSS_A: String = "res://assets/audio/music/boss_a.mp3"
const _PATH_BOSS_B: String = "res://assets/audio/music/boss_b.mp3"
const _PATH_BOSS_DEFEATED: String = "res://assets/audio/music/boss_defeated.wav"
## Moments (event(name) plays these too). "db" = the suggested volume of the README.
const BOSS_SFX: Dictionary = {
	&"boss_warning": {"file": BOSS_SFX_DIR + "boss_warning.wav", "db": 0.0, "cd": 2500, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-6.0, 3000]},
	&"boss_step": {"file": BOSS_SFX_DIR + "boss_step.wav", "db": 2.3, "cd": 250, "pool": POOL_BIG, "prio": PRIO_HIGH},
	&"boss_roar": {"file": BOSS_SFX_DIR + "boss_roar.wav", "db": 3.6, "cd": 2000, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-3.0, 1400]},
	&"boss_roar_short": {"file": BOSS_SFX_DIR + "boss_roar_short.wav", "db": 4.9, "cd": 1500, "pool": POOL_BIG, "prio": PRIO_TOP},
	&"boss_name": {"file": BOSS_SFX_DIR + "boss_name.wav", "db": 0.9, "cd": 1500, "pool": POOL_BIG, "prio": PRIO_TOP},
	&"boss_bar_fill": {"file": BOSS_SFX_DIR + "boss_bar_fill.wav", "db": -0.5, "cd": 1500, "pool": POOL_UI, "prio": PRIO_HIGH},
	&"boss_phase_enraged": {"file": BOSS_SFX_DIR + "boss_phase_enraged.wav", "db": 0.0, "cd": 1500, "pool": POOL_BIG, "prio": PRIO_TOP, "duck": [-3.0, 1000]},
	&"boss_loot": {"file": BOSS_SFX_DIR + "boss_loot.wav", "db": 2.1, "cd": 1200, "pool": POOL_REWARD, "prio": PRIO_HIGH},
}
## Hit ticks: quiet, low priority (dropped, never steal a voice), rate limited.
const BOSS_HIT_FILES: Array[String] = ["boss_hit_1", "boss_hit_2", "boss_hit_3"]
const BOSS_HIT_DB: Array[float] = [-9.1, -9.4, -9.7]
const BOSS_HIT_GAP_MS: int = 70
const BOSS_BLOCK_DB: float = -8.4
const BOSS_BLOCK_GAP_MS: int = 90
const BOSS_PART_FILES: Array[String] = ["boss_part_hit_1", "boss_part_hit_2", "boss_part_hit_3"]
const BOSS_PART_DB: Array[float] = [-8.3, -8.4, -7.0]
const BOSS_PART_GAP_MS: int = 70
var _boss_hit_i: int = 0
var _boss_part_i: int = 0
## Counters read by the tests: hit sounds the rate limits let through.
var boss_hits_played: int = 0
var boss_blocks_played: int = 0
var boss_part_hits_played: int = 0


## A boss file, or null when it is not there (never an error).
func boss_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path) as AudioStream
	_stream_cache[path] = s
	return s


func boss_event_names() -> Array:
	return BOSS_SFX.keys()


func boss_event(name: StringName, now_ms: int = -1) -> bool:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if not BOSS_SFX.has(name) or boss_stream(String(BOSS_SFX[name]["file"])) == null:
		return false
	return play_named(BOSS_SFX, name, now_ms)


func play_boss_hit(now_ms: int = -1) -> bool:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if not cooldown_allows(&"boss_hit", BOSS_HIT_GAP_MS, now_ms):
		return false
	boss_hits_played += 1
	_boss_hit_i = (_boss_hit_i + 1) % BOSS_HIT_FILES.size()
	play_on(boss_stream(BOSS_SFX_DIR + BOSS_HIT_FILES[_boss_hit_i] + ".wav"), BOSS_HIT_DB[_boss_hit_i], 1.0, POOL_IMPACT, PRIO_LOW, now_ms)
	return true


## A hit the shell (or the shielded core) took: a dull tunk.
func play_boss_block(now_ms: int = -1) -> bool:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if not cooldown_allows(&"boss_block", BOSS_BLOCK_GAP_MS, now_ms):
		return false
	boss_blocks_played += 1
	play_on(boss_stream(BOSS_SFX_DIR + "boss_block.wav"), BOSS_BLOCK_DB, 1.0, POOL_IMPACT, PRIO_LOW, now_ms)
	return true


func play_boss_part_hit(now_ms: int = -1) -> bool:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if not cooldown_allows(&"boss_part", BOSS_PART_GAP_MS, now_ms):
		return false
	boss_part_hits_played += 1
	_boss_part_i = (_boss_part_i + 1) % BOSS_PART_FILES.size()
	play_on(boss_stream(BOSS_SFX_DIR + BOSS_PART_FILES[_boss_part_i] + ".wav"), BOSS_PART_DB[_boss_part_i], 1.0, POOL_IMPACT, PRIO_LOW, now_ms)
	return true


# Boss music deck. States: main (the game track, boss music not involved), intro
# (boss_intro.wav, 2 bars, from the boss's spawn), fight (boss_a), enraged (boss_b,
# swapped in on the next bar line), defeated (boss track cut at the kill, the
# explosion alone, then the boss_defeated jingle, then the main body at bar 8).
# The boss that started it is watched: if it leaves the tree any other way (the
# player died and the sector reloads, restart, quit to menu, scene change) the main
# track comes back by itself. Main also calls boss_music_abort() at the player's death.
const BOSS_FIRST_DOWNBEAT_SEC: float = 0.25
const BOSS_BARS: int = 16
## Safety net loop point (pre-roll + tail, README): a missed hand-over wraps on the grid.
const BOSS_LOOP_OFFSET_SEC: float = 0.70
const BOSS_INTRO_FADE_SEC: float = 0.35
const BOSS_KILL_FADE_SEC: float = 0.3
const BOSS_JINGLE_DELAY_MS: int = 1600
const BOSS_ABORT_FADE_SEC: float = 0.8
const BOSS_MAIN_FADE_SEC: float = 0.6
var boss_music_state: StringName = &"main"
## Every state change, oldest first (tests read it).
var boss_music_log: Array = []
var _boss_owner: WeakRef = null
var _boss_want_b: bool = false
var _boss_live_b: bool = false
var _boss_swap_pos: float = -1.0
var _boss_jingle_at_ms: int = -1
var _boss_jingle_on: bool = false
var _boss_main_at_ms: int = -1


func boss_bar_end_sec() -> float:
	return BOSS_FIRST_DOWNBEAT_SEC + BOSS_BARS * MUSIC_BAR_SEC


## Position on boss_a / boss_b where the next bar line's hand-over starts, after `pos`.
func boss_next_bar_swap(pos: float) -> float:
	var k: int = int(ceil((pos + LOOP_LEAD_SEC - BOSS_FIRST_DOWNBEAT_SEC) / MUSIC_BAR_SEC + 0.0001))
	return BOSS_FIRST_DOWNBEAT_SEC + float(k) * MUSIC_BAR_SEC - LOOP_LEAD_SEC


func _boss_set_state(st: StringName) -> void:
	if boss_music_state == st:
		return
	boss_music_state = st
	boss_music_log.append(st)


func _prepare_boss_loop(stream: AudioStream) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
		(stream as AudioStreamMP3).loop_offset = BOSS_LOOP_OFFSET_SEC


## Fresh deck plays `stream` from `from_sec`, in over `fade_in`, the old deck out over
## `fade_out` (equal power when both are short; the boss hand-overs use it).
func _boss_deck_to(stream: AudioStream, from_sec: float, fade_in: float, fade_out: float) -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	var old: AudioStreamPlayer = _music_player
	var fresh: AudioStreamPlayer = _music_player_alt
	_music_player = fresh
	_music_player_alt = old
	fresh.stream = stream
	fresh.volume_db = MUSIC_SILENT_DB
	fresh.play(maxf(0.0, from_sec))
	var top: float = _music_target_db()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_method(func(x: float) -> void: fresh.volume_db = top + linear_to_db(maxf(sin(x * PI * 0.5), 0.001)), 0.0, 1.0, maxf(fade_in, 0.01))
	if old.playing:
		var from_db: float = old.volume_db
		_music_tween.tween_method(func(x: float) -> void: old.volume_db = from_db + linear_to_db(maxf(cos(x * PI * 0.5), 0.001)), 0.0, 1.0, maxf(fade_out, 0.01))
	_music_tween.set_parallel(false)
	_music_tween.tween_callback(old.stop)
	_music_tween.tween_callback(_refresh_music_level.bind(0.1))


## The headline boss has spawned: main track -> boss_intro -> boss_a. `skip_intro` when
## the boss is already in place (a co-op phone rebuilding its world mid-fight).
## Returns false (and the main track stays) when there is no boss track or it is busy.
func boss_music_begin(owner: Node, skip_intro: bool = false) -> bool:
	if boss_music_state != &"main" and boss_music_state != &"defeated":
		if owner != null:
			_boss_owner = weakref(owner)
		return false
	if _cutscene_music_on or owner == null:
		return false
	var a: AudioStream = boss_stream(_PATH_BOSS_A)
	if a == null:
		return false
	_prepare_boss_loop(a)
	_prepare_boss_loop(boss_stream(_PATH_BOSS_B))
	_boss_owner = weakref(owner)
	_boss_want_b = false
	_boss_live_b = false
	_boss_swap_pos = -1.0
	_boss_jingle_at_ms = -1
	_boss_jingle_on = false
	_boss_main_at_ms = -1
	_music_section = -1
	var intro: AudioStream = boss_stream(_PATH_BOSS_INTRO)
	if intro != null and not skip_intro:
		_boss_deck_to(intro, 0.0, 0.05, BOSS_INTRO_FADE_SEC)
		_boss_set_state(&"intro")
	else:
		_boss_deck_to(a, BOSS_FIRST_DOWNBEAT_SEC, 0.3, BOSS_INTRO_FADE_SEC)
		_boss_set_state(&"fight")
	return true


## Phase 2: boss_b takes over on the next bar line (same bar grid).
func boss_music_enrage() -> void:
	if boss_music_state != &"intro" and boss_music_state != &"fight":
		return
	_boss_want_b = true
	if boss_music_state == &"fight" and _music_player != null and _music_player.playing:
		_boss_swap_pos = boss_next_bar_swap(_music_player.get_playback_position())
	_boss_set_state(&"enraged")


## The headline boss died: the boss track goes in BOSS_KILL_FADE_SEC, the explosion
## rings alone, then the jingle, then the main body.
func boss_music_defeated(now_ms: int = -1) -> void:
	if boss_music_state == &"main" or boss_music_state == &"defeated":
		return
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	var p: AudioStreamPlayer = _music_player
	var q: AudioStreamPlayer = _music_player_alt
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	for d in [p, q]:
		if d.playing:
			_music_tween.tween_property(d, "volume_db", MUSIC_SILENT_DB, BOSS_KILL_FADE_SEC)
	_music_tween.set_parallel(false)
	_music_tween.tween_callback(p.stop)
	_music_tween.tween_callback(q.stop)
	_boss_jingle_at_ms = now_ms + BOSS_JINGLE_DELAY_MS
	_boss_jingle_on = false
	_boss_main_at_ms = -1
	_boss_owner = null
	_boss_set_state(&"defeated")


## Back to the main track now (player died, restart, run over, quit, scene reload).
func boss_music_abort() -> void:
	if boss_music_state == &"main":
		return
	_boss_owner = null
	_boss_want_b = false
	_boss_live_b = false
	_boss_jingle_at_ms = -1
	_boss_main_at_ms = -1
	_boss_set_state(&"main")
	_boss_main_return(BOSS_ABORT_FADE_SEC)


func _boss_main_return(fade: float) -> void:
	if _cutscene_music_on:
		return   # the slides own the deck; end_cutscene_music brings the game track back
	var m: AudioStream = BG_MUSIC
	if m == null:
		return
	_prepare_game_track(m)
	_music_section = 0
	# Full level on the downbeat of bar 8 (the body), as the loop hand-overs do.
	_boss_deck_to(m, bg_loop_start_sec() - minf(fade, LOOP_LEAD_SEC), fade, minf(fade, 0.4))


func _boss_owner_gone() -> bool:
	if _boss_owner == null:
		return true
	var o: Object = _boss_owner.get_ref()
	return o == null or not is_instance_valid(o) or not (o as Node).is_inside_tree() or (o as Node).is_queued_for_deletion()


func _boss_music_tick(now_ms: int) -> void:
	if boss_music_state == &"main":
		return
	if boss_music_state == &"defeated":
		if not _boss_jingle_on and _boss_jingle_at_ms >= 0 and now_ms >= _boss_jingle_at_ms:
			_boss_jingle_on = true
			var j: AudioStream = boss_stream(_PATH_BOSS_DEFEATED)
			if j != null and not _cutscene_music_on:
				_boss_deck_to(j, 0.0, 0.02, 0.05)
				_boss_main_at_ms = now_ms + int((j.get_length() - 0.3) * 1000.0)
			else:
				_boss_main_at_ms = now_ms
		elif _boss_jingle_on and now_ms >= _boss_main_at_ms:
			_boss_set_state(&"main")
			_boss_main_return(BOSS_MAIN_FADE_SEC)
		return
	if _boss_owner_gone():
		boss_music_abort()
		return
	if _music_player == null or not _music_player.playing:
		return
	if _music_tween != null and _music_tween.is_valid() and _music_tween.is_running():
		return
	var pos: float = _music_player.get_playback_position()
	if boss_music_state == &"intro":
		var len: float = _music_player.stream.get_length() if _music_player.stream != null else 0.0
		if pos >= len - LOOP_LEAD_SEC:
			var nb: bool = _boss_want_b and boss_stream(_PATH_BOSS_B) != null
			var s: AudioStream = boss_stream(_PATH_BOSS_B if nb else _PATH_BOSS_A)
			_boss_live_b = nb
			_boss_deck_to(s, BOSS_FIRST_DOWNBEAT_SEC - LOOP_LEAD_SEC + clampf(pos - (len - LOOP_LEAD_SEC), 0.0, 0.5), LOOP_LEAD_SEC, LOOP_FADE_OUT_SEC)
			_boss_set_state(&"enraged" if _boss_want_b else &"fight")
		return
	var want_b: bool = _boss_want_b and boss_stream(_PATH_BOSS_B) != null
	if want_b != _boss_live_b:
		if _boss_swap_pos < 0.0:
			_boss_swap_pos = boss_next_bar_swap(pos)
		if pos >= _boss_swap_pos:
			# same bar grid: the other file continues at the same position
			_boss_live_b = want_b
			_boss_swap_pos = -1.0
			_boss_deck_to(boss_stream(_PATH_BOSS_B if want_b else _PATH_BOSS_A), pos, LOOP_LEAD_SEC, LOOP_FADE_OUT_SEC)
			return
	var end: float = boss_bar_end_sec()
	if pos >= end - LOOP_LEAD_SEC:
		var over: float = clampf(pos - (end - LOOP_LEAD_SEC), 0.0, 0.5)
		_boss_live_b = want_b
		_boss_deck_to(boss_stream(_PATH_BOSS_B if want_b else _PATH_BOSS_A), BOSS_FIRST_DOWNBEAT_SEC - LOOP_LEAD_SEC + over, LOOP_LEAD_SEC, LOOP_FADE_OUT_SEC)


## Ducking: music sits MUSIC_DUCK_DB lower while a narration line plays.
const MUSIC_DUCK_DB: float = -9.0
var _ducked: bool = false
var _duck_tween: Tween
## Big-moment duck (27/11): event()/ui() names with a "duck" entry lower the music
## for a while; the deepest active duck wins, narration included.
var _sting_duck_db: float = 0.0
var _sting_duck_until_ms: int = -100000


func _music_target_db() -> float:
	if _music_vol <= VOLUME_OFF:
		return -80.0
	var duck: float = minf(MUSIC_DUCK_DB if _ducked else 0.0, _sting_duck_db)
	return MUSIC_TARGET_DB + volume_to_db(_music_vol) + duck


## Lower the music by `db` (negative) for `ms`. A deeper or longer duck extends it.
func duck_music(db: float, ms: int, now_ms: int = -1) -> void:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if now_ms >= _sting_duck_until_ms:
		_sting_duck_db = 0.0
	_sting_duck_db = minf(_sting_duck_db, db)
	_sting_duck_until_ms = maxi(_sting_duck_until_ms, now_ms + ms)
	_refresh_music_level(0.12)


## Glide the live deck to the level it should be at now.
func _refresh_music_level(secs: float = 0.4) -> void:
	if _music_player == null:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	# Do not fight a running crossfade: it calls this again when it ends.
	if _music_tween != null and _music_tween.is_valid() and _music_tween.is_running():
		return
	if not _music_player.playing:
		return
	_duck_tween = create_tween()
	_duck_tween.tween_property(_music_player, "volume_db", _music_target_db(), secs)


func _set_duck(on: bool) -> void:
	if _ducked == on:
		return
	_ducked = on
	_refresh_music_level(0.4)


## Play one narration line (stops the previous one). Returns the clip length
## in seconds, 0.0 when nothing played, so the caller can hold the slide.
func play_voice(stream: AudioStream, volume_db: float = 2.0) -> float:
	if stream == null:
		return 0.0
	_voice_player.stop()
	_voice_player.stream = stream
	_voice_req_db = volume_db
	_voice_player.volume_db = volume_db + volume_to_db(_sfx_vol)
	_voice_player.play()
	_set_duck(true)
	return stream.get_length()


func stop_voice() -> void:
	if _voice_player.playing:
		_voice_player.stop()
	_set_duck(false)


func _on_voice_finished() -> void:
	_set_duck(false)


## Narration clip for a cutscene beat, or null when none was generated.
func narration_for(image_file: String) -> AudioStream:
	# 22/11: per-language narration (narration/<code>/), English fallback.
	var path: String = Lang.narration_path(NARRATION_DIR, image_file)
	if not ResourceLoader.exists(path):
		return null
	return _get_stream(path)


# ── vibration ─────────────────────────────────────────────────────────────────
# 21/11: every vibration goes through haptic(), which obeys the player's
# setting (GameState.haptics_enabled) and stops a weak buzz from landing on top
# of a stronger one. Four strengths: tick (buttons), light, medium, heavy.
# No-op on desktop.

## A weaker or equal vibration this soon after another one is dropped.
const HAPTIC_GAP_MS: int = 70
## Counters for the test, and for a look at how busy the motor gets.
var haptic_count: int = 0
var last_haptic_strength: float = 0.0
var _last_haptic_ms: int = -100000
var _last_haptic_until_ms: int = -100000


## The pure rule behind haptic(): may a vibration of `strength` start now?
func haptic_allowed(strength: float, now_ms: int) -> bool:
	if not GameState.haptics_enabled:
		return false
	var busy: bool = now_ms - _last_haptic_ms < HAPTIC_GAP_MS or now_ms < _last_haptic_until_ms
	return not busy or strength > last_haptic_strength


## `strength` 0..1 is the motor amplitude where the phone supports it.
func haptic(duration_ms: int, strength: float, now_ms: int = -1) -> bool:
	if now_ms < 0:
		now_ms = Time.get_ticks_msec()
	if not haptic_allowed(strength, now_ms):
		return false
	_last_haptic_ms = now_ms
	_last_haptic_until_ms = now_ms + duration_ms
	last_haptic_strength = strength
	haptic_count += 1
	Input.vibrate_handheld(duration_ms, strength)
	return true


## Menu and shop buttons.
func haptic_tick() -> void:
	haptic(12, 0.35)


func haptic_light() -> void:
	haptic(20, 0.5)


func haptic_medium() -> void:
	haptic(45, 0.75)


func haptic_heavy() -> void:
	haptic(95, 1.0)


## Every button in the game ticks when pressed, wherever it is created.
func _on_node_added_for_haptics(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(haptic_tick):
		node.pressed.connect(haptic_tick)
