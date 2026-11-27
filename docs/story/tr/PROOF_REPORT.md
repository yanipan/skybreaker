# Story translations: proofread report (28/11/2026)

Scope: 19 files in this folder. All 30 existing values proofread, 4 new UI keys added (`x_rematch`, `x_pepper_shop`, `x_pepper_here`, `x_locks`). Every file validated: parses, exactly 34 keys, no empty values, no em dashes, every spoken line has exactly two sentences. Originals backed up outside the repo before editing.

House rules applied everywhere:
- "First" keeps one root per language but is now inflected (gender, number, case): Kai = feminine form, Vex = masculine, "we were both first" = plural.
- Boss names use the exact words from `i18n/tr/<code>.json`, inflected where the grammar needs it (ru, pl, hi, tr). The file's own casing for boss names (caps or not) is kept.
- e1 "Skybreakers" now reads as a plural address. Where the Latin name cannot take a plural it is translated as "sky breakers" so the name and the verb still sit side by side (ar dual, he, ja, ko, zh, th).
- New keys: banners in caps where the language has case (same as `DESTROYED!` / `BOSS DEFEATED!`), the shop text in sentence case like the other shop descriptions. ko uses the polite 해요 form as the ko shop texts do. he uses the plural address as the he UI does. hi uses the danda (।) as the hi UI does. Thai has no full stops, as in the th UI.
- French: a space before ! and ? (a plain space, the same as the i18n file). Spanish: opening ¡. CJK: full-width punctuation and no space between the two sentences.

"Lines changed" counts the 30 original values only (23 spoken + 7 name tags), not the 4 new keys.

| lang | lines changed | 3 most important fixes (old to new) |
|---|---|---|
| ru | 23 | e3 "оба были первый" to "мы оба были первыми ... первым буду я"; a1_3 "обгоню ЖЕЛЕЗНАЯ ЧЕРЕПАХА" to "обгоню его ЖЕЛЕЗНУЮ ЧЕРЕПАХУ"; i4 Kai "я буду первый" to "я буду первой" (girl). Also name_NULL_ARCHON "Нулл Архон" to "Архонт Пустоты" (matches the game). |
| de | 23 | i3 "schon zuerst" to "schon Erster"; e3 "wir beide zuerst ... ich zuerst" to "wir waren beide Erste ... bin ich Erster"; a1_3 "Danke, Pepper, allein schneller" (no verb) to "aber allein bin ich schneller". |
| es | 24 | e3 "los dos primero" to "los dos fuimos primeros ... el primero soy yo"; a5_1 "Bienvenida a primero" to "Bienvenida al primer puesto"; i1 "¡Mira el cielo!" (lost the gag) to "¡Tienes el cielo en la cabeza, Orbi!". Also name_PEPPER "Péper" to "Pepper". |
| fr | 23 | missing space before every ! and ?; i4 Kai "j'arrive premier" to "j'arrive la première"; e3 "premier ensemble. Après, moi, je suis premier" to "on était premiers tous les deux ... le premier, c'est moi". |
| he | 12 | e3 "שנינו היינו ראשון" to "שנינו היינו ראשונים"; e1 "כל מנעול פתוח, ה-SKYBREAKER" (addressed the giant itself) to "שוברי השמיים ... שברו את השמיים"; a3_1 "אני נתקע בכוונה" (present) to "נתקעתי בכוונה". |
| hi | 23 | e3 "हम दोनों पहला रहे" to "हम दोनों पहले आए"; a5_1 "पहला स्थान पर" to "पहले स्थान पर"; full stops to danda (।) as in the game UI. |
| id | 21 | a5_2 "Bintangmu nyala, bintang dia tidak" to a full sentence; a4_3 "Aman sini" to "Kalian tunggu di sini biar aman"; a5_4 / e3 made full sentences ("aku yang pertama"). |
| it | 19 | e3 "primo io e tu ... sono primo" to "siamo arrivati primi tutti e due ... il primo sono io"; a5_2 "Brillano solo stelle tue" to "Brilleranno solo le tue stelle"; a2_3 "nell'alveare insetti" to "dentro l'alveare degli insetti". |
| ja | 23 | spaces between sentences removed; a5_4 "一番の金の錠" (the "number one" lock) to "一番目の金の錠"; e1 "SKYBREAKERたち" to "空を破る者たちよ。さあ、空を破れ！". |
| ko | 20 | a5_4 "일등 금 자물쇠" (the champion lock) to "첫 번째 금 자물쇠"; a3_1 "꿀에서 일등!" to "꿀에 일등으로 도착!"; e1 "SKYBREAKER들" to "하늘을 깨는 자들이여 ... 하늘을 깨라". |
| nl | 22 | a2_1 "kwam eerste door" to "kwam als eerste door"; a5_2 "Blauw, vlieg" to "Blauwe piloot, vlieg"; a3_1 "honing van ZWERMMOEDER" to "de honing van de ZWERMMOEDER". |
| pl | 23 | e3 "oboje pierwszy" to "oboje byliśmy pierwsi ... pierwszy będę ja"; a3_1 "w miodzie u MATKA ROJU" to "w miodzie MATKI ROJU"; a1_3 "mijam jego ŻELAZNY ŻÓŁW" to "wyprzedzam jego ŻELAZNEGO ŻÓŁWIA". Also a5_1 "Witaj na pierwszy" to "na pierwszym miejscu". |
| pt_BR | 23 | e3 "nós dois primeiro" to "nós dois fomos primeiros"; a5_4 "eu atiro o primeiro ouro" to "o primeiro cadeado de ouro quem acerta sou eu"; a2_2 "torradeira tem corrida velha" to a full sentence. |
| th | 23 | ASCII full stops removed (Thai does not use them); "เรือ" (boat) to "ยาน" (spaceship); e1 "พวกSKYBREAKER" to "เหล่านักทลายฟ้า ทีนี้ทลายฟ้าเลย!". |
| tr | 17 | e3 "ikimiz de birinci" to "ikimiz de birinci olduk"; Zibbo "Arkadaş," to "Dostum," (warmer, natural); a5_2 "asla onunkiler" to "Sadece senin yıldızların parlayacak, onunkiler asla". |
| vi | 23 | a5_4 "bắn khóa vàng nhất" (the "best" gold lock) to "ổ khóa vàng thứ nhất"; a5_1 "Chào chỗ nhất" to "Chào mừng cậu tới hạng nhất"; i3/i4 "nhất" to "về nhất" (came first). |
| zh_CN | 23 | spaces between sentences removed; a5_1 "欢迎来到第一" to "欢迎来到第一名"; e1 "SKYBREAKER们" to "破天的勇士们 ... 打破天空吧". |
| zh_TW | 23 | same fixes as zh_CN; 妳 for Kai (girl) where addressed; Taiwan wording (比較快, 可是, 不准). |
| ar | 19 | e1 "يا SKYBREAKER ... اكسروا" to the dual "يا كاسرَي السماء ... اكسرا السماء"; i4 Kai "سأصل أول" to "سأصل أنا الأولى"; the colloquial "يلا" and "قدام" moved to standard Arabic (هيا، إلى الأمام). |

