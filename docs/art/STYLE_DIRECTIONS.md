# Skybreaker style directions, round 1 (27/11/2026)

Three clearly different looks for everything around the fight: characters, UI, backgrounds, story art and icons. The in-play ship, enemy, boss and pickup sprites stay as they are in every direction (owner decision), so each direction says how it sits next to them. The cast is in `CHARACTER_BIBLE.md`; samples are in `round1/<A|B|C>/`, the exact prompts in `round1/prompts/` and copied at the end of this file. The choice is NOT made here: a kid panel and an art director vote next.

What the existing sprites are (the fixed neighbour): thick dark outline, glossy cel shading with two or three tones, saturated blue (player), red and gunmetal (raiders), orange (wingmate), light from the top-left, top-down view.

Rules shared by all three directions:
- Money = a gold coin with a star stamped on it + a number. Never "$", banknotes or cash piles.
- Space is deep blue to violet, never pure black. Pictures are never grim: bright key light, faces seen, no glowing-eyed people.
- Text in images: none. All titles and words are live text, so the 20 languages work.
- Readable at phone size: body text at least 28 canvas px, numbers in a font with a plain zero (no slash).
- Colour never carries meaning alone: every icon also has a distinct shape.

---

## A. Arcade Cel

**Concept.** Lift the sprites' own language into everything else. Characters, key art, shop and story pictures are drawn as bold 2D cartoons with the same thick dark outline and two-tone cel shading as the ships, so the whole game looks like one set of stickers from one artist. UI panels become chunky rounded cards with a dark 4 px outline, a soft inner highlight and one filled yellow primary button per screen. It is the closest to the sprites and the cheapest to keep consistent, and it stays "sharp sci-fi" enough for a 13 year old.

**Palette (6).**

| Role | Hex |
|---|---|
| Space background | `#1B1F4B` |
| Panel / card | `#2B2F6B` |
| Outline | `#0E1030` |
| Hero blue | `#2A9DF4` |
| Accent orange | `#FF8A1F` |
| Primary button / coin gold | `#FFD23F` |

**Line and shading.** One heavy, even outline in `#0E1030` (about 3% of the figure height; 4 px on UI cards at 1080 wide). Cel shading: base colour + one darker tone, hard edge, no gradients inside a shape. One crisp white highlight per round form. Light always from the top-left, as on the sprites. Backgrounds: same rules but thinner outlines and lower saturation, so the fight stays in front.

**Type feel.** Fredoka Bold (already in `assets/fonts/`) for buttons, body, numbers; rounded, plain zero, matching Noto weights for he / ja / ar. Orbitron only for the game title and 2 to 3 big headers.

**Next to the sprites.** Best fit: same outline, same shading, same light. Risk of the pilot looking flatter than the glossy ships is handled by allowing one glossy highlight on helmets, goggles and coins.

**Risks.** Can look "generic mobile cartoon" if the outline weight drifts between pictures; needs a style sheet and a fixed reference image for every generation. Faces in cel style drift more than ships; lock Kai with a turnaround before any production art.

## B. Poster Pop (flat vector stickers)

**Concept.** A graphic, poster-like world. Every character and icon is built from flat colour shapes with no gradients, a thick white sticker border and small halftone dot accents, laid on deep royal blue. UI is flat too: solid rounded rectangles, no glow, one big bright primary. It is clean, modern and very readable at small sizes, and it reads like a sticker album that the in-play sprites are stuck into.

**Palette (6).**

| Role | Hex |
|---|---|
| Space background | `#1F3A8A` |
| Panel / card | `#16285F` |
| Sticker border / text | `#FFFFFF` |
| Hero sky blue | `#4FB3FF` |
| Accent orange | `#FF7A1A` |
| Primary / coin yellow | `#FFC83D` |

**Line and shading.** No dark outline on characters: shapes are separated by colour, and the whole figure gets a white border of about 2.5% of its height. At most one flat darker shape per colour for shadow, never a gradient. Halftone dots (one size, 30% opacity) only as background accents, never on faces. Icons: flat, 2 colours each + white border.

**Type feel.** A heavy geometric sans (Fredoka Bold works; a squarer option would need a new font with Noto matches). All caps only for 1 to 2 word buttons.

