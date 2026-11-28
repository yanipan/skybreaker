# Foreign-language narration report (28/11, second pass with Google Chirp3-HD)

**No person has listened to any of these files.** Everything below is measured (ffprobe, ffmpeg silencedetect/volumedetect, Whisper large-v3-turbo transcription). English files were not touched.

## Second pass (28/11 evening): Google Cloud TTS Chirp3-HD
All 19 languages now have all 23 beats (437 files); none falls back to English. Every installed file passes the checks (length <= 1.6x English and <= 10 s, no gap > 1.2 s, loudness within 4 dB, not silent), re-measured after install.

**One Google cast for every language**, so a child who switches language hears the same character: Kai = Leda (youthful), Orbi = Zephyr (brightest) at speaking rate 1.08 (alt Autonoe), Pepper = Laomedeia (upbeat), Vex = Fenrir (excitable), Zibbo = Sadachbia (lively), Skybreaker = Charon, Null Archon = Orus (firm), Narrator = Puck. Chirp3-HD refuses the `pitch` parameter ("does not support pitch"), so Orbi is the lightest voice made a little faster, still not a robot. Chirp3-HD has no cmn-TW voice: zh_TW text is spoken by the cmn-CN voices (Whisper CER fine).

**How a role was decided** (every language generated with the full Google cast into a scratch folder, Whisper on every file, then per role vs the Inworld file): Google wins unless Inworld clearly measures better: a Google beat failed 3 attempts, Google CER worse by > 0.05, or Google length deviation from English worse by > 0.15. Then no two speakers of one cutscene may share a voice.

G = Google Chirp3-HD, I = Inworld.

| lang | KAI | ORBI | PEPPER | VEX | ZIBBO | SKYBREAKER | NULL ARCHON |
|---|---|---|---|---|---|---|---|
| th | all Google (no Inworld option) | | | | | | |
| vi | all Google (no Inworld option) | | | | | | |
| ar | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| de | G Leda | G Zephyr@1.08 | G Laomedeia | I Josef | G Sadachbia | G Charon | G Orus |
| es | G Leda | I Carmen | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| fr | G Leda | I Hélène | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| he | G Leda | I Yael | G Laomedeia | G Fenrir | G Sadachbia | I Eitan | G Orus |
| hi | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| id | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| it | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | I Lorenzo | G Charon | G Orus |
| ja | G Leda | I Asuka | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| ko | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| nl | G Leda | I Lore | G Laomedeia | G Fenrir | G Sadachbia | I Erik | G Orus |
| pl | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| pt_BR | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |
| ru | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | I Arkady | I Nikolai | I Dmitry |
| tr | G Leda | G Zephyr@1.08 | G Laomedeia | G Fenrir | G Sadachbia | I Arda | G Orus |
| zh_CN | I Jing | I Xiaoyin | G Laomedeia | G Fenrir | G Sadachbia | I Yichen | G Orus |
| zh_TW | I Jing | I Xiaoyin | G Laomedeia | G Fenrir | G Sadachbia | G Charon | G Orus |

Inworld kept, and why:
- de VEX (Josef): google failed a beat
- es ORBI (Carmen): google CER 0.099 vs 0.019
- fr ORBI (Hélène): google length off 0.322 vs 0.034
- he ORBI (Yael): google CER 0.314 vs 0.161
- he SKYBREAKER (Eitan): google length off 0.196 vs 0.021
- it ZIBBO (Lorenzo): google length off 0.25 vs 0.066
- ja ORBI (Asuka): google length off 0.347 vs 0.131
- nl ORBI (Lore): google CER 0.164 vs 0.0
- nl SKYBREAKER (Erik): google length off 0.328 vs 0.054
- ru ZIBBO (Arkady): google failed a beat
- ru SKYBREAKER (Nikolai): google CER 0.239 vs 0.0
- ru NULL ARCHON (Dmitry): google length off 0.175 vs 0.006
- tr SKYBREAKER (Arda): google length off 0.305 vs 0.111
- zh_CN KAI (Jing): google length off 0.311 vs 0.147
- zh_CN ORBI (Xiaoyin): google failed a beat
- zh_CN SKYBREAKER (Yichen): google CER 0.111 vs 0.056
- zh_CN ZIBBO: Google, override: Yichen would voice both Zibbo and the Skybreaker in the ending cutscene; CER equal (0.0)
- zh_TW KAI (Jing): google length off 0.28 vs 0.115
- zh_TW ORBI (Xiaoyin): google length off 0.377 vs 0.152

Characters sent to Google: about 26,700 (trial of all 17 languages plus th/vi and retries), well under the 300,000 budget.

Thai and Vietnamese: now Google for every role. Whisper CER median th 0.08, vi 0.03 (was 0.76 / 0.68 with English Inworld voices); the `_skip` markers are gone. Indonesian: full Google, CER median 0.09 -> about 0.02, length much closer to English (deviation 0.23-0.50 -> 0.02-0.15 per role).

