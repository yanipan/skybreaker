extends Object
class_name Levels
## Static level data table — 24 levels of Skybreaker.
## Each level entry drives the spawner, the background, and the win condition.
##
## Fields per level:
##   name             Display title shown on the level banner
##   theme_color      Background tint (multiplied with the starfield)
##   bg_texture_path  Optional path to a background image; "" = pure starfield
##   enemy_pool       Array of Enemy.Type values that may spawn this level
##   wave_size_min    Lower bound for the random wave size
##   wave_size_max    Upper bound for the random wave size
##   spawn_interval   Seconds between waves (lower = harder)
##   duration         Seconds the level lasts before "level complete"
##   has_boss         Boss stage: the boss spawns ~35% in; the stage cannot
##                    end while a boss lives
##   boss_type        Boss.Type index of the main boss
##   escort_boss      Optional {type, name, hp_scale}: a first boss that
##                    guards the stage; the main boss enters after it dies
##   ends_on_boss     true = the stage ends right after the last boss dies,
##                    whatever the timer says (used by the finale)
##   mini_boss        Optional on non-boss sectors {type, at, hp_scale, name}:
##                    an already-beaten boss returns `at` (0-1) into the sector,
##                    smaller (Boss.mini); the sector cannot end while it lives
##
## Difficulty curve: enemy pool grows, wave sizes grow, spawn cadence tightens.
## Levels 1-4 introduce types one at a time. 5-8 mix 2-3 types. 9-12 mix 4.
## 13-16 mix all 5 + tighter cadence. 17-19 are the gauntlet runs. 20-24
## Enemy ids: 0 GRUNT 1 DODGER 2 TANK 3 STRAFER 4 BOMBER 5 SWARMER 6 LANCER
## 7 BROODER 8 REAPER 9 SHADE 10 ARTILLERY 11 MINELAYER 12 SPLITTER 13 PULSAR
## (14 SHARD is spawned by a dying SPLITTER, never pooled) 15 HUNTER 16 BEAMER
## 17 JINKER (11/11, from sector 10: side-jinks out of incoming shots).
## First seen: HUNTER 13, PULSAR 14, MINELAYER 17, BEAMER 18, SPLITTER 19,
## SHADE 20, ARTILLERY 21.
## (9/11 expansion) add SHADE and ARTILLERY and keep climbing past the old
## sector-20 ceiling (Enemy.gd extends the ladder, LATE_SECTOR_MUL at 23-24).

## METEOR SHOWERS (11/11): sector -> start points (0-1 of the sector). A
## "METEOR SHOWER" warning, then SHOWER_SECS of fast angled rocks; waves
## pause meanwhile. Never on boss sectors; kept clear of the mini-boss at 0.5.
const METEOR_SHOWERS: Dictionary = {
	3: [0.40], 7: [0.25, 0.70], 9: [0.30], 11: [0.30], 13: [0.30],
	15: [0.30], 18: [0.25, 0.70], 20: [0.30], 21: [0.25], 23: [0.25],
}
const SHOWER_SECS: float = 9.0
## MEGA ASTEROIDS (11/11): sector -> start point. One huge slow rock that
## blocks shots both ways and always drops a weapon upgrade.
const MEGA_ASTEROIDS: Dictionary = {
	5: 0.60, 7: 0.45, 9: 0.65, 13: 0.65, 18: 0.50, 20: 0.65, 23: 0.75,
}


static func meteor_showers(level: int) -> Array:
	return METEOR_SHOWERS.get(level, [])


static func mega_asteroid_at(level: int) -> float:
	return float(MEGA_ASTEROIDS.get(level, -1.0))


