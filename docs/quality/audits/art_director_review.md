# Skybreaker art director review (27/11/2026)

Independent read-only review. Skills applied: `game-art-director` (visual pillars, shape language, silhouette, coherence audit "20 screens"), `art-consistency` (style drift, reference-as-contract), `game-ui-design` (clarity at a glance, hierarchy, touch targets, safe zones), `character-design` (3-read rule, identity, cast).

Evidence looked at directly: all ten `sheets/tall_*.jpg`, all `compare_*.jpg` and `compare_lang_*.jpg`, `tablet_5.jpg`, `small_7.jpg`, 13 full-size frames (`screens/tall/04, 09, 16, 34, 51, 55, 58, 66, 72, 89, 109`, `screens/small/103`), raw sprites (player, sidekick, 8 enemies, 5 bosses, starbase, 4 trader aliens, 2 shop icons, brand mascot, `ui/gamelogo.png`, `ui/mainmenuphoto*.png`, `ui/menubgtablet.png`, `ui/app_icon_1024.png`), 4 cutscene stills, `INVENTORY.md`, and the Space Bananas sheets (`CONTACT_1of3`, `CONTACT_2of3`, `screens.jpg`, `pilots.jpg`, `battle_feel_sheet.jpg`). Frame numbers below refer to `screens/<size>/NN_*.jpg`.

## Ranked findings (most harmful first)

