# Art director vote, round 1 (27/11/2026)

Independent vote. I did not read `NOTES.md`. I looked at every full-size image in `round1/A`, `B`, `C`, the contact sheet, 7 real sprites (`playership`, `sidekickship`, `enemy_grunt`, `enemy_tank`, `enemy_reaper`, `enemy_hunter`, `boss1`), the UI kit (`docs/quality/kit_sheets/sheet_tall.jpg`), the new menu (`docs/quality/sheets_after/menu_before_after_tall.jpg`), the fight screen (`docs/quality/baseline/sheets/tall_5.jpg`) and the Space Bananas pilots (`docs/quality/baseline/space_bananas/pilots.jpg`). I also downscaled the three pilot portraits to 96 px, in colour and in grayscale, and sampled skin colours from the pixels.

## Verdict: A, Arcade Cel

A is the only direction that looks like the same artist drew the ships and the people. It holds best at 96 px, it cuts out cleanly, and it is the clearest step away from Space Bananas. C is the most huggable, but it is the Space Bananas render family on a violet background: a parent who owns both apps would see one game reskinned. B is fresh, but the generator broke its own rules in round 1 (outlines and gradients came back, the headset changed sides in the key art), and flat faces lose the emotion the win/lose clips need.

## Scores (out of 10)

| Criterion | A Arcade Cel | B Poster Pop | C Toy Box 3D |
|---|---|---|---|
| Fit beside the fixed sprites and the kit | **9** | 6 | 4 |
| Character appeal and readability (96 px + full body) | **8** | 6 | 7 |
| Generator reliability over ~40 images + cut-out | **8** | 5 | 6 |
| Identity (its own game, not Space Bananas) | **7** | 7 | 2 |
| Production risk (10 = lowest risk) | **8** | 5 | 4 |
| **Total** | **40** | **29** | **23** |

Why, per criterion:

- **Fit.** The sprites have a dark navy outline, 2 to 3 hard cel tones, glossy highlights on canopies and engines, and light from the top-left. A copies all four. Kai's A goggles (orange glass in gunmetal rims) read like the ship's orange canopy, which is exactly the "pilot and ship are one" link the bible asks for. The kit's chunky yellow / blue / red buttons with a dark edge also belong to A. B's white sticker border has no partner anywhere in the kit or the sprites. C's soft 3D makes the 2D sprites look older and flatter, and it would need an outline ring hack on the HUD.
- **Readability.** At 96 px, A keeps the two round goggle lenses, the white headset disc and the cyan streak, even in grayscale, because the outline separates every part. B still reads, but the goggles turned into a single ski-mask shape with dark lenses, so the strongest silhouette cue (two round lenses) is lost. C goes muddy in grayscale: hair, face and background merge.
- **Reliability and cut-out.** A's 4 images agree on the hair streak side, headset side, goggles, collar tabs, star patch side and cheek marks. A closed dark outline is the easiest edge for a cut-out. B needed a redo for two of its five images and its key art still flipped the headset to the other ear. C stayed fairly consistent across 4 images, but soft edges, rim light and curly hair wisps give halo edges on every cut-out, and 3D faces drift in shape over a long run.
- **Identity.** A is 2D, outlined, navy, cracked-sky blue light; Space Bananas is 3D, no outline, violet. Different at a glance while matching its polish. A's risk is "generic mobile cartoon": the lock list below (goggles-as-canopy, cheek marks, cracked-sky motif, navy outline, not black) is what keeps it ours.
- **Risk.** A only needs to fix things that went wrong in single images. B needs a new system (sticker borders on sprites or redrawn sprites). C needs a whole 3D bridge and fights the sibling game for identity.

## Lock list for A (the art bible rules)

### Line
- One outline colour for everything: **`#0E1030`** (deep navy, never pure black).
- Outer silhouette line: about **0.7% of the image's long side** (10 to 12 px on a 1536 px tall image, 7 to 8 px on 1024). Inner lines (folds, seams, eyelids): about **half** of that. Same weight on every character; no tapered "ink brush" lines, no sketchy double lines.
- The outer outline is always closed (no gaps), so the cut-out never leaks.