**Next to the sprites.** Medium fit. The white sticker border helps: the glossy ships read as "the toys", the flat UI as "the album". The gap shows most on the start screen where a flat pilot meets the shaded ship; key art must redraw the ship flat (as in the sample) or add the white border to the real sprite.

**Risks.** Flat art can look cheap or "corporate infographic" if the shapes are too simple; faces lose emotion without shading. Generated flat art often sneaks in gradients (seen in round 1: soft shading on jackets). Halftone and white borders cost a little at 120 px HUD size.

## C. Toy Box 3D (glossy vinyl toys)

**Concept.** The cast and the world as soft 3D vinyl toys: rounded chunky shapes, big heads, smooth plastic, soft studio light with a blue rim, on a violet space backdrop. UI as thick rounded "plastic" buttons with a soft bevel and a drop shadow. The warmest and most huggable look, the closest to the sibling game's soft 3D pilots, and the most appealing to the youngest kids and to parents.

**Palette (6).**

| Role | Hex |
|---|---|
| Space background | `#2A2266` |
| Panel / card | `#3B2F7A` |
| Rim light / energy | `#6FD3FF` |
| Hero blue | `#3A8FE8` |
| Accent orange | `#FF8A2A` |
| Primary / coin gold | `#FFCB45` |

**Line and shading.** No outlines. Soft 3D shading with ambient occlusion, one key light top-left, one blue rim light from behind-right, glossy specular on helmets, goggles and coins, soft matte on cloth and skin. Icons are small 3D objects with the same light.

**Type feel.** Rounded heavy sans with a slight bevel or inner shadow on titles only (Fredoka Bold for body).

**Next to the sprites.** Weakest fit. The sprites are 2D cel with outlines; next to 3D toys they look flat and older. Workable only if the 3D art stays out of the fight (menus, shop, story) and the HUD portrait gets a dark outline ring to bridge the two.

**Risks.** Reads as a reskin of the sibling game (same render family as its 12 pilots); the 13 year olds may call it "for little kids" (the panel already said that about the plush mascot splash). 3D renders drift in face shape between pictures more than 2D. Highest effort to keep consistent.

---

## How the prompts are built

Every prompt = format sentence ("Square picture, 1:1" / "Tall portrait picture, 2:3" / "Tall portrait picture, 9:16") + subject + the direction's style sentence + negatives. The pilot portrait was made first in each direction; every other picture of that direction was generated on ChatGPT with that portrait uploaded as the reference (plus `playership.png` for the key art, and the current trader `shop/alien1.png` for who Zibbo is, not for style).

Engines used in round 1:
- A pilot portrait: ChatGPT, with `playership.png` as the style reference.
- B and C pilot portraits: Grok Imagine (4 variants each, one picked; Grok ignores the 1:1 request and returns 2:3).
- All other pictures: ChatGPT, one picture per chat, references as above.

Shared blocks used inside the prompts:
- **Kai:** "Kai, a cheerful 12-year-old girl space pilot: warm brown skin, short messy dark hair with one bright cyan streak, big friendly brown eyes, a confident grin, round orange flight goggles pushed up on her forehead, a sky-blue flight jacket with a white collar and a small yellow star patch on the chest, a chunky white headset over one ear with a tiny antenna. Friendly, brave, not scary, a kid hero for ages 7 to 13."
- **Zibbo:** "Zibbo, a chubby friendly green frog-like alien shopkeeper: wide happy mouth, big round eyes, two curly antennae, round brass goggles on his forehead, a purple vest with orange patches and many pockets stuffed with small gadgets and bolts, holding up a glowing blue energy cell to show it off. No money, no banknotes, no coins, no dollar signs, no crown, no treasure."
- **Negatives:** "No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone."

## Exact prompts (as sent)

### A. Arcade Cel

**pilot_portrait** (`round1/prompts/A_pilot_portrait.txt`)

> Square picture, 1:1. Bust portrait (head and shoulders) of Kai, a cheerful 12-year-old girl space pilot: warm brown skin, short messy dark hair with one bright cyan streak, big friendly brown eyes, a confident grin, round orange flight goggles pushed up on her forehead, a sky-blue flight jacket with a white collar and a small yellow star patch on the chest, a chunky white headset over one ear with a tiny antenna. Friendly, brave, not scary, a kid hero for ages 7 to 13. She looks at the viewer, three-quarter view. Plain flat background in #2B2F6B deep indigo, nothing else in the background. Art style: bold 2D cartoon game art in an arcade cel look. Thick dark navy outlines with one heavy, even line weight; clean cel shading with exactly two tones per colour plus one crisp white highlight; saturated bright colours; light from the top-left. It must look like it belongs next to a glossy cel-shaded mobile arcade spaceship sprite with thick outlines. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**pilot_full** (`round1/prompts/A_pilot_full.txt`)

