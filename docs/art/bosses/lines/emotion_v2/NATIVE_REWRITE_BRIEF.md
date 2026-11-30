# Boss lines: native rewrite brief (replaces the translation brief)

The owner, a native Hebrew speaker, heard the translated Hebrew and said: "it sounds ridiculous", the "Bzz"
habit does not work, the wording is bad. Translation is the wrong method. This pass WRITES the lines from scratch
in each language, as a top native writer of kids' cartoons (think the best local dub of a Pixar film).

What is fixed (from English `en_draft.json`): the 8 pilots, their personality, the situation of each slot, and the
EMOTION of each line (the emotion string stays exactly as in English; it is a voice direction).
What is NOT fixed: the words, the jokes, the sentence shape, the verbal habits.

Slots: 1 entrance, 2 taunt, 3 hit by the player, 4 phase change (angrier), 5 second taunt,
6 the player just lost a life, 7 boss defeated, 8 happy ending cheer.
Pilots: ZUZU bossy little bee girl (Hornet Queen, Captain Vex's fan); BOLO sleepy old grandpa tortoise;
MIMI doting loud mother of a hive (thinks the player is her egg); LUMI vain teen pop-star crystal;
DUSTY grumpy old janitor who swept the doorstep; ARCHON pompous strict doorman obsessed with rule number one
(only one pilot may pass); TUBA tiny panicky alarm bird; SKYBREAKER huge gentle giant locked by gold locks,
calls the two players "little stars". Female: ZUZU, MIMI, LUMI. Male: the rest.

Rules:
1. It must sound like a real native kid show. Read every line aloud in your head: would a native 10-year-old
   laugh with it, or wince? No calques, no English word order, no literal sound words that mean nothing locally.
2. Verbal habits are OPTIONAL. Keep one only if it is natural and funny in this language (a local buzz word,
   a local "Hmmm", a natural catchphrase). Otherwise give the pilot a different, natural local tic or none.
   A consistent catchphrase per pilot is good; a forced one is bad.
3. Short and punchy. Fight lines (slots 2, 3, 5, 6): at most about 8 words. Others at most about 12.
4. Kid-safe: no insults, never mock the player's skill, no scary threats.
5. Sound tags: you MAY use [gasp] [giggle] [chuckle] [sigh] [yawn] [laugh] where they help the emotion, in
   English brackets; they are voice directions, never shown. Do not overuse.
6. Written for a TEXT-TO-SPEECH voice: avoid words the voice could misread. Avoid made-up onomatopoeia,
   avoid stretched letters ("אוווו", "Hooonk") and ALL CAPS in scripts without case.
   HEBREW and ARABIC: the voice reads unvoweled text and guesses. Prefer unambiguous common words; where a
   word could be read two ways, add niqqud / harakat to THAT word only (full niqqud is not needed).
   Japanese: write as a voice actor script (kana where kanji reading is unclear).
7. Address to the player: gender-neutral where the language allows (plural "you" in Hebrew is fine and natural
   for "pilots").
8. Names: Captain Vex keeps "Vex" in local letters; Iron Tortoise, Hornet Queen etc. as natural local names.

Output `<lang>.json` in this folder (overwrite): `{"ZUZU": [[text, emotion], x8], ...}` for all 8 pilots, same
emotion strings as English. Then append to `NATIVE_NOTES_<lang>.md` (new file) a short list: per pilot the
catchphrase you chose and why, and any line you are unsure of.
