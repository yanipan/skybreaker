extends Node
## Audio manager singleton.
## Handles SFX pooling, music crossfade, and haptic feedback.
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

const SFX_POOL_SIZE: int = 16

# Asset paths — kept as constants so the file is the single source of
# truth, but the actual AudioStream resources are loaded on demand.
const _PATH_BG_MUSIC: String = "res://assets/audio/music/basic-bg-music.mp3"
## Story cutscenes (9/11): dark ambient loop made by
## scripts/tools/make_cutscene_music.py. Crossfaded in while the slides
## play, back to the game track when they end.
const _PATH_CUTSCENE_MUSIC: String = "res://assets/audio/music/cutscene_mystery.mp3"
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
var SFX_TAKING_IMPACT: AudioStream:
	get: return _get_stream(_PATH_TAKING_IMPACT)
var SFX_SPACESHIP_EXPLODING: AudioStream:
	get: return _get_stream(_PATH_SPACESHIP_EXPLODING)
var SFX_POWERUP_ZAP: AudioStream:
	get: return _get_stream(_PATH_POWERUP_ZAP)
var SFX_BEAM: AudioStream:
	get: return _get_stream(_PATH_BEAM)
var SFX_MISSILE_LAUNCH: AudioStream:
	get: return _get_stream(_PATH_MISSILE_LAUNCH)
var SFX_RED_ALERT: AudioStream:
	get: return _get_stream(_PATH_RED_ALERT)
## Drop a `shield_hit.mp3` into assets/audio/sfx and add a path constant +
## getter to enable a distinct shield-impact sound. Until then it falls back
## to a soft takingimpact play in Player._take_damage.
const SFX_SHIELD_HIT: AudioStream = null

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

var _sfx_players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
## Second music deck so a cutscene track can crossfade over the game track
## and hand back without a gap. `_music_player` is always the live deck.
var _music_player_alt: AudioStreamPlayer
## Narration deck: one line at a time, music ducks while it speaks.
var _voice_player: AudioStreamPlayer
var _cutscene_music_on: bool = false
var _sfx_index: int = 0
var _pending_music: bool = true   ## Music boot is deferred — see _ready


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added_for_haptics)
	# Music keeps playing under the pause screen and the (tree-paused)
	# story cutscenes, and narration must run while the tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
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

	# SFX pool
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_players.append(p)

	# Defer music boot to the next frame so the BG_MUSIC decode (which is
	# the heaviest single asset in the project) doesn't block the very
	# first paint of Boot.tscn. The player sees the loader instantly and
	# the music quietly fades in a frame later.
	call_deferred("_boot_music")


func _boot_music() -> void:
	if not _pending_music:
		return
	_pending_music = false
	var stream: AudioStream = BG_MUSIC
	if stream == null:
		return
	# AudioStreamMP3 has the loop property; cast safely.
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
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
		_PATH_PLAYER_SHOT, _PATH_COIN_PICKUP, _PATH_TORPEDO_FIRE,
		_PATH_TORPEDO_EXPLOSION, _PATH_TAKING_IMPACT, _PATH_SPACESHIP_EXPLODING,
		_PATH_POWERUP_ZAP, _PATH_BEAM, _PATH_MISSILE_LAUNCH,
		ARCADE_DIR + "coin_step_0.wav", ARCADE_DIR + "coin_step_1.wav", ARCADE_DIR + "coin_step_2.wav",
		ARCADE_DIR + "coin_step_3.wav", ARCADE_DIR + "coin_step_4.wav",
		ARCADE_DIR + "explosion_small_1.wav", ARCADE_DIR + "explosion_small_2.wav",
		ARCADE_DIR + "explosion_small_3.wav", ARCADE_DIR + "explosion_small_4.wav",
		ARCADE_DIR + "explosion_medium_1.wav", ARCADE_DIR + "explosion_medium_2.wav",
		ARCADE_DIR + "explosion_medium_3.wav",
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


func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % SFX_POOL_SIZE
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch   # pooled players: always set, 1.0 unless asked
	player.play()


## Target playback volume for music once fully faded in
const MUSIC_TARGET_DB: float = -8.0
const MUSIC_SILENT_DB: float = -60.0

var _music_tween: Tween


func play_music(stream: AudioStream, fade_in: float = 2.0) -> void:
	if stream == null:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_player.stream = stream
	_music_player.volume_db = MUSIC_SILENT_DB
	_music_player.play()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", MUSIC_TARGET_DB, fade_in)


func stop_music(fade_out: float = 1.0) -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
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
	fresh.stream = stream
	fresh.volume_db = MUSIC_SILENT_DB
	fresh.play()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(fresh, "volume_db", _music_target_db(), duration)
	_music_tween.tween_property(old, "volume_db", MUSIC_SILENT_DB, duration)
	_music_tween.set_parallel(false)
	_music_tween.tween_callback(old.stop)


## Story slides: swap to the dark ambient loop.
func play_cutscene_music() -> void:
	if _cutscene_music_on:
		return
	var stream: AudioStream = CUTSCENE_MUSIC
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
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
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	crossfade_music(stream, 1.8)


## Ducking: music sits MUSIC_DUCK_DB lower while a narration line plays.
const MUSIC_DUCK_DB: float = -9.0
var _ducked: bool = false
var _duck_tween: Tween


func _music_target_db() -> float:
	return MUSIC_TARGET_DB + (MUSIC_DUCK_DB if _ducked else 0.0)


func _set_duck(on: bool) -> void:
	if _ducked == on:
		return
	_ducked = on
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	# Do not fight a running crossfade: it already targets _music_target_db().
	if _music_tween != null and _music_tween.is_valid() and _music_tween.is_running():
		return
	_duck_tween = create_tween()
	_duck_tween.tween_property(_music_player, "volume_db", _music_target_db(), 0.4)


## Play one narration line (stops the previous one). Returns the clip length
## in seconds, 0.0 when nothing played, so the caller can hold the slide.
func play_voice(stream: AudioStream, volume_db: float = 2.0) -> float:
	if stream == null:
		return 0.0
	_voice_player.stop()
	_voice_player.stream = stream
	_voice_player.volume_db = volume_db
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
