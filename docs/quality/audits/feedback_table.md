# Feedback table

Facts from the scripts named in the task, plus the grep hits those events call. Channels: visual, sound, haptic. "none" means that channel does not react. Haptic strengths (AudioManager.gd:530-543): tick 12 ms at 0.35, light 20 ms at 0.5, medium 45 ms at 0.75, heavy 95 ms at 1.0. A weaker buzz is dropped for 70 ms, or while the last one is still running (AudioManager.gd:498-525). Every BaseButton gets tick on pressed (AudioManager.gd:546-549). Juice.shake scales intensity by a random 0.8 to 1.25 and duration by 0.9 to 1.2, then by effects_scale (Juice.gd:138-141). Hit-stop is skipped in co-op and headless (Juice.gd:148-149).

| event | visual | sound | haptic | timing | file:line |
| --- | --- | --- | --- | --- | --- |
| Start screen button tap (NEW GAME, CONTINUE, CO-OP, EXIT, LEADERBOARD, SETTINGS) | Pressed stylebox, brighter fill | none | tick | while held | StartScreen.gd:369-388; AudioManager.gd:546-549 |
| Settings screen button tap (rows, BACK) | Same pressed style | none | tick. Vibration ON also calls medium after the flag flips | tick on press | StartScreen.gd:531-562; StartScreen.gd:620-625 |
| Leaderboard button tap | Same pressed style, then the overlay | none | tick | on press | OnlineUI.gd:84-85; OnlineUI.gd:130-151 |
| Co-op lobby button tap | Overlay from CoopLobbyUI buttons built with _make_button | none on the tap | tick | on press | StartScreen.gd:244-249; StartScreen.gd:369 |
| Shop button tap (BUY, LEAVE, close) | Shop button chrome | none on the tap itself | tick | on press | StarbaseShop.gd:553-565; StarbaseShop.gd:928 |
| Pause menu button tap (RESUME, MAIN MENU, QUIT) | Overlay buttons, default Button look | none | tick | on press | Main.gd:1452-1483 |
| Game over button tap (PLAY AGAIN, MAIN MENU) | Overlay buttons | none | tick | on press | Main.gd:1675-1683 |
| Settings toggle (side, joystick, stats, vibration) | Button label text swaps | none | tick on every toggle. Vibration ON also medium. Vibration OFF calls medium but haptics are already disabled, so it does not buzz | instant label | StartScreen.gd:620-676 |
| Language change | Scene reloads, labels rebuild. No flash or tween | none | tick | reload on pick | StartScreen.gd:606-608 |
| NEW GAME pressed | Menu layer slides up and tilts, then gameplay scene | none | tick | slide 0.55 s, TRANS_BACK | StartScreen.gd:413-494 |
| Ship starts firing | Phaser or missile: a shot appears. Beam: beam on, muzzle circles at the origin, impact spark while a target is under it | Phaser: play_player_shot, playershot1.mp3 at -6 dB, every shot. Missile: missilelaunch.mp3 at -4 dB, every shot. Beam: beamsound.mp3 at -4 dB once per hold | none | per shot at the weapon rate; beam sound once until release | Player.gd:1041-1048; Player.gd:1131-1136; Beam.gd:157-168 |
| Weapon switch on the wheel | Wedge flash and grow. Ship badge grows (radius 17 plus 7 times flash) | play_pickup weapon_change, arcade/weapon_change.wav at -9 dB, skipped if the last switch was under 220 ms | light | wheel flash decays at 4 per second (about 0.25 s). Badge decays at 2.5 per second (about 0.4 s) | MobileFireWheel.gd:102-113; MobileFireWheel.gd:152-159; Player.gd:60; Player.gd:1291-1313 |
| Torpedo fired | Torpedo node spawns. Detonation (impact or second tap) spawns Explosion plus tier secondary bursts, and shake | Fire: torpedofire.mp3, volume -4 plus tier, pitch 1 minus 0.06 times tier. Blast: torpedoexplosion.mp3, volume -2 plus 1.5 times tier; tier 2 and up also spaceship_exploding.mp3 quieter | medium on fire. heavy on blast | fire grace 0.25 s. Blast shake 14 plus 3.5 times tier, for 0.35 plus 0.07 times tier. Empty ammo or grace: no reaction | Player.gd:72; Player.gd:971-992; Torpedo.gd:140-179 |
| Player shot hits enemy (no kill) | Enemy sprite flashes toward white. Beam also draws an impact burst while it is on the target | none for bullet, missile, or beam. A torpedo blast still plays even if the enemy lives (see torpedo row) | none for bullet, missile, or beam | flash starts at 1 and falls at 8 per second (about 0.125 s). A hit during the 0.8 s i-frames does nothing | Enemy.gd:1136-1146; Enemy.gd:754-760; Player.gd:27; Player.gd:241-243; Beam.gd:92-100; Beam.gd:163-168 |
| Enemy killed, small (burst radius under 52, so enemy_size under 80) | EnemyExplosion (flash, fire, sparks), ScorePopup of the reward, screen shake | play_explosion auto: arcade/explosion_small_1..4.wav at -8 dB, max 3 starts per 70 ms | none, unless the kill is also a combo milestone | explosion life 0.7 times jitter 0.85 to 1.3. Popup life 0.9, rise 60 px. Shake strength clamp(size/15, 2.5, 10) for 0.2 s, then Juice.shake jitter | Enemy.gd:1147-1195; EnemyExplosion.gd:17; EnemyExplosion.gd:57-59; AudioManager.gd:109-121; AudioManager.gd:308-346; Juice.gd:118-119; ScorePopup.gd:7-8 |
| Enemy killed, medium (radius 52 up to but not 75, size about 80 to 115) | Same explosion, popup, and shake, scaled up with size | arcade/explosion_medium_1..3.wav at -6 dB | none from the kill itself. If size is at least 108, medium from hit-stop | Same life as small. Hit-stop only when size is at least 108: time_scale 0.08, timer 0.045 s | Juice.gd:30-34; Juice.gd:132-134; AudioManager.gd:117-121 |
| Enemy killed, large (radius 75 or more, size about 115 or more) | Bigger EnemyExplosion, popup, shake up to 10 | arcade/explosion_large_1..3.wav at -4 dB | medium (from the heavy hit-stop path) | Hit-stop 0.045 s at time_scale 0.08. Wall-clock length of that timer was not verified | Juice.gd:132-134; Juice.gd:148-156; AudioManager.gd:109-113 |
| Combo step | Milestone only (3, 5, 8, 12, 16, 20, then every 10): floating "xN WORD", extra shake. Other steps: none of their own | Milestone: play_combo. Tier 0 to 2 is arcade/combo_up.wav at -5 dB, pitched 0, 5, or 7 semitones. Tier 3 (20 or more) is combo_max.wav at -3 dB. Other steps: none | Milestone tier 0 or 1: light. Tier 2 or 3: medium. Other steps: none | Window 1700 ms or the combo resets to 1. Popup font 30 plus 5 times tier, life 1.25 s. Extra shake 4 plus 2.5 times tier for 0.22 s | Juice.gd:15-28; Juice.gd:93-134; AudioManager.gd:132-134; AudioManager.gd:296-304 |
| Coin pickup | SparkleBurst and "+N" popup. Value 30 or more uses a larger popup. Jackpot also shows "JACKPOT! +$N" | play_pickup coin: arcade/coin_step_0..8.wav at -6 dB, next note if another coin was within 650 ms. Value 30 or more: coin_big.wav at -4 dB. Jackpot uses extra_life.wav instead of the coin | light always. Medium as well when the popup size is 28 or more (value 30 or more, and jackpot). The later light is then dropped | sparkle life about 0.36 s. Popup life 0.8 s, or 1.1 s when big. Jackpot words life 1.3 s | Player.gd:407-432; Juice.gd:230-265; AudioManager.gd:89-93; AudioManager.gd:122-130; AudioManager.gd:276-294; SparkleBurst.gd:10 |
| Power-up pickup | Sparkle and "POWER UP!" popup | play_pickup power_generic, power_phaser, power_beam, or power_missile, matching arcade wav at -4 dB | medium, then the trailing light is dropped | popup font 28, life 1.1 s | Player.gd:371-400; Juice.gd:243-265; AudioManager.gd:94-97 |
| Health pickup | Sparkle and "REPAIR" or "FULL REPAIR!". Smoke clears if hp reaches max | health_small.wav or health_medium.wav at -5 dB, or health_full.wav at -3 dB | light for small and medium. Medium for full repair (popup size 28), then light dropped | small and medium popup life 0.8 s. Full life 1.1 s | Player.gd:350-370; Juice.gd:246-265; AudioManager.gd:99-101; Player.gd:512-516 |
| Extra life | Sparkle and "1UP!" popup. Heart icons refresh only when score or money next changes, not on the life itself | arcade/extra_life.wav at -2 dB | medium, then light dropped | popup font 34, life 1.1 s | Player.gd:419-432; Juice.gd:253-265; AudioManager.gd:103; Main.gd:714-735 |
| Player hit on shield | White sprite strobe during i-frames. Shield bubble stays while a full pip remains | takingimpact.mp3 at -8 dB. SFX_SHIELD_HIT is null, so the shield clip never plays | light | i-frames 0.8 s, strobe at 20 Hz. No shake | Player.gd:27; Player.gd:241-273; Player.gd:946-953; AudioManager.gd:76-79 |
| Shield broken (a blocking hit leaves shield under 1) | Same as the shield hit, plus a blue circle strobe at about 12 Hz | same takingimpact.mp3 at -8 dB (not a second clip) | light (same call) | flicker timer 1.0 s | Player.gd:265-271; Player.gd:479-485; Player.gd:957-958 |
| Player hit on hull | I-frame white strobe, hp bar shrinks, shake. Smoke can start if hp is under 85 percent | takingimpact.mp3 at -3 dB | medium | shake 8 for 0.18 s. I-frames 0.8 s. A heavy hit with one pip left plays shield and hull together | Player.gd:276-282; Player.gd:736-753; Player.gd:519-522 |
| Low health state | Hp bar turns yellow under 60 percent and red at 30 percent or under. Smoke puffs while damage is at least 15 percent | none | none | smoke interval 0.30 s down to 0.07 s. Puff life 0.7 to 1.2 s. No alarm on entering the state | Player.gd:497-537; Player.gd:736-753 |
| Player death | Explosion at radius 240, shake, ship hides. Then "SHIP DESTROYED" plus lives left or "GAME OVER", slow motion. Co-op last life skips the slow-mo and shows "SHIP DOWN" instead | spaceship_exploding.mp3 at 0 dB. Explosion.gd itself plays no sound | heavy | Explosion life 0.85 times jitter. Death shake 22 for 0.55 s, then shake 18 for 2.4 s. Slow-mo eases toward time_scale 0.25 over the first part of 2.4 s | Player.gd:293-313; Explosion.gd:8-9; Main.gd:26; Main.gd:1156-1274; Main.gd:259-293 |
| Respawn (lives left) | Scene reloads the same sector. Sector name banner | none | none | banner 3.0 s, fades in the last 1 s. No entry cinematic unless pending_warp_entry | Main.gd:1534-1542; Main.gd:780-794; Main.gd:813-821 |
| Boss arrives | Boss drops from y -120 at 130 px/s to y 200, name and hp bar show. Shell bosses then show "BREAK THE SHELL!" | none. Red alert is not used for bosses | none | about 2.46 s to the fight line. Shell banner life 2.6 s | EnemySpawner.gd:295-305; Boss.gd:571-580; Boss.gd:472-489; EnemySpawner.gd:189; EnemySpawner.gd:407 |
| Boss phase change (under 66 percent, then under 33 percent) | Shake, banner ("ESCORTS INCOMING!", "KAMIKAZES INCOMING!", or "ENRAGED!"), escort warning markers | none | none | shake 10 for 0.35 s. Banner life 1.4 s. Markers 1.0 s. Next shot in 0.4 s. Mini-bosses get no escorts. Puppets skip this | Boss.gd:595-641; Boss.gd:35; Boss.gd:472-489 |
| Boss part broken | Part flashes, EnemyExplosion, shake. Last shell plate also shows "SHELL CRACKED!" and a second burst | play_explosion part: arcade/part_break.wav at -4 dB. Shell crack uses sound part again | none | part flash falls at 6 per second. Shake 6 for 0.25 s. Shell crack shake 14 for 0.6 s. Banner 1.4 s. Silent destroy (boss death) skips shake | BossPart.gd:63-64; BossPart.gd:113-143; Boss.gd:413-438 |
| Boss killed | Full-screen flash, seven delayed blasts, five immediate bursts with sound none, "DESTROYED!" popup, score popup, shake | play_explosion boss: arcade/explosion_boss.wav at 0 dB, plus each delayed blast plays large at -4 dB | heavy, then medium on each delayed blast | flash alpha 0.5 for 0.45 s. Hit-stop 0.12 s at time_scale 0.08. Blasts from about 0.12 s, step 0.13 s, seven of them. Popup life 1.6 s. Extra shake 18 for 0.8 s (mini 12 for 0.6 s) | Boss.gd:918-969; Juice.gd:197-227; AudioManager.gd:115 |
| Sector complete | Non-finale: the warp (next row). Finale: hold, then the ending cutscene, then the victory card | none in Main for the clear itself | none | finale hold 2.8 s | Main.gd:825-860; Main.gd:52-54; Main.gd:842-857 |
| Warp | "WARPING TO SECTOR N" label pulses, starfield warp_factor, ship flies up, pickups magnet in, black curtain, shake. Next sector: black fade out, ship flies in, sector name banner | none | none | warp 1.6 s. Shake refreshed at 0.15 s, strength 3 to 9. Entry 1.4 s. Banner 3.0 s | Main.gd:61; Main.gd:76; Main.gd:941-1036; Main.gd:1068-1128; Main.gd:780-794 |
| Starbase docking | World pauses, shop overlay opens, dock hint label is removed | none | none | pause is immediate. Re-ask cooldown in co-op is 1.5 s if the server does not take the dock | Starbase.gd:91-116 |
| Shop item bought | "PURCHASED!" label, icon scale bounce, alien portrait pops, speech bubble pops | play_pickup shop_buy, arcade/shop_buy.wav at -4 dB | tick from the BUY button. No extra haptic in _on_buy | message 1.6 s fade. Icon 0.10 s to 1.25 then 0.18 s back. Bubble 0.20 s and 0.18 s | StarbaseShop.gd:762-796; StarbaseShop.gd:802-818; StarbaseShop.gd:831-861; StarbaseShop.gd:919-925; AudioManager.gd:105 |
| Cannot afford tap | Speech bubble with a broke line, scale pop | none | tick | bubble 0.20 s and 0.18 s | StarbaseShop.gd:771-773; StarbaseShop.gd:802-818 |
| Maxed item tap | Speech bubble with a maxed line, same pop | none | tick | same bubble tween | StarbaseShop.gd:767-770; StarbaseShop.gd:802-818 |
| Leave shop | "SAFE TRAVELS", station shrinks and fades, then the 3-2-1-GO countdown | none | tick on the LEAVE button | fade and shrink 0.9 s after a 0.5 s delay, scale to 0.35. Countdown is the next row | StarbaseShop.gd:928-929; Starbase.gd:119-164; Main.gd:1285-1288 |
| Countdown 3-2-1-GO | Dim overlay, "GET READY", number scales from 1.5 to 1. Used for CONTINUE and for leaving the shop. Not used on a warp entry | none | none | each number tweens 0.35 s. Wait 0.85 s, or 0.55 s on GO | Main.gd:178-182; Main.gd:1291-1341 |
| Pause open | Dim overlay (alpha 0.72) and "PAUSED". Mobile pause button also scale-pops. Keyboard P or Esc does not pop | none | Mobile button: light. Keyboard: none. Pause menu buttons are separate (tick) | pop 0.07 s to 1.18 then 0.12 s back. Co-op opens the menu without pausing the world | MobileControls.gd:629-666; MobileControls.gd:813-819; Main.gd:1415-1444; Main.gd:473-481 |
| Pause close | Overlay freed, tree unpauses. RESUME is a button tap (tick). Keyboard close has no tick | none | tick only if RESUME was pressed | instant | Main.gd:1352-1356; Main.gd:1494-1498 |
| Game over shown | After the 2.4 s death dwell: dim card, "GAME OVER", score line, sector and money kept | none at the moment the card appears (the explosion already played) | none | card stays until PLAY AGAIN or MAIN MENU | Main.gd:1552; Main.gd:1616-1683 |
| Play again pressed | Card freed, scene reloads at sector 1 | none | tick | reload on press | Main.gd:1689-1704 |
| Victory | Dim card, "VICTORY!", score, time, deaths, veteran bonus. Full-screen flash | none | none (CONTINUE is a later tap, tick) | flash alpha 0.5 over 0.6 s | Main.gd:1562-1613; Juice.gd:164-172 |
| New high score | HUD "BEST" becomes the run score as soon as it passes. Game over and victory say "NEW BEST!" | none | none | HUD updates on score_changed | Main.gd:719-735; Main.gd:914-915; Main.gd:1583; Main.gd:1648-1650 |
| Leaderboard rank shown | Status text "Rank # all time, # this week", or a not-ranked line. Board header can show "YOU: #n" | none | none | when the online result arrives | OnlineUI.gd:350-379; OnlineUI.gd:173-176 |
| Co-op partner joins | A tinted partner ship and name label are added on the first state packet | none | none | on the first partner_state | Main.gd:314-330; PartnerShip.gd:54-71 |
| Co-op partner goes down | That partner ship sets visible to false. No explosion on the partner sprite | none | none | on the state packet with alive false | PartnerShip.gd:74-88 |
| Co-op partner is revived | If it is us: scene reload with 1 life. If it is the partner: their ship becomes visible again on the next state | none | none | reload is deferred | Main.gd:296-311; PartnerShip.gd:86-88 |