> Tall portrait picture, 2:3. Full-body character picture of the same girl pilot as in the reference image, same face, hair, goggles and jacket: Kai, a cheerful 12-year-old girl space pilot: warm brown skin, short messy dark hair with one bright cyan streak, big friendly brown eyes, a confident grin, round orange flight goggles pushed up on her forehead, a sky-blue flight jacket with a white collar and a small yellow star patch on the chest, a chunky white headset over one ear with a tiny antenna. Friendly, brave, not scary, a kid hero for ages 7 to 13. She stands in a confident hero pose, one hand on her hip and the other giving a thumbs up, wearing sky-blue flight trousers and chunky white boots with orange soles. Whole body visible from head to boots with space around it. Plain flat pure white background for cut-out, no floor shadow, no scenery. Keep exactly the drawing style of the reference image. Art style: bold 2D cartoon game art in an arcade cel look. Thick dark navy outlines with one heavy, even line weight; clean cel shading with exactly two tones per colour plus one crisp white highlight; saturated bright colours; light from the top-left. It must look like it belongs next to a glossy cel-shaded mobile arcade spaceship sprite with thick outlines. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**shopkeeper** (`round1/prompts/A_shopkeeper.txt`)

> Square picture, 1:1. Bust portrait (head and shoulders) of Zibbo, a chubby friendly green frog-like alien shopkeeper: wide happy mouth, big round eyes, two curly antennae, round brass goggles on his forehead, a purple vest with orange patches and many pockets stuffed with small gadgets and bolts, holding up a glowing blue energy cell to show it off. No money, no banknotes, no coins, no dollar signs, no crown, no treasure. Draw him in exactly the same drawing style as the girl pilot reference image (line, shading, colour treatment); the frog image is only a reference for who he is, not for the style. Plain flat background in #2B2F6B deep indigo. Art style: bold 2D cartoon game art in an arcade cel look. Thick dark navy outlines with one heavy, even line weight; clean cel shading with exactly two tones per colour plus one crisp white highlight; saturated bright colours; light from the top-left. It must look like it belongs next to a glossy cel-shaded mobile arcade spaceship sprite with thick outlines. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**keyart** (`round1/prompts/A_keyart.txt`)

> Tall portrait picture, 9:16, phone start screen. Key art for a bright, happy space shooter game for kids. The hero spaceship from the ship reference image (keep its shape and colours: sky-blue body, orange cockpit canopy, swept wings, twin glowing blue engines) zooms upward through a bright sky that is cracking open into glittering space, with glowing light lines along the cracks. In the lower part of the picture, big and close to the viewer, the girl pilot from the portrait reference image (same face, cyan hair streak, orange goggles, sky-blue jacket) smiles and gives a thumbs up. The top third of the picture is calm, mostly empty deep blue space with a few small stars, left clear for a game logo. Cheerful and exciting, not dark. Keep exactly the drawing style of the girl portrait. Art style: bold 2D cartoon game art in an arcade cel look. Thick dark navy outlines with one heavy, even line weight; clean cel shading with exactly two tones per colour plus one crisp white highlight; saturated bright colours; light from the top-left. It must look like it belongs next to a glossy cel-shaded mobile arcade spaceship sprite with thick outlines. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**icons** (`round1/prompts/A_icons.txt`)

> Square picture, 1:1. A game icon sheet: six separate icons in a neat grid of 3 columns and 2 rows, with wide empty space between them, on a plain flat light grey background. The icons, all the same size and the same line weight and lighting: 1) a gold coin with a star stamped on its face, 2) a red heart, 3) a blue shield, 4) an orange torpedo rocket, 5) a silver repair wrench, 6) a yellow star. Each icon must read clearly at small size on a phone. Same drawing style as the reference image. Art style: bold 2D cartoon game art in an arcade cel look. Thick dark navy outlines with one heavy, even line weight; clean cel shading with exactly two tones per colour plus one crisp white highlight; saturated bright colours; light from the top-left. It must look like it belongs next to a glossy cel-shaded mobile arcade spaceship sprite with thick outlines. No text, no labels, no numbers, no dollar sign, no banknotes.


