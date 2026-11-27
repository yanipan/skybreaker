extends Node
## Headless check of the arcade sounds (20/11): every file named in AudioManager
## loads, variants do not repeat back to back, the coin streak climbs and resets,
## explosion size picks the right set, and a chain kill is capped.
## 27/11 sound pass: the ui()/event() API, role voice pools (with a mutation
## proof), pitches measured from the WAV files, class levels, missile, shield,
## low hull, volume settings, music loop plan.
## Run: godot --headless --path . res://scenes/tools/SfxTest.tscn
## Touches no save file and starts no gameplay scene (volume prefs go to a temp file).

var _fails: int = 0
var _checks: int = 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	# 1. every file in both tables exists and is an audio stream of sane length
	for table in [AudioManager.PICKUP_SFX, AudioManager.EXPLOSION_SFX]:
		for kind in table:
			var files: Array = table[kind][0]
			_check(files.size() >= 1, "%s has no files" % kind)
			for f in files:
				var s: AudioStream = load(AudioManager.ARCADE_DIR + f + ".wav") as AudioStream
				_check(s != null, "%s.wav does not load" % f)
				if s != null:
					var secs: float = s.get_length()
					_check(secs > 0.1 and secs < 3.0, "%s.wav length %.2f s" % [f, secs])

	# 2. the brief asked for several explosion sounds: at least 3 per common size
	for kind in [&"small", &"medium", &"large", &"rock"]:
		_check((AudioManager.EXPLOSION_SFX[kind][0] as Array).size() >= 3, "%s has fewer than 3 variants" % kind)

	# 3. variants never repeat twice in a row, and all of them come up
	for kind in [&"small", &"medium", &"large", &"rock"]:
		var count: int = (AudioManager.EXPLOSION_SFX[kind][0] as Array).size()
		var seen: Dictionary = {}
		var last: int = -1
		var repeats: int = 0
		for i in 400:
			var v: int = AudioManager.pick_variant(kind, count)
			if v == last:
				repeats += 1
			seen[v] = true
			last = v
		_check(repeats == 0, "%s repeated a variant %d times" % [kind, repeats])
		_check(seen.size() == count, "%s used %d of %d variants" % [kind, seen.size(), count])
	_check(AudioManager.pick_variant(&"single", 1) == 0, "single variant index")

	# 4. size -> kind, at the real enemy sizes (burst radius = size * 0.65)
	_check(AudioManager.explosion_kind_for_radius(55.0 * 0.65) == &"small", "grunt is small")
	_check(AudioManager.explosion_kind_for_radius(78.0 * 0.65) == &"small", "big grunt is small")
	_check(AudioManager.explosion_kind_for_radius(95.0 * 0.65) == &"medium", "mid enemy is medium")
	_check(AudioManager.explosion_kind_for_radius(140.0 * 0.65) == &"large", "tank is large")

	# 5. coin streak: the chime first, then a climb in exact musical steps
	var gap: int = AudioManager.COIN_STREAK_GAP_MS
	var t: int = 1000000
	_check(AudioManager.next_coin_streak(t) == 0, "a lone coin starts a streak (plays the chime)")
	t += gap - 50
	_check(AudioManager.next_coin_streak(t) == 1, "a quick second coin is step 1")
	t += gap + 1
	_check(AudioManager.next_coin_streak(t) == 0, "streak resets after a gap")
	# One file per step; the first coin is step 0, the climb only goes up, and
	# after the top it turns over the last three steps.
	var steps: int = (AudioManager.PICKUP_SFX[&"coin"][0] as Array).size()
	_check(steps == 9, "nine coin steps, got %d" % steps)
	_check(AudioManager.coin_step_for_streak(0, steps) == 0, "the first coin is step 0, the same bell as the rest")
	var rising: bool = true
	for streak in range(1, steps):
		if AudioManager.coin_step_for_streak(streak, steps) != AudioManager.coin_step_for_streak(streak - 1, steps) + 1:
			rising = false
	_check(rising, "each coin in a streak is exactly one step up")
	for streak in range(steps, steps + 30):
		var s: int = AudioManager.coin_step_for_streak(streak, steps)
		_check(s >= steps - AudioManager.COIN_TOP_LOOP and s < steps, "streak %d stays in the top three (%d)" % [streak, s])
	_check(AudioManager.coin_step_for_streak(steps, steps) == steps - 3, "after the top it starts the loop again")
	_check(is_equal_approx(AudioManager.semitone_ratio(12), 2.0), "an octave doubles the speed")
	for s in AudioManager.COMBO_TIER_SEMITONES:
		_check([0, 5, 7].has(s), "combo tiers sit on the key's main chords")

	# 6. chain kills: only the first few explosions in one window make a sound
	var w: int = 5000000
	var allowed: int = 0
	for i in 12:
		if AudioManager.explosion_allowed(w + i):
			allowed += 1
	_check(allowed == AudioManager.EXPLOSION_MAX_PER_WINDOW, "window allows %d" % allowed)
	_check(AudioManager.explosion_allowed(w + AudioManager.EXPLOSION_WINDOW_MS + 20), "next window opens")

	# 7. the public calls: known kinds play, typos say so, a big coin switches sound
	for kind in AudioManager.PICKUP_SFX:
		_check(AudioManager.play_pickup(kind), "play_pickup(%s)" % kind)
	_check(not AudioManager.play_pickup(&"no_such_pickup"), "unknown pickup returns false")
	_check(AudioManager.play_pickup(&"coin", AudioManager.COIN_BIG_VALUE), "big coin plays")
	_check(AudioManager.play_explosion(&"boss"), "boss boom plays")
	_check(AudioManager.play_explosion(&"part"), "part break plays")
	_check(not AudioManager.play_explosion(&"no_such_kind"), "unknown explosion returns false")

	# 8. an EnemyExplosion makes its sound by itself, and &"none" keeps quiet
	await get_tree().create_timer(0.2).timeout   # let the windows above close
	var before: int = AudioManager._sfx_index
	var burst: Node2D = load("res://scripts/EnemyExplosion.gd").new()
	burst.burst_radius = 40.0
	add_child(burst)
	_check(AudioManager._sfx_index != before, "a burst plays an explosion sound")
	await get_tree().create_timer(0.2).timeout
	before = AudioManager._sfx_index
	var quiet: Node2D = load("res://scripts/EnemyExplosion.gd").new()
	quiet.sound = &"none"
	add_child(quiet)
	_check(AudioManager._sfx_index == before, "sound = none plays nothing")

	# 9-21: the 27/11 sound pass (docs/AUDIO_PASS.md)
	await get_tree().create_timer(0.2).timeout
	_sound_pass_checks()
	# 22. rock feel pass (27/11): files, notes, the streak ladder, levels, limits
	_rock_checks()
	# 23. boss feel pass (27/11): files, tick notes, played levels, limits, music lengths
	_boss_checks()

	print("SfxTest: %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


# ── 27/11 sound pass ────────────────────────────────────────────────────────────

const UI_NAMES: Array[StringName] = [&"tap", &"back", &"open", &"close", &"toggle_on", &"toggle_off", &"error",
	&"buy", &"cannot_afford", &"maxed", &"count_tick", &"reward", &"new_badge"]
const EVENT_NAMES: Array[StringName] = [&"shield_hit", &"shield_break", &"hull_hit", &"low_hull_on", &"boss_arrive",
	&"boss_phase", &"sector_clear", &"warp", &"countdown_3", &"countdown_2", &"countdown_1", &"countdown_go",
	&"death", &"game_over", &"new_best", &"victory", &"extra_life", &"coach_show"]
## Files whose strongest note must be in G major pentatonic within 20 cents.
const PITCHED: Array[String] = ["ui/ui_click", "ui/ui_back", "ui/ui_open", "ui/ui_close", "ui/ui_toggle_on",
	"ui/ui_toggle_off", "ui/ui_count_tick", "ui/ui_error", "ui/ui_cannot_afford", "ui/ui_maxed", "ui/ui_reward",
	"ui/ui_new_badge", "ui/ui_coach_show", "events/shield_hit", "events/shield_break", "events/low_hull_on",
	"events/countdown_3", "events/countdown_2", "events/countdown_1", "events/countdown_go", "events/boss_arrive",
	"events/boss_phase", "events/sector_clear", "events/warp", "events/death", "events/game_over",
	"events/new_best", "events/victory"]
## Level classes: played level (loudest 100 ms above 300 Hz + table dB) within 3 dB inside a class.
const LEVEL_CLASSES: Dictionary = {
	"taps": [&"tap", &"back", &"open", &"close", &"toggle_on", &"toggle_off", &"count_tick"],
	"answers": [&"error", &"cannot_afford", &"maxed", &"coach_show"],
	"rewards": [&"reward", &"new_badge"],
	"hits": [&"shield_hit", &"shield_break", &"hull_hit"],
	"warnings": [&"low_hull_on", &"countdown_3", &"countdown_2", &"countdown_1", &"countdown_go"],
	"stings": [&"boss_arrive", &"boss_phase", &"sector_clear", &"warp", &"death", &"game_over", &"new_best", &"victory"],
}
const G_PENTA: Array[int] = [7, 9, 11, 2, 4]


func _sound_pass_checks() -> void:
	var am := AudioManager
	am.reset_voices_for_test()
	var now: int = 50000000

	# 9. every API name maps to a loaded stream; unknown names are ignored
	for n in UI_NAMES:
		_check(am.UI_SFX.has(n), "ui name %s exists" % n)
		var st: AudioStream = am.named_stream(n)
		_check(st != null and st.get_length() > 0.03, "ui %s has a loaded stream" % n)
	for n in EVENT_NAMES:
		_check(am.EVENT_SFX.has(n), "event name %s exists" % n)
		var st: AudioStream = am.named_stream(n)
		_check(st != null and st.get_length() > 0.03, "event %s has a loaded stream" % n)
	_check(not am.ui(&"no_such_ui"), "unknown ui name is ignored")
	_check(not am.event(&"no_such_event"), "unknown event name is ignored")
	for n in [&"tap", &"back", &"open", &"close", &"toggle_on", &"toggle_off", &"count_tick"]:
		var len_ms: float = am.named_stream(n).get_length() * 1000.0
		_check(len_ms < 120.0, "ui %s is under 120 ms (%.0f)" % [n, len_ms])

	# 10. cooldowns: a second call inside the cooldown is ignored, after it plays again
	am.reset_voices_for_test()
	_check(am.play_named(am.UI_SFX, &"tap", now), "tap plays")
	_check(not am.play_named(am.UI_SFX, &"tap", now + 10), "tap 10 ms later is ignored")
	_check(am.play_named(am.UI_SFX, &"tap", now + 60), "tap 60 ms later plays")
	_check(am.play_named(am.EVENT_SFX, &"boss_arrive", now), "boss_arrive plays")
	_check(not am.play_named(am.EVENT_SFX, &"boss_arrive", now + 500), "boss_arrive cannot machine-gun")
	_check(am.play_named(am.EVENT_SFX, &"shield_hit", now), "shield hit plays")
	_check(not am.play_named(am.EVENT_SFX, &"shield_break", now + 30), "shield hit and break share one cooldown")
	for table in [am.UI_SFX, am.EVENT_SFX]:
		for n in table:
			_check(int(table[n]["cd"]) >= 40, "%s has a cooldown" % n)

	# 11. role pools: 20 weapon shots never steal a playing reward or boss death ...
	var reward: AudioStream = am.named_stream(&"extra_life")
	var boss: AudioStream = load(am.ARCADE_DIR + "explosion_boss.wav")
	var shot: AudioStream = am.SFX_PLAYER_SHOT
	var enemy_shot: AudioStream = load("res://assets/audio/sfx/fire2.mp3")
	_check(_reward_survives(reward, boss, shot, enemy_shot, false), "a 20-shot burst does not steal the extra life or the boss death")
	# ... and the mutation: with the old single pool of 16 the same burst does steal them
	_check(not _reward_survives(reward, boss, shot, enemy_shot, true), "MUTATION: with one shared pool the burst steals them (check has teeth)")
	am.shared_pool_for_test = false
	am.reset_voices_for_test()
	# impacts: a chain of 12 explosions cannot cut the player's own hit
	var hit: AudioStream = am.named_stream(&"hull_hit")
	am.play_on(hit, 0.0, 1.0, am.POOL_IMPACT, am.PRIO_TOP, now)
	var small: AudioStream = load(am.ARCADE_DIR + "explosion_small_1.wav")
	for i in 12:
		am.play_routed(small, -8.0, 1.0, now + 10 * (i + 1))
	_check(am.voice_holding(hit, now + 150, am.POOL_IMPACT), "12 explosions do not cut a hull hit")
	_check(am.busy_voices(am.POOL_IMPACT, now + 150) <= am.POOL_SIZES[am.POOL_IMPACT], "impact polyphony is bounded")
	var total: int = 0
	for n in am.POOL_SIZES:
		total += n
	_check(total <= 32 and am._sfx_players.size() == total, "total voices bounded (%d)" % total)
	am.reset_voices_for_test()

	# 12. routing of the old call sites
	_check(am.route_for(am.SFX_PLAYER_SHOT.resource_path)[0] == am.POOL_WEAPON, "phaser shot is a weapon voice")
	_check(am.route_for("res://assets/audio/sfx/fire1.mp3")[0] == am.POOL_WEAPON and am.route_for("res://assets/audio/sfx/fire1.mp3")[1] == am.route_for(am.SFX_PLAYER_SHOT.resource_path)[1], "enemy shots share the weapon voices with the phaser on equal terms (not starved)")
	_check(am.route_for(am.ARCADE_DIR + "explosion_boss.wav")[0] == am.POOL_BIG, "boss death is a big moment")
	_check(am.route_for(am.ARCADE_DIR + "extra_life.wav")[0] == am.POOL_BIG, "extra life is a big moment")
	_check(am.route_for(am.ARCADE_DIR + "coin_step_0.wav")[0] == am.POOL_REWARD, "coins are rewards")

	# 13. missile launch: the short file, rate-limited, old file kept on disk
	var ml: AudioStream = am.SFX_MISSILE_LAUNCH
	_check(ml != null and ml.get_length() < 0.5, "missile launch is short (%.2f s)" % (ml.get_length() if ml else 0.0))
	_check(FileAccess.file_exists("res://assets/audio/sfx/missilelaunch.mp3"), "old missile file kept")
	var played: int = 0
	for i in 10:
		if am.play_routed(ml, -4.0, 1.0, now + 1000 + 10 * i):
			played += 1
	_check(played == 1, "one missile launch per 150 ms (%d of 10 in 100 ms)" % played)
	_check(float(am.route_for(ml.resource_path)[3]) <= 0.0, "missile launch is not boosted")
	am.reset_voices_for_test()

	# 14. shield and hull: distinct streams, played through the old Player.gd call sites
	_check(am.SFX_SHIELD_HIT != null, "SFX_SHIELD_HIT is wired")
	_check(am.SFX_SHIELD_HIT != am.SFX_TAKING_IMPACT, "shield hit and hull hit are different sounds")
	_check(am.named_stream(&"shield_break") != am.SFX_SHIELD_HIT, "shield break has its own sound")
	var fake: Node = _fake_ship(20, 20, 2.0)
	var before_i: int = am._sfx_index
	am.play_sfx(am.SFX_SHIELD_HIT, -4.0)
	_check(am._sfx_index == before_i + 1 and am.voice_holding(am.SFX_SHIELD_HIT, Time.get_ticks_msec(), am.POOL_IMPACT), "Player's shield call plays the shield hit")
	_check(am._weapon_ducked, "weapons dip under the player's hit")
	am.reset_voices_for_test()
	fake.set("shield", 0.0)
	am.play_sfx(am.SFX_SHIELD_HIT, -4.0)
	_check(am.voice_holding(am.named_stream(&"shield_break"), Time.get_ticks_msec()), "the hit that takes the last pip plays the break")
	am.reset_voices_for_test()
	am.play_sfx(am.SFX_TAKING_IMPACT, -3.0)
	_check(am.voice_holding(am.named_stream(&"hull_hit"), Time.get_ticks_msec(), am.POOL_IMPACT), "Player's hull call plays the hull crunch")

	# 15. low hull warning: starts under 30%, repeats a little, stops when repaired
	am.reset_voices_for_test()
	fake.set("hp", 4)
	var t0: int = now + 5000
	am._poll_low_hull(t0)
	_check(am._low_hull_on and am.voice_holding(am.named_stream(&"low_hull_on"), t0 + 10), "low hull warning starts")
	am._poll_low_hull(t0 + am.LOW_HULL_REPEAT_MS + 1)
	_check(am._low_hull_left == am.LOW_HULL_REPEATS - 1, "low hull repeats")
	fake.set("hp", 15)
	am._poll_low_hull(t0 + 2 * am.LOW_HULL_REPEAT_MS + 2)
	_check(not am._low_hull_on, "low hull stops when repaired")
	fake.queue_free()
	am.reset_voices_for_test()

	# 16. kit click: SbKit's click file exists and lands in the UI pool through play_sfx
	_check(ResourceLoader.exists(SbTheme.CLICK_SOUND_PATH), "kit click file exists (%s)" % SbTheme.CLICK_SOUND_PATH)
	_check(SbTheme.CLICK_SOUND_PATH == am._PATH_UI_TAP, "kit click is ui(tap)")
	SbKit._play_click()
	_check(am.voice_holding(am.named_stream(&"tap"), Time.get_ticks_msec(), am.POOL_UI), "a kit button click plays tap on a UI voice")

	# 16b. a limiter on Master at about -1 dB (made at runtime: there is no bus layout file), once
	var lims := 0
	var lim: AudioEffectHardLimiter = null
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			lims += 1
			lim = AudioServer.get_bus_effect(0, i) as AudioEffectHardLimiter
	_check(lims == 1, "Master has exactly one hard limiter (got %d)" % lims)
	_check(lim != null and absf(lim.ceiling_db - (-1.0)) <= 0.25, "Master limiter ceiling is about -1 dB")
	_check(lim != null and AudioServer.is_bus_effect_enabled(0, AudioServer.get_bus_effect_count(0) - 1) and AudioServer.get_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1) == lim, "the limiter is the last effect on Master and enabled")
	am.ensure_buses()
	var lims2 := 0
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			lims2 += 1
	_check(lims2 == 1, "calling ensure_buses again adds no second limiter")
	_check(AudioServer.get_bus_index(&"Music") > 0 and AudioServer.get_bus_index(&"SFX") > 0, "Music and SFX buses exist")
	_check(AudioServer.get_bus_send(AudioServer.get_bus_index(&"SFX")) == &"Master" and is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX"))), "SFX bus goes into Master at 0 dB (mix unchanged)")

	# 17. music duck under big moments
	am.reset_voices_for_test()
	am._sting_duck_db = 0.0
	am._sting_duck_until_ms = -100000
	var base_db: float = am._music_target_db()
	am.play_named(am.EVENT_SFX, &"victory", Time.get_ticks_msec())
	_check(am._music_target_db() <= base_db - 7.9, "music ducks under victory (%.1f -> %.1f)" % [base_db, am._music_target_db()])
	am._sting_duck_db = 0.0
	am._sting_duck_until_ms = -100000

	# 18. volume settings: 0..1, squared curve, persisted in SbPrefs, 0 = silent
	var old_file: String = SbPrefs.file_path
	SbPrefs.file_path = "user://sfxtest_prefs.cfg"
	SbPrefs.reread()
	var m0: float = am.get_music_volume()
	var s0: float = am.get_sfx_volume()
	am.set_sfx_volume(0.5)
	am.set_music_volume(0.25)
	_check(is_equal_approx(am.get_sfx_volume(), 0.5) and is_equal_approx(am.get_music_volume(), 0.25), "getters return what was set")
	_check(absf(am.volume_to_db(0.5) - (-12.04)) < 0.05, "half slider = -12 dB")
	_check(am.volume_to_db(0.0) <= -79.0 and is_equal_approx(am.volume_to_db(1.0), 0.0), "0 is silent, 1 is as designed")
	SbPrefs.reread()
	_check(is_equal_approx(float(SbPrefs.get_value(am.PREF_SFX_VOLUME, -1.0)), 0.5), "sfx volume saved as a float")
	_check(is_equal_approx(float(SbPrefs.get_value(am.PREF_MUSIC_VOLUME, -1.0)), 0.25), "music volume saved as a float")
	am.set_sfx_volume(0.0)
	_check(not am.play_on(shot, 0.0, 1.0, am.POOL_WEAPON, am.PRIO_NORMAL, now + 9000), "sfx volume 0 plays nothing")
	am.set_music_volume(0.0)
	_check(am._music_target_db() <= -79.0, "music volume 0 is silent")
	am.set_sfx_volume(s0)
	am.set_music_volume(m0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	SbPrefs.file_path = old_file
	SbPrefs.reread()
	am.set_sfx_volume(s0, false)
	am.set_music_volume(m0, false)

	# 19. music loop: body to body on bar lines, alternating with section B
	var bar: float = am.MUSIC_BAR_SEC
	var body: float = am.bg_loop_end_sec() - am.bg_loop_start_sec()
	_check(absf(body / bar - roundf(body / bar)) < 0.0001 and roundf(body / bar) == 39.0, "the looped body is 39 whole bars")
	_check(am.bg_loop_end_sec() < 87.0, "the hand-over comes before the fade (%.2f s)" % am.bg_loop_end_sec())
	_check(am.bg_loop_start_sec() > 14.5 and am.bg_loop_start_sec() < 15.0, "the body starts after the soft intro")
	var bgm: AudioStream = am.BG_MUSIC
	var bgb: AudioStream = am.BG_MUSIC_B
	_check(bgb != null, "section B loads")
	if bgb != null:
		_check(bgb.get_length() >= am.bg_b_end_sec() + am.LOOP_FADE_OUT_SEC - 0.01, "section B has a tail for the fade (%.2f s)" % bgb.get_length())
	_check(bgm.get_length() >= am.bg_loop_end_sec() + am.LOOP_FADE_OUT_SEC, "body end has a tail")
	_check(am.music_loop_plan(0, 50.0).is_empty(), "no hand-over mid body")
	var pa: Dictionary = am.music_loop_plan(0, am.bg_loop_end_sec() - am.LOOP_LEAD_SEC + 0.012)
	_check(int(pa.get("section", -1)) == 1 and absf(float(pa["from"]) - (am.BG_B_FIRST_DOWNBEAT_SEC - am.LOOP_LEAD_SEC + 0.012)) < 0.0001, "body hands over to B on the bar line")
	var pb: Dictionary = am.music_loop_plan(1, am.bg_b_end_sec() - am.LOOP_LEAD_SEC + 0.02)
	_check(int(pb.get("section", -1)) == 0 and absf(float(pb["from"]) - (am.bg_loop_start_sec() - am.LOOP_LEAD_SEC + 0.02)) < 0.0001, "B hands back to the body's first bar")
	var pc: Dictionary = am.music_loop_plan(0, am.bg_loop_end_sec(), false)
	_check(int(pc.get("section", -1)) == 0, "without B the body repeats")
	_check(am.music_loop_plan(-1, 999.0).is_empty(), "cutscene music is left alone")
	var bl: float = am.bg_b_end_sec() - am.BG_B_FIRST_DOWNBEAT_SEC
	_check(absf(bl / bar - 16.0) < 0.0001, "section B is 16 whole bars")

	# 20. pitches measured from the files: G A B D E within 20 cents; ladders in whole semitones
	var notes: Dictionary = {}
	for f in PITCHED:
		var x: PackedFloat32Array = _read_wav("res://assets/audio/sfx/" + f + ".wav")
		_check(x.size() > 1000, "%s.wav decodes" % f)
		if x.size() < 1000:
			continue
		var m: float = _strongest_midi(x)
		var nearest: int = roundi(m)
		var cents: float = (m - nearest) * 100.0
		notes[f] = m
		_check(G_PENTA.has(nearest % 12) and absf(cents) <= 20.0, "%s is on G A B D E (midi %.2f, %+.0f cents)" % [f, m, cents])
	var ladder: Array = ["events/countdown_3", "events/countdown_2", "events/countdown_1", "events/countdown_go"]
	for i in range(1, ladder.size()):
		if notes.has(ladder[i]) and notes.has(ladder[i - 1]):
			var step: float = float(notes[ladder[i]]) - float(notes[ladder[i - 1]])
			_check(step > 0.5 and absf(step - roundf(step)) <= 0.12, "countdown step %d is whole semitones (%.2f)" % [i, step])
	var prev: int = -1
	for s in am.COUNT_TICK_SEMITONES:
		_check(G_PENTA.has((7 + s) % 12) and s > prev, "count tick +%d is a rising G-pentatonic step" % s)
		prev = s
	_check(am.count_tick_step(0) == 0 and am.count_tick_step(am.COUNT_TICK_SEMITONES.size()) == am.COUNT_TICK_SEMITONES.size() - 3, "count tick climbs then loops the top three")

	# 21. levels by class within 3 dB (phone band, as played)
	for cls in LEVEL_CLASSES:
		var lo: float = 999.0
		var hi: float = -999.0
		for n in LEVEL_CLASSES[cls]:
			var e: Dictionary = am.UI_SFX.get(n, am.EVENT_SFX.get(n, {}))
			var lvl: float = _phone_level(_read_wav(String(e["file"]))) + float(e["db"])
			lo = minf(lo, lvl)
			hi = maxf(hi, lvl)
		_check(hi - lo <= 3.0, "class %s levels within 3 dB (%.1f .. %.1f)" % [cls, lo, hi])
	am.reset_voices_for_test()


func _reward_survives(reward: AudioStream, boss: AudioStream, shot: AudioStream, enemy_shot: AudioStream, shared: bool) -> bool:
	var am := AudioManager
	am.shared_pool_for_test = shared
	am.reset_voices_for_test()
	var now: int = 60000000
	am.play_on(reward, -2.0, 1.0, am.POOL_BIG, am.PRIO_TOP, now)
	am.play_routed(boss, 0.0, 1.0, now)
	for i in 20:
		am.play_routed(shot, -6.0, 1.0, now + 45 * (i + 1))
		if i % 3 == 0:
			am.play_routed(enemy_shot, -8.0, 1.0, now + 45 * (i + 1) + 5)
	var at: int = now + 45 * 21
	var ok: bool = am.voice_holding(reward, at) and am.voice_holding(boss, at)
	am.shared_pool_for_test = false
	return ok


func _fake_ship(hp: int, max_hp: int, shield: float) -> Node:
	var gd := GDScript.new()
	gd.source_code = "extends Node\nvar hp: int = 0\nvar max_hp: int = 20\nvar shield: float = 0.0\n"
	gd.reload()
	var n := Node.new()
	n.set_script(gd)
	n.set("hp", hp)
	n.set("max_hp", max_hp)
	n.set("shield", shield)
	n.add_to_group(&"player")
	add_child(n)
	return n


## 16-bit PCM WAV -> mono samples -1..1 (the source files in res://; this runs in the editor).
func _read_wav(path: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var b: PackedByteArray = f.get_buffer(f.get_length())
	if b.size() < 44 or b.slice(0, 4).get_string_from_ascii() != "RIFF":
		return out
	var pos: int = 12
	var ch: int = 1
	while pos + 8 <= b.size():
		var id: String = b.slice(pos, pos + 4).get_string_from_ascii()
		var sz: int = b.decode_u32(pos + 4)
		if id == "fmt ":
			ch = b.decode_u16(pos + 10)
		elif id == "data":
			var n: int = sz / (2 * ch)
			out.resize(n)
			for i in n:
				var acc: float = 0.0
				for c in ch:
					acc += float(b.decode_s16(pos + 8 + (i * ch + c) * 2))
				out[i] = acc / (32768.0 * ch)
			return out
		pos += 8 + sz + (sz & 1)
	return out


## Same as sfx_measure.phone_level(): RBJ 2nd-order 300 Hz high-pass, loudest 100 ms RMS (10 ms hop), dB.
func _phone_level(x: PackedFloat32Array) -> float:
	var sr: float = 44100.0
	var w0: float = TAU * 300.0 / sr
	var alpha: float = sin(w0) / (2.0 * 0.70710678)
	var cw: float = cos(w0)
	var a0: float = 1.0 + alpha
	var b0: float = (1.0 + cw) / 2.0 / a0
	var b1: float = -(1.0 + cw) / a0
	var b2: float = b0
	var a1: float = -2.0 * cw / a0
	var a2: float = (1.0 - alpha) / a0
	var win: int = 4410
	var n: int = maxi(x.size(), win)
	var sq := PackedFloat64Array()
	sq.resize(n + 1)
	var x1: float = 0.0
	var x2: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	var acc: float = 0.0
	sq[0] = 0.0
	for i in n:
		var v: float = x[i] if i < x.size() else 0.0
		var o: float = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = v
		y2 = y1
		y1 = o
		acc += o * o
		sq[i + 1] = acc
	var best: float = 0.0
	var i0: int = 0
	while i0 + win <= n:
		best = maxf(best, sq[i0 + win] - sq[i0])
		i0 += 441
	return 20.0 * log(sqrt(best / win) + 1e-12) / log(10.0)


## Strongest pitch (as a fractional MIDI note) in the loudest 8192 samples (as sfx_measure.pitch):
## Goertzel scan in 25-cent steps from 180 Hz to 2.5 kHz, then 2-cent refinement.
func _strongest_midi(x: PackedFloat32Array) -> float:
	var n: int = 8192
	var seg := PackedFloat32Array()
	seg.resize(n)
	var start: int = 0
	if x.size() > n:
		var best_e: float = -1.0
		var s: int = 0
		while s + n <= x.size():
			var e: float = 0.0
			var j: int = s
			while j < s + n:
				e += x[j] * x[j]
				j += 64
			if e > best_e:
				best_e = e
				start = s
			s += 1024
	for i in n:
		var v: float = x[start + i] if start + i < x.size() else 0.0
		seg[i] = v * (0.5 - 0.5 * cos(TAU * i / (n - 1)))
	var best_m: float = 0.0
	var best_p: float = -1.0
	var m: float = 54.0
	while m <= 99.0:
		var p: float = _goertzel(seg, 440.0 * pow(2.0, (m - 69.0) / 12.0))
		if p > best_p:
			best_p = p
			best_m = m
		m += 0.25
	var centre: float = best_m
	var k: float = centre - 0.3
	while k <= centre + 0.3:
		var p2: float = _goertzel(seg, 440.0 * pow(2.0, (k - 69.0) / 12.0))
		if p2 > best_p:
			best_p = p2
			best_m = k
		k += 0.02
	return best_m


func _goertzel(seg: PackedFloat32Array, freq: float) -> float:
	var c: float = 2.0 * cos(TAU * freq / 44100.0)
	var s1: float = 0.0
	var s2: float = 0.0
	for v in seg:
		var s0: float = v + c * s1 - s2
		s2 = s1
		s1 = s0
	return s1 * s1 + s2 * s2 - c * s1 * s2


## Rock sounds (27/11, rock feel pass, scripts/tools/make_rock_sfx.py).
const ROCK_NOTES: Array[int] = [67, 69, 71, 74, 76, 79, 81, 83, 86]   ## G4 A4 B4 D5 E5 G5 A5 B5 D6
const ROCK_TICK_NOTES: Array[int] = [83, 86, 88]                       ## B5 D6 E6


func _rock_checks() -> void:
	var am = AudioManager
	var all: Array = []
	all.append_array(am.ROCK_TICK_FILES)
	all.append_array(am.ROCK_CRUNCH_FILES)
	for i in am.ROCK_STEP_COUNT:
		all.append("rock_step_%d" % i)
	for f in all:
		var st: AudioStream = am.rock_stream(f)
		_check(st != null and st.get_length() > 0.02 and st.get_length() < 0.6, "rocks/%s.wav loads, short" % f)
	# notes: the streak is the G major pentatonic in exact semitone steps; ticks sit on key notes
	var prev: float = -1.0
	for i in am.ROCK_STEP_COUNT:
		var m: float = _strongest_midi(_read_wav(am.ROCK_DIR + "rock_step_%d.wav" % i))
		_check(absf(m - ROCK_NOTES[i]) <= 0.2, "rock_step_%d is midi %d (measured %.2f)" % [i, ROCK_NOTES[i], m])
		if prev > 0.0:
			var stp: float = m - prev
			_check(absf(stp - float(ROCK_NOTES[i] - ROCK_NOTES[i - 1])) <= 0.2, "rock step %d climbs %d semitones (%.2f)" % [i, ROCK_NOTES[i] - ROCK_NOTES[i - 1], stp])
		prev = m
	for i in am.ROCK_TICK_FILES.size():
		var mt: float = _strongest_midi(_read_wav(am.ROCK_DIR + am.ROCK_TICK_FILES[i] + ".wav"))
		_check(absf(mt - ROCK_TICK_NOTES[i]) <= 0.2 and G_PENTA.has(roundi(mt) % 12), "%s body on a key note (%.2f)" % [am.ROCK_TICK_FILES[i], mt])
	# played levels: tick very quiet, crunch and last hit under the break
	var brk: float = _phone_level(_read_wav(am.ARCADE_DIR + "rock_break_1.wav")) + float(am.EXPLOSION_SFX[&"rock"][1])
	var tick: float = _phone_level(_read_wav(am.ROCK_DIR + "rock_tick_1.wav")) + am.ROCK_TICK_DB
	var crunch: float = _phone_level(_read_wav(am.ROCK_DIR + "rock_crunch_1.wav")) + am.ROCK_CRUNCH_DB
	var step0: float = _phone_level(_read_wav(am.ROCK_DIR + "rock_step_0.wav")) + am.ROCK_STEP_DB
	_check(tick <= brk - 10.0, "tick %.1f dB is at least 10 dB under the break %.1f dB" % [tick, brk])
	_check(crunch < brk and crunch > tick + 6.0, "crunch %.1f dB between tick and break" % crunch)
	_check(step0 <= brk + 1.0 and step0 >= brk - 6.0, "last-hit note %.1f dB sits with the break %.1f dB" % [step0, brk])
	# limits with a driven clock
	am.reset_voices_for_test()
	var t0: int = am.rock_ticks_played
	var now: int = 7000000
	for i in 20:
		am.play_rock_tick(now + i * 15)
	var nt: int = am.rock_ticks_played - t0
	_check(nt >= 5 and nt <= 285 / am.ROCK_TICK_ALL_GAP_MS + 1, "20 ticks in 0.3 s from many rocks: %d start (shared gap %d ms)" % [nt, am.ROCK_TICK_ALL_GAP_MS])
	var c0: int = am.rock_crunches_played
	am.play_rock_crunch(now)
	am.play_rock_crunch(now + 10)
	am.play_rock_crunch(now + am.ROCK_CRUNCH_GAP_MS)
	_check(am.rock_crunches_played - c0 == 2, "crunch cooldown %d ms" % am.ROCK_CRUNCH_GAP_MS)
	# a tick never steals: fill the impact pool with breaks, then tick
	am.reset_voices_for_test()
	var boom: AudioStream = load(am.ARCADE_DIR + "rock_break_1.wav")
	for i in am.POOL_SIZES[am.POOL_IMPACT]:
		am.play_on(boom, -8.0, 1.0, am.POOL_IMPACT, am.PRIO_NORMAL, now)
	var dropped: int = am.voices_dropped
	am.play_rock_tick(now + 100)
	_check(am.voices_dropped == dropped + 1 and not am.voice_holding(am.rock_stream(am.ROCK_TICK_FILES[am._rock_tick_i]), now + 101), "a tick is dropped rather than cut a rock break")
	am.reset_voices_for_test()


## Boss sounds (27/11, boss feel pass, scripts/tools/make_boss_audio.py; docs/audio_preview/boss/README.md).
const BOSS_HIT_NOTES: Array[int] = [83, 86, 88]    ## B5 D6 E6
const BOSS_PART_NOTES: Array[int] = [86, 88, 91]   ## D6 E6 G6
## Played level classes (phone band + volume), README: stings -10, step -12, bar fill -14, loot -11.
const BOSS_LEVELS: Dictionary = {&"boss_warning": -10.0, &"boss_step": -12.0, &"boss_roar": -10.0, &"boss_roar_short": -10.0,
	&"boss_name": -10.0, &"boss_bar_fill": -14.0, &"boss_phase_enraged": -10.0, &"boss_loot": -11.0}


func _boss_checks() -> void:
	var am = AudioManager
	for n in am.boss_event_names():
		var st: AudioStream = am.named_stream(n)
		_check(st != null and st.get_length() > 0.05 and st.get_length() < 3.0, "boss sound %s loads" % n)
		if st != null and BOSS_LEVELS.has(n):
			var lv: float = _phone_level(_read_wav(String(am.BOSS_SFX[n]["file"]))) + float(am.BOSS_SFX[n]["db"])
			_check(absf(lv - float(BOSS_LEVELS[n])) <= 3.0, "%s plays at %.1f dB (class %.0f)" % [n, lv, BOSS_LEVELS[n]])
	for i in am.BOSS_HIT_FILES.size():
		var path: String = am.BOSS_SFX_DIR + am.BOSS_HIT_FILES[i] + ".wav"
		_check(am.boss_stream(path) != null, "%s loads" % am.BOSS_HIT_FILES[i])
		var m: float = _strongest_midi(_read_wav(path))
		_check(absf(m - BOSS_HIT_NOTES[i]) <= 0.2, "%s on midi %d (%.2f)" % [am.BOSS_HIT_FILES[i], BOSS_HIT_NOTES[i], m])
		var lv: float = _phone_level(_read_wav(path)) + am.BOSS_HIT_DB[i]
		_check(absf(lv + 24.0) <= 3.0, "%s plays at %.1f dB (about -24, far under hits)" % [am.BOSS_HIT_FILES[i], lv])
	for i in am.BOSS_PART_FILES.size():
		var path: String = am.BOSS_SFX_DIR + am.BOSS_PART_FILES[i] + ".wav"
		var m: float = _strongest_midi(_read_wav(path))
		_check(absf(m - BOSS_PART_NOTES[i]) <= 0.2, "%s on midi %d (%.2f)" % [am.BOSS_PART_FILES[i], BOSS_PART_NOTES[i], m])
		var lv: float = _phone_level(_read_wav(path)) + am.BOSS_PART_DB[i]
		_check(absf(lv + 20.0) <= 3.0, "%s plays at %.1f dB (about -20)" % [am.BOSS_PART_FILES[i], lv])
	var bpath: String = am.BOSS_SFX_DIR + "boss_block.wav"
	var bm: float = _strongest_midi(_read_wav(bpath))
	_check(absf(bm - 69.0) <= 0.2, "boss_block on A4 (%.2f)" % bm)
	_check(absf(_phone_level(_read_wav(bpath)) + am.BOSS_BLOCK_DB + 22.0) <= 3.0, "boss_block plays about -22 dB")
	# limits with a driven clock
	am.reset_voices_for_test()
	var now: int = 9000000
	var h0: int = am.boss_hits_played
	for i in 30:
		am.play_boss_hit(now + i * 10)
	_check(am.boss_hits_played - h0 == 5, "core hit ticks: 5 of 30 calls in 0.3 s (gap %d ms)" % am.BOSS_HIT_GAP_MS)
	# a tick never steals a voice
	am.reset_voices_for_test()
	var boom: AudioStream = load(am.ARCADE_DIR + "explosion_medium_1.wav")
	for i in am.POOL_SIZES[am.POOL_IMPACT]:
		am.play_on(boom, -8.0, 1.0, am.POOL_IMPACT, am.PRIO_NORMAL, now)
	var dropped: int = am.voices_dropped
	am.play_boss_part_hit(now + 100)
	_check(am.voices_dropped == dropped + 1, "a part ping is dropped rather than cut an explosion")
	am.reset_voices_for_test()
	# music: boss_a / boss_b share the 16-bar grid with 0.25 s pre-roll and 0.45 s tail, intro is 2 bars
	var a: AudioStream = am.boss_stream(am._PATH_BOSS_A)
	var b: AudioStream = am.boss_stream(am._PATH_BOSS_B)
	var intro: AudioStream = am.boss_stream(am._PATH_BOSS_INTRO)
	var bar: float = am.MUSIC_BAR_SEC
	_check(a != null and absf(a.get_length() - (0.70 + 16.0 * bar)) < 0.03, "boss_a is 16 bars plus pre-roll and tail (%.3f s)" % (a.get_length() if a != null else 0.0))
	_check(b != null and absf(b.get_length() - a.get_length()) < 0.01, "boss_b is as long as boss_a")
	_check(intro != null and absf(intro.get_length() - 2.0 * bar) < 0.01, "boss_intro is 2 bars (%.3f s)" % (intro.get_length() if intro != null else 0.0))
	_check(am.boss_stream(am._PATH_BOSS_DEFEATED) != null, "boss_defeated jingle loads")
	_check(absf(am.boss_next_bar_swap(1.0) - (0.25 + bar - 0.15)) < 0.001, "phase 2 swap waits for the next bar line")
