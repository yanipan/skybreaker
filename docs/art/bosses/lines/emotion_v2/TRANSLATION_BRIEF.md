# Boss lines v2 (emotion pass): translation brief

Source: `en_draft.json` in this folder. 8 boss pilots x 8 lines. Each line is `[text, emotion]`.
The owner loved the English: the goal is that every language keeps the SAME EMOTION, energy and comedy.

Output: `<lang>.json` in this folder, same structure: `{"ZUZU": [[text, emotion], ... 8], ...}` for the 8 drivers
(no `_cast`). Copy the emotion string unchanged (English, it is a voice direction, never spoken).

Slots: 1 entrance, 2 taunt, 3 hit by the player, 4 phase change (angrier), 5 second taunt,
6 the player just lost a life, 7 boss defeated, 8 happy ending cheer.

Rules:
1. Natural, spoken, kid-friendly (8 to 13) language a voice actor would shout. Not literal. No idioms that
   confuse kids, no insults, never mock the player's skill.
2. Keep each pilot's verbal habit in every line, localised the way the OLD translation in
   `../<lang>.json` did it (same sound word / habit word, e.g. Hebrew uses "בזז!" for "Bzz!"):
   ZUZU starts with the buzz sound word; BOLO starts with a long "Hmmm"; MIMI calls the player "little egg"
   (use the old translation's word); LUMI repeats one word twice like a mirror echo; DUSTY says "Shoo!";
   ARCHON starts with "Rule one:" (line 8: "NEW rule:"); TUBA honks; SKYBREAKER calls the players "little stars".
   Names: Captain Vex, Mama (Mimi calls herself Mama), Tuba, Iron Tortoise, Hornet Queen: use the old file's names.
3. Keep the bracket sound tags exactly as written in English: [gasp] [giggle] [chuckle] [sigh] [yawn]. They are
   not translated and stay at the same place (start, or the same point in the sentence).
4. Keep the emphasis: words in CAPS stay CAPS in languages that have case (Latin, Cyrillic, Greek); in scripts
   without case keep the word strong with "!". Keep "...", "?!", repeated words ("hurry, hurry, hurry").
5. Length: about the same number of syllables as the English, never more than 1.3x. These play during a fight.
6. Hebrew and Arabic: no niqqud/harakat except where needed to read a sound word. zh_CN simplified, zh_TW
   traditional (Taiwan wording). pt_BR = Brazilian. es = Latin American neutral.
7. Gender: ZUZU, MIMI, LUMI are female; BOLO, DUSTY, ARCHON, TUBA, SKYBREAKER male. The player ("little ship",
   "little egg", "little star") must be gender-neutral where the language allows; where it cannot be, use the
   form the old translation used.

Check before you finish: valid JSON, 8 drivers x 8 lines, every tag kept, every habit kept, no English left
(except the tags, "SKYBREAKER" if it appears, and the emotion strings).