const ENTRIES: Array = [
	# --- ACT 1: Earth Defense (Levels 1-5) ---
	{
		"name": "Sector 1: First Contact",
		"theme_color": Color(0.85, 0.90, 1.10),
		"bg_texture_path": "",
		"enemy_pool": [0],  # GRUNT
		"wave_size_min": 1, "wave_size_max": 3,
		"spawn_interval": 4.5, "duration": 60.0, "has_boss": false,
	},
	{
		"name": "Sector 2: Hornet's Nest",
		"theme_color": Color(1.10, 0.85, 1.00),
		"bg_texture_path": "",
		"enemy_pool": [0, 1],  # GRUNT + DODGER
		"wave_size_min": 2, "wave_size_max": 4,
		"spawn_interval": 4.0, "duration": 65.0, "has_boss": false,
	},
	{
		"name": "Sector 3: Crosswinds",
		"theme_color": Color(0.85, 1.10, 1.00),
		"bg_texture_path": "",
		"enemy_pool": [0, 3],  # GRUNT + STRAFER
		"wave_size_min": 2, "wave_size_max": 4,
		"spawn_interval": 3.8, "duration": 70.0, "has_boss": false,
	},
	{
		"name": "Sector 4: Carpet Run",
		"theme_color": Color(1.10, 1.00, 0.80),
		"bg_texture_path": "",
		"enemy_pool": [0, 4],  # GRUNT + BOMBER
		"wave_size_min": 3, "wave_size_max": 5,
		"spawn_interval": 3.6, "duration": 70.0, "has_boss": true, "boss_type": 0,
	},
	{
		"name": "Sector 5: The Gauntlet",
		"theme_color": Color(1.10, 0.85, 0.85),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 3, 4],
		"wave_size_min": 3, "wave_size_max": 4,
		"spawn_interval": 3.6, "duration": 75.0, "has_boss": false,
	},
	# --- ACT 2: Outer Colonies (Levels 6-10) ---
	{
		"name": "Sector 6: Pirate Skies",
		"theme_color": Color(1.05, 0.80, 0.95),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 4],
		# Playtest 7/11: 3-6 every 3.2 s with full bomber fans was a wall of
		# fire right after the Act 1 boss. Thinned, and volleys stay light
		# through Sector 7 (Enemy.LIGHT_VOLLEY_UNTIL).
		"wave_size_min": 3, "wave_size_max": 5,
		"spawn_interval": 3.6, "duration": 80.0, "has_boss": false, "mini_boss": {"type": 0, "at": 0.5, "hp_scale": 0.60},
	},
	{
		"name": "Sector 7: Asteroid Drift",
		"theme_color": Color(0.95, 0.85, 0.70),
		"bg_texture_path": "",
		"enemy_pool": [0, 3, 4],
		"wave_size_min": 3, "wave_size_max": 5,
		"spawn_interval": 3.4, "duration": 80.0, "has_boss": false,
	},
	{
		"name": "Sector 8: Bulwark Patrol",
		"theme_color": Color(1.10, 0.70, 0.70),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2],  # first TANK
		"wave_size_min": 3, "wave_size_max": 5,
		"spawn_interval": 3.2, "duration": 85.0, "has_boss": true, "boss_type": 1,
	},
	{
		"name": "Sector 9: Ion Storm",
		"theme_color": Color(0.70, 0.85, 1.20),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 6],   # First LANCER appearance — telegraphed sniper
		"wave_size_min": 4, "wave_size_max": 6,
		"spawn_interval": 2.9, "duration": 85.0, "has_boss": false,
	},
	{
		"name": "Sector 10: Colony Fall",
		"theme_color": Color(1.20, 0.80, 0.60),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 6, 17],   # First JINKER — dodges your shots
		"wave_size_min": 4, "wave_size_max": 7,
		"spawn_interval": 2.8, "duration": 90.0, "has_boss": false, "mini_boss": {"type": 1, "at": 0.5, "hp_scale": 0.55},
	},
	# --- ACT 3: Insectoid Swarm (Levels 11-15) ---
	{
		"name": "Sector 11: First Swarm",
		"theme_color": Color(0.75, 1.20, 0.75),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 3, 5, 17],   # First SWARMER appearance — drone carrier
		"wave_size_min": 4, "wave_size_max": 6,
		"spawn_interval": 2.9, "duration": 90.0, "has_boss": false,
	},
	{
		"name": "Sector 12: Hive Mind",
		"theme_color": Color(0.85, 1.10, 0.65),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 5, 6, 17],
		"wave_size_min": 4, "wave_size_max": 6,
		"spawn_interval": 2.9, "duration": 95.0, "has_boss": true, "boss_type": 2,
	},
	{
		"name": "Sector 13: Spore Field",
		"theme_color": Color(0.95, 1.10, 0.70),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 4, 5, 15, 17],
		"wave_size_min": 4, "wave_size_max": 6,
		"spawn_interval": 2.8, "duration": 95.0, "has_boss": false,
	},
	{
		"name": "Sector 14: Brood Mother",
		"theme_color": Color(1.05, 0.95, 0.55),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 5, 7, 13, 15, 17],   # First BROODER — death-spawn swarm; first PULSAR — ring volleys
		"wave_size_min": 4, "wave_size_max": 7,
		"spawn_interval": 2.8, "duration": 100.0, "has_boss": false, "mini_boss": {"type": 2, "at": 0.5, "hp_scale": 0.55},
	},
	{
		"name": "Sector 15: The Spire",
		"theme_color": Color(0.70, 1.30, 0.85),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 5, 6, 7, 13, 15, 17],
		"wave_size_min": 5, "wave_size_max": 7,
		"spawn_interval": 2.7, "duration": 100.0, "has_boss": false,
	},
	# --- ACT 4: Crystal Dominion (Levels 16-19) ---
	{
		"name": "Sector 16: Crystal Frontier",
		"theme_color": Color(0.75, 0.90, 1.30),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 5, 6, 7, 13, 15, 17],
		"wave_size_min": 5, "wave_size_max": 7,
		"spawn_interval": 2.6, "duration": 105.0, "has_boss": true, "boss_type": 3,
	},
	{
		"name": "Sector 17: Prism Storm",
		"theme_color": Color(0.85, 0.75, 1.30),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 13, 15, 17],   # First REAPER — kamikaze rams; first MINELAYER — fused mines
		"wave_size_min": 5, "wave_size_max": 8,
		"spawn_interval": 2.5, "duration": 105.0, "has_boss": false, "mini_boss": {"type": 3, "at": 0.5, "hp_scale": 0.50},
	},
	{
		"name": "Sector 18: Shardfall",
		"theme_color": Color(0.95, 0.70, 1.20),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 13, 15, 16, 17],
		"wave_size_min": 5, "wave_size_max": 8,
		"spawn_interval": 2.4, "duration": 110.0, "has_boss": false,
	},
	{
		"name": "Sector 19: Heart of Glass",
		"theme_color": Color(1.20, 0.85, 1.20),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 13, 15, 16, 17],   # First SPLITTER — cracks into two shards
		"wave_size_min": 5, "wave_size_max": 8,
		"spawn_interval": 2.3, "duration": 110.0, "has_boss": true, "boss_type": 4,
	},
	# --- ACT 5: The Heart (Levels 20-22) ---
	# 9/11 expansion: the Skybreaker's own body. SHADE (9) appears first, then
	# ARTILLERY (10). The Null Archon guards the way out at 22.
	{
		"name": "Sector 20: Heart Chamber",
		"theme_color": Color(0.70, 1.10, 1.20),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 5, 6, 9, 11, 13, 16, 17],   # First SHADE — phases in and out
		"wave_size_min": 5, "wave_size_max": 8,
		"spawn_interval": 2.3, "duration": 110.0, "has_boss": false,
	},
	{
		"name": "Sector 21: Pulse Conduit",
		"theme_color": Color(0.75, 1.00, 1.25),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 3, 4, 5, 6, 8, 9, 10, 12, 13, 15, 17],   # First ARTILLERY — mortar bursts
		"wave_size_min": 5, "wave_size_max": 8,
		"spawn_interval": 2.2, "duration": 115.0, "has_boss": false, "mini_boss": {"type": 4, "at": 0.5, "hp_scale": 0.50},
	},
	{
		"name": "Sector 22: The Null Gate",
		"theme_color": Color(0.60, 0.95, 1.30),
		"bg_texture_path": "",
		"enemy_pool": [1, 2, 3, 5, 6, 7, 9, 10, 11, 12, 15, 16, 17],
		"wave_size_min": 5, "wave_size_max": 8,
		"spawn_interval": 2.2, "duration": 115.0, "has_boss": true, "boss_type": 6,
	},
	# --- ACT 6: The Null Reach (Levels 23-24) ---
	{
		"name": "Sector 23: Null Reach",
		"theme_color": Color(1.25, 0.60, 0.65),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 16, 17],
		"wave_size_min": 6, "wave_size_max": 9,
		"spawn_interval": 2.1, "duration": 120.0, "has_boss": false, "mini_boss": {"type": 6, "at": 0.5, "hp_scale": 0.45},
	},
	{
		"name": "Sector 24: The Skybreaker",
		"theme_color": Color(1.30, 0.55, 0.55),
		"bg_texture_path": "",
		"enemy_pool": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 16, 17],
		"wave_size_min": 6, "wave_size_max": 9,
		"spawn_interval": 2.1, "duration": 120.0, "has_boss": true, "boss_type": 5,
		# The finale is a boss PAIR: the Herald (a splinter of the Skybreaker
		# at 75% HP) comes first, THE SKYBREAKER itself enters a few seconds
		# after it falls, and the sector ends the moment the Skybreaker dies.
		"escort_boss": {"type": 7, "name": "", "hp_scale": 0.75},
		"ends_on_boss": true,
	},
]