### Shading
- Per colour: **base + one darker hard-edged shade + one crisp white highlight**. 3 steps, never a gradient inside a shape on skin, cloth or hair.
- Glossy exception (the only place gradients are allowed): goggle lenses, headset disc, coins, energy cells, metal buckles. Same as the canopy and engines on the sprites.
- Shadow side is always bottom-right; highlight always top-left.

### Light
- One key light from the **top-left**, cool fill. No rim light from behind (that is the Space Bananas look). No coloured mood lighting on faces; faces always fully lit.

### Palette (hex, locked)
| Use | Base | Shade | Highlight |
|---|---|---|---|
| Outline | `#0E1030` | | |
| Portrait background | `#2B2F6B` | | |
| Space / menu background | `#1B1F4B` (UI dark navy `#14193D` stays as built) | | |
| Kai jacket | `#2A9DF4` | `#1767B8` | `#9EDCFF` |
| Kai white parts (collar, sleeve band, headset, boots) | `#F4F7FF` | `#B9C3E0` | |
| Kai goggles lens / strap / boot sole | `#FF8A1F` (lens glows to `#FFC21A` at top) | `#C85A12` | white |
| Goggle rims, buckles | gunmetal `#5A6078` | `#3A3F55` | `#B9C3E0` |
| Kai skin | **`#A86B45`** | `#7E4A2E` | `#C98A60` (cheek marks) |
| Kai hair | `#241B2E` | `#160F1E` | sheen `#5B6C8F` |
| Kai hair streak, headset disc, antenna ball | `#35E0FF` | `#1FA8D0` | white |
| Star patch, coin gold, primary button | `#FFD23F` | `#E0A21A` | white |
| Zibbo | skin `#5BC94A`, belly `#C8F08A`, vest `#7B3FC4`, patches `#FF8A1F`, goggles brass `#D9A441`, glow `#35E0FF` (from the bible) |
| Pepper, Captain Vex, Orbi | bible colours unchanged |

Bible amendment: Kai's hair becomes near-black with a cool sheen (as drawn in A), not dark brown. Dark brown `#2B1A12` merges with the navy outline at 96 px; the cool sheen separates them.

### Eyes and face
- Big oval eyes, brown iris `#6B3A1C` with a darker ring, round black pupil, **two white highlights** (big top-left, small bottom-right).
- One thick upper lash line with a single small flick at the outer corner; no lower lashes; no sparkle-filled anime irises.
- Thick, short dark brows: the main emotion tool.
- **Kai's identity mark: three short blush strokes on each cheek** in `#C98A60`. Present in every Kai image.
- Mouth: open grin with a visible top row of teeth as default; one simple shape, no lips outlined.

### Proportions
- Kai full body: **4 heads tall** (head incl. hair = 1 unit). Big boots (each about half a head tall), slim legs, wide stance.
- Busts: head fills about 55% of the frame height, cut at mid-chest, three-quarter view, looking at the viewer.
- Zibbo: 3 heads tall, wide pear body, short legs. Orbi: a ball, no limbs except 2 side fins. Pepper: 4 heads with the helmet counted as the head (helmet 1.3 x head). Vex: 3.5 heads with the hat (hat = 2 x head height).

