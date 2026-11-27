# Game feel review (27/11/2026)

Independent read of the feel layer (Juice, AudioManager, Main, Player, Enemy, Boss, Pickup, StarbaseShop, StartScreen, OnlineUI, MobileFireWheel, ScorePopup, EnemyExplosion), the baseline frames (sheets tall_5 to tall_10) and the FleetDuel reference (UiKit, FxLayer, Sfx, BATTLE_FEEL.md, Result/PodOpen/Upgrades screens). Read-only; nothing was run. Skill applied: `game-feel` (tiers, one choke point per channel, real-time decay, reduce-motion, limits per event).

## Ranked findings

| # | Finding | Moment | Evidence | Harm | Concrete fix | Size | Display-only? | Risk to saves or revenue |
|---|---|---|---|---|---|---|---|---|
| 1 | A shot that hits but does not kill is silent and has no spark for bullets and missiles; only a 0.125 s white tint on the enemy | Every hit, 7 to 12 per second | Enemy.gd:1136-1146 (flash only); Player.gd:1041-1048 (sound only on firing) | The core verb does not confirm. Kids keep firing at tanks and bosses with no sign they are doing damage | Pooled 4-fleck spark at the impact, quiet "tk" hit sound on its own voice, hit ladder on tough targets (recipe 1) | medium | yes | none |
| 2 | HUD and death text shake with the camera | Every kill, death | HUD labels, hearts and `_death_label` are children of Main (Node2D, Main.gd:634-708, 1223-1252) under the Camera2D whose offset shakes (Main.gd:553-590). Death holds shake 18 for 2.4 game s = about 5.0 s real (Main.gd:1219-1225, 1261-1272) | Score and money jitter on every kill; "SHIP DESTROYED" is hard to read for 5 s, and readable text is what kids need most at that moment | Move HUD, banners, death labels into a CanvasLayer (layer 10). World keeps the shake | medium | yes | none |
| 3 | Shield hit and shield break have no voice of their own | Taking a hit on shield | `SFX_SHIELD_HIT = null` (AudioManager.gd:79); Player.gd:265-271 plays takingimpact at -8 dB for both block and break | The player never learns the shield saved them, so the 6-level SHIELD shop item feels like it does nothing | Blue ring from the ship, "ting" on B5, break = shard burst + falling D6 B5 G5; HUD pip pops (recipe 2) | quick | yes | Raises perceived value of a paid shop item (positive) |
| 4 | Too many floating "+N" numbers, two meanings, same look | Dense waves, coin streaks | Score popup per kill (Enemy.gd:1158, 1177-1182), coin "+N" at the ship (Juice.gd:240), jackpot shows two popups (Player.gd:412 and Juice.gd:265), combo callout placed at `pos - size*0.7` with no clamp so it lands on the HUD (Juice.gd:125; frames 58, 59: "x5 ON FIRE!" over the logo and $) | Score and money look identical; text piles up over enemies and the HUD | Coin popups become "+$N" with coin colour; score popups only for kills worth 25+; one jackpot popup; clamp popups below the HUD band (y >= 230); max 4 popups alive, oldest fades | quick | yes | none |
| 5 | Shake on every kill, no rate limit | Chains of small kills | Juice.gd:119 (minimum 2.5 on every kill) + combo extra shake (Juice.gd:127) + additive path (Main.gd:571-572) | Camera never settles in a busy wave; nausea risk; real impacts (hull hit, torpedo) stop standing out | No shake for enemy_size < 80; shake only for large kills, torpedo, hull hit, boss; at most one new shake start per 100 ms | quick | yes | none |
| 6 | Purchase moves no money | Shop BUY | StarbaseShop.gd:776-796: money set instantly, "PURCHASED!" label small at the bottom (frame 73), icon bounce 1.25 | The moment the player spends earned money is the weakest moment in the shop; the store's main value is not felt | FUNDS counts down 0.35 s, 5 coins fly from FUNDS to the card, card bump, level text punches green (recipe 6) | medium | yes | Shop is the money sink; better feel supports spend. Must not touch `_apply_purchase` or the save order |
| 7 | Boss arrives silently | Boss entry, every 3 to 4 sectors | EnemySpawner.gd:295-305, Boss.gd:571-580: no sound, no haptic; red alert exists but only for meteors (frames 91, 93) | The biggest set-piece starts like any wave | RED ALERT banner with the boss name, low riser, heavy haptic when the boss reaches its fight line (recipe 7) | quick | yes | none |
| 8 | Low hull has no warning | Under 30% hull | Player.gd:497-537 (bar colour and smoke only) | A child focused on the ship does not look at a thin bar on the left; deaths feel sudden | Two-note warning G5 D5 + double light pulse on entering, repeat at most every 4 s; red ring pulse around the ship (recipe 4) | quick | yes | none |
| 9 | End cards just appear with static numbers | Game over, victory, run-over card | Main.gd:1562-1683 (no tween), OnlineUI.gd (no tween), frames 103, 109, 49, 104 | The peak-end of every run is flat; "NEW BEST!" is small static text | Card pop-in, score counts up 0.8 s, NEW BEST stamps in with a G B D G arpeggio and medium haptic, "YOU KEEP" counts down from full to half (recipe 9) | medium | yes | Game over and victory are the retention moments; no data change |
| 10 | The feel layer changes the score and the shown run time a little | Hit-stop, death | Survival score and `run_secs` add scaled delta (Main.gd:487-495); Juice.gd:155 sets time_scale 0.08; death slow-mo Main.gd:1268. Survival score keeps accruing during the death dwell (+2) | Breaks the stated rule "picture and sound only". Effect is tiny (under 1 point per hit-stop) but real; victory TIME is short of real time | Use unscaled delta for `run_secs` (or accept and label as play time); stop survival score while `_death_active` | quick | no (logic) | Score shifts by a few points; lower only, so it never trips the leaderboard cap. Decide before changing (changes scores) |
| 11 | The SFX pool is a 16-voice round robin with no priority; the phaser plays on every shot | Firing while collecting coins or a 1UP | AudioManager.gd:350-357, Player.gd:1048 (up to 12 shots/s) | Bell tails, 1UP and big booms can be cut off by shot sounds within about 1.3 s; the coin ladder loses its echo | Give player shots their own 2-voice player; reserve voices for pickups and explosions | quick | yes | none |
| 12 | `Juice.effects_scale` misses most of the feel layer | Any reduce-motion setting | 14 direct `screen_shake_requested.emit` calls bypass it (Player.gd:282, 306; Torpedo.gd:179; Boss.gd:428, 619, 911, 953, 969; BossPart.gd:141; Missile.gd:181; Asteroid.gd:182, 191; EnemySpawner.gd:505; EnemyBeam.gd:68) plus direct writes Main.gd:996, 1222; death slow-mo not gated | A reduce-motion toggle built on it today would still shake on torpedoes, hull hits, death and bosses | Apply the scale in `Main._on_screen_shake_requested` and `_update_shake` (one choke point); gate slow-mo; see section 4 | quick | yes | none |
| 13 | Torpedo shake bypasses the 22 cap and the blast hides the ship | Torpedo tier 3 | Torpedo.gd:179 emits 24.5; Main.gd:565 takes a stronger shake without the cap; frame 63 blast fill covers about 70% of the screen including the ship | Biggest shake in the game on a weapon kids spam; the player loses sight of their own ship | Cap every path at 22; blast fill alpha down to about 0.35 after the first 80 ms | quick | yes | none |
| 14 | Boss death buzzes about 8 times in 1 s and stacks three shakes | Boss killed | Juice.gd:200-227 (heavy + 7 medium), Boss.gd:969 adds 18 on top of Juice's 16 | The best moment turns into a long rattle; the delayed blasts lose their rhythm | Keep heavy + 3 medium (blasts 1, 4, 7); drop Boss.gd:911/969 duplicate shake | quick | yes | none |
| 15 | Weapon-wheel slide vibrates on every wedge even when the sound is gated | Sliding across P B M | Player.gd:1308-1313 (sound gated by 220 ms, haptic not) | Sliding the thumb across the wheel buzzes repeatedly | Gate the haptic with the same 220 ms window | quick | yes | none |
| 16 | 10% random "critical" white-blue burst means nothing | Any kill | EnemyExplosion.gd `_hot = randf() < 0.1` | Kids read colour as meaning (a crit, a special enemy); a random meaningless cue teaches nothing | Keep size and ring luck, drop the colour change, or tie it to an actual event (last hit by torpedo, combo milestone) | quick | yes | none |