Weak roles from the first pass: fr and it Kai/Pepper now Google (Orbi stays Hélène in fr; it Orbi is Google); zh Vex/Archon/Pepper Google, Zibbo Google; pt_BR Skybreaker is Charon, so Davi is only Vex now.

Replaced Inworld files are kept outside the repo in the session scratch folder (`narr/g/replaced/<lang>/`); they are lost if the scratch folder is cleared.

## Tool (`scripts/tools/narration_tts.mjs`)
- Cast entry `"Mia"` = Inworld (env `INWORLD_API_KEY`), `"google:Leda"` = Google Chirp3-HD, `"google:Zephyr@1.08"` = with a base speaking rate. Voice name sent: `<locale>-Chirp3-HD-<Voice>`, locale from a built-in map (zh_TW -> cmn-CN) or `"_google_locale"` in the cast.
- **Google credentials: env `GOOGLE_TTS_SA` = path of the service account JSON** (JWT -> bearer token in memory; the file and the token are never printed or written). Example: `GOOGLE_TTS_SA=/path/to/sa.json INWORLD_API_KEY=... node scripts/tools/narration_tts.mjs --lang th --force`.
- New flags: `--speaker KAI,ORBI` (only those beats), `--attempts N` (1-4), `--out-dir DIR` (trial runs to DIR/<lang>/). The run prints the Google characters used.
- `--dry-run` line format unchanged for QStoryTest (`voice google:Leda` for Google roles).

## Tests after the second pass
`godot --headless --import` clean; QStoryTest 103 passed, 0 failed; FinaleTest 0 failure(s).

## Longest accepted voice per beat after the second pass (all 20 languages)
| beat | speaker | CutsceneData s | English s | longest s | lang |
|---|---|---|---|---|---|
| 00_intro_01_sky_cracks | KAI | 6.0 | 3.32 | 4.60 | ja |
| 00_intro_02_orbi_legend | ORBI | 7.0 | 4.68 | 7.20 | es |
| 00_intro_03_vex_on_screen | VEX | 7.5 | 4.91 | 7.10 | zh_TW |
| 00_intro_04_kai_launch | KAI | 8.0 | 4.73 | 7.45 | ja |
| 01_act1_01_vex_practice_ship | VEX | 6.5 | 3.97 | 6.32 | nl |
| 01_act1_02_hat_in_sky | PEPPER | 8.0 | 4.86 | 7.02 | ja |
| 01_act1_03_pepper_follows | KAI | 8.0 | 5.75 | 8.96 | de |
| 02_act2_01_vex_in_window | ZIBBO | 7.0 | 4.99 | 6.06 | ja |
| 02_act2_02_zibbo_toaster | ZIBBO | 8.0 | 5.96 | 7.81 | es |
| 02_act2_03_blue_wins | KAI | 8.0 | 4.73 | 7.41 | th |
| 03_act3_01_vex_honey | VEX | 7.0 | 4.23 | 6.32 | nl |
| 03_act3_02_pepper_tow | PEPPER | 8.0 | 4.15 | 5.75 | ja |
| 03_act3_03_crystal_sky | KAI | 7.5 | 5.75 | 8.45 | nl |
| 04_act4_01_giant_found | ORBI | 7.5 | 5.69 | 8.37 | th |
| 04_act4_02_vex_snore | VEX | 6.0 | 3.55 | 5.59 | de |
| 04_act4_03_kai_goes_alone | KAI | 7.5 | 5.36 | 6.52 | th |
| 05_act5_01_both_flat | VEX | 7.0 | 4.62 | 5.19 | de |
| 05_act5_02_archon_offer | NULL ARCHON | 8.0 | 6.56 | 8.46 | ar |
| 05_act5_03_kai_refuses | KAI | 7.5 | 5.28 | 6.26 | ja |
| 05_act5_04_locks_fight | VEX | 6.0 | 4.15 | 5.29 | de |
| 06_ending_01_locks_open | SKYBREAKER | 6.5 | 5.15 | 5.95 | ja |
| 06_ending_02_sky_opens | ZIBBO | 7.0 | 4.70 | 6.40 | ja |
| 06_ending_03_next_race | VEX | 8.0 | 5.17 | 6.24 | es |

Five beats still run past their CutsceneData time (worst pepper_follows 8.96 s vs 8.0); the player holds the beat until the voice ends + 1 s.

---

# First pass (Inworld only), kept for the record

**No person has listened to any of these files.** Everything below is measured (ffprobe, ffmpeg silencedetect/volumedetect, Whisper large-v3-turbo transcription). English files were not touched.

