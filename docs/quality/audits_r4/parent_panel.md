# Skybreaker parent panel, round 4 (28/11/2026)

**Warning: these five parents are simulated personas.** Their scores and quotes are hypotheses written by one reviewer. They are not evidence of what real parents think. Use them to decide what to test with real parents, not as a verdict.

**What the panel judged:** still frames only (contact sheets and full frames in `docs/quality/after_r4/`, story beats in `docs/quality/after/story/`, Hebrew sheets), plus `docs/PRIVACY_POLICY.md`, `docs/APP_STORE_COPY.md` and the English column of `i18n/strings.csv`. No sound, no narration, no motion, no touch, no real network. Some frames are forced by the capture tool (marked [forced] in the index). Store facts given: Apple 9+, Google Play target audience 13+.

## Scores (out of 10)

| Parent | Trust | Ads clarity | Purchases clarity | Online safety | Let my child keep it | Glad my child watches the story |
|---|---|---|---|---|---|---|
| P1 Privacy-minded tech worker | 6 | 9 | 9 | 5 | 7 | 8 |
| P2 Burned before by in-app purchases | 8 | 9 | 9 | 6 | 8 | 8 |
| P3 Two siblings, one phone | 7 | 9 | 8 | 6 | 7 | 8 |
| P4 Non-native English speaker (Hebrew) | 7 | 8 | 8 | 5 | 7 | 6 |
| P5 Strict on screen time, violence, strangers | 5 | 9 | 9 | 3 | 5 | 8 |
| **Average** | **6.6** | **8.8** | **8.6** | **5.0** | **6.8** | **7.6** |

Short read: money and ads are the strong side. Nothing in any frame asks for real money, and the shop says so in every frame. Online play with strangers and the store page are the weak side. The store page describes a different, darker game, and the age signals disagree with each other.

## Ranked findings

Type: **display** = layout, order or visibility only; **text** = change words; **feature** = new behaviour.

### 1. PLAY NOW pairs a child with a stranger or a computer, and the screen never says which (HIGH)
- **Frames:** 25_coop_menu, 116_coop_play_now_waiting, 37_coop_pilot_found, 38_coop_no_pilot_found, 36_coop_room_starting.
- **Exact text:** "PLAY NOW" / "Team up with another pilot right now." / "SEARCHING FOR A PILOT" / "PILOT FOUND" / "Nobody else is looking for a partner at the moment."
- **What is missing:** nothing says the partner is someone the child does not know, that there is no chat, or that the partner may be a computer. The privacy policy says "When no other player is available your partner may be a computer-controlled pilot" and "There is no chat". The project notes (CLAUDE.md, co-op section) say half of the computer partners use a human-looking name with no AI label.
- **Harm:** P5 reads "another pilot right now" as a stranger with no way to say no. A computer partner shown as a person is a small deception aimed at children. If a parent finds out from the policy, trust in everything else drops.
- **Fix:** under PLAY NOW: "Fly with a pilot you don't know, or a computer pilot. No chat, only pilot names." (text). Always label computer partners, for example "VIPER (COMPUTER)" (text, in the name shown). A parent switch in Settings, "ONLINE PLAY: OFF", that hides PLAY NOW, the leaderboard upload and challenges (feature).

### 2. The store page describes a different game (HIGH)
- **Source:** `docs/APP_STORE_COPY.md` against the story beats 01 to 23.
- **Exact text (store):** subtitle "One pilot. Forty years silent."; short description "Save what's left of humanity."; "A grandmother's last recording. An ending that actually matters."; "The ending will either break your heart or set up a sequel"; keywords "singleplayer" and "offline"; closing line "Answer the signal. Fly alone. Come home different."; screenshot plan "The grandmother hologram shot (`cutscene_04_act4_02_grandmother_hologram`)".
- **What the game shows:** a bright cartoon race between Kai and Captain Vex, with Orbi the robot, Pepper, Zibbo the frog and his toaster. No grandmother, no dead colony, no lost humanity. The game also has co-op, a public leaderboard and online challenges, so "singleplayer", "offline" and "Fly alone" are wrong.
- **Harm:** P1 and P5 judge a game partly by whether the store page is honest. A page that is wrong about the story and about being offline makes them doubt the privacy and money lines too. A parent who reads "break your heart" may block a gentle game. A parent who reads "offline" may allow a game that goes online.
- **Fix:** rewrite subtitle, short and full description, keywords and the screenshot list to match the race story, and name the online parts plainly: "Optional online: public leaderboard with pilot names, friend codes, co-op with a friend or a matched or computer pilot. No chat." (text).