## Lines I am unsure about

- **ko a5_4**: "first gold lock" uses 첫 번째, not 일등, because 일등 means "champion" and was wrong there. The running joke root is broken in this one line on purpose.
- **vi a5_4**: "thứ nhất" keeps the root "nhất" but sounds a bit formal in a kid's mouth. "đầu tiên" is more natural but breaks the root.
- **tr a1_1**: "EŞEK ARISI KRALİÇESİ gemim!" ("my Hornet Queen ship!") keeps the boss name exact. It is a little stiff.
- **th**: the whole file. Thai has no sentence punctuation, so the "two sentences" rule rests on the spaces. A native check would help on pronouns (ผม for Vex, ฉัน for Kai, เจ้า/แก for the Archon) and register.
- **hi**: e1 uses "स्काईब्रेकर्स" (transliterated) where the rest of the file shows Latin SKYBREAKER. a4_2 "जागो, बड़े" is a bit flat.
- **ar**: mixed register. I moved it toward simple Standard Arabic, which most kids' cartoons use. a1_1 "ملكة الدبابير خاصتي" is correct but bookish.
- **ja i3** "キャプテン・ベックスさまだ": the self-honorific さま is meant as a show-off. Check that it lands as funny, not rude.
- **ru x_rematch** "ПОБЕЙ СВОЁ ВРЕМЯ": common gamer phrasing. "ПОБЕЙ СВОЙ РЕКОРД" is the safer choice if it reads oddly.
- **de e1**: "Skybreaker" has the same form in the plural, so the address only reads as plural from context.

## Where my command of the language is weaker

I trust these most: de, es, fr, it, pt_BR, nl, ru, he, zh_CN/zh_TW, ja. I trust these less: pl, tr, id, ko, ar. I trust these least: **th, hi, vi**. Native review recommended before release, in that order.
