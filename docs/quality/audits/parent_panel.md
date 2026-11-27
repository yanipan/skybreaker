# Skybreaker parent panel (simulated)

**SIMULATED PERSONAS, NOT REAL PARENTS.** Five invented parents, written by Claude on 27/11/2026 from the baseline frames (`docs/quality/baseline/screens/tall/`, sheets `tall_1..10`), `docs/PRIVACY_POLICY.md`, `docs/APP_STORE_COPY.md` and the in-game text in the code. The game was not run. Treat this as a list of hypotheses to check with real parents, not as evidence of what parents think.

Store facts used: Apple 9+, Google Play target audience 13+. Frame numbers are `screens/tall/NN_*.jpg`. Frame 05 is the first-launch name prompt as shown in release builds (forced in the capture). On-screen dashes in the shopkeeper lines are written here as " - ".

## 1. Ranked findings

| # | Finding | Screen / frame | Evidence (exact text) | Harm | Concrete fix | Size | Display-only? | Risk to saves or revenue |
|---|---|---|---|---|---|---|---|---|
| 1 | In-game money is shown as US dollars, and nothing in the game says it is not real money | Shop 72, 73, 76; HUD 58, 103 | "FUNDS: $18450", "BUY $255", "BUY $610", "YOU KEEP $2125 (HALF YOUR FUNDS)" | 4 of 5 parents first thought these were real-money purchases. A child may ask a parent to "buy" an upgrade. Undercuts the "free, no IAP" promise | Swap the "$" for a credits icon or "CR" (the shopkeeper already says "credits"). Add one line under FUNDS: "Earned by flying. Never real money." | medium (20 languages, store screenshots) | yes | Saves: none (money is an int). Revenue: none today. Store screenshots with $ need a re-shoot |
| 2 | Start-screen key art is a frog king in a royal robe with a "$" belt buckle on piles of banknotes and gold coins; the shopkeeper frog throws banknotes over a treasure chest after a purchase | 04 (every start screen, also 80, 105), 73, 76 | Art, plus the shopkeeper's lines "Two for two - keep them coming!" (73) and "Step right up - credits in, firepower out!" (72) | Reads as a casino or slot machine to 3 of 5 parents before they see any gameplay. Also does not match the space story in the store listing | Re-paint the key art without cash and "$" (ship, star, title). Give the trader a crate of parts after a purchase, not flying bills | large (art) | yes | Saves: none. Brand recognition: the current icon/key art is already on the stores |
| 3 | Half of the computer partners in PLAY NOW use human-looking names with no "AI" tag, and the screen just before says nobody is there | 38, 37; `scripts/net/AiPilot.gd` lines 14-22, 101-103 | "NO PILOT FOUND RIGHT NOW", "Nobody else is looking for a partner at the moment." then a partner such as "Noa", "Tomer", "Mika92" | A parent cannot tell whether the child played with a stranger or a bot. When the parent learns it, the whole game looks deceptive. Store reviewers may treat it the same way | Always show the computer pilot as "VIPER · AI" and add "COMPUTER PILOT" on the PILOT FOUND screen. End the disguised-name experiment | quick | mostly (label text; `labelled` forced true) | Saves: none. Telemetry `pk` experiment ends |
| 4 | No way to turn off online features. Settings has only PLAY STATS. Score upload, leaderboard, challenge codes and PLAY NOW with strangers are always available | 09, 10, 25 | Settings rows: "LANGUAGE", "WEAPONS LEFT · STICK RIGHT", "JOYSTICK: ON", "VIBRATION: ON", "PLAY STATS: ON". Co-op: "PLAY NOW" | Cautious parents (US, Brazil, Israel) would delete the game rather than allow stranger matching | Add "ONLINE PLAY: ON/OFF" (hides PLAY NOW, stops score upload) and optionally "STRANGERS: OFF" (friend codes only). Mention it in the store text | medium | no (gates network calls) | Saves: none. Smaller leaderboard and Play Now pool |
| 5 | First-launch name prompt does not warn against real names; the warning exists only in the privacy policy | 05, 24 | "WELCOME, PILOT / What should we call you? This is your name on the leaderboard. 3-16 letters, numbers or _" | A 7 to 9 year old types their first name (and age, "Noa2017"). Visible to all players and to co-op partners | Add: "Everyone can see this name. Don't use your real name." Add a "RANDOM NAME" button (call signs like "Comet_42"). Keep LATER | quick | yes | none |
| 6 | Privacy text contradicts itself and the screens | PRIVACY_POLICY.md; settings 09 | Policy: "Skybreaker does not collect any personal data." and "We do not collect ... any free text" while the pilot name is free text, public and stored. Settings: "No name, no account, no ads." while the leaderboard shows "ACE_PILOT". Policy "Children": "Skybreaker is rated 9+" while Play says 13+. Stats go to "englishapp.shimonster.com", developer "Origami Solutions" | The Israeli dad reads it and stops trusting the rest | Rewrite: pilot name is chosen text, public, filtered, deletable. Settings line: "Play stats are sent without your pilot name." State both ratings. Explain the server name | quick | yes (text) | none |
| 7 | Store listing and ratings do not match what the child sees | APP_STORE_COPY.md vs 25, 34, 37 | Keywords "singleplayer, ... offline", tag line "Fly alone." No word about co-op or playing with strangers. Copy says "IARC / Play Store: 9+" but Play is 13+. `COOP_STORE_NOTES.md` ("Users interact should be answered yes") is not applied | Parent who checked the listing feels misled on first CO-OP tap. A 7 year old (persona 1) is under both ratings already | Apply COOP_STORE_NOTES: description line about co-op, "users interact: yes" on both stores, align the rating text, remove "offline" and "Fly alone" | quick | yes (store text) | Rating could change. No save risk |
| 8 | Shopkeeper jokes are about the player's wallet and spending | 72, 73, 76; `StarbaseShop.gd` 125-160 | "I would marry your wallet if it were legal.", "My quarterly bonus thanks you.", "Come back when the wallet is heavier!", "I take cash, not promises." | Teaches spend-more talk; with the $ prices it reinforces "real money" | Rewrite to in-world credits and ship talk ("Your hull thanks you"), drop "wallet" and "cash" | quick (20 languages) | yes | none |
| 9 | Gambling words in play | `Player.gd` 412 (not in a captured frame), coin luck in `Pickup.roll_coin_value` | "JACKPOT! +$%d" popup on a lucky drop | Two parents call "jackpot" + coin piles + key art a slot-machine feel. There is no real gambling (no wager, no loot box) | Rename to "BONUS! +%d". Keep the luck roll | quick | yes | none |
| 10 | When the child cannot afford something, nothing says how to get more | 76 | Greyed "$485", "$610", trader line "Two for two - keep them coming!" | Child asks parent for money; parent assumes a paywall | Add under FUNDS when broke: "Earn more credits in the next sector." | quick | yes | none |
| 11 | Reporting exists only for leaderboard names, not for a co-op partner | 16, 17, 36 | "Tap a name to report it." and REPORT NAME dialog (good). Co-op room screen shows "NovaQueen" with only CANCEL | Parent cannot act on a bad name met in co-op | Tap partner name to report on room and result screens, reuse the dialog | medium | no | none |
| 12 | One save and one pilot name per phone | 04, 05 | Single NEW GAME / CONTINUE, one pilot name | Two siblings on one phone overwrite each other (persona 3) | Note only: pilot profiles are a large change | large | no | high (save schema) |
| 13 | No session stop point | 103, 38 | "PLAY AGAIN" right on GAME OVER, "KEEP SEARCHING" | Screen-time parent (persona 5) wants a natural end | Optional: none needed for store; a "sector cleared, good place to stop" line at act ends | quick | yes | slight retention risk |