## What reacts today and what should, per event

Today = verified against code (see verification section); Should = recommendation. Haptic strengths: tick 12 ms 0.35, light 20 ms 0.5, medium 45 ms 0.75, heavy 95 ms 1.0 (AudioManager.gd:530-543).

| Event | Today: visual / sound / haptic / timing | Should react |
|---|---|---|
| Any menu button tap | pressed stylebox / none / tick | Squash 0.92 on press, spring 1.0 on release with back ease 0.18 s (UiKit `_Btn`); soft UI click on G5 at -14 dB; tick stays |
| NEW GAME | menu slides up 0.55 s with tilt / none / tick | Same slide plus a whoosh riser into G; no tilt under reduce-motion |
| Settings, language, leaderboard, co-op screens open | appear instantly | Panel pop-in 0.22 s, rows arrive staggered 30 ms (max 0.15 s total), input never blocked |
| Settings toggle | label swaps / none / tick | Toggle knob slides 0.12 s, click; VIBRATION ON = medium (exists) |
| Fire (phaser, missile, beam) | shot / per-shot sound / none | Muzzle flick 2 frames at the nose; shot sound on its own voice, volume jitter not pitch jitter; no haptic (constant buzz) |
| Shot hits enemy, no kill | 0.125 s white tint / none / none | Recipe 1 |
| Small kill (size < 80) | burst, score popup, shake 2.5-5 / small boom (3 per 70 ms) / none | Burst + sound as now; no shake; score popup only if worth 25+ |
| Medium kill | same, bigger | Add shake 3 for 0.15 s |
| Large kill (size >= 108) | burst, shake to 10, 45 ms freeze / large boom / medium | Keep; it is the right tier |
| Combo milestone | "xN WORD" at the kill, extra shake / combo_up on G, C, D / light or medium | Keep sound and words; clamp position below HUD; no extra shake below tier 2 |
| Coin pickup | sparkle, "+N" / coin bell ladder / light | "+$N" in coin gold; HUD $ bumps 1.12 and counts (max one bump per 120 ms); coins of 30+ fly a small coin to the $ |
| Jackpot coin | "JACKPOT! +$N" plus "+N" / extra_life sound / light, medium only if value >= 30 | One popup only; its own jackpot sound (not the 1UP sound) |
| Power-up | sparkle, "POWER UP!" / power_* / medium | Weapon wedge on the wheel flashes and its "L" number punches (ties pickup to the control) |
| Repair | sparkle, "REPAIR" / health_* / light or medium | HP bar fills with a visible 0.3 s sweep |
| Extra life | sparkle, "1UP!" / extra_life / medium; heart appears at the next score tick (within 1 s) | Heart flies from the ship to the empty HUD slot 0.45 s, pops 1.3 to 1 |
| Shield block | white strobe / takingimpact -8 dB / light | Recipe 2 |
| Shield break | blue flicker 12 Hz / same sound / light | Recipe 2 |
| Hull hit | white strobe 0.8 s, shake 8 / takingimpact -3 dB / medium | Recipe 3 |
| Low hull | bar colour, smoke / none / none | Recipe 4 |
| Torpedo fire | torpedo / torpedofire / medium | Keep |
| Torpedo blast | huge blast, shake up to 24.5 / boom / heavy | Cap shake 22, thinner fill after 80 ms |
| Weapon switch | wedge flash, badge / click gated 220 ms / light every switch | Gate haptic with the sound |
| Player death | big blast, shake 22 then 18 for about 5 s real, slow-mo to 0.35 / ship explode 0 dB / heavy | HUD and text out of the shake; dwell shake decays to 0 within 1.2 s; hide level banner (frame 102 overlap) |
| Respawn | sector banner / none / none | Ship fly-in 0.6 s + rising G B D stinger, light haptic |
| Countdown 3-2-1-GO | number scales 1.5 to 1 / none / none | Tick per number on G4 B4 D5, GO on G5 + light haptic |
| Boss arrives | slide in, name, bar / none / none | Recipe 7 |
| Boss phase change | banner, shake 10 / none / none | Boss red flash 0.2 s, alert stinger, medium haptic |
| Boss part broken | burst, shake 6 / part_break / none | Light haptic; keep |
| Boss killed | flash, 7 blasts, DESTROYED! / boss boom + large / heavy + 7 medium | Heavy + 3 medium; one shake source |
| Sector clear (warp) | warp effects / none / none | "SECTOR CLEAR" stinger (combo_max style) + medium haptic at warp start |
| New best during the run | HUD BEST updates / none / none | One "NEW BEST!" callout the first time per run, rising arpeggio, light haptic |
| Starbase docking | shop appears instantly / none / none | Shop panel pop-in 0.25 s, docking clunk |
| Buy | PURCHASED!, icon bounce, alien pop / shop_buy / tick | Recipe 6 |
| Cannot afford | alien bubble / none / tick | Price shake 14, -12, 7, 0 at 45 ms steps, FUNDS flashes red, low "bonk" G4 to D4, keep tick; max once per 300 ms |
| Maxed item | alien bubble / none / tick | Card shows MAXED badge with a short shine; no sound |
| Leave shop | SAFE TRAVELS, station shrinks / none / tick | Whoosh; keep the rest |
| Pause open / close | dim overlay / none / light (mobile) | Panel pop-in 0.18 s; no sound |
| Game over | card instant, static numbers / none / none | Recipe 9 |
| Victory | flash, card instant, static / none / none | Recipe 9 plus fanfare; veteran bonus $2000 counts up |
| Leaderboard rank | text / none / none | Rank counts down to its value 0.6 s; top-10 badge |
| Co-op partner down / revived | ship hides / reappears / none | Partner burst + "PARTNER DOWN" callout + light haptic; revive ring |