## Voices per language (Inworld voice list, 411 voices)
Every Inworld voice is tagged with exactly ONE language; none is listed as multilingual. Native voices exist for:
ar 9, de 20, es 61, fr 4, he 5, hi 7, it 4, ja 4, ko 4, nl 4, pl 10, pt 23 (13 Brazilian), ru 21, tr 17, zh 6 (Mandarin, used for zh_CN and zh_TW).
**No voice at all for id, th, vi.** Descriptions never state gender: gender was inferred from the voice name.

## Casts (`scripts/tools/narration_cast/<lang>.json`, primary voice; alternates in the file)
| lang | KAI | ORBI | PEPPER | VEX | ZIBBO | SKYBREAKER | NULL ARCHON | NARRATOR |
|---|---|---|---|---|---|---|---|---|
| ar | Rania | Zaid | Mariam | Youssef | Rami | Tarek | Tarek | Omar |
| de | Annika | Jannik | Carina | Josef | Kilian | Florian | Matthias | Hendrik |
| es | Regina | Carmen | Lupita | Jordi | Benjamin | Rafael | Marc | Nacho |
| fr | Hélène | Hélène | Hélène | Mathieu | Étienne | Alain | Alain | Étienne |
| he | Noa | Yael | Yael | Oren | Amos | Eitan | Eitan | Oren |
| hi | Shreya | Meher | Seema | Aarav | Manoj | Manoj | Aarav | Manoj |
| it | Orietta | Orietta | Orietta | Lorenzo | Lorenzo | Gianni | Gianni | Lorenzo |
| ja | Asuka | Asuka | Hina | Satoshi | Haruto | Satoshi | Haruto | Satoshi |
| ko | Minji | Yoona | Minji | Hyunwoo | Hyunwoo | Seojun | Seojun | Seojun |
| nl | Katrien | Lore | Katrien | Lennart | Erik | Erik | Lennart | Lennart |
| pl | Wiktoria | Zuzanna | Paulina | Szymon | Szymon | Wojciech | Wojciech | Wojciech |
| pt_BR | Mariana | Larissa | Tatiana | Davi | Heitor | Davi | Murilo | Heitor |
| ru | Snezhana | Svetlana | Polina | Ruslan | Arkady | Nikolai | Dmitry | Lev |
| tr | Nehir | Ada | Ecrin | Baran | Murat | Arda | Serkan | Murat |
| zh_CN / zh_TW | Jing | Xiaoyin | Mei | Ming | Yichen | Yichen | Ming | Yichen |
| id | English cast (Mia, Pixie, Riley, Brick, Hamish, Russell, Hades, Carter) |
| th, vi | `_skip`: not generated, English voice plays |

Alternates actually used after retries: ar orbi_legend (Mariam), es blue_wins (Ximena), ja sky_opens (Satoshi).

### Weakest choices (listen to these first)
- **fr, it**: only one female voice (fr Hélène middle-aged, it Orietta calm adult) speaks Kai, Pepper AND Orbi. No child or squeaky voice.
- **zh_CN / zh_TW**: only two (assumed) male voices, both calm and polite (Yichen, Ming), for Vex, Zibbo, Skybreaker and Archon: no booming show-off, no jovial shopkeeper.
- **pt_BR**: no jovial male; Davi is both Vex and the Skybreaker.
- **hi**: Meher (Orbi) gender unclear; Manoj/Aarav cover four roles.
- **ko, nl, pl, he, ja**: few voices, so the same voice plays two characters (e.g. ko Minji is Kai and Pepper).
- **No language has a squeaky robot**; Orbi is a light young voice everywhere.
- **id**: English voices reading Indonesian. Whisper understands it well (median CER 0.09) but hears an English accent (detects "en").

## Acceptance (per file)
Duration <= 1.6 x English and <= 10 s, not silent, no internal silence > 1.2 s, mean volume within 4 dB of English. Post-processing on every translated file: lead/tail silence trimmed (0.08 / 0.25 s kept), gain matched to the English file (clamped +-8 dB, limiter), 48 kbps mono. Retry plan: same voice t0.5 (speaking rate 1.1 if it was too long), then alternate voice, max 4 attempts.

Result: 17 languages x 23 beats = 391 files accepted (375 first try, 13 second, 3 third). Max length ratio per language 1.15 (hi) to 1.59 (pt_BR).

## Fell back to English (files deleted)
- **th: all 23 beats.** 3 failed length after 4 tries; the 20 that passed length were unintelligible (Whisper CER median 0.76, mostly detected as English/Korean/Hindi).
- **vi: all 23 beats.** 1 failed length; the 22 others unintelligible (CER median 0.68, Whisper hallucinated YouTube phrases).
- Control: macOS `say` (Kanya th, Linh vi) on the same caption was transcribed almost perfectly, so the problem is the TTS, not Whisper. The model cannot speak Thai or Vietnamese with these voices. Both casts carry `_skip`, so `--lang all` will not regenerate them (`--cast` forces it).