## --- 1.0.1 pacing (22/11, playtest: "too crazy on screen", "enemies too weak") ---
## Target enemies per sector (index = sector - 1). Sectors 1-5 unchanged; from
## 6 on the count climbs slowly to ~190 (was 428 at 23-24). The ENTRIES table
## stays as written; get_level() returns a copy with fewer, bigger waves spread
## out to hit the target, and every enemy gets `pace` x more hull and money
## (Enemy._apply_sector_scaling) so HP and money per sector are unchanged, plus
## `tough` on hull only. Docs: docs/TUNING_CHANGELOG.md 22/11.
const PACE_TARGET: Array[int] = [
	26, 48, 55, 77, 72, 85, 90, 95, 100, 105, 110, 115,
	120, 125, 130, 140, 145, 150, 155, 160, 165, 170, 180, 190,
]
## Late sectors weight these types double (playtest: the kamikaze REAPER and the
## cloaking SHADE were the fun, deadly ones). From sector LATE_FAVOURITES_FROM.
const LATE_FAVOURITES: Array[int] = [8, 9]
const LATE_FAVOURITES_FROM: int = 18


static func _raw(n: int) -> Dictionary:
	return ENTRIES[clamp(n - 1, 0, ENTRIES.size() - 1)]


static func _raw_count(d: Dictionary) -> float:
	var avg: float = (float(d.wave_size_min) + float(d.wave_size_max)) * 0.5
	return float(d.duration) / float(d.spawn_interval) * avg