What already reassures parents (keep it): the REPORT NAME dialog text "We review every report. Names reported by several players are removed automatically." (17); "LATER" on the name prompt (05); "There is no chat" (policy); name rule "3-16 letters, numbers or _"; PLAY STATS OFF switch and visible ID (10); co-op copy "Your solo run is kept as it is." (25); friend flow by code and QR (34).

## 2. Scores (out of 10, simulated)

| Parent | Trust | Clarity: ads | Clarity: purchases / what is paid | Online safety | Let child keep it |
|---|---|---|---|---|---|
| 1. Jessica, US, son 7 | 4 | 5 | 3 | 3 | 3 |
| 2. Gareth, UK, daughter 10 | 7 | 6 | 7 | 6 | 8 |
| 3. Fernanda, Brazil, 8 and 12 on one Android | 5 | 5 | 3 | 4 | 5 |
| 4. Amit, Israel, son 9 | 6 | 7 | 7 | 4 | 6 |
| 5. Grace, Chinese-American, daughter 13 | 5 | 6 | 4 | 6 | 4 |
| **Average** | **5.4** | **5.8** | **4.8** | **4.6** | **5.2** |

## 3. Each parent's notes (each answered alone, before the summary)

### Parent 1: Jessica, US mother of a 7 year old boy, cautious about online contact