### B. Poster Pop

**pilot_portrait** (`round1/prompts/B_pilot_portrait.txt`)

> Square picture, 1:1. Bust portrait (head and shoulders) of Kai, a cheerful 12-year-old girl space pilot: warm brown skin, short messy dark hair with one bright cyan streak, big friendly brown eyes, a confident grin, round orange flight goggles pushed up on her forehead, a sky-blue flight jacket with a white collar and a small yellow star patch on the chest, a chunky white headset over one ear with a tiny antenna. Friendly, brave, not scary, a kid hero for ages 7 to 13. She looks at the viewer, three-quarter view. Plain flat background in #1F3A8A royal blue, nothing else in the background. Art style: flat vector poster graphics. No gradients and no soft shading: every colour is a flat shape, with at most one flat darker shape for shadow. Simple geometric forms, big clean colour blocks, a thick white sticker border around the whole figure, a few small halftone dot accents. Limited palette of bright candy colours on deep blue. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**pilot_full** (`round1/prompts/B_pilot_full.txt`)

> Tall portrait picture, 2:3. Full-body character picture of the same girl pilot as in the reference image, same face, hair, goggles and jacket: Kai, a cheerful 12-year-old girl space pilot: warm brown skin, short messy dark hair with one bright cyan streak, big friendly brown eyes, a confident grin, round orange flight goggles pushed up on her forehead, a sky-blue flight jacket with a white collar and a small yellow star patch on the chest, a chunky white headset over one ear with a tiny antenna. Friendly, brave, not scary, a kid hero for ages 7 to 13. She stands in a confident hero pose, one hand on her hip and the other giving a thumbs up, wearing sky-blue flight trousers and chunky white boots with orange soles. Whole body visible from head to boots with space around it. Plain flat pure white background for cut-out, no floor shadow, no scenery. Keep exactly the drawing style of the reference image. Art style: flat vector poster graphics. No gradients and no soft shading: every colour is a flat shape, with at most one flat darker shape for shadow. Simple geometric forms, big clean colour blocks, a thick white sticker border around the whole figure, a few small halftone dot accents. Limited palette of bright candy colours on deep blue. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**shopkeeper** (`round1/prompts/B_shopkeeper.txt`)

> Square picture, 1:1. Bust portrait (head and shoulders) of Zibbo, a chubby friendly green frog-like alien shopkeeper: wide happy mouth, big round eyes, two curly antennae, round brass goggles on his forehead, a purple vest with orange patches and many pockets stuffed with small gadgets and bolts, holding up a glowing blue energy cell to show it off. No money, no banknotes, no coins, no dollar signs, no crown, no treasure. Draw him in exactly the same drawing style as the girl pilot reference image (line, shading, colour treatment); the frog image is only a reference for who he is, not for the style. Plain flat background in #1F3A8A royal blue. Art style: flat vector poster graphics. No gradients and no soft shading: every colour is a flat shape, with at most one flat darker shape for shadow. Simple geometric forms, big clean colour blocks, a thick white sticker border around the whole figure, a few small halftone dot accents. Limited palette of bright candy colours on deep blue. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**keyart** (`round1/prompts/B_keyart.txt`)

> Tall portrait picture, 9:16, phone start screen. Key art for a bright, happy space shooter game for kids. The hero spaceship from the ship reference image (keep its shape and colours: sky-blue body, orange cockpit canopy, swept wings, twin glowing blue engines) zooms upward through a bright sky that is cracking open into glittering space, with glowing light lines along the cracks. In the lower part of the picture, big and close to the viewer, the girl pilot from the portrait reference image (same face, cyan hair streak, orange goggles, sky-blue jacket) smiles and gives a thumbs up. The top third of the picture is calm, mostly empty deep blue space with a few small stars, left clear for a game logo. Cheerful and exciting, not dark. Keep exactly the drawing style of the girl portrait. Art style: flat vector poster graphics. No gradients and no soft shading: every colour is a flat shape, with at most one flat darker shape for shadow. Simple geometric forms, big clean colour blocks, a thick white sticker border around the whole figure, a few small halftone dot accents. Limited palette of bright candy colours on deep blue. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**icons** (`round1/prompts/B_icons.txt`)