| # | Finding | Screen / frame | Evidence | Harm | Concrete fix | Size | Display-only? | Risk to saves or revenue |
|---|---|---|---|---|---|---|---|---|
| 1 | The first screen sells the wrong game. Key art is a headless robed "money king" sitting on cash stacks and gold coins with a `$` belt buckle; no ship, no pilot, no sky being broken. Title text is baked into the image. | tall/04, 80, 82, 105; all compare_start / compare_lang_start | `assets/sprites/ui/mainmenuphotoskybreaker.png` (same image as trader `shop/alien4.png` cropped under the logo); `ui/mainmenuphoto.png` still says STARBREAKER | A kid or parent sees a casino / loot image, not a space shooter. Cash imagery on a kids game reads as gambling (store review and parent trust). The promise ("break the sky") is not on screen. | New key art: the blue player ship (`playership.png`, same cel style) punching through a cracked sky, with the clean emblem `ui/gamelogo.png` as a separate layer and the title as live text. Keep the trader for the shop. Delete the STARBREAKER file. | medium | yes | Revenue upside (first screen, store screenshots). No save risk. |
| 2 | Two UI kits on one game. Menus use neon-outline buttons; Pause, Game Over, Victory, shop LEAVE / close and LineEdit use the untouched Godot grey default button. | tall/66, 103, 109, 72; small/103 | INVENTORY 1a: 5 of 13 button looks (B, E, F, G, L) are default theme; same word in different looks ("CONTINUE" A / B / C, "BACK" cyan or red) | The three most emotional screens (lose, win, pause) look unfinished, like a prototype. Breaks trust exactly at the peak and end moments. | Route every button through one factory (`StartScreen._make_button` style) with fixed roles: primary, secondary, danger. Same word = same look everywhere. | quick | yes | None |
| 3 | Debug line shown to players on the pause menu: "phys ok stalls 0 ticks 60/s ship 1/1", in every language. | tall/66; compare_lang_pause_menu (de/he/ja 11) | `Main.gd:1475` (INVENTORY 2c) | Looks broken / unshipped to any player and to a store reviewer. | Show only in debug builds (`OS.is_debug_build()`) or remove. | quick | yes | None |
| 4 | Every overlay is drawn over a ghost of the start screen: the SKYBREAKER logo, NEW GAME, CO-OP, EXIT and the tagline show through behind Settings, Leaderboard, Co-op, Name prompt, Run over. | tall/09, 13-48, 104, 110; compare_settings | Ghost "SKYBREAKER" right behind the SETTINGS title (tall/09, small/09 "SK...ER"); tagline bleeds through the PLAY STATS row (tall/09, compare_lang_settings); ghost buttons under BACK (tall/16, 34) | Muddy, layered look; ghost buttons look tappable; title collides with the logo. | Hide the start widgets (or fade to 0) while an overlay is open, and give overlays an opaque panel. | quick | yes | None |
| 5 | Text a 7 to 9 year old cannot read. Thin wide Orbitron all caps with slashed zeros ("$Ø", "1ØØ%", "SCORE Ø"); 44 text elements under 30 canvas px; shop names shrink to 11 px, shop descriptions 15 px, HUD weapon level 14 px, boss name 18 px, wheel "L1" 16 px. | tall/55, 58 (HUD), 72 (shop), 89 (boss name), 09 (settings footnote) | INVENTORY 2a / 2c; 39 distinct sizes, 98 text elements | Kids misread money and prices (Ø), skip descriptions, cannot read weapon levels in play. Thin strokes vanish on phone glare. | Body and button text in a rounded bold face (Fredoka is already in the repo, used only on the splash); keep Orbitron for 3 to 4 big titles only, with a non-slashed zero. Floor of 28 canvas px for anything the player must read; cut to 6 sizes (title, header, button, body, small, HUD number). | medium | yes | None |
| 6 | Game Over text collides with its own button: "YOU KEEP $2125 (HALF YOUR FUNDS)" sits on top of PLAY AGAIN. | small/103, tablet/103 (compare_game_over) | Line overlaps button top edge | The one line that softens the loss is unreadable; screen looks broken at the moment of failure. | Lay the card out in a VBox with spacing instead of fixed offsets; reuse for Victory. | quick | yes | None |
| 7 | HUD collisions in play: bosses fly over the score ("SC_E 515"), combo callouts "x5 ON FIRE!" print on top of money and hearts, banners sit on the wormhole and the starbase. | tall/89, 84, 83 (score covered), tall/58 (callout on $ and hearts), tall/68 (WARPING over ring), tall/78-79 + small/78 (GET READY over starbase, SAFE TRAVELS, ghost sector name), de/he/ja pause (title over starbase) | Frames cited | Score and lives unreadable at the busiest moments; stacked words read as noise. | Reserve a top HUD band (no sprite draws above it, or HUD gets a dark scrim strip); place callouts mid-screen away from HUD; one banner at a time; dim world behind GET READY. | medium | yes | None |
| 8 | Three art styles fight: in-play sprites are bright cel-shaded with thick outlines; menus are flat neon; cutscenes and key art are dark, over-rendered AI matte paintings. Cutscenes are also grim for an 8 year old (dead colony, dying pilot, glowing-eyed "rewritten survivors", grandmother hologram). | tall/51-54, 95-97, 106-108; `assets/cutscenes/*` stills | `cutscene_02_act2_03_rewritten_survivors.png`, `cutscene_01_act1_02_dying_pilot.png` | Feels like three games stitched together; the cutscenes are the most "generic AI" part and the most likely to scare the target age. | Re-grade cutscenes to the sprite palette (brighter, warmer key light, outline pass) or regenerate them in the cel style from the sprites as reference; soften copy. | large | yes | None |
| 9 | Cutscene captions clip at tablet size ("colony." and "Launch." cut at the bottom) and the SKIP box is cut at the right edge. | tablet/51, 54 (tablet_5 sheet); tall/51 SKIP | Frames cited | Story text lost on iPad; SKIP looks misplaced. | Fit caption box to safe area with autowrap + shrink-to-fit; inset SKIP 24 px. | quick | yes | None |
| 10 | No face. The player is an anonymous blue jet in a bubble; nobody to root for. The only characters are the money-loving trader (shop) and the publisher mascot (purple fluff, Pixar-soft, a fourth style). | tall/01-02 vs tall/55, 72 | `brand/shimmy_mascot.png` vs `shop/alien1-4.png` vs `playership.png` | Low attachment and nothing to put on a store icon or ad; Space Bananas gets most of its charm from its pilot cast. | Give the pilot a portrait (HUD corner, cutscenes, key art, game over "Try again, Nova!") and name the trader as a sidekick. Draw both in the in-play cel style. | medium | yes | Revenue upside |
| 11 | Button colour means nothing, so the main action is not unmistakable. Gold = settings rows, leaderboard tabs, FIND, PILOT NAME, COPY INVITE; green = NEW GAME, SAVE, JOIN, ENTER CHALLENGE CODE; red = EXIT, but also BACK on co-op. NEW GAME has the same weight as CO-OP and EXIT. | tall/04, 09, 16, 25, 29, 34 | INVENTORY 1a (look A in 5 colours) | Kids scan for colour; inconsistent colour teaches nothing and the eye has no landing point. | One filled bright primary per screen (yellow, as Space Bananas does with PLAY), quiet secondary outline, red only for destructive. Settings rows neutral. | quick | yes | None |
| 12 | Disabled CONTINUE on first launch is a near-invisible dark slab in the most important spot. | tall/04, 105; compare_lang_start (WEITER / המשך / つづける) | Frame | Looks broken, pushes the real buttons down. | Hide it until a save exists. | quick | yes | None |
| 13 | Tall phone (the main device) gets the weakest layout: key art shrinks, big empty bands above and below it; overlays use the top third and leave 50 to 60% of the screen empty. | compare_start (tall middle), tall/13-46, 104, 110 | Frames cited | Looks sparse and unfinished on modern iPhones; buttons smaller than on the old small phone. | Scale UI by width, centre content vertically, let key art grow to the width; anchor overlays to centre. | medium | yes | None |
| 14 | German tagline overflows the panel on both sides; Japanese toggles keep English "ON"; Hebrew and Japanese fall back to Noto, which is heavier than Orbitron, so weight changes by language. | tall-de/01, tall-ja/02 (compare_lang_settings) | Frames cited | Clipped text on a top-3 market; mixed scripts look machine-made. | Shrink-to-fit on the tagline; translate ON / OFF; choose a body font that has a matching Noto weight. | quick | yes | None |
| 15 | Playfield background has a hard horizontal seam (dark top band meets a lighter blue band mid-screen) and the same wormhole ring prop parks top-right for whole sectors; a planet hides under the minimap. | tall/55, 57, 58 (seam at about y 1000); small/57 (planet under minimap) | Frames cited | Reads as a tile edge; the static ring makes sectors feel the same. | Gradient-blend the parallax tiles; rotate background props per act; keep props out of control zones. | medium | yes | None |
| 16 | Minimap / joystick box bottom-right is an empty wireframe grid that reads as a debug widget and takes a large corner. | tall/55, 58, 89 | Frame | Dead visual weight next to the polished fire wheel. | Give it the wheel's panel style (filled disc, glow) or shrink when idle. | quick | yes | None |
| 17 | Room code shown in Orbitron: "K7Q 2ZX" where 7 / T and Q / O are hard to tell apart for a child typing it. | tall/34 | Frame | Failed joins, frustration in co-op onboarding. | Rounded font for codes, and drop ambiguous characters (0 O Q 1 I 7 T) from the code alphabet server-side. | quick | display + lobby alphabet | None to saves |
| 18 | Shop icons are framed 3D paintings with their own space backgrounds and lighting, beside flat neon labels; trader variants escalate to king-on-cash (`alien4`). | tall/72-77; `shop/buy*.png`, `shop/alien1-4.png` | Raw files | The single screen that looks most "AI asset pack"; the cash theme repeats the issue in #1. | Cut icon backgrounds to a shared flat plate in the UI colour; keep the trader at alien1 / alien2 level of money. | medium | yes | None |

