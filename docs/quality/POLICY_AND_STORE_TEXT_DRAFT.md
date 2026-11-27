# Policy and store text draft

Draft for the owner, 27 November 2026. Nothing here is published. The live policy, the website, and both store listings are unchanged. Store console forms are NOT done.

Owner facts used: pilot names stay free text the player chooses; the game now advises a nickname; in-game coins are never bought with real money; no ads and no purchases; Apple age rating 9+; Google Play target audience 13 and up.

Code checked: `Telemetry.gd` (random install id, off switch, events), `Online.gd` (name, leaderboard, report), `LobbyApi.gd` and `server/lobby/lobby.js` (co-op rooms), `AiPilot.gd` (half the computer pilots use human-looking names), `QRScan.gd` (camera), `i18n/keys_q_online.txt` and `keys_q_menu.txt`, `server/telemetry/stats.php` (same id joined to the pilot name).

## 1. False or misleading sentences

23 rows. 22 are sentences. Row 19 is the App Store keyword field, which is not a sentence. The same policy sentence is listed twice when it is in both files.

| # | Where | Sentence as published | Why it is false or misleading today | Corrected sentence |
|---|---|---|---|---|
| 1 | PRIVACY_POLICY.md:11 | Skybreaker does not collect any personal data. | The player types a pilot name. The game stores it and shows it on the public leaderboard. It can be a real name. | Skybreaker has no account. It does store the pilot name you type, and it shows that name on the public leaderboard. |
| 2 | privacy.html:68 | Skybreaker does not collect any personal data. | Same claim as row 1, on the public page. | Same correction as row 1. |
| 3 | PRIVACY_POLICY.md:21 | It is not derived from your device, your Apple or Google account, or any advertising identifier, and it is never combined with other data to identify you. | The id is random, and that part is true. The same id is stored with the pilot name and the scores. `stats.php` joins them. | This id is not your device id, not your Apple or Google account, and not an advertising id. We store the same id with your pilot name and your scores. |
| 4 | privacy.html:76 | It is not derived from your device, your Apple or Google account, or any advertising identifier, and it is never combined with other data to identify you. | Same claim as row 3, on the public page. | Same correction as row 3. |
| 5 | PRIVACY_POLICY.md:22 | Game events: game started, sector cleared, ship destroyed, game over, starbase purchase, app sent to the background, return to menu, settings changed. | The game also sends session start, co-op start and co-op end. Co-op events include whether the partner was a computer, and whether that computer used a human-looking name. | Game events include session start, run start, sector cleared, ship destroyed, game over, starbase purchase, app backgrounded, return to menu, settings changed, co-op start and co-op end. |
| 6 | privacy.html:77 | Game events: game started, sector cleared, ship destroyed, game over, starbase purchase, app sent to the background, return to menu, settings changed. | Same list as row 5, on the public page. | Same correction as row 5. |
| 7 | PRIVACY_POLICY.md:23 | Game state at those moments: sector, score, in-game money, weapon levels, torpedoes, energy cells, shield and speed upgrades, how long each weapon was fired, time spent in the sector, lives, kills. | Those fields are sent. The batch also includes damage taken, the equipped weapon, frame rate, adaptive difficulty and best combo. | With those events we also send sector, score, in-game money, lives, kills, damage taken, weapon levels, the equipped weapon, fire time per weapon, torpedoes, energy cells, shield, speed, time in the sector, frame rate, adaptive difficulty and best combo. |
| 8 | privacy.html:78 | Game state at those moments: sector, score, in-game money, weapon levels, torpedoes, energy cells, shield and speed upgrades, how long each weapon was fired, time spent in the sector, lives, kills. | Same list as row 7, on the public page. | Same correction as row 7. |
| 9 | PRIVACY_POLICY.md:26 | We do not collect your name, email, phone number, contacts, location, photos, IP-based location, advertising identifiers, or any free text. | Play statistics omit the pilot name. The sentence reads as if the app collects no name at all. The pilot name is text the player chooses. | Play statistics do not include your email, phone number, contacts, location, photos, advertising id, or your pilot name. Your pilot name is collected separately, as described under Pilot names. |
| 10 | privacy.html:81 | We do not collect your name, email, phone number, contacts, location, photos, IP-based location, advertising identifiers, or any free text. | Same claim as row 9, on the public page. | Same correction as row 9. |
| 11 | PRIVACY_POLICY.md:38 | When no other player is available your partner may be a computer-controlled pilot. | Play now does this. Half of those computer pilots use a human-looking name and are not marked as a computer (`AiPilot.gd`). | If you tap Play now and no other player is waiting, your partner is a computer-controlled pilot. Half of those computer pilots use a human-looking name and are not marked as a computer. |
| 12 | privacy.html:89 | When no other player is available your partner may be a computer-controlled pilot. | Same claim as row 11, on the public page. | Same correction as row 11. |
| 13 | PRIVACY_POLICY.md:38 | There is no chat and no free text between players: partners only see each other's pilot name. | There is no chat. Partners also see the ship's position, what you shoot and your score. The same paragraph already says that. | There is no chat. During the run your partner sees your pilot name, your ship's position, what you shoot and your score. |
| 14 | privacy.html:89 | There is no chat and no free text between players: partners only see each other's pilot name. | Same claim as row 13, on the public page. | Same correction as row 13. |
| 15 | PRIVACY_POLICY.md:54 | Skybreaker is rated 9+. | Apple is 9+. Google Play's target audience is 13 and up. This policy covers both stores. | On the Apple App Store Skybreaker is rated 9+. On Google Play the target audience is 13 and up. |
| 16 | privacy.html:106 | Skybreaker is rated 9+. | Same claim as row 15, on the public page. | Same correction as row 15. |
| 17 | PRIVACY_POLICY.md:54 | It collects no personal data from anyone, including children; the anonymous statistics described above cannot identify a player. | A child can type a real name and it is published. The same install id is kept with that name. | We do not ask for a child's email, phone number or account. A pilot name is still stored and shown publicly, so use a nickname. Play statistics do not contain the name, but the same install id is kept with the name. |
| 18 | privacy.html:106 | It collects no personal data from anyone, including children; the anonymous statistics described above cannot identify a player. | Same claim as row 17, on the public page. | Same correction as row 17. |
| 19 | APP_STORE_COPY.md:30 | shmup,shooter,arcade,retro,space,vertical,singleplayer,bullet hell,story,offline | The game has online leaderboards, friend challenges and co-op. It is not single-player only and not offline only. | shmup,shooter,arcade,retro,space,vertical,co-op,bullet hell,story,online |
| 20 | APP_STORE_COPY.md:91 | No ads, no account, no tracking. | No ads and no account are true. The game sends play statistics to our server. "No tracking" hides that. | No ads, no account, and nothing to buy. The game sends anonymous play statistics, and you can switch them off. |
| 21 | APP_STORE_COPY.md:95 | Fly alone. | Co-op is in the game: a friend, another player, or a computer pilot. | Fly solo, or fly with a partner. |
| 22 | APP_STORE_COPY.md:108 | Free. No ads, no IAP, no tracking, just a game. | No ads and no purchases are true. "No tracking" is not. | Free. No ads and no purchases. Anonymous play statistics have an off switch in Settings. |
| 23 | APP_STORE_COPY.md:115 | IARC / Play Store: 9+. | Google Play's target audience is 13 and up. Apple 9+ (the next line in that file) is right. | Google Play target audience: 13 and up. Apple App Store: 9+. |