### 3. Age signals disagree (HIGH for P5, MEDIUM for others)
- **Source:** Apple 9+, Google Play target audience 13+. `PRIVACY_POLICY.md`: "Skybreaker is rated 9+." `APP_STORE_COPY.md`: "IARC / Play Store: 9+."
- **Frames:** 01_boot_splash_mascot (furry rainbow-horned mascot), 04_start_first_launch, every story beat, 72_shop_top (frog shopkeeper). The art is clearly made for children.
- **Harm:** a parent who checks Google Play sees 13+ and stops. A parent who sees the art assumes it is made for 7-year-olds and does not look further. Google may also ask why a 13+ app looks made for children. The policy line "rated 9+" is wrong on one of the two stores.
- **Fix:** pick one honest audience and use it on both stores and in the policy. If children are welcome, say so and meet the store's family rules (default online off for young players). If not, the policy should state each store's rating (text, plus a store-setting decision).

### 4. First-launch name prompt invites the real name before the warning (MEDIUM)
- **Frames:** 05_first_launch_name_prompt, 24_pilot_name_prompt.
- **Exact text:** "WELCOME, PILOT" / "What should we call you? This is your name on the leaderboard." then, in small blue text under the field: "Everyone can see this name. Use a nickname, not your real name."
- **Harm:** a 7-year-old answers "What should we call you?" with a real first name, often before reading the small line. Leaderboard names like "ZeroGravityKid_77" (frame 16) show the board is public.
- **Fix:** ask "Pick a pilot nickname" and put the warning above the field in the body text size (text plus display). Offer two or three ready-made names to tap, for example "STAR_FOX_12" (feature). "LATER" already exists; keep it.

### 5. Hebrew story keeps "SKYBREAKER" in Latin letters, and some English lines are hard to follow (MEDIUM for P4)
- **Frames:** `docs/quality/after/story/1290x2796-he/02_cutscene_00_intro_02_orbi_legend.jpg`: "מרוץ אל ה-SKYBREAKER!". Speaker tag "SKYBREAKER" in English frame 106_ending_beat_1.
- **English lines:** "Sky on your head, Orbi!" (an idiom with no clear meaning), "The winner's shape shines over every home.", "Blue looks in front, so blue won."
- **Harm:** a Hebrew-reading 7-year-old cannot read the one word the whole story is about. A non-native parent cannot check what the story means. The "blue won" beat (09 to 10) is about reading an old race on a toaster screen and is hard to follow even in English.
- **Fix:** transliterate the name in the Hebrew story (סקייבריקר) and in other non-Latin languages (text). Replace "Sky on your head" with a plain line, for example "Look up, Orbi!" (text). Make the toaster beat say the point plainly (text).

### 6. One phone, one player: a sibling can end the other's run (MEDIUM for P3)
- **Frames:** 128_new_game_confirm, 80_start_with_continue, 24_pilot_name_prompt.
- **Exact text:** "START A NEW GAME?" / "Your saved run at sector 2 will end." / "KEEP MY RUN" / "NEW GAME".
- **Harm:** the confirm is good and the safe choice is yellow and first. But there is one save, one pilot name and one leaderboard row per phone. Siblings will fight over whose name and best score it is, and the younger one will tap the red NEW GAME.
- **Fix:** show whose run it is on the confirm: "ACE_PILOT's saved run at sector 2 will end." (text). Two or three pilot slots on one phone (feature).

### 7. Play stats are on by default and the settings line is too short (MEDIUM for P1)
- **Frames:** 09_settings, 10_settings_rows_toggled.
- **Exact text:** "PLAY STATS: ON" / "Play stats help us make the game better. They never include your name. No account, no ads." / "Player ID: e8643c4f".
- **Policy says:** device model, OS version, device language and a random ID are sent; kept up to 24 months.
- **Harm:** P1 accepts the data but not the default. For a child's game they expect OFF until a parent says yes. "They never include your name" is true for stats but the leaderboard does send the pilot name, so the line can read as covering more than it does.
- **Fix:** add "Sends game events and phone model. Tap to switch off." (text). Consider default OFF, or ask once at first launch next to the name prompt (feature).

### 8. Publisher name differs between game and policy (LOW to MEDIUM)
- **Frames:** 01_boot_splash_mascot, 02_boot_splash_wordmark: "SHIMONSTER presents".
- **Policy:** "Developer: Origami Solutions, contact: yaniv@origami.ms". Stats server is "englishapp.shimonster.com".
- **Harm:** P1 cannot tell who is responsible. Three names (Shimonster, Origami Solutions, a personal-looking email) look like a hobby project, which lowers trust for a data question.
- **Fix:** one line in the policy: "Skybreaker is published by Shimonster, a brand of Origami Solutions." and a role address such as privacy@ (text).