## Verification of the feedback table (14 rows checked)

Correct as written: shot hits enemy without kill (Enemy.gd:1136-1146); small kill no haptic (Juice.gd:118-134); large kill 45 ms at 0.08 + medium (Juice.gd:132-134); combo milestones, tiers, sounds (Juice.gd:15-28, 93-131; AudioManager.gd:296-304); shield hit and break sound (Player.gd:265-271); hull hit shake 8 / 0.18 + medium (Player.gd:276-282); torpedo blast heavy + shake 14+3.5*tier (Torpedo.gd:174-179); weapon switch (Player.gd:1291-1313); shop bought, no extra haptic (StarbaseShop.gd:762-796); boss killed (Juice.gd:199-227, Boss.gd:918-969); victory flash 0.5 / 0.6 s (Main.gd:1613).

Corrections:
- **Player death slow-mo**: the table says it eases toward 0.25. The formula `1 - 0.65 * ...` bottoms out at **0.35**; the clamp floor 0.25 is never reached (Main.gd:1267-1268). Because the 2.4 s dwell runs on scaled delta, it lasts **about 5.0 s real** (simulated), with the shake 18 running the whole time.
- **Jackpot haptic**: the table says jackpots get medium. Medium fires only when the coin value is 30+ (Juice.gd:242, 259-262). A grunt jackpot is about 14 (base 5, Pickup.gd:63-71), so it gets light only.
- **Extra life heart**: "refresh only when score or money next changes" is right, but survival score adds 1 point per second (Main.gd:485-493), so the heart appears within 1 s, not at some arbitrary later time.
- **Hit-stop wall clock** (listed as not determined): it is real time. `create_timer(duration * effects_scale, true, false, true)` passes ignore_time_scale = true (Juice.gd:156), so 45 ms and 120 ms real. The flash tween also ignores time scale (Juice.gd:171).
- **Boss killed shake**: there are three shake sources, not one: Juice.shake 16 / 0.9 (Juice.gd:201), the direct 18 / 0.8 (Boss.gd:969; 911 in co-op) and 5-10 per delayed blast (Juice.gd:226).