Sentences checked and left as they are: no account, no ads, no third-party analytics SDKs, local saves, the random id is not a device id or an advertising id, the off switch, the 3 to 16 character name rule, public leaderboard, name reports, challenge codes, room data dropped when the run ends, room codes about 10 minutes, IP used to deliver co-op traffic and not stored with that game data, camera only for a friend's QR code, no purchases, in-game money earned by playing.

## 2. Corrected privacy sections

Replace these sections in `docs/PRIVACY_POLICY.md` and `docs/privacy.html`. Other sections stay.

### Summary

Skybreaker has no account, no ads and no in-app purchases. In-game coins are earned by playing and are never bought with real money. The app does not include a third-party advertising or analytics SDK.

Two things leave the phone for our servers. The game sends anonymous play statistics, and you can switch that off. If you type a pilot name, we store that name and show it with your scores on the public leaderboard. The name screen says: "Everyone can see this name. Use a nickname, not your real name."

### Anonymous gameplay statistics

When Play stats is on, the game sends small batches of events to a server we operate at englishapp.shimonster.com. We use them to see how the game is played and to balance it, for example which sector is too hard. Open Settings on the start screen and set Play stats to OFF to stop. Anything not yet sent is deleted from the phone at that moment. To delete statistics already sent, email us the short player id shown on the Settings page.

