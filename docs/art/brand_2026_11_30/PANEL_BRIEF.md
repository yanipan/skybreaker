# Skybreaker icon + logo panel, 30/11/2026

SIMULATED personas played by Claude, not real people. Useful for spotting readability and appeal problems, not for predicting installs.

## What the game is
Free cartoon vertical space shooter (9+). Hero pilot Kai flies a blue fighter through 24 sectors, the "Sky Race" story against the comic raider Captain Vex, a frog-alien shopkeeper Zibbo, boss fights, co-op with a friend via QR code. No ads, no purchases.

## Personas
Kids (from the round 1 art vote): Mia 7, Ethan 8, Sofia 8, Jayden 9, Ruby 10, Noam 10 (Israel), Oliver 11, Aaliyah 12, Lucas 13 (wants serious and tough), Haoran 13.
Adults:
- Dana, 38, Israeli mum of two (8 and 11), picks and installs the kids' games, wary of ads, violence and "casino" looks.
- Marcus, 26, casual mobile gamer, plays on the bus, scrolls the store "Top free action" list fast.
- Kenji, 34, retro shoot-'em-up fan (Raiden, Galaga), judges whether it looks like a real shmup.
- Tamar, 15, plays Brawl Stars and Clash Royale, decides by "is this cringe or cool".

## How to judge
Look at `panel_sheet.png`: the CURRENT icon (0) and six new icons (1-6) at store size and at small size (60 px, as on a home screen or a search result), then `panel_logos.png`: CURRENT logo (0) and three new logos (1-3).
Stay fully in character. Kids answer in kid words.

For each icon 0-6, score 1-10:
- TAP: in a store search for "space shooter", would you tap it?
- GET: from the icon alone, do you know what kind of game it is?
- SMALL: still clear at 60 px?
Then: your favourite icon and one sentence why; the one you'd never tap and why.

For each logo 0-3, score 1-10 COOL and READ (can you read the name instantly). Favourite logo and why.

## Output (per persona, exactly this shape)
```
### Name (age)
icons TAP/GET/SMALL: 0=a/b/c 1=a/b/c 2=... 6=a/b/c
fav icon: N, "quote"
never: N, "quote"
logos COOL/READ: 0=a/b 1=a/b 2=a/b 3=a/b
fav logo: N, "quote"
```
