# Skybreaker parent panel (simulated, after round 2)

**Warning: these five parents are simulated personas.** They are hypotheses about how real parents may react, not evidence. Treat every score as a guess to test with real parents. The panel judged still frames only (docs/quality/after_r2), plus the live texts in docs/PRIVACY_POLICY.md, docs/APP_STORE_COPY.md and the English column of i18n/strings.csv. No sound, no motion, no touch, no real device. Store facts used: Apple 9+, Google Play target audience 13+. The panel was asked about children aged 7 to 12.

## The panel

1. **Dana** (privacy-minded tech worker, daughter 10). Reads the privacy policy first.
2. **Marcus** (burned before: his son spent real money in another game). Hunts for anything that looks like a purchase.
3. **Priya** (two sons, 7 and 11, share one phone).
4. **Michal** (Hebrew speaker, reads English slowly, son 9 plays in Hebrew).
5. **Ruth** (strict about screen time and online strangers, daughter 8).

## Scores (out of 10)

| Parent | Trust | Clarity about ads | Clarity about purchases | Online safety | Let my child keep it |
|---|---|---|---|---|---|
| Dana (privacy) | 6 | 9 | 8 | 4 | 5 |
| Marcus (IAP burned) | 7 | 9 | 7 | 6 | 7 |
| Priya (siblings, one phone) | 6 | 9 | 8 | 5 | 5 |
| Michal (Hebrew) | 6 | 7 | 7 | 5 | 6 |
| Ruth (screen time, strangers) | 5 | 9 | 8 | 2 | 3 |
| **Average** | **6.0** | **8.6** | **7.6** | **4.4** | **5.2** |

Short read: ads and purchases are mostly fine. Online play with unknown partners is the problem. It drags trust and the keep decision down for four of five parents.

## Ranked findings

### 1. PLAY NOW pairs a child with an unknown player, with no parent switch
- **Frame:** tall/25_coop_menu.jpg, tall/116_coop_play_now_waiting.jpg, tall/113_start_full_menu.jpg; Settings tall/09_settings.jpg.
- **Exact text:** "PLAY NOW" / "Team up with another pilot right now." / "SEARCHING FOR A PILOT".
- **Harm:** The first and biggest yellow button in CO-OP sends a 7 year old into a match with a stranger. Nothing says "another player online" or "someone you do not know". Settings has no switch to turn online play, the leaderboard or co-op off. Google Play lists 13+ while Apple lists 9+, and nothing in the app explains this gap. Ruth and Dana would delete the game here.
- **Fix:** (a) Settings row "ONLINE PLAY: ON / OFF" that hides LEADERBOARD, CO-OP and challenge codes; ideally a simple parent gate (hold for 3 seconds, or a sum) before turning it on. (b) Rewrite the line under PLAY NOW: "Play with another player online. It may be a computer pilot. No chat." (c) Make PLAY WITH A FRIEND the first, yellow button.
- **Display-only?** (b) and (c) yes. (a) no, it needs new logic.

### 2. A computer partner is not shown as a computer
- **Frame:** tall/37_coop_pilot_found.jpg.
- **Exact text:** "PILOT FOUND" / "JOINING..." (no partner name, no "computer" tag).
- **Harm:** The privacy policy says "your partner may be a computer-controlled pilot", but the found screen shows only a red ship. A child cannot tell a person from a bot. Project notes (CLAUDE.md, not a frame) say half of the computer partners get a human-looking name on purpose. Parents call that a lie to a child, and it also makes "There is no chat" harder to trust.
- **Fix:** Always show the partner name and a clear tag: "COMPUTER PILOT" or "PLAYER". Drop the disguised mode.
- **Display-only?** The tag is display-only only if the room server already tells the phone the partner kind; dropping the disguise is a server change.

### 3. Store copy says "alone" and "offline"; co-op is missing
- **Frame:** none (docs/APP_STORE_COPY.md, live text).
- **Exact text:** keywords "singleplayer,...,offline"; closing line "Answer the signal. Fly alone. Come home different."; PRIVACY section mentions only stats and the leaderboard.
- **Harm:** A parent who checks the store page before saying yes is told it is a solo offline game. Finding a stranger match inside the app later breaks trust more than the feature itself.
- **Fix:** Add a line: "Optional online co-op with a friend's code, a random player or a computer pilot. No chat, no free text. Online features can be turned off in Settings." Drop "singleplayer" and "offline" from keywords. Change "Fly alone".
- **Display-only?** Yes (store text).

### 4. Privacy policy and store age lines contradict each other
- **Frame:** none (docs/PRIVACY_POLICY.md, docs/APP_STORE_COPY.md).
- **Exact text:** Policy summary: "Skybreaker does not collect any personal data." Policy Children: "Skybreaker is rated 9+." Store copy: "IARC / Play Store: 9+."
- **Harm:** The same policy says a typed pilot name is "visible to all players" and that the co-op server "sees your device's IP address". Dana reads "no personal data" next to that as a contradiction. The policy and store doc say 9+ for Play, but Play shows 13+. A parent who sees 13+ on Play and 9+ in the policy assumes nobody is checking.
- **Fix:** Summary: "No accounts, no ads, no tracking. A nickname you choose is public on the leaderboard." Children section: state both ratings and why ("Apple 9+. On Google Play the game is listed for 13+ because of online play with other players."). Fix the Play line in APP_STORE_COPY.md.
- **Display-only?** Yes (text).

### 5. Play stats are ON by default for a child
- **Frame:** tall/09_settings.jpg.
- **Exact text:** "PLAY STATS: ON" / "Play stats help us make the game better. They never include your name. No account, no ads." / "Player ID: 8c46da4a".
- **Harm:** Low real harm (random ID, no name), and the text is clear and honest. But for an under 13 audience a privacy parent expects off by default or a first-launch question. The device model, OS and language go with each batch.
- **Fix:** Ask once at first launch ("Send anonymous play stats to help us balance the game? YES / NO"), or default OFF.
- **Display-only?** No.