## Scores (out of 10)

| | Consistency | Readability | Charm / identity | Craft |
|---|---|---|---|---|
| Skybreaker now | 4 | 4 | 3 | 5 |
| Space Bananas (reference) | 8 | 7 | 8 | 7 |

Space Bananas is not flawless: letter-tile placeholders ("Z", "T") stand in for pilot portraits on the main menu and result screens (`screens.jpg`), the battlefield is plain black, and upgrade rows use small text (`CONTACT_2of3`). But it has one palette (purple space, orange planet anchor), one button system (rounded navy cards, one yellow primary per screen), one character style (12 soft-3D pilots in `pilots.jpg`) and juice that speaks the same language (POP! confetti in `battle_feel_sheet.jpg`).

## 1. Consistency
- Ships, enemies, bosses, starbase: one family (thick dark outline, cel shading, saturated, top-down; `ships.jpg` contact of raw sprites). This is the strongest asset set in the game.
- Characters: four styles (publisher mascot soft-plush, trader painterly cel, cutscene humans dark realism, no player character at all).
- Type: 3 fonts, 39 sizes, title font switches between Orbitron (menus) and Rajdhani (PAUSED, game over buttons) (tall/66 vs tall/09).
- Buttons and panels: 13 tappable looks, 5 of them engine default (INVENTORY 1a). Collisions on one screen: shop (painted icons, neon labels, default-grey LEAVE, red default X; tall/72); pause (neon pause button over grey default buttons; tall/66).
- Icons: pickups and fire wheel are coherent (colour + glyph, tall/57); shop icons are a separate painted set.