### Kai costume (exact)
- Goggles: two round orange lenses in gunmetal rims, orange strap, always **pushed up on the forehead** (pulled down only in the boss-arrival frame).
- Headset: white, on **her left ear (viewer's right)**, cyan disc in the middle, thin antenna with a **cyan ball tip**. No microphone boom.
- Hair: spiky tuft on top, **cyan streak on her right side (viewer's left)** sweeping outward.
- Jacket: sky blue, white stand-up collar with **two orange collar tabs**, white zipper, dark grey undershirt visible at the neck, white band on the upper sleeves, **yellow star patch on her left chest (viewer's right)**.
- Hands: **bare hands with a white cuff band at the wrist.** No gloves, no fingerless gloves.
- Lower body: sky-blue flight trousers with two cargo pockets, grey belt with gunmetal buckle, one small white pouch on her left hip, white boots with **orange chunky soles** and orange square accents.

### Backgrounds
- Portraits and HUD faces: flat `#2B2F6B`, nothing else.
- Anything that will be cut out (full-body stills, frame-clip frames, icons, props): flat **`#FF00FF` magenta**. It is in no character palette, so it can be keyed out everywhere, including closed gaps like the hand-on-hip arm loop (a white background cannot be flood-filled there, and white collars and boots touch it). Key with a tolerance, then 1 px erode, then check the edge on `#1B1F4B` and on white. Use `scripts/tools/cutout_sprite.py` or the `bg-remove` skill.
- Scene backgrounds (key art, story stills, shop interior): same outline and 3-tone rules, but outlines at **half weight** and **20% less saturation** than the characters, so characters and live UI stay in front. The game's motif is the **sky cracking open into space with glowing cyan lines along the cracks**: use it in key art, loading and the victory screen.

### Forbidden
- No outline-free soft 3D, no subsurface skin, no rim light from behind, no violet studio backgrounds (Space Bananas territory).
- No white sticker borders, no halftone dots (direction B).
- No pure black, no grim or dark lighting, no glowing eyes.
- No text, letters, numbers or logos inside images. No "$", banknotes, crowns or treasure.
- No redrawn player ship inside character art: the real `playership.png` is composited on top (see key art below).
- No weapon pointed at anyone. No extra or fused fingers: Kai has 5, Zibbo 4 (3 fingers + thumb), Vex 5 in gloves.
- Never write "anime" or "manga" in a prompt: it pulls the eyes toward sparkle irises and long faces.

## Reference images per character

| Character | Master references | Note |
|---|---|---|
| Kai, face | `round1/A/pilot_portrait.png`, **after a skin recolour** (see below) | The face master. Every Kai prompt uploads it. |
| Kai, body | `round1/A/pilot_full.png`, **after the hand fix** | The body and costume master. |
| Kai, scene style | `round1/A/keyart.png` (cracked sky, clouds, light) | Background style only. Its ship is not a reference. |
| Icons | `round1/A/icons.png` | Icon master: same line, gloss and lighting for every new icon. |
| Zibbo | `round1/A/shopkeeper.png` for **style only** | Not the model reference: regenerate (below). |
| Orbi, Pepper, Captain Vex | none yet | First image of each = a 3-view turnaround on magenta, uploaded with the Kai portrait as style ref. That turnaround becomes the master. |

Rule: no image goes in the game until it is checked side by side with its master and with `playership.png` at the size it will be shown.

## What must be regenerated or fixed

1. **Kai's skin tone (all three A images).** I sampled `#EE8E4F` on her cheek in the A portrait; the bible says `#A86B45` (B and C came out at `#AD5B29` and `#B0694A`). The generator lightened her by a lot. This is a known generator bias and it must not stand: recolour the skin of the portrait to `#A86B45` / `#7E4A2E` (edit pass, keep everything else), then regenerate `pilot_full` and `keyart` from the corrected portrait. Check the hex on every future Kai image.
2. **Kai's hands.** `pilot_full` has fingerless gloves with a blue patch over the knuckles of the thumbs-up hand (it reads as a bruise or a glitch at small size); the key art has a bare hand with a white cuff. Lock bare hand + white cuff and redo `pilot_full`.
3. **Ship in the key art.** The A key art redrew the ship: thinner outline, different canopy position, smaller engines than `playership.png`. Rebuild the key art as layers: background plate (cracked sky, no ship, no Kai), Kai cut-out, and the real `playership.png` composited with its own engine glow. This also lets the menu reuse each layer.
4. **Zibbo is off-bible.** A drew a hooded purple coat instead of a vest with many bulging pockets, added a blue hair crest (it fights the two antennae, which are his silhouette read at 96 px; drop it), holds the energy cell in one hand (bible: both hands, like a prize), and has fused, lumpy fingers on the open hand. Regenerate as a bust and a full body with the vest, 4 fingers, both hands on the item, no crest.
5. **Icons, one colour check.** The torpedo icon is orange; the in-fight torpedo button is red. Pick one (I recommend the icon follows the button: red body, orange flame) before the icon set is extended.
6. **B and C images:** archive, not used. Nothing from them is a reference.

## Prompt template (A)

Fill the brackets. Upload the master references named in the table every time (face master for any Kai image, plus body master for full body, plus `playership.png` only when the ship is the subject of a separate layer). One image per chat.

```
[FORMAT: Square picture, 1:1 | Tall portrait picture, 2:3 | Tall portrait picture, 9:16].
[SUBJECT: who, from CHARACTER_BIBLE, with the exact costume list from the lock list].
[POSE / MOOD: one sentence, e.g. "She shrugs with a small smile and blows her hair tuft out of her face."].
Same character as the reference image: same face, same skin tone (warm brown #A86B45), same hair with the cyan streak on her right side, same orange goggles pushed up on her forehead, same white headset on her left ear with a cyan ball antenna, same jacket with orange collar tabs and the yellow star on her left chest. Bare hands with a white cuff at each wrist, five fingers.
[FRAMING: Bust portrait, head and shoulders, three-quarter view, looking at the viewer | Whole body from head to boots, 4 heads tall, with empty space around it].
[BACKGROUND: Plain flat background in #2B2F6B, nothing else | Plain flat pure magenta #FF00FF background for cut-out, no floor, no shadow, no scenery].
Art style: bold 2D cartoon game art. One even dark navy outline (#0E1030) around every shape, closed, never black. Cel shading with a base colour, one darker hard-edged shade and one small white highlight per shape; no gradients, except glossy goggle lenses, headset and metal. Light from the top-left, shadows to the bottom-right, no rim light. Bright saturated colours. It must look like it belongs next to a glossy cel-shaded mobile arcade spaceship sprite with thick navy outlines.
No text, no letters, no numbers, no logos, no watermark. No 3D render, no soft plastic look, no white sticker border, no halftone dots. Nothing scary, no weapons pointed at anyone.
```

For a mood set or frame clip, generate the **neutral pose first**, approve it, then make each mood or frame from that image ("same picture, only change her expression to ...") rather than from text. Frame clips (win / lose / dance): 4 to 6 key poses on magenta from the approved neutral, then in-between in Godot (squash, bob, rotate) instead of asking a generator for many frames.

## The pilot's on-screen presence

The fight screen is already full: logo + money + hearts top-left (and the combo callouts appear there), score + pause top-right, meters down the left edge, wheel, torpedo and minimap at the bottom, the ship in the bottom third. Kai must never sit over any of that or over the play field for long.

- **Start screen.** Keep the new menu layout (logo, real ship sprite, buttons). Add Kai as a waist-up cut-out at about 40% of screen width, standing beside the ship at ship height, overlapping a wing slightly, on a quiet cracked-sky background plate behind everything. Idle: slow 2 px bob and a blink every 3 to 5 s. First launch: thumbs-up; saved run: wave. She never covers a button; on the smallest phone she shrinks or hides first, before anything else moves.
- **HUD event portrait.** One slot, shared with Orbi: a **96 px round portrait** with the `#0E1030` ring and a sky-blue inner ring, sliding in from the **right edge just below the score / pause block**, with one speech pill of at most 7 words. On screen 2.0 s, then slides out. Only on events: sector start, boss arrival (goggles-down face, shown before the boss starts firing), shield low, first pickup of each kind, sector clear. At most one every 20 s, queued, never while a combo callout or the boss banner is on screen, never in the bottom 45% of the screen. Orbi takes the slot for tips in the first sectors; Kai takes it for emotion.
- **Result screens.** Game over: Kai bust, shrug face, between the title and the score, about 30% of screen width, "One more try!". Sector clear: thumbs-up bust, small. Victory: full body, arms raised, goggles up, with Orbi spinning beside her, on the cracked-sky plate. These screens have room; this is where her full-body art earns its cost.
- **Shop.** Zibbo is the face of the shop. Kai appears only as the same 96 px portrait top-right for 1.5 s after a purchase (thumbs-up).

## Next step

Fix the A portrait skin first (1 edit), then redo Kai full body and the hands, then the Zibbo bust and body, then turnarounds for Orbi, Pepper and Vex. After those 7 images, run a side-by-side consistency check (all masters plus 6 sprites on one sheet, colour and grayscale, 96 px and full size) before the remaining ~33 images.