### 6. One phone, two children: one save, one pilot name
- **Frame:** tall/128_new_game_confirm.jpg, tall/80_start_with_continue.jpg, tall/05_first_launch_name_prompt.jpg.
- **Exact text:** "What should we call you? This is your name on the leaderboard."
- **Harm:** Priya's younger son taps NEW GAME and wipes the older one's run. Both share one leaderboard name and one best score, which causes fights. Not a safety issue, but it decides "keep or delete" in a shared-phone home.
- **Fix:** Two or three pilot slots on the start screen. Short term: the new game confirm should name what is lost ("This ends ACE_PILOT's run at sector 15").
- **Display-only?** The clearer confirm text is display-only; slots are not.

### 7. Shop words and a few strings still sound like spending real money
- **Frame:** tall/72_shop_top.jpg (good overall); strings.csv for the rest.
- **Exact text:** In the shop frame: "BUY 240", "GOOD PICK", "Ahhh, a discerning pilot. I have just the thing." Good: "Earn coins by flying. Never real money." Strings not seen in these frames but present: "BUY  $%d", "FUNDS: $%d", "JACKPOT! +$%d", "Step right up... credits in, firepower out!", "You're really going for it today, aren't you?". Hebrew: "FUNDS" is "כסף" (money), and coins are "קרדיטים" (credits) while the icon is a coin.
- **Harm:** Marcus relaxes once he reads "Never real money." But a dollar sign or "money" anywhere, plus a salesman praising the child for spending, looks like the games that cost him money. Mixed words (coins, credits, money) confuse a young Hebrew reader.
- **Fix:** One word everywhere: "coins" (Hebrew "מטבעות"). Remove every "$" from player-facing strings. Soften the salesman lines that praise spending.
- **Display-only?** Yes.

### 8. Sharing codes pushes the child to message people outside the app
- **Frame:** tall/34_coop_friend_room_code_qr.jpg, challenge flow tall/20 to 23.
- **Exact text:** "COPY INVITE", "INVITE COPIED. SEND IT TO YOUR FRIEND!", "Code copied. Send it to a friend!", invite text "Join my Skybreaker co-op run! Room code: ..." with a link.
- **Harm:** Small. The code carries no personal data. But a child pasting an invite link into a group chat can pull in people they do not know, and the room is open to whoever has the code for about 10 minutes.
- **Fix:** Add a small line under the QR: "Only share this with friends you know." Show the joining pilot's name and let the host accept or cancel before the run starts.
- **Display-only?** The line yes; host accept no.

### 9. Game over pushes PLAY AGAIN; no break point
- **Frame:** tall/103_game_over.jpg.
- **Exact text:** "PLAY AGAIN" (big yellow), "MAIN MENU" (blue), "NEW BEST! 84,251".
- **Harm:** Ruth sees the standard "one more go" loop with no natural stop. In co-op, "YOUR PARTNER CAN RESCUE YOU" and a partner who needs you make it harder for a parent to say "now stop".
- **Fix:** Optional play-time reminder in Settings (30 / 60 minutes). Make MAIN MENU equal weight to PLAY AGAIN.
- **Display-only?** Button weight yes; reminder no.

### 10. "No ads" is said only in small print in Settings
- **Frame:** tall/09_settings.jpg, tall/113_start_full_menu.jpg, Hebrew sheet tall-he_1.jpg (02_settings).
- **Exact text:** "No account, no ads." (Settings footer only).
- **Harm:** Low. No ads were seen in any frame, which is what counts. A Hebrew parent scanning the start screen sees no promise; the store copy carries it in English.
- **Fix:** Nothing urgent. Optionally one line on first launch or an "About" row: "Free. No ads. No purchases."
- **Display-only?** Yes.

### What works (keep it)
- Name prompt: "Everyone can see this name. Use a nickname, not your real name." plus LATER and the default Pilot-XXXX (tall/05). Every parent liked this.
- Leaderboard: "Hold a name or tap the flag to report it." with a flag on each typed name (tall/16).
- Shop: "Earn coins by flying. Never real money." right under the coin count (tall/72), translated in Hebrew.
- Privacy policy: plain, specific, names the servers, no third-party SDKs, deletion by player ID.
- No chat and no free text between players (policy). This is the single strongest point for co-op.

## What each parent said

**Dana (privacy tech worker).** "The policy is better than most: no SDKs, named servers, deletion by ID. Then the summary says no personal data while a typed name is public and the co-op server sees our IP. Stats are on by default for a kid. And there is no switch to turn the online part off, so I am at a 5."

**Marcus (burned by in-app purchases).** "No store screen, no gems for cash, and the shop says Never real money. That is what I needed. The frog praising my son for spending and a dollar sign in a few places still makes me twitch. I would let him keep it, and I would check the purchase history next month."

**Priya (two boys, one phone).** "The little one will press NEW GAME and erase his brother's run, and they share one name on the board. That is a fight every evening. The random partner button also worries me for the 7 year old. Profiles and an online switch would get a yes."

**Michal (Hebrew speaker).** "The Hebrew looks complete and the shop says it is not real money, good. But money, credits and coins are three different words for the same thing. PLAY NOW says join another pilot and does not tell me it is a stranger or a computer. I needed my older daughter to explain the store page."

**Ruth (screen time, strangers).** "The biggest button in co-op puts my 8 year old with someone she does not know, and I cannot turn it off. If the partner might be a computer, say so on the screen. Google says 13 and up, the game says 9. Until there is an online off switch it goes."