Each batch contains:

- A random install id, created on first launch. It is not your device id, not your Apple or Google account, and not an advertising id. The same id is used for the leaderboard and for co-op. We store it with your pilot name and your scores. The statistics batch itself does not include your pilot name. The Settings note says the same thing: play stats never include your name.
- Game events: session start (which control side you use, and whether the joystick is on), run start, sector cleared, ship destroyed, game over, starbase purchase, the app sent to the background, return to menu, settings changed, co-op start and co-op end. Co-op start and co-op end include whether the partner was a person or a computer, and whether a computer partner was shown with a human-looking name. Co-op end also includes a short reason chosen by the game, such as a lost connection. That reason is not text you type.
- Game state on those events: sector, score, in-game money, lives, kills, damage taken, weapon levels, the equipped weapon, how long each weapon was fired, torpedoes, energy cells, shield, speed upgrades, time in the sector, frame rate, the adaptive difficulty level, and your best combo.
- Technical context on the batch: app version, platform (iOS or Android), OS version, device model name, and the device language.

The batches do not include your email, phone number, contacts, location, photos, or an advertising id. We do not sell this data, we do not share it with advertisers, and we do not use it to follow you across other apps or websites. It is kept for up to 24 months. The server does not store IP addresses with the statistics.

### Pilot names and leaderboards

You choose the pilot name. It stays free text, inside a fixed shape: 3 to 16 characters, letters, numbers and underscore only. We do not replace it with a generated legal name. The game asks you to use a nickname, because everyone can see it.

Until you choose one, you appear as Pilot-XXXX. If you finish a run while online, your score is sent to our server so it can appear on the public leaderboard and be used for friend challenges. Each score is stored with your random install id, the sector you reached, the wave seed of the run and the time it was played, so the server can check that the score is genuine. Your pilot name and best scores are visible to all players.

Names are checked by an automatic filter. Any player can report a name from the leaderboard (hold the name, or tap the flag). We remove or reset names that are offensive or impersonate someone. A name reported by several players is reset automatically. To have your name or scores removed, email us the short player id on the Settings page.

A challenge code (6 characters) lets a friend replay the same waves and see your pilot name and score. The code itself is not your name.

### Co-op

When you play co-op, our game server receives your pilot name, your ship's position, what you shoot and your score, and your partner sees them for that run. The server also receives the same random install id, so it can tell the two players apart. This room data is kept for the run and is not stored after the run ends. The server sees your device's IP address while the run lasts, only to deliver the game traffic. That address is not stored with the game data. Room codes expire after about 10 minutes.

There is no chat.

A friend you invite with a room code or a QR code is that friend. If you tap Play now and no other player is waiting, your partner is a computer-controlled pilot. Half of those computer pilots use a human-looking name and are not marked as a computer. The other half are shown with a call sign and the letters AI.

### Camera

Unchanged in substance, repeated here so this draft states it. The camera is asked only when you tap Scan QR code. It reads a friend's room code from their screen. The picture is processed on your phone. It is never saved and never sent.

### Children

On the Apple App Store, Skybreaker is rated 9+. On Google Play, the target audience is 13 and up. We do not ask for a child's email, phone number or account. The pilot name is still chosen by the player and shown publicly, so it should be a nickname. Play statistics use the random install id and do not contain the name. That same id is kept with the name on our server.

