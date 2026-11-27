# Round 2 notes (27/11/2026)

Production pass on the locked direction A (Arcade Cel), rules in `../ART_BIBLE.md`. Everything was generated on the Mac with the screen unlocked, one job per engine: ChatGPT (with the master reference uploaded every time) for every character and icon image, Grok Imagine for the key-art background plate only (no character in it). The ChatGPT queue was shared with two other projects, so jobs ran one at a time between theirs. Provenance: all images are AI-generated, then edited by script (skin recolour, cut-out, compositing); no hand painting.

Review sheet: `sheet_before_after.jpg` (a start screen, b shopkeeper, c Kai, d icons at 256 and 48 px beside the old shop icons). Prompts: `prompts/`. Raw renders and tools: `work/` (`cg/`, `grok/`, `skin_recolor.py`, `cutout_magenta.py`, `compose_keyart.py`, `split_icons.py`, `make_sheet.py`).

## What exists

| Asset | Path | How it was made |
|---|---|---|
| Kai face master | `kai/kai_ref.png` | Round 1 A portrait recoloured to `#A86B45`, then regenerated from it as a 13 year old with a smirk, then recoloured again (render came back `#BB7142`). |
| Kai moods | `assets/sprites/pilot/kai_portrait_{neutral,happy,sad,surprised}.png` (512 px, flat `#2B2F6B`), full size in `kai/` | Each made from the face master ("same picture, only change the expression"), skin recoloured on each (they came back `#B26E44` to `#BE774A`). |
| Kai full body | `assets/sprites/pilot/kai_full_still.png` (819x1515, transparent) | Running, fist forward, hand on headset. Magenta original `kai/kai_full_raw.png`, fixed copy `kai/kai_full_fixed.png`. |
| Zibbo | `assets/sprites/shop/keeper_{idle,happy,sorry}.png` (1024 square, transparent) | Idle from text + round 1 frog as style ref; happy and sorry from idle. |
| Key art | `assets/sprites/ui/keyart_start.png` (1080x1920) | Layers: Grok plate (`keyart/plate.png`) + 4 real enemy sprites (grunt x2, strafer, lancer) + Kai cut-out + the real `playership.png` with a drawn engine glow, all by `work/compose_keyart.py`. |
| Icons | `assets/sprites/ui/icons_q/*.png` (12, 256 px, transparent) | Two 3x2 sheets on magenta (`icons/sheet_a.png`, `sheet_b.png`) cut by `work/split_icons.py`. |

All cut-outs: magenta key (border-connected plus enclosed pockets), alpha from "magenta-ness", colour un-mixed from magenta, 1 px choke, nearest colour bled into transparent pixels. Checked on `#1B1F4B`, white and magenta at 3x zoom (`work/edge_*.jpg`): no pink fringe, no halo. Apple Vision was not needed: the magenta key gave clean closed edges on every image.

Skin check: every Kai image measured after the fix: `#A86B45` / `#A86C45`.

## Rejected or repaired, and why

- **Round 1 A portrait as face master:** skin `#EE8E4F` (far too light) and it read as about 9 years old. Recoloured, then used only as the seed for the new master.
- **Kai full body, first render, repaired not rejected:** an orange blob (a stray object) sat between the fist and the belt. Painted out to magenta and the fist's missing outline redrawn by script (`kai/kai_full_fixed.png`). Skin was `#CA7543`, recoloured.
- **Zibbo sorry, first take (`rejected/zibbo_sorry_v1_raised_finger.png`):** one raised finger with curled knuckles on both sides. It is an index finger, but at shop size the silhouette can read as a rude gesture. Redone with an open palm-up shrug (`prompts/zibbo_sorry_v2.txt`, 4 fingers checked); v2 is installed.
- **Icon sheet B, first run:** the browser failed to start (the profile was still closing after another project's job). Re-run, no image lost.
- **Wrench icon:** the bolt hole kept a purple dot after the key; filled with the outline navy.
- **Grok plates 2 to 4:** 2 is a big black hole in the sky (too dark), 3 has a planet surface that fights the clouds, 4 is darker and flatter. Plate 1 kept.
- **Generated raiders:** not asked for. The plate has no ships at all; the enemies in the key art are the real sprites, so they always match the game.

## Still off-model or weak

- **Kai's hair in the full body is shoulder-length**, longer than the short tuft of the face master. Next full-body prompt: "short hair, ends above the jaw".
- The full body reads as a one-piece flight suit rather than jacket + trousers; the front boot sole touches the bottom of the original frame (no cut, but no margin).
- Moods: "sad" reads as determined more than sad (that was the brief, but a lose screen might want a softer face). Happy keeps a slightly frowning brow.
- **Key art in the real menu:** with key art, `StartScreen.gd` draws the logo at the top of the hero (about 11% to 39% of the screen) and the buttons from about 58% down, so only Kai's head and shoulders show between them (see the mock in the sheet; the tagline crosses her chest). If the owner wants more of Kai on screen, a knees-up pose (`prompts/kai_keyart_pose.txt`, not run) or a smaller logo is needed. On 19.5:9 phones about 9% is cropped off each side; nothing important is there.
- The engine glow under the composited ship is a simple radial glow, not a flame; fine at menu size, plain at full size.
- The enemy sprites in the key art are small and top-down; they read as "ships" but not obviously as enemies at a glance (red helps).
- Icons: phaser and beam are thin at 48 px; missile and torpedo are both rockets (white vs red keeps them apart); the speed icon's white speed lines vanish on white backgrounds (fine on the dark HUD). The phaser is a hand blaster pointing at nothing.
- Zibbo happy: the raised arms are long and loop over his head; the vest bottom is cut flat by the frame (waist-up by design).
- I did not run Godot. `.import` files for the new PNGs appeared next to them anyway (a running Godot editor picked them up); check that `keyart_start.png` and the keepers import with mipmaps like `alien1.png` before shipping.
