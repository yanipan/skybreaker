# Skybreaker translation brief (22/11/2026)

Game: Skybreaker, a mobile vertical space shoot-'em-up (portrait). Players: kids 8+ and adults.
Tone: arcade, punchy, heroic sci-fi; short and clear. Story: a lone pilot answers a distress
signal, fights pirates and an alien swarm across 24 sectors, discovers "the Skybreaker".

Input: i18n/source.json = list of {key, context}. The key IS the English text.
Output: i18n/tr/<code>.json = one JSON object {english_key: translation} with EVERY key.

Hard rules (a script checks them):
1. Placeholders must survive exactly, same count, same ORDER: %d %s %02d %% etc.
   GDScript cannot reorder them, so phrase the sentence so the order still works.
2. Keep line breaks (\n) where the English has them (story captions: same number of lines,
   each line roughly as long as the English line).
3. Keep symbols as they are: ★ · » « > < [ ] ( ) $ ✕ and spacing runs like "  ·  ".
4. Keep "SKYBREAKER" and "SHIMONSTER" in Latin letters, untranslated (brand names).
5. ALL-CAPS English -> ALL CAPS in languages that have case. Scripts without case: normal.
6. Context "SHORT" = a small button/label: keep it as short as the English or shorter
   (abbreviate if needed). Single letters P / B / M = Phaser / Beam / Missile button letters:
   use the first letter of your translated weapon name (one character) or keep P/B/M.
7. Keep keys that are only symbols/numbers unchanged.

Glossary (use consistently):
- Phaser (rapid bullet weapon), Plasma Beam / Beam (laser), Homing Missiles / Missile,
  Torpedo / TORP (big bomb), Shield, Hull, Energy Cell, Thrusters / Engine, Sidekick
  (wingmate ship), Starbase (shop station), Sector (a level), Credits/money shown as $.
- Co-op (two players together), Pilot (the player), Leaderboard, Room code.
- Boss names: translate the meaning so kids understand it (e.g. HORNET QUEEN, IRON TORTOISE,
  HIVE MOTHER, CRYSTAL PRISM, VOID REAPER, NULL ARCHON, THE HERALD); "THE SKYBREAKER" keeps
  the word SKYBREAKER.
- Combo callouts (NICE!, GREAT! ...): short exclamations, natural in your language.

Write natural, native text, not word-for-word. Valid JSON, UTF-8, no comments.