### Price and purchases

Skybreaker is free. It has no in-app purchases, no subscriptions and no ads. In-game coins are earned only by playing. They are never bought with real money.

## 3. Corrected store lines

Limits from `APP_STORE_COPY.md`: subtitle 30 characters, Play short description 80, keywords 100, full description about 4000. Counts below include spaces and punctuation. The rest of the long description can stay, including "No ads. No loot boxes. No energy meters. No in-app purchases."

App Store subtitle, 27 of 30. The old line "One pilot. Forty years silent." is story flavor and is not one of the false sentences. Use this if the subtitle should show co-op:

```
Solo or co-op space shooter
```

Play short description, 64 of 80:

```
Hand-painted space shooter. Solo or co-op. No ads. No purchases.
```

Keywords, 72 of 100. Replaces row 19:

```
shmup,shooter,arcade,retro,space,vertical,co-op,bullet hell,story,online
```

Add near the top of the full description, both stores:

```
NEW: TWO-PLAYER CO-OP. Fly the sectors with a friend, or tap Play now. If no other player is waiting, Play now gives you a computer pilot. Half of those computer pilots use a human-looking name. Solo play stays, and your solo run is kept.
```

Replace the "What's inside" online bullet:

```
• Optional online leaderboards, friend challenges, and two-player co-op
```

Replace the PRIVACY block (this also replaces "No ads, no account, no tracking."):

```
No ads, no account, nothing to buy. In-game coins are earned by playing and are never real money. The game sends anonymous play statistics (a random install id). You can switch them off in Settings. If you set a pilot name, everyone can see it on the leaderboard. Use a nickname. Co-op lets you fly with a friend or with a pilot found for you. That pilot may be a computer, and half of the computer pilots use a human-looking name. Privacy policy: https://yanipan.github.io/skybreaker/privacy.html
```

Replace the closing line (this removes "Fly alone."):

```
Answer the signal. Fly solo, or fly with a partner. Come home different.
```

Replace the What's New tracking line:

```
• Free. No ads and no purchases. Anonymous play statistics have an off switch in Settings.
```

Replace the age-rating note in `APP_STORE_COPY.md`:

```
Google Play target audience: 13 and up. Apple App Store: 9+. Mild cartoon violence (lasers and missiles against alien ships, no blood, no gore). Players can meet others in co-op and can see pilot names on a leaderboard. There is no chat.
```

## 4. Store console declarations

NOT DONE. These are not submitted. The owner changes them by hand in App Store Connect and Play Console. This draft does not log in and does not send a form.

- Apple App Privacy labels. Do not leave "Data Not Collected". Declare the play statistics (usage / product interaction), the random install id (an id the game creates, not the advertising id), and the pilot name as user content shown on the public leaderboard. The same install id is stored with the name, so do not describe those as impossible to connect. Co-op sends name, position, shots and score for the run only. Camera photos are not collected: on-device QR scan, never stored, never sent. Do not declare a purchase or a payment. In-game coins are not real money.
- Google Play Data safety. Declare the same collections: app interactions, the random install id, and the pilot name as public user-generated content. Say that a player can type a real name into that field, so review whether Play's "Name" type applies. Stats have an off switch. Data is not sold. No ads and no purchases, so do not declare financial info. Camera: optional, to scan a friend's QR code, processed on the device, not stored.
- Content rating and target audience. Google Play target audience: 13 and up. Apple age rating: 9+. On both forms, answer that users can interact with other people (co-op and public pilot names). There is no chat. The only text a player publishes is the pilot name, which has a filter and a report control. User-generated content and online multiplayer answers need to match that. Do not answer the Play questionnaire as 9+.
- Apple App Review notes. NOT DONE. Tell the reviewer: tap CO-OP, then PLAY NOW. If no other player is waiting, a computer pilot joins after a short wait. Half of those computer pilots use a human-looking name and are not marked as a computer. A friend joined by code or QR is a person. The lobby has to be reachable from Apple's network.