## Events with no reaction at all

None of the named events above are silent on every channel. These sub-cases inside them do nothing:

- A combo step that is not a milestone. The kill still reacts. The step adds no popup, sound, or haptic (Juice.gd:122-131).
- A hit while i-frames are running. _take_damage returns before any channel (Player.gd:241-243).
- Torpedo press with no ammo, or inside the 0.25 s grace, including a second tap that only detonates an in-flight torpedo before the new shot (Player.gd:971-981). The detonation itself does react.
- select_weapon when that weapon is already active. Returns before the flash, the sound, and the haptic (Player.gd:1283-1287).

## Events with only one channel

Visual only, no sound and no haptic:

- Player shot hits an enemy and does not kill it (bullet, missile, or beam).
- Low health state.
- Respawn after the death dwell.
- Boss arrives.
- Boss phase change.
- Sector complete (the clear itself; the picture is the warp or the finale hold).
- Warp, including the fly-in on the next sector.
- Starbase docking.
- Countdown 3-2-1-GO.
- Game over card shown.
- Victory card, including its flash.
- New high score.
- Leaderboard rank shown.
- Co-op partner joins, goes down, or is revived.
- Pause open and pause close from the keyboard. The mobile pause button adds a light haptic, so that path has two channels.

## Not determined

- Wall-clock length of hit_stop. The code sets Engine.time_scale to 0.08 and waits a SceneTree timer of 0.045 s or 0.12 s with process_always true (Juice.gd:148-156). The comment says real time. This pass did not prove the timer ignores time_scale.
- Muzzle flash on phaser and missile shots. Player.gd only spawns the shot and plays audio. Bullet.gd and Missile.gd were not read past the hit call.
- Whether a lives heart appears the same frame as an extra life. _refresh_hud runs on money and score, not on lives (Main.gd:189-193, Main.gd:730-735).