### 9. Combat words harsher than the art (LOW, MEDIUM for P5)
- **Source:** `strings.csv` combo callouts and banners; frames 86_boss_enraged_banner, 99_ship_destroyed_lives_left.
- **Exact text:** "SAVAGE!", "RAMPAGE!", "KAMIKAZES INCOMING!", boss name "VOID REAPER", "ENRAGED!".
- **Harm:** nothing is bloody; the violence is cartoon ships and bright explosions, fine for 9+. But "kamikaze" is a real-war word, and "savage" and "rampage" clash with the friendly race story. P5 notices these more than the explosions.
- **Fix:** "SUPER!", "AMAZING!", "DIVE BOMBERS INCOMING!", "SHADOW REAPER" or similar (text).

### 10. Old adult shopkeeper lines still in the text file (LOW, check only)
- **Source:** `strings.csv`: "I would marry your wallet if it were legal.", "My quarterly bonus thanks you.", "Forget the war, you and I should open a chain!", "I take cash, not promises."
- **Frames:** every shop frame (72 to 77, 127) shows only the new kind lines: "My favorite customer is back!", "Great pick, pilot!", "Fly one more sector to earn more coins!". So these old lines look unused.
- **Harm:** none if unused. If any code path still shows them, "cash" and "wallet" undo the shop's best line.
- **Fix:** confirm they are unused and delete them from the text file (text).

### 11. Sidekick card text is confusing in a shop (LOW)
- **Frames:** 74_shop_scrolled, 75_shop_scrolled_bottom.
- **Exact text:** "SIDEKICK" / "Pepper flies with you, even if you say no." / "BUY 1,725".
- **Harm:** a card you pay for that says she comes "even if you say no" reads oddly. Small risk that a child thinks something is taken without asking.
- **Fix:** "Pepper flies with you and helps you shoot." (text).

### What works and should stay
- "Earn coins by flying. Never real money." on every shop frame, in Hebrew too. P2's favourite line in the game.
- No ads, no timers, no energy, no daily streak, no loot boxes in any frame. Settings say "No account, no ads."
- Report flow: "Hold a name or tap the flag to report it." and REPORT NAME with a clear review promise (frames 16, 17).
- Exit and new-game confirms put the safe choice first in yellow (frames 111, 128).
- Death screens explain the cost plainly: "YOU TRY THIS SECTOR AGAIN", "YOU KEEP YOUR UPGRADES", "YOU KEEP HALF YOUR COINS".
- "YOUR RUN IS SAVED. IF YOU LEAVE, THIS SECTOR STARTS AGAIN." gives a natural stopping point.
- Story: no one is hurt, nothing is scary. The main lesson is good. Kai says "I am faster alone" twice, the Null Archon tempts him with "Blue pilot, fly home alone. Only your stars will shine, never his.", and Kai refuses: "Keep your stars. Vex, fly in with me, and Pepper, tow him!" The rival ends friendly: "Fine, we were both first." Vex is a show-off, never cruel. Each beat has a SKIP button and at most two lines of text.
- Story weak spots: Kai's "Fine, you can stay, and do not smile." is cold to a friend who just helped. The middle beats (toaster, honey) are funny but do not move the plot, and the giant "Skybreaker" sleeping, waking and falling asleep again (beats 14 to 16) is hard to follow from stills.

## What each parent said

**P1, privacy-minded tech worker (keep: 7).** "The policy is better than most: no third-party SDKs, a random ID, deletion by email. But stats are ON by default in a kids' game, and the store page says offline and singleplayer while the game has matchmaking. Three different publisher names and a personal email do not help."

**P2, burned before by in-app purchases (keep: 8).** "I looked for the trap and did not find one. 'Never real money' is on every shop screen, buttons show coins not prices, and the store says no in-app purchases. I would still check Screen Time for purchase blocks, but this one is clean."

**P3, two siblings, one phone (keep: 7).** "The 'Start a new game? Your saved run will end' box will save some fights, but not all. There is one name and one score for the whole phone. I would want a slot for each child, or at least the name on the warning so my younger one knows whose run it is."

**P4, Hebrew-speaking parent (keep: 7).** "The Hebrew menus and shop are good and I could follow them. In the story, the most important word stays in English letters, so my 7-year-old cannot read it. The English store page talks about a grandmother and humanity, which I do not see in the game. I trust the game more than its store page."

**P5, strict on screen time, violence and strangers (keep: 5).** "The violence is cartoon, no streaks or timers, fine. PLAY NOW joins my child with someone, and nothing on the screen says it is a stranger, that there is no chat, or that it might be a computer pretending to be a child. Google says 13+. Until there is a parent switch to turn online off, my 7-year-old does not get it; my 11-year-old maybe."
