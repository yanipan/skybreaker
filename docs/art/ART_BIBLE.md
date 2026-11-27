# Skybreaker art bible, v1 (locked 27/11/2026)

Direction **A, Arcade Cel**, locked by the art director vote (`round1/VOTE_art_director.md`, 40 against 29 and 23), with the kid panel's requests adopted (`round1/VOTE_kids.md`). Who the characters are lives in `CHARACTER_BIBLE.md`; this page says how they are drawn. The in-play sprites (`assets/sprites/*.png`) are the style sheet and never change. When this page and an older file disagree, this page wins.

## 1. Line
- One outline colour for everything: **`#0E1030`** deep navy. Never pure black.
- Outer silhouette: **0.7% of the image's long side** (7 to 8 px at 1024, 10 to 12 px at 1536). Inner lines (folds, seams, eyelids): **half** of that. No tapered brush lines, no sketchy double lines.
- The outer outline is always **closed**, so a cut-out never leaks.
- Scene backgrounds (key art plate, shop interior, story): outlines at **half weight**, colours **20% less saturated** than the characters.

## 2. Shading and light
- Per colour: **base + one darker hard-edged shade + one crisp white highlight**. No gradients inside skin, cloth or hair.
- Gradients only on glossy parts: goggle lenses, headset disc, coins, energy cells, metal buckles, engine glow (as on the ship canopy).
- One key light from the **top-left**, cool fill; shade sits bottom-right. **No rim light** from behind, no coloured mood light on faces. Faces are always fully lit.

## 3. Palette (hex, locked)
| Use | Base | Shade | Highlight |
|---|---|---|---|
| Outline | `#0E1030` | | |
| Portrait background | `#2B2F6B` | | |
| Space / menu background | `#1B1F4B` (UI navy `#14193D` stays) | | |
| Cut-out key colour | `#FF00FF` magenta (in no palette) | | |
| Kai jacket | `#2A9DF4` | `#1767B8` | `#9EDCFF` |
| Kai white parts | `#F4F7FF` | `#B9C3E0` | |
| Kai goggles lens / strap / soles | `#FF8A1F` (lens top `#FFC21A`) | `#C85A12` | white |
| Gunmetal rims, buckles | `#5A6078` | `#3A3F55` | `#B9C3E0` |
| Kai skin | **`#A86B45`** | `#7E4A2E` | `#C98A60` (cheek marks) |
| Kai hair | `#241B2E` | `#160F1E` | sheen `#5B6C8F` |
| Cyan (streak, headset disc, antenna ball, glows, sky cracks) | `#35E0FF` | `#1FA8D0` | white |
| Star patch, coin gold, primary button | `#FFD23F` | `#E0A21A` | white |
| Zibbo | skin `#5BC94A`, belly `#C8F08A`, vest `#7B3FC4`, patches `#FF8A1F`, goggles brass `#D9A441`, glow `#35E0FF` | | |
| Torpedo (icon and button) | red `#D7263D`, shade `#8E1426`, flame `#FF8A1F` | | |
| Raiders, Vex | red `#D7263D`, gunmetal `#4A4F5C`, gold trim `#FFC23D` | | |

**Skin check:** sample Kai's cheek on every new image. Generators lighten her (round 1 came back `#EE8E4F`). Anything lighter than about `#B87850` is fixed (recolour pass, `round2/work/skin_recolor.py`) or regenerated.

## 4. Eyes and face
- Oval eyes, brown iris `#6B3A1C` with a darker ring, round black pupil, **two white highlights** (big top-left, small bottom-right). One thick upper lash line with a small outer flick, no lower lashes, no sparkle-filled irises.
- Thick, short dark brows carry the emotion.
- **Kai's identity mark: three short blush strokes on each cheek** (`#C98A60`), in every image.
- Mouth: one simple shape, no outlined lips.

## 5. Proportions and age
- **Kai reads as 12 to 14** (kids: "too cute, make her older and cooler"). Slightly longer face and chin than round 1, eyes a little smaller, a **confident one-sided smirk** as her default face. The big open grin is kept for winning only.
- Kai full body: **4 heads tall**, big boots (half a head each), slim legs, wide stance.
- Busts: head about 55% of the frame height, cut at mid-chest, three-quarter view, looking at the viewer.
- **Poses are actions, not thumbs-up** (kids: "she's not doing anything"): running to the ship, pointing at the sky, hand on the headset listening, pulling the goggles down. A thumbs-up is allowed only as the small post-purchase reaction.
- Zibbo: 3 heads tall, wide **round** pear body, short legs. Orbi: a ball with 2 side fins. Pepper: 4 heads, helmet 1.3 x head. Vex: 3.5 heads with a hat twice his head height.

