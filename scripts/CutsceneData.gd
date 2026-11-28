extends Node
## Static data table for the story cutscenes.
##
## This is a plain Node (not an autoload) used as a const container, the
## table is accessed directly via `CutsceneData.INTRO`, `CutsceneData.ACT_1`,
## etc. from Cutscene.gd and Main.gd. No instance state, no _ready logic.
##
## Trigger convention:
##   * INTRO plays ONCE on first-ever entry to sector 1, gated by
##     GameState.intro_seen. Triggered in Main._ready.
##   * ACT_1..ACT_5 play immediately after the player completes sectors
##     5, 10, 15, 19, 21, intercepted inside Main._check_level_complete
##     before the warp transition starts.
##   * ENDING plays after the player completes sector 24, the final
##     sector. After ending, the run state is wiped and the player is
##     bounced back to StartScreen.
##
## Caption copy is the locked script of docs/story/STORY_RACE2.md section 7
## ("The Sky Race", 28/11/2026): 23 beats, 4, 3, 3, 3, 3, 4, 3. Edit here to
## change dialog; the playback code reads these lists with no string
## literals of its own. scripts/tools/narration_tts.mjs (voices) and
## scripts/tools/i18n_build.py (caption keys) read the _beat() lines with a
## regex, so keep each call on one line in the form
## _beat("image_file", "caption", seconds, "SPEAKER").

class_name CutsceneData

## One beat of a cutscene. `image_file` is the filename (no `.png`
## extension) inside `res://assets/cutscenes/`. If a matching `.ogv`
## exists at the same path, Cutscene.gd plays the video instead; it
## falls back to the still. `caption` is the line shown on the caption
## panel. `duration` is how long the beat stays on screen before
## auto-advancing (the player can tap early to skip). `speaker` is who says
## the line (one of SPEAKERS); Cutscene.gd shows it as a name tag and the
## narration tool picks that character's voice.
class Beat:
	var image_file: String
	var caption: String
	var duration: float
	var speaker: String
	func _init(img: String, cap: String, dur: float = 5.0, who: String = "") -> void:
		image_file = img
		caption = cap
		duration = dur
		speaker = who


static func _beat(img: String, cap: String, dur: float = 5.0, who: String = "") -> Dictionary:
	return {"image_file": img, "caption": cap, "duration": dur, "speaker": who}


## Everyone who speaks a line. Also the English keys of the name tags
## (Cutscene.gd shows tr(speaker)).
const SPEAKERS: Array[String] = ["KAI", "ORBI", "PEPPER", "ZIBBO", "VEX", "NULL ARCHON", "SKYBREAKER"]


## Intro: the race begins, plays before sector 1 on first launch.
const INTRO_KEY: StringName = &"intro"
## Plays after player completes sector 5 (the sector transition that
## would have taken them from 5 → 6 instead plays this cutscene first).
const ACT_1_KEY: StringName = &"act1"
const ACT_2_KEY: StringName = &"act2"
const ACT_3_KEY: StringName = &"act3"
const ACT_4_KEY: StringName = &"act4"
## Plays after sector 21: Kai and Vex flattened at the door, the Archon's offer.
const ACT_5_KEY: StringName = &"act5"
## Plays after player completes sector 24, the final sector.
const ENDING_KEY: StringName = &"ending"

## Map of "which sector completion triggers which cutscene key", read
## by Main._check_level_complete.
const TRIGGERS: Dictionary = {
	5: ACT_1_KEY,
	10: ACT_2_KEY,
	15: ACT_3_KEY,
	19: ACT_4_KEY,
	21: ACT_5_KEY,
	24: ENDING_KEY,
}