- **First 2 minutes:** "The first thing on the screen is a frog in a king's robe sitting on stacks of cash (04). Then it asks him 'What should we call you?' (05). He typed his first name before I could say anything."
- **Worries:** "'This is your name on the leaderboard' (05): so strangers see his name. CO-OP has 'PLAY NOW' (25) and then 'PILOT FOUND' (37). Who is that? Then in the shop 'BUY $255' (72). I grabbed the phone to check my Apple ID."
- **Reassures:** "'LATER' on the name screen. 'Tap a name to report it.' (16). No chat."
- **Unclear:** "Whether the dollars are real. Whether 'PLAY NOW' puts him with an adult."
- **Answers:** No ads / nothing to buy clear? "No. I never saw 'no ads' unless I opened Settings ('No name, no account, no ads.', 09). Nothing ever says 'no purchases'." Shop look like real money? "Yes, 100%. Dollar signs, a frog with money." Name prompt safe? "No, it should tell kids not to use their real name." Turn off online? "I looked in Settings. Only 'PLAY STATS'. No." Stats note understandable? "'Anonymous play stats help balance the game.' OK. 'ID 3c97cb93' means nothing to me." Art put off? "Yes, the cash pile." Gambling? "Feels like a slot machine screen." Rating match? "He's 7, it's 9+, my mistake. But nothing on the store said he'd meet strangers."

### Parent 2: Gareth, UK father of a 10 year old girl, gamer himself

- **First 2 minutes:** "Proper shmup. Fire wheel, torpedoes, combo text 'x5 ON FIRE!' (58). Shop with upgrades between sectors, classic."
- **Worries:** "The frog-on-money art is cringe and looks like a mobile casino. 'JACKPOT!' popups are a bit much. Play Now with randoms at 10 is fine if there's no chat, but I'd want to know if the partner is a bot."
- **Reassures:** "'FUNDS: $18450' after one sector tells me it's play money, real IAP shops never give you 18 grand. GAME OVER says 'YOU KEEP $2125 (HALF YOUR FUNDS)' (103), clearly in-game. Store page: 'No ads. No loot boxes. No energy meters. No in-app purchases.'"
- **Unclear:** "Whether co-op partners can see anything but the name."
- **Answers:** No ads / nothing to buy clear? "To me yes, from the store page and the numbers. My daughter wouldn't know." Shop look real? "To a kid, maybe. I'd change $ to credits." Name prompt? "Fine for her, she uses a gamer tag. Add a warning anyway." Turn off online? "No switch I can find. Not a dealbreaker for me." Stats note? "Clear enough." Art? "Off-putting, not a dealbreaker." Gambling? "No real gambling, just the word 'JACKPOT' and the cash art." Rating? "9+ fits the violence. 13+ on Play is stricter than what I see."

### Parent 3: Fernanda, Brazilian mother of an 8 and a 12 year old sharing one Android phone