## 6. Kai costume (exact, check every image)
- Goggles: two round orange lenses in gunmetal rims, orange strap, **pushed up on the forehead** (down only in the boss-arrival frame).
- Headset: white, on **her left ear (viewer's right)**, cyan disc, thin antenna with a **cyan ball tip**. No microphone boom.
- Hair: near-black, spiky tuft on top, **cyan streak on her right side (viewer's left)**.
- Jacket: sky blue, white stand-up collar with **two orange collar tabs**, white zipper, dark grey undershirt, white upper-sleeve bands, **yellow star patch on her left chest (viewer's right)**.
- Hands: **bare, five fingers, white cuff band at each wrist**. No gloves, no fingerless gloves.
- Lower body: sky-blue flight trousers with two cargo pockets, grey belt with gunmetal buckle, small white pouch on her left hip, white boots with **chunky orange soles** and orange square accents.

## 7. Zibbo (kids' requests adopted)
- Friendly and **rounder**: round head, soft round body, round fingertips.
- **No teeth** (an open mouth shows a pink tongue only), **no claws, no nails, no purple nails**: plain green 4-finger hands (3 fingers + thumb).
- **Purple vest with orange patches and bulging gadget pockets**, open over the pale belly. **No hood, no coat, no hair crest** (the two curly antennae are his silhouette).
- Brass goggles with cyan lenses on his forehead, and the **glowing cyan energy cell** held in both hands like a prize.
- **Never cash:** no coins in his hands, no banknotes, no "$", no treasure, no crown.

## 8. Backgrounds and layers
- Portraits and HUD faces: flat `#2B2F6B`.
- Anything to be cut out (full body, keeper, icons, props): flat `#FF00FF`, keyed out (border-connected key or Apple Vision mask, 1 px choke, edge un-mixed), checked on `#1B1F4B` and on white.
- Key art is **layered**: painted plate (no ship, no Kai) + Kai cut-out + the real `playership.png` and real enemy sprites composited by script. The generator never draws the player ship.
- Motif: the **sky cracking open with glowing cyan lines** (key art, loading, victory). Start screen is **night space**, dark navy, never daytime blue.

## 9. Icons
- Chunky glossy objects with the same navy outline and top-left gloss; the kids asked to keep "the shiny look" and a dark outline for small sizes, which A already has.
- Shape carries meaning before colour: coin = round with a stamped star; star icon = pale blue-white star (not gold) so it never reads as the coin. **Torpedo is red** with an orange flame, matching the in-fight torpedo button.
- 256 px transparent PNG, must read at 48 px (checked by downscaling).

## 10. Forbidden
- Outline-free soft 3D, subsurface skin, rim light from behind, violet studio backgrounds (Space Bananas look).
- White sticker borders, halftone dots.
- Pure black, grim or dark lighting, glowing eyes, tears, injuries.
- Text, letters, numbers or logos inside images. "$", banknotes, crowns, treasure.
- A redrawn player ship. Weapons pointed at anyone. Extra or fused fingers (Kai 5, Zibbo 4, Vex 5 in gloves). Pointy teeth.
- The words "anime" or "manga" in a prompt.

## 11. Prompt template
Fill the brackets; one image per chat; always upload the master reference of the character. For moods, generate the neutral first and make each mood from that image ("same picture, only change ..."). Ready-made texts are in `round2/prompts/` (`style.txt`, `same_kai.txt`, `same_zibbo.txt`).

```
[FORMAT: Square picture, 1:1 | Tall portrait picture, 2:3 | Wide landscape picture, 3:2].
[SUBJECT: who, with the exact costume list from section 6 or 7].
[POSE / MOOD: one action sentence].
Same character as the reference image: same face, same skin tone (warm brown #A86B45, keep it this dark, do not lighten it), same near-black hair with the cyan streak on her right side (viewer's left), same orange goggles pushed up on her forehead, same white headset on her left ear (viewer's right) with a cyan ball antenna, same jacket with orange collar tabs and the yellow star on her left chest (viewer's right), same three blush strokes on each cheek. Bare hands with a white cuff at each wrist, five fingers.
[FRAMING: Bust portrait, head and shoulders, three-quarter view, looking at the viewer | Whole body from head to boots, 4 heads tall, with empty space around it].
[BACKGROUND: Plain flat background in #2B2F6B, nothing else | Plain flat pure magenta #FF00FF background for cut-out, no floor, no shadow, no scenery].
Art style: bold 2D cartoon game art. One even dark navy outline (#0E1030) around every shape, closed, never black. Cel shading with a base colour, one darker hard-edged shade and one small white highlight per shape; no gradients, except glossy goggle lenses, headset and metal. Light from the top-left, shadows to the bottom-right, no rim light. Bright saturated colours. It must look like it belongs next to a glossy cel-shaded mobile arcade spaceship sprite with thick navy outlines.
No text, no letters, no numbers, no logos, no watermark. No 3D render, no soft plastic look, no white sticker border, no halftone dots. Nothing scary, no weapons pointed at anyone.
```

## 12. Reference image per character (upload every time)
| Character | Master | Use |
|---|---|---|
| Kai, face | `round2/kai/kai_ref.png` | every Kai image |
| Kai, body | `assets/sprites/pilot/kai_full_still.png` (cut-out; the magenta original is `round2/kai/kai_full_raw.png`) | every full-body or knees-up Kai image, together with the face master |
| Kai, moods | `assets/sprites/pilot/kai_portrait_<mood>.png` | HUD and result screens |
| Zibbo | `round2/zibbo/zibbo_idle_raw.png` (cut-out `assets/sprites/shop/keeper_idle.png`) | every Zibbo image |
| Scene style | `round2/keyart/plate.png` | backgrounds: crack motif, cloud and star style |
| Icons | `assets/sprites/ui/icons_q/*.png` (sheets in `round2/icons/`) | every new icon |
| Orbi, Pepper, Vex | none yet | first image of each = 3-view turnaround on magenta, with the Kai face master as style ref |

Rule: nothing goes into the game until it has been checked beside its master and beside `playership.png` at its on-screen size.