## Returns the beat list for a given cutscene key, or an empty array if
## unknown. Each beat is a Dictionary with image_file / caption / duration
## keys (see _beat helper above). Arrays are constructed per-call to keep
## the data co-located with the doc comments, cost is negligible, these
## play at most once per sector transition.
static func beats_for(key: StringName) -> Array:
	match key:
		INTRO_KEY:
			return [
				_beat("cutscene_00_intro_01_sky_cracks", "Look, Orbi, the sky is cracking!\nThe big race begins.", 6.5, "KAI"),
				_beat("cutscene_00_intro_02_orbi_legend", "Race to the giant Skybreaker!\nThe winner's picture shines over every home.", 7.5, "ORBI"),
				_beat("cutscene_00_intro_03_vex_on_screen", "Captain Vex here, already first!\nIf I win, my hat shines over your home!", 8.0, "VEX"),
				_beat("cutscene_00_intro_04_kai_launch", "Vex cheated!\nHis hat will not shine over my home!", 8.0, "KAI"),
			]
		ACT_1_KEY:
			return [
				_beat("cutscene_01_act1_01_vex_practice_ship", "My Hornet Queen!\nFine, that was only my practice ship.", 6.5, "VEX"),
				_beat("cutscene_01_act1_02_hat_in_sky", "Vex's hat is in our sky, Kai!\nYou shoot ahead, I shoot behind.", 8.0, "PEPPER"),
				_beat("cutscene_01_act1_03_pepper_follows", "Thanks, Pepper, but I am faster alone.\nWatch me pass his Iron Tortoise.", 8.0, "KAI"),
			]
		ACT_2_KEY:
			return [
				_beat("cutscene_02_act2_01_vex_in_window", "Friend, Vex came through the wormhole first.\nRight into my window!", 7.0, "ZIBBO"),
				_beat("cutscene_02_act2_02_zibbo_toaster", "My toaster shows an old race.\nTwo ships reached the giant's door together.", 8.0, "ZIBBO"),
				_beat("cutscene_02_act2_03_blue_wins", "Blue is my color, so blue won!\nNext, the bug hive!", 8.0, "KAI"),
			]
		ACT_3_KEY:
			return [
				_beat("cutscene_03_act3_01_vex_honey", "First in the Hive Mother's honey!\nI got stuck on purpose.", 7.0, "VEX"),
				_beat("cutscene_03_act3_02_pepper_tow", "Stuck in the honey, Kai?\nI will pull you out, fast pilot.", 8.0, "PEPPER"),
				_beat("cutscene_03_act3_03_crystal_sky", "Fine, you can stay, and do not smile.\nNext, the Crystal Prism!", 7.5, "KAI"),
			]
		ACT_4_KEY:
			return [
				_beat("cutscene_04_act4_01_giant_found", "Kai, that is not a moon.\nIt is the Skybreaker, still asleep!", 7.5, "ORBI"),
				_beat("cutscene_04_act4_02_vex_snore", "First!\nWake up, big one, the winner is here!", 6.0, "VEX"),
				_beat("cutscene_04_act4_03_kai_goes_alone", "Vex's hat needs one more star!\nStay safe, I am faster alone.", 7.5, "KAI"),
			]
		ACT_5_KEY:
			return [
				_beat("cutscene_05_act5_01_both_flat", "Welcome to first place, Kai.\nNow the giant sleeps even deeper!", 7.0, "VEX"),
				_beat("cutscene_05_act5_02_archon_offer", "Blue pilot, fly home alone.\nOnly your stars will shine, never his.", 8.0, "NULL ARCHON"),
				_beat("cutscene_05_act5_03_kai_refuses", "Keep your stars.\nVex, fly in with me, and Pepper, tow him!", 7.5, "KAI"),
				_beat("cutscene_05_act5_04_locks_fight", "Fine, together.\nBut I shoot the first gold lock!", 6.0, "VEX"),
			]
		ENDING_KEY:
			return [
				_beat("cutscene_06_ending_01_locks_open", "You opened every lock, pilots!\nNow, break the sky!", 6.0, "SKYBREAKER"),
				_beat("cutscene_06_ending_02_sky_opens", "Friend, a whole new sky!\nAnd still nobody fixed my window.", 7.0, "ZIBBO"),
				_beat("cutscene_06_ending_03_next_race", "Fine, we were both first.\nBut next race, I am first!", 8.0, "VEX"),
			]
		_:
			return []


## Every cutscene key in play order (tests and tools walk the whole story).
const ALL_KEYS: Array[StringName] = [INTRO_KEY, ACT_1_KEY, ACT_2_KEY, ACT_3_KEY, ACT_4_KEY, ACT_5_KEY, ENDING_KEY]