## 2. Generic or AI-made tells
- Over-rendered key art with baked title text and money props beside flat neon UI (tall/04).
- Cutscene stills: generic dark sci-fi matte paintings, faces hidden or silhouetted, a different light source in every beat (tall/51-54, 106-108).
- Shop icons with individual painted backgrounds (tall/72).
- Default Godot widgets (tall/66, 103, 109) and a leftover fairy-castle landscape `ui/menubgtablet.png` in the UI folder.
- Cost: on a store page or the first screen, a kid sees "treasure game"; a parent sees cash. Nothing says "you fly this ship".

## 3. Readability at phone size
- Unreadable for 7 to 9: shop descriptions (15 px), shop names (down to 11 px), settings footnote (21 px), HUD weapon levels (14 px), wheel levels (16 px), boss names (18 px), "Tap a name to report it" (22 px).
- Slashed zero in all money and scores (tall/55 "$Ø", tall/72 "1ØØ%").
- Thin outline font in gold on dark gold fill on Settings rows: low contrast (tall/09).
- Hierarchy: start screen has no single primary (tall/04); leaderboard's loudest button is ENTER CHALLENGE CODE, not BACK or the list (tall/16); Victory has its biggest word in thin outline and the CONTINUE button is a grey default slab (tall/109).

## 4. Identity
- Today the face of the game is the trader's robe and cash pile (start screen) and a small gold star emblem in the HUD corner (`gamelogo.png`). There is no hero, mascot or cast the player meets.
- The first screen promises loot and riches; the game delivers a lone blue jet versus red fighters, then grim story beats about a dead colony. Three different promises.
- Best candidate for a face: the blue player ship plus a pilot portrait, with the trader as comic sidekick.

## 5. Layout at three sizes and in de / he / ja
- Small: game over line over PLAY AGAIN (small/103); planet under minimap (small/57); settings title on top of the ghost logo (small/09).
- Tall: dead bands above and below the key art and under every overlay (compare_start, tall/13-46).
- Tablet: cutscene captions clipped at the bottom (tablet/51, 54); torpedo button overlaps the ship and the P wedge (tablet/57 in compare_hud); game over line overlaps PLAY AGAIN (tablet/103).
- German: tagline wider than the panel (tall-de/01). Hebrew: renders correctly right to left in buttons and shop (tall-he/08), wheel letters localised. Japanese: "ON" untranslated (tall-ja/02); game over title runs into a planet sprite (tall-ja/12).

## 6. What already works and must be kept
- The in-play sprite family and its silhouettes: blue player vs red enemies reads at a glance (tall/57, `ships.jpg`).
- Pickups: colour plus glyph plus spin, readable even small (tall/57).
- Fire wheel: P / B / M colours match the left meters; held state is clear (tall/60, 61).
- Boss targeting: amber brackets on shell plates and BREAK THE SHELL! (tall/89).
- Red Alert band (tall/91, 93) and SHIP DESTROYED / GET READY / GO! countdown rhythm (tall/79).
- Shop structure: 2-column grid, price on the button, MAXED state (tall/77).
- Leaderboard table: clean columns, own row highlighted (tall/16). QR card (tall/34).
- Localisation pipeline: 20 languages render with no tofu (compare_lang_*).
- The clean emblem `ui/gamelogo.png` is a usable logo.

## 7. Style directions (no redraw of in-play sprites)
1. **Arcade Cel (pick this).** Lift the sprites' own language into the UI: chunky rounded panels with a dark 4 px outline and a soft inner highlight, Fredoka bold for text, one yellow filled primary per screen; key art, trader and cutscenes repainted in the same cel style with the sprites as reference.
   Cheapest path to one game, since the sprites already define it, and it is the closest to Space Bananas' craft level while staying "sharp" sci-fi.
2. **Neon Holo.** Commit to the current HUD: flat vector panels, cyan / magenta monoline icons, holographic scanline panels; replace the painted key art, shop icons and cutscenes with flat glowing vector art.
   Cheap and tidy, but cold and generic for 8 year olds, and it fights the warm cel sprites.
3. **Space Crew Storybook.** Add a cast of soft 3D toy-like pilots and the trader in the Space Bananas render style, purple space UI cards, bright warm cutscenes starring the cast.
   Most charm, but it would make the cel sprites the odd one out and looks like a reskin of the sibling game.

Recommendation: direction 1, plus one idea from 3: a named pilot portrait in the same cel style.