## 1. Twelve moments where missing or weak feedback hurts most (recipes)

Pitches are in G major pentatonic (G A B D E) to match the music. Haptics go through `AudioManager.haptic*` only.

1. **Shot lands (no kill).** Flash: keep the enemy white tint. Particles: 3-5 pooled flecks, 6 px, 0.12 s, enemy colour lightened. Scale: enemy sprite 1.06 for 60 ms on tanks/bosses only. Shake: none. Sound: short "tk" at -18 dB; on bosses and enemies with 3+ hit HP a ladder D6 E6 G6 A6 per consecutive hit within 0.4 s, looping the top two. Haptic: none (rapid fire). Limit: one hit sound per 60 ms, sparks capped at 40 live.
2. **Shield block / break.** Block: cyan ring from the ship to 70 px in 0.22 s, the HUD shield pip that was spent pops 1.3 then fades; "ting" B5 at -8 dB; light haptic. Break: 8 blue shards, ring twice as big, falling D6 B5 G5 over 0.25 s, two light pulses 80 ms apart. Limit: i-frames (0.8 s) already cap it.
3. **Hull hit.** Red edge vignette alpha 0.35 fading over 0.2 s (tint, not full flash), HP bar "ghost" segment that lingers 0.35 s then slides down, shake 8 kept, low thud tuned for phone speakers (energy above 150 Hz, root G3), medium haptic. Limit: i-frames; the vignette at most 2 per second.
4. **Low hull entered (< 30%).** Red ring pulse around the ship 1.2 s period, HP bar pulses; two-note G5 D5 at -10 dB; two light pulses. Limit: on entering, then at most every 4 s while still low; stop on repair (a repair plays the bar sweep).
5. **Boss arrival.** Re-use the RED ALERT band with the boss name, 1.6 s; music ducks 4 dB; low riser ending on G; screen shake 3 for 0.8 s; heavy haptic when the boss reaches its fight line. Limit: once per boss.
6. **Purchase.** FUNDS counts down over 0.35 s ease-out; 5 small coins fly from FUNDS to the card (0.3 s arcs, staggered 30 ms); card bump 1.18 back ease 0.24 s; the "LVL n/30" text punches green; shop_buy kept; light haptic (medium for 1000+). Limit: a second buy within the animation snaps the first to its end value (no tween fight). Data and save order unchanged.
7. **Cannot afford.** Price label and FUNDS flash red 0.25 s, price shakes 14, -12, 7, 0 at 45 ms; "NEED $X MORE" in the bubble; low two-note G4 to D4 at -12 dB; tick. Limit: once per 300 ms.
8. **New best during the run.** One callout "NEW BEST!" under the HUD, gold, 1.4 s; G B D G arpeggio; light haptic. Limit: once per run.
9. **Game over / victory cards.** Card pops in from 0.85 over 0.28 s; score counts up 0.8 s with a soft tick every 80 ms (pitch steps through the pentatonic); NEW BEST stamps in (scale 1.6 to 1, 0.2 s) with arpeggio and medium haptic; game over "YOU KEEP" counts from full funds down to half; victory veteran bonus counts up. Buttons arrive last; any tap skips to the end values. Limit: total under 1.6 s.
10. **Sector clear.** Warp start: "SECTOR CLEAR" stinger (rising G B D G), medium haptic, existing warp visuals. Limit: once per sector.
11. **Countdown and respawn.** 3, 2, 1 ticks on G4 B4 D5, GO on G5 with light haptic; respawn fly-in 0.6 s with the same GO sound. Limit: per number.
12. **Money and lives on the HUD.** $ label bumps 1.12 and counts to the new value in 0.25 s (max one bump per 120 ms); 1UP heart flies to its slot. Limit: at most 3 flying coins at once; coins under 30 do not fly.