> Square picture, 1:1. A game icon sheet: six separate icons in a neat grid of 3 columns and 2 rows, with wide empty space between them, on a plain flat light grey background. The icons, all the same size and the same line weight and lighting: 1) a gold coin with a star stamped on its face, 2) a red heart, 3) a blue shield, 4) an orange torpedo rocket, 5) a silver repair wrench, 6) a yellow star. Each icon must read clearly at small size on a phone. Same drawing style as the reference image. Art style: flat vector poster graphics. No gradients and no soft shading: every colour is a flat shape, with at most one flat darker shape for shadow. Simple geometric forms, big clean colour blocks, a thick white sticker border around the whole figure, a few small halftone dot accents. Limited palette of bright candy colours on deep blue. No text, no labels, no numbers, no dollar sign, no banknotes.


### C. Toy Box 3D

**pilot_portrait** (`round1/prompts/C_pilot_portrait.txt`)

> Square picture, 1:1. Bust portrait (head and shoulders) of Kai, a cheerful 12-year-old girl space pilot: warm brown skin, short messy dark hair with one bright cyan streak, big friendly brown eyes, a confident grin, round orange flight goggles pushed up on her forehead, a sky-blue flight jacket with a white collar and a small yellow star patch on the chest, a chunky white headset over one ear with a tiny antenna. Friendly, brave, not scary, a kid hero for ages 7 to 13. She looks at the viewer, three-quarter view. Plain flat background in #3B2F7A soft violet, nothing else in the background. Art style: soft 3D render that looks like a glossy vinyl collectible toy. Rounded chunky proportions with a big head and small body, smooth plastic and soft rubber materials, soft studio lighting with a gentle blue rim light, bright saturated colours, no outlines. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**pilot_full** (`round1/prompts/C_pilot_full.txt`)

> Tall portrait picture, 2:3. Full-body character picture of the same girl pilot as in the reference image, same face, hair, goggles and jacket: Kai, a cheerful 12-year-old girl space pilot: warm brown skin, short messy dark hair with one bright cyan streak, big friendly brown eyes, a confident grin, round orange flight goggles pushed up on her forehead, a sky-blue flight jacket with a white collar and a small yellow star patch on the chest, a chunky white headset over one ear with a tiny antenna. Friendly, brave, not scary, a kid hero for ages 7 to 13. She stands in a confident hero pose, one hand on her hip and the other giving a thumbs up, wearing sky-blue flight trousers and chunky white boots with orange soles. Whole body visible from head to boots with space around it. Plain flat pure white background for cut-out, no floor shadow, no scenery. Keep exactly the drawing style of the reference image. Art style: soft 3D render that looks like a glossy vinyl collectible toy. Rounded chunky proportions with a big head and small body, smooth plastic and soft rubber materials, soft studio lighting with a gentle blue rim light, bright saturated colours, no outlines. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**shopkeeper** (`round1/prompts/C_shopkeeper.txt`)

> Square picture, 1:1. Bust portrait (head and shoulders) of Zibbo, a chubby friendly green frog-like alien shopkeeper: wide happy mouth, big round eyes, two curly antennae, round brass goggles on his forehead, a purple vest with orange patches and many pockets stuffed with small gadgets and bolts, holding up a glowing blue energy cell to show it off. No money, no banknotes, no coins, no dollar signs, no crown, no treasure. Draw him in exactly the same drawing style as the girl pilot reference image (line, shading, colour treatment); the frog image is only a reference for who he is, not for the style. Plain flat background in #3B2F7A soft violet. Art style: soft 3D render that looks like a glossy vinyl collectible toy. Rounded chunky proportions with a big head and small body, smooth plastic and soft rubber materials, soft studio lighting with a gentle blue rim light, bright saturated colours, no outlines. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**keyart** (`round1/prompts/C_keyart.txt`)