- **First 2 minutes:** "The 12 year old set the pilot name, then the 8 year old started a new game over his brother's run and they fought. The shop shows dollars, which is expensive for us."
- **Worries:** "'BUY $610' (72): in Brazil dollars mean real foreign money. 'Come back when the wallet is heavier!' and 'I take cash, not promises.' (shopkeeper). The little one asked me for money. 'PLAY NOW' with a stranger, and the name is free text."
- **Reassures:** "It's in Portuguese automatically ('LANGUAGE: AUTO', 09). No ads at all, which is rare on Android."
- **Unclear:** "Why Play Store says 13+ but the game says 9+ in the privacy page. Which of my children it is for."
- **Answers:** No ads / nothing to buy clear? "No ads: I noticed none, so yes in practice. Nothing to buy: not clear, the dollar prices scared me." Shop real? "Yes, it looks like real dollars, and the frog throws bills (76)." Name prompt? "The older one could type his real name and school, nothing stops it." Turn off online? "Not that I can find." Stats note? "Fine, but it says 'No name' and then there is a name on the leaderboard." Art? "Money everywhere, I don't like it for an 8 year old." Gambling? "The coin piles and 'JACKPOT' look like the tiger slot game ads." Rating? "13+ on Play, so the 8 year old should not be on it, but nothing in the game looks 13+ except strangers."

### Parent 4: Amit, Israeli father of a 9 year old boy, tech worker, reads privacy text

- **First 2 minutes:** "Read Settings first: 'Anonymous play stats help balance the game. No name, no account, no ads. ID 3c97cb93' (09). Turned PLAY STATS OFF (10), good. Then read the policy."
- **Worries:** "Policy says 'does not collect any personal data' and 'We do not collect ... any free text', but the pilot name is free text, stored and public. Stats go to englishapp.shimonster.com, an English-learning domain, for a shooter by 'Origami Solutions'. Co-op: the server sees the IP. And in the code-free world I can't verify it, but 'your partner may be a computer-controlled pilot' while the screen says 'PILOT FOUND' (37). If some bots look like people, that is lying to my kid."
- **Reassures:** "No third-party SDKs, no ad IDs, deletion by emailing the ID, unsent stats deleted on OFF. Name filter plus 'Names reported by several players are removed automatically.' (17)."
- **Unclear:** "Is the score upload covered by PLAY STATS OFF? (It is not: leaderboard is separate.) No way to opt out of the leaderboard."
- **Answers:** No ads / nothing to buy clear? "Ads yes (Settings and policy 'no in-app purchases, no subscriptions and no ads'). Purchases clear only from the policy, not in the game." Shop real? "To me no, to a 9 year old yes." Name prompt? "Needs a 'not your real name' line on screen. It's in the policy only." Turn off online? "Only stats. I want an online switch." Stats note? "Understandable, but 'No name' contradicts the leaderboard name; 'ID' needs one word of why." Art? "Neutral." Gambling? "No wagering. 'JACKPOT' is just a word." Rating? "Content 9+, fine. With anonymous matching, 13+ on Play is more honest, and Apple should say users interact."

### Parent 5: Grace, Chinese-American mother of a 13 year old girl, strict on screen time and spending

- **First 2 minutes:** "24 sectors, a story, a shop. GAME OVER offers 'PLAY AGAIN' immediately (103). Play Now offers 'KEEP SEARCHING' (38). Nothing tells her to stop."
- **Worries:** "The shopkeeper: 'I would marry your wallet if it were legal.', 'My quarterly bonus thanks you.' That is teaching her to enjoy spending. Prices in $. 'JACKPOT!'. The start screen is literally a pile of money."
- **Reassures:** "Policy: 'In-game money is earned only by playing.' Store: 'No in-app purchases.' No card prompt ever appears. She's 13, so the Play rating fits."
- **Unclear:** "How long one run takes. Whether there is any way to buy later (a future update)."
- **Answers:** No ads / nothing to buy clear? "Clear on the store page, not in the game." Shop real? "It looks like real money and I don't want her to normalise it." Name prompt? "She is careful, but a warning should be on screen." Turn off online? "No. I would like Play Now with strangers off." Stats note? "Clear." Art? "Yes, the money art is the main thing I dislike." Gambling? "Not gambling, but the look and the word jackpot are close." Rating? "13+ matches what I see. 9+ on Apple seems young for random matching."

## 4. Group summary

- Everyone agrees there are no ads in practice; only one parent found the in-game "no ads" text, and it sits in a Settings footnote.
- The "$" prices plus the money art are the single biggest trust problem (findings 1, 2, 8, 9, 10). All are display-only and touch no save data.
- Online safety is the second problem: no online switch, no real-name warning on the name screen, and disguised AI partners (findings 3, 4, 5, 11).
- Text fixes in the policy, settings note and store listing (findings 6, 7) are quick and remove the contradictions a careful parent finds.