## 2. Already too much: what to remove

- HUD, banners and death text shake with the world (finding 2). Move them out of the camera.
- Shake on every small kill and on every combo milestone (finding 5). Remove below size 80 and below combo tier 2.
- Number soup: score popups on every kill plus coin "+N" plus jackpot double popup plus combo callouts that drift into the HUD (finding 4, frames 58, 59).
- "SHIP DESTROYED" on top of the sector banner (frame 102). Hide the banner when death starts.
- Death dwell: about 5 s real with constant shake before the card. Keep the slow-mo, let the shake decay within 1.2 s, and shorten the real dwell to about 3 s.
- Torpedo tier 3: shake 24.5 above the cap and a blast fill that hides the ship (frame 63, finding 13).
- Boss death: three stacked shakes and 8 vibrations in 1 s (finding 14).
- Weapon wheel haptic on every wedge (finding 15).
- Random white-blue "critical" bursts (finding 16).
- Not feel but seen in frames: the boss hp bar and boss sprite cover SCORE (frames 84, 85, 89); `ui_code_review.md` owns it.

## 3. Menu feel

- **Just appear (no arrive animation):** settings, language list, leaderboard and its states, name prompt, report dialog, challenge entry, co-op lobby and all its error states (CoopLobbyUI has no tween), shop panel on dock, pause, game over card, victory card, run-over card (frames 49, 104), cannot-afford state. Only NEW GAME's slide (StartScreen.gd:483-490), the 3-2-1 numbers (Main.gd:1332-1335) and three shop micro-tweens (StarbaseShop.gd:813-861) move.
- **Buttons:** pressed stylebox only; no squash, no sound. Adapt UiKit `_Btn`: squash 0.92 around a pivot below centre, spring back with back ease, an "invite" hop on the one button the player should press next (PLAY AGAIN, CONTINUE).
- **Numbers that should count:** shop FUNDS, HUD $, game over score and "you keep", victory score, time and veteran bonus, run-over score, leaderboard rank.
- **Rewards that should fly:** big coins to the HUD $, 1UP heart to its slot, purchase coins from FUNDS to the card, veteran bonus to the start screen money on the next run.
- **Popups that need an arrive animation:** every overlay above, plus the alien speech bubble (already has one) and the "PURCHASED!" message (move it near the card, pop it).
- **Badges:** a "!" on SHOP items the player can now afford (UiKit `badge`), on CONTINUE after a death.