## How many times fewer enemies sector n spawns than its table entry (>= 1).
static func pace_for(n: int) -> float:
	var d: Dictionary = _raw(n)
	var target: float = float(PACE_TARGET[clamp(n - 1, 0, PACE_TARGET.size() - 1)])
	var k: float = _raw_count(d) / target
	return 1.0 if k < 1.03 else k   # within 3% of the target = untouched


## Extra enemy hull on top of pace: 1.0 to sector 4, 1.35 at 12, 1.6 at 24.
static func tough_for(n: int) -> float:
	if n <= 4:
		return 1.0
	if n <= 12:
		return lerpf(1.0, 1.35, float(n - 4) / 8.0)
	return lerpf(1.35, 1.6, float(mini(n, 24) - 12) / 12.0)


static func get_level(n: int) -> Dictionary:
	var base: Dictionary = _raw(n)
	var k: float = pace_for(n)
	if k <= 1.0 and n < LATE_FAVOURITES_FROM:
		return base
	var d: Dictionary = base.duplicate(true)
	if k > 1.0:
		# Half of the cut through smaller waves, the rest through spacing.
		var shrink: float = sqrt(k)
		d.wave_size_min = maxi(1, int(round(float(base.wave_size_min) / shrink)))
		d.wave_size_max = maxi(d.wave_size_min, int(round(float(base.wave_size_max) / shrink)))
		var avg: float = (float(d.wave_size_min) + float(d.wave_size_max)) * 0.5
		var target: float = float(PACE_TARGET[clamp(n - 1, 0, PACE_TARGET.size() - 1)])
		d.spawn_interval = float(base.duration) / (target / avg)
	if n >= LATE_FAVOURITES_FROM:
		var pool: Array = d.enemy_pool.duplicate()
		for t in LATE_FAVOURITES:
			if pool.has(t):
				pool.append(t)
		d.enemy_pool = pool
	return d


static func count() -> int:
	return ENTRIES.size()
