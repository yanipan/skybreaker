# Round 1 notes (27/11/2026)

15 samples, 5 per direction, all in `A/`, `B/`, `C/` (PNG), contact sheets `A/contact_A.jpg`, `B/contact_B.jpg`, `C/contact_C.jpg`, overall `sheet_all.jpg` (one row per direction, the real `playership.png` and `enemy_grunt.png` on the right of each row). Prompts in `prompts/`, copied in `../STYLE_DIRECTIONS.md`. Every image was looked at full size before it went in. Generated 27/11 between 14:34 and 15:57 on the Mac, screen unlocked, one job per engine at a time (ChatGPT queue run serially; Grok used only for the B and C pilot portraits). Provenance: all 15 are AI-generated concepts (ChatGPT image generation, Grok Imagine), unedited apart from picking; none is production art.

This round does not pick a style. The kid panel and the art director vote next.

## A. Arcade Cel

**Worked.**
- Closest fit to the sprites by far: same heavy dark outline, two-tone cel shading, glossy highlights and saturated blue. On `sheet_all.jpg` the pilot and the playership look drawn by the same hand.
- Kai is very consistent across portrait, full body and key art (spiky tuft, cyan streak, round orange goggles, headset antenna, star patch). The orange goggles echo the ship canopy as planned.
- The key art does the job: ship flying up through glowing sky cracks, Kai big in the lower third, calm empty top third for the logo, no text. It reads "space shooter with a hero" at a glance, which is the main complaint about today's start screen.
- Zibbo keeps the current trader's identity (green, antennae, goggles, purple coat) with no cash, holding an energy cell. Friendly and funny.
- Icons are clean and readable small; the coin has a star, no "$".

**Failed or weak.**
- Faces lean toward an anime look (big glossy eyes, cheek marks). Fine for 8 to 13, but it is a choice to confirm with the panel.
- The coin and the star icons are both yellow with a star: at 48 px the shape (round vs star) carries the difference. Recolour the star icon or drop the star from the coin face in production.
- The ship in the key art is redrawn, not the real sprite: proportions are close but wing pods differ slightly.

## B. Poster Pop (flat stickers)

**Worked.**
- Clearly different from A and C: flat colour blocks, white sticker border, halftone dots, royal blue ground. Very clean, modern and readable.
- After the redo the icons are the most legible of the three at small size (pure flat shapes, high contrast, white borders), and the shield got a white star, which separates it from the coin.
- Kai's full body is an excellent cut-out candidate (white border already in place, no shadow on the ground).
- The key art is the brightest and most cheerful of the three, with planets and sparkles; the sky cracks are clearest here.

**Failed or weak.**
- The pilot portrait (from Grok) still has soft shading on the face and jacket: flat rules are hard to hold. Production would need a vector clean-up pass.
- The style drifts toward A whenever a reference with outlines is uploaded: the first shopkeeper and the first icon sheet came back with dark outlines and glossy highlights (rejected, see below).
- Next to the glossy cel sprites the flat art looks a step "simpler". The white border helps, but the start screen mixes a flat Kai with a flat-drawn ship, while in play the ship is glossy.
- Kai looks a little older here (about 14) than in A.

## C. Toy Box 3D (vinyl toys)

**Worked.**
- Warmest and most premium-looking; the shopkeeper is the single best character image in the round (rich gadget pockets, glowing cell, friendly face).
- The icon sheet is attractive and reads well, like toy pieces.
- Kai is consistent across all three Kai pictures and reads as a kind, brave kid. The youngest kids and parents will probably like this one most.

**Failed or weak.**
- It came out as a "3D animated film" kid, not a chunky vinyl toy: normal proportions, not the big-head toy look the direction asked for. If C goes forward, the prompt needs stronger toy proportions.
- Weakest fit with the sprites: no outlines, soft 3D light. On `sheet_all.jpg` the 2D playership next to the 3D Kai looks like two games, which is the exact problem the art director review called out.
- Closest to the sibling game's soft 3D pilots, so it risks reading as a reskin of Space Bananas, and 13 year olds may call it "for little kids".
- Zibbo's teeth are a little pointy; keep an eye on "scary" for the youngest.

## My ranking (input for the vote, not a decision)

1. **A, Arcade Cel.** It is the only direction that makes the game look like one game without touching the sprites: same outline, shading, light and colours. Strongest key art for the start-screen problem, consistent Kai, cheapest to keep consistent because the sprites already are the style sheet. Main risk: anime-leaning faces and "generic mobile cartoon" if line weight drifts.
2. **B, Poster Pop.** Best readability (icons, UI, small HUD portraits) and a modern, distinct look; strong for store screenshots. Ranked second because it fights the glossy sprites a little and was the hardest to keep on-style (2 of 5 needed a redo).
3. **C, Toy Box 3D.** Most charm and polish per image, best shopkeeper, but it clashes with the 2D cel sprites and leans on the sibling game's look. Good source for one idea: Zibbo's prop-heavy, cosy design could be redrawn in A.

A possible blend for the panel to consider: A for characters, key art and story pictures; B's flat icon and button rules for the UI, since the HUD needs maximum readability.

## Rejected images and why

| Image | Kept as | Why rejected |
|---|---|---|
| B shopkeeper, first take | `rejected/B_shopkeeper_v1_dark_outlines.jpg` | Dark outlines and glossy highlights: drawn in direction A, broke B. Redone with a strict flat rule (`prompts/B_shopkeeper_v2.txt`). |
| B icon sheet, first take | `rejected/B_icons_v1_dark_outlines.jpg` | Same: dark outlines and gradients, nearly identical to A's sheet, so it showed no difference between directions. Redone (`prompts/B_icons_v2.txt`). |
| A shopkeeper, alternative | `rejected/A_shopkeeper_alt1.jpg` | ChatGPT returned two takes; the kept one has the current trader's head crest, which keeps the link to the old shop art. The other is fine, not wrong. |
| Grok portrait variants B 1, 3, 4 and C 1, 2, 3 | `rejected/grok_portrait_variants_not_picked_B134_C123.jpg` | Grok returns 4 variants per prompt. B: picked 2 (cleanest, no extra hand); 3 had a thumbs-up that crowds a bust. C: picked 4 because its bust is cut like a toy figure (closest to the toy brief); 1 to 3 read as a film still. |

Not rejected but worth noting: nothing scary, no garbled text, no extra fingers found in the 15 kept images (cartoon four-finger hands on Zibbo are the frog design). Grok ignores the 1:1 request and returns 2:3, so the B and C portraits are 2:3.

## Next steps

- Kid panel and art director vote on `sheet_all.jpg` and the three contact sheets.
- For the winner: a Kai turnaround and expression sheet (happy, focused, oops, win) before any production art; then Orbi, Pepper and Captain Vex, who were written in `../CHARACTER_BIBLE.md` but not drawn this round.
- Production art must be cut out (`scripts/tools/cutout_sprite.py`) and logged with provenance before it enters the build.