## 4. Reduce-motion and vibration

- **Vibration:** already one choke point (`AudioManager.haptic`, obeys `GameState.haptics_enabled`, AudioManager.gd:498-525). Good. Add: a max of 8 starts per second, and the wheel gate (finding 15).
- **Reduce-motion must cover:** every screen shake (scale to 25%, not 0), hit-stop (off), full-screen flashes (become a 0.15 alpha tint), death slow-mo (shorter, no shake), warp shake (Main.gd:996), torpedo blast fill, popup tilt, drift and overshoot (ScorePopup.gd:25-27, 57-61), EnemyExplosion rays and double rings, NEW GAME tilt (StartScreen.gd:490), countdown scale, menu arrive (instant fade instead of scale), flying rewards (counter bump only). Information stays: sounds, haptics, text.
- **Is `Juice.effects_scale` enough?** No. It reaches only shakes sent through `Juice.shake`, `hit_stop` and `flash`. Fourteen direct shake emitters and two direct writes bypass it (finding 12), the death slow-mo ignores it, it is not saved and not in settings, and 0.0 turns flashes off instead of into a tint. Fix: one `GameState.reduce_motion` (saved), apply the scale inside `Main._on_screen_shake_requested` and `_update_shake`, keep `effects_scale` as the derived number (1.0 or 0.25), and read it in ScorePopup, EnemyExplosion and the menu tweens.

## 5. Feel code that touches logic, timing or random outcomes

| Where | What | Verdict |
|---|---|---|
| Juice.gd:148-159 hit-stop | Sets `Engine.time_scale` 0.08 for 45 ms / 120 ms real; freezes physics, ship movement (Player.gd:941), fire cooldowns and enemy fire uniformly. Only touches a scale of exactly 1.0; off in co-op, headless, server; newest call restores. | Acceptable as a uniform freeze. Side effects: `run_secs` and survival score (Main.gd:487-495) lose the frozen time |
| Main.gd:1261-1272 death slow-mo | time_scale down to 0.35 for about 5 s real; enemies, bullets and pickups keep moving slowly; survival score keeps accruing (+2) and `run_secs` keeps counting while dead | Survival score while dead is a logic leak; stop it when `_death_active`. A hit-stop restore during the dwell sets 1.0 for one frame before `_update_death` overwrites it (harmless) |
| Main.gd:493-495 | `run_secs` on scaled delta, shown as victory TIME | Shown time is shorter than real time. Server checks score against real time (Online.gd:5), so this cannot flag a run. Decide: label as play time or use real time |
| Juice.gd:141, ScorePopup.gd:25-27, EnemyExplosion.gd `_ready`, Juice.gd:191-217 | Effects draw from the global RNG, which also rolls drops (Enemy.gd:1200-1259) and boss escorts (Boss.gd:612-615). Waves use the seeded `GameRng`, untouched | No harm today (the global RNG is unseeded, Starfield.gd:56 re-randomizes, so drop odds are unchanged). Effects decide which roll a drop gets, and reduce-motion would shift the sequence. Give effects their own `RandomNumberGenerator` |
| Juice.gd:300 `coins_may_scatter` | Gates coin scatter on `effects_scale`; dead code (Enemy.gd:1258 scatters on `Net.mode` only) | Delete it so a future reduce-motion never changes coin paths (gameplay) |
| Juice.gd:270-296 `split_coins` | Unused since 22/11 | Delete or keep for tests only |

Combos pay nothing (Juice.gd:118-131) and no effect changes damage, drops, money or saves. Confirmed.

## Cannot be judged without a phone in hand

Tick (12 ms at 0.35) may not be felt at all on iPhone; whether 45 ms hit-stop reads as impact or lag at 60 fps on an older Android; how loud the phaser is against the coin bell on a phone speaker; whether the red vignette and boss flash are comfortable; whether a child's thumb covers the combo words near the wheel; frame rate during boss death plus torpedo blast; whether the 5 s death dwell feels dramatic or slow; how many vibrations per second a real motor can separate.