## Transcription check (Whisper large-v3-turbo via mlx-whisper, every file, not a sample)
Character error rate vs the caption (punctuation and spaces removed, zh converted to simplified):
ar 0.08, de 0.00, es 0.00, fr 0.02, he 0.03, hi 0.09, id 0.09, it 0.00, ja 0.14, ko 0.08, nl 0.00, pl 0.02, pt_BR 0.00, ru 0.02, tr 0.04, zh_CN 0.00, zh_TW 0.05 (medians).
Every remaining file over 0.3 was checked by hand: they are the two beats with the Latin word **SKYBREAKER** inside non-Latin text (orbi_legend, giant_found) plus ja/hi spelling variants (kanji vs kana, Hindi heard as Urdu then forced to Hindi). No rambling or wrong-language output found in the 17 kept languages.
Translation note (not changed, outside this task): SKYBREAKER written in Latin capitals inside ar/ja/ko/zh/hi/ru text is pronounced unevenly (ar "sky way breaker", ja "SKYVカル"). Writing it in the local script would fix that.

## Longest accepted voice per beat (all 20 languages incl. English)
| beat | speaker | CutsceneData s | English s | longest s | lang |
|---|---|---|---|---|---|
| 00_intro_01_sky_cracks | KAI | 6.0 | 3.32 | 4.73 | pt_BR |
| 00_intro_02_orbi_legend | ORBI | 7.0 | 4.68 | 7.20 | es |
| 00_intro_03_vex_on_screen | VEX | 7.5 | 4.91 | 7.20 | zh_CN |
| 00_intro_04_kai_launch | KAI | 8.0 | 4.73 | 7.15 | id |
| 01_act1_01_vex_practice_ship | VEX | 6.5 | 3.97 | 6.17 | id |
| 01_act1_02_hat_in_sky | PEPPER | 8.0 | 4.86 | 7.68 | es |
| 01_act1_03_pepper_follows | KAI | 8.0 | 5.75 | 8.94 | id |
| 02_act2_01_vex_in_window | ZIBBO | 7.0 | 4.99 | 7.59 | ja |
| 02_act2_02_zibbo_toaster | ZIBBO | 8.0 | 5.96 | 9.34 | nl |
| 02_act2_03_blue_wins | KAI | 8.0 | 4.73 | 7.53 | pt_BR |
| 03_act3_01_vex_honey | VEX | 7.0 | 4.23 | 5.60 | id |
| 03_act3_02_pepper_tow | PEPPER | 8.0 | 4.15 | 5.57 | id |
| 03_act3_03_crystal_sky | KAI | 7.5 | 5.75 | 7.36 | id |
| 04_act4_01_giant_found | ORBI | 7.5 | 5.69 | 7.04 | pl |
| 04_act4_02_vex_snore | VEX | 6.0 | 3.55 | 5.59 | de |
| 04_act4_03_kai_goes_alone | KAI | 7.5 | 5.36 | 7.30 | id |
| 05_act5_01_both_flat | VEX | 7.0 | 4.62 | 6.51 | id |
| 05_act5_02_archon_offer | NULL ARCHON | 8.0 | 6.56 | 8.89 | ar |
| 05_act5_03_kai_refuses | KAI | 7.5 | 5.28 | 7.66 | es |
| 05_act5_04_locks_fight | VEX | 6.0 | 4.15 | 5.72 | pt_BR |
| 06_ending_01_locks_open | SKYBREAKER | 6.5 | 5.15 | 6.00 | es |
| 06_ending_02_sky_opens | ZIBBO | 7.0 | 4.70 | 6.74 | id |
| 06_ending_03_next_race | VEX | 8.0 | 5.17 | 7.12 | id |

Seven beats have a voice longer than their CutsceneData time (worst toaster 9.34 s vs 8.0); the player already holds the beat until the voice ends + 1 s, so `CutsceneData.gd` was not changed.

## Tool changes (`scripts/tools/narration_tts.mjs`)
`--lang <code>` loads `narration_cast/<code>.json` (values: voice or [primary, alternates]); `--cast` still overrides; `"_skip"` in a cast skips the language; `--dry-run` shows the chosen voice (6th cell: cast source + alternates); built-in acceptance + retries + delete-on-fail for translated lines (`--no-check` to turn off); `--report file.json`.

## Tests (28/11, after `godot --headless --import`)
- QStoryTest: 103 passed, 0 failed (one check failed first because the dry-run line format changed; fixed by keeping cell 3 as `voice <id>`).
- FinaleTest: 0 failure(s).

## Leftovers
Old-story narration files (e.g. `cutscene_00_intro_01_relay_station.mp3`) still sit in English and in the language folders; no current beat uses them. Not deleted.
