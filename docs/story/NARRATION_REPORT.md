# Foreign-language narration report (28/11)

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