> Tall portrait picture, 9:16, phone start screen. Key art for a bright, happy space shooter game for kids. The hero spaceship from the ship reference image (keep its shape and colours: sky-blue body, orange cockpit canopy, swept wings, twin glowing blue engines) zooms upward through a bright sky that is cracking open into glittering space, with glowing light lines along the cracks. In the lower part of the picture, big and close to the viewer, the girl pilot from the portrait reference image (same face, cyan hair streak, orange goggles, sky-blue jacket) smiles and gives a thumbs up. The top third of the picture is calm, mostly empty deep blue space with a few small stars, left clear for a game logo. Cheerful and exciting, not dark. Keep exactly the drawing style of the girl portrait. Art style: soft 3D render that looks like a glossy vinyl collectible toy. Rounded chunky proportions with a big head and small body, smooth plastic and soft rubber materials, soft studio lighting with a gentle blue rim light, bright saturated colours, no outlines. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone.

**icons** (`round1/prompts/C_icons.txt`)

> Square picture, 1:1. A game icon sheet: six separate icons in a neat grid of 3 columns and 2 rows, with wide empty space between them, on a plain flat light grey background. The icons, all the same size and the same line weight and lighting: 1) a gold coin with a star stamped on its face, 2) a red heart, 3) a blue shield, 4) an orange torpedo rocket, 5) a silver repair wrench, 6) a yellow star. Each icon must read clearly at small size on a phone. Same drawing style as the reference image. Art style: soft 3D render that looks like a glossy vinyl collectible toy. Rounded chunky proportions with a big head and small body, smooth plastic and soft rubber materials, soft studio lighting with a gentle blue rim light, bright saturated colours, no outlines. No text, no labels, no numbers, no dollar sign, no banknotes.


### B redo prompts (the B shopkeeper and icons now in `round1/B/` come from these)

The first B shopkeeper and icon sheet came back with dark outlines and glossy highlights, which break direction B, so both were regenerated with the same prompt plus a strict flat rule. The reference for the redo was `B/pilot_full.png` (plus `shop/alien1.png` for the shopkeeper).

**shopkeeper_v2** (`round1/prompts/B_shopkeeper_v2.txt`)

> Square picture, 1:1. Bust portrait (head and shoulders) of Zibbo, a chubby friendly green frog-like alien shopkeeper: wide happy mouth, big round eyes, two curly antennae, round brass goggles on his forehead, a purple vest with orange patches and many pockets stuffed with small gadgets and bolts, holding up a glowing blue energy cell to show it off. No money, no banknotes, no coins, no dollar signs, no crown, no treasure. Draw him in exactly the same drawing style as the girl pilot reference image (line, shading, colour treatment); the frog image is only a reference for who he is, not for the style. Plain flat background in #1F3A8A royal blue. Art style: flat vector poster graphics. No gradients and no soft shading: every colour is a flat shape, with at most one flat darker shape for shadow. Simple geometric forms, big clean colour blocks, a thick white sticker border around the whole figure, a few small halftone dot accents. Limited palette of bright candy colours on deep blue. No text, no letters, no numbers, no logos, no watermark. Correct hands with five fingers. Nothing scary, no weapons pointed at anyone. Strict flat vector rule: NO black or dark outlines anywhere, shapes are separated only by colour; NO gradients, NO glossy highlights, NO soft shading; every area is one flat colour, with at most one flat darker shape for shadow; a thick white sticker border around each object; a few small halftone dot accents in the background only.

**icons_v2** (`round1/prompts/B_icons_v2.txt`)

> Square picture, 1:1. A game icon sheet: six separate icons in a neat grid of 3 columns and 2 rows, with wide empty space between them, on a plain flat light grey background. The icons, all the same size and the same line weight and lighting: 1) a gold coin with a star stamped on its face, 2) a red heart, 3) a blue shield, 4) an orange torpedo rocket, 5) a silver repair wrench, 6) a yellow star. Each icon must read clearly at small size on a phone. Same drawing style as the reference image. Art style: flat vector poster graphics. No gradients and no soft shading: every colour is a flat shape, with at most one flat darker shape for shadow. Simple geometric forms, big clean colour blocks, a thick white sticker border around the whole figure, a few small halftone dot accents. Limited palette of bright candy colours on deep blue. No text, no labels, no numbers, no dollar sign, no banknotes. Strict flat vector rule: NO black or dark outlines anywhere, shapes are separated only by colour; NO gradients, NO glossy highlights, NO soft shading; every area is one flat colour, with at most one flat darker shape for shadow; a thick white sticker border around each object; a few small halftone dot accents in the background only.

