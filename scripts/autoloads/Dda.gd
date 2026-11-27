extends Node
## Adaptive difficulty (20/11): a small, invisible nudge between waves.
##
## Watches how the run is going in windows of a few waves and moves one level
## at a time between -3 (easier) and +5 (harder). The player is never told.
##
## Deliberately mild. At the extremes enemies hit 12% softer or harder, fire
## 9% slower or faster, and drop repairs 60% more or less often. Nothing that
## feeds the score changes: the same waves spawn (they are seeded), enemies
## have the same hull and are worth the same points.
##
## Off, meaning level 0 is used, in co-op (the server owns the fight), on the
## room server, and in friend challenges, where both players must face exactly
## the same game.
##
## Not saved: a run continued after the app restarts begins again at level 0.

const LEVEL_MIN: int = -3
## 22/11: +5 (was +3). A strong player sat at +3 from sector 3 to the end.
const LEVEL_MAX: int = 5
## How many waves make one judgement. A wave comes every 3.5 to 4.5 s, so a
## window is roughly 20 s: slow enough that the game never feels twitchy.
const WAVES_PER_WINDOW: int = 5
## Per level: enemy shot damage, time between enemy shots, repair drop chance.
const DAMAGE_STEP: float = 0.04
const FIRE_INTERVAL_STEP: float = 0.03
const HEALTH_DROP_STEP: float = 0.2
## A window counts as "struggling" when the hull lost at least this share of
## its maximum, or took damage and ended at or below STRUGGLE_HULL_LEFT.
const STRUGGLE_HULL_LOSS: float = 0.4
const STRUGGLE_HULL_LEFT: float = 0.25
## A window counts as "clean" with no hull damage and at least this much hull.
const CLEAN_HULL_LEFT: float = 0.7
## Easier comes at once (one struggling window or one death); harder needs
## this many clean windows in a row. Frustration loses a player now, boredom
## loses one later.
const CLEAN_WINDOWS_TO_STEP_UP: int = 2

var level: int = 0
var _waves_in_window: int = 0
var _hull_lost_in_window: int = 0
## 22/11 audit: shields hid every hit, so a shielded player looked "clean" and
## climbed to the top in minutes. A window with more than one pip lost is not clean.
var _shield_lost_in_window: int = 0
const CLEAN_MAX_SHIELD_LOSS: int = 1
var _clean_streak: int = 0


func _ready() -> void:
	EventBus.player_died.connect(_on_player_died)


## False where the nudge must not act (see the header).
func enabled() -> bool:
	return Net.mode == Net.Mode.OFF and not OS.has_feature("dedicated_server") \
		and GameState.challenge_code == ""


func effective_level() -> int:
	return level if enabled() else 0


## Multiplier on enemy shot damage (0.88 .. 1.12).
func damage_mul() -> float:
	return 1.0 + DAMAGE_STEP * float(effective_level())


## Multiplier on the time between an enemy's shots (1.09 .. 0.91): above 1 it
## fires less often. Read once, when the enemy spawns.
func fire_interval_mul() -> float:
	return 1.0 - FIRE_INTERVAL_STEP * float(effective_level())


## Multiplier on an enemy's repair drop chance (1.6 .. 0.2). Read at spawn.
func health_drop_mul() -> float:
	var m: float = maxf(0.2, 1.0 - HEALTH_DROP_STEP * float(effective_level()))
	# 22/11 audit: never starve a hurt ship of repairs (below half hull = x1.0 at least).
	var p: Node = get_tree().get_first_node_in_group(&"player") if is_inside_tree() else null
	if p != null and "hp" in p and "max_hp" in p and float(p.hp) < float(p.max_hp) * 0.5:
		m = maxf(m, 1.0)
	return m


## A new run starts level, with a fresh window.
func reset_run() -> void:
	level = 0
	_clean_streak = 0
	_reset_window()


func _reset_window() -> void:
	_waves_in_window = 0
	_hull_lost_in_window = 0
	_shield_lost_in_window = 0


## Player.gd reports every shield pip a hit cost.
func note_shield_loss(pips: int) -> void:
	_shield_lost_in_window += maxi(0, pips)


## Player.gd reports every hit that got through to the hull.
func note_hull_damage(amount: int) -> void:
	_hull_lost_in_window += maxi(0, amount)


## -1 struggling, +1 clean, 0 neither. Pure, so the test can cover every case.
func judge(hull_lost: int, hp_left: int, max_hp: int) -> int:
	var cap: float = float(maxi(1, max_hp))
	var lost: float = float(hull_lost) / cap
	var left: float = float(hp_left) / cap
	if lost >= STRUGGLE_HULL_LOSS or (hull_lost > 0 and left <= STRUGGLE_HULL_LEFT):
		return -1
	if hull_lost == 0 and left >= CLEAN_HULL_LEFT:
		return 1
	return 0


## Applies one window's verdict to the level. Returns the new level.
func apply_verdict(verdict: int) -> int:
	var before: int = level
	if verdict < 0:
		level = maxi(LEVEL_MIN, level - 1)
		_clean_streak = 0
	elif verdict > 0:
		_clean_streak += 1
		if _clean_streak >= CLEAN_WINDOWS_TO_STEP_UP:
			level = mini(LEVEL_MAX, level + 1)
			_clean_streak = 0
	else:
		_clean_streak = 0
	if level != before and OS.is_debug_build():
		print("Dda: level ", before, " -> ", level)
	return level


## EnemySpawner calls this as each wave spawns. Every WAVES_PER_WINDOW waves
## the window closes and the level may move one step, so a change only ever
## arrives with a fresh wave, never in the middle of a fight.
func on_wave_spawned() -> void:
	if not enabled():
		return
	_waves_in_window += 1
	if _waves_in_window < WAVES_PER_WINDOW:
		return
	var hp: int = 0
	var max_hp: int = 1
	var player: Node = get_tree().get_first_node_in_group(&"player")
	if player != null and is_instance_valid(player) and "hp" in player and "max_hp" in player:
		hp = int(player.hp)
		max_hp = int(player.max_hp)
		var v: int = judge(_hull_lost_in_window, hp, max_hp)
		if v > 0 and _shield_lost_in_window > CLEAN_MAX_SHIELD_LOSS:
			v = 0
		apply_verdict(v)
	_reset_window()


## Losing a life is the clearest sign there is: one step easier, at once, and
## the next window starts fresh after the respawn.
func _on_player_died() -> void:
	if not enabled():
		return
	apply_verdict(-1)
	_reset_window()
