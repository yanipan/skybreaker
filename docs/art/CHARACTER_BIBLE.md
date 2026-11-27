# Skybreaker character bible, v1 (27/11/2026)

Status: proposal for round 1. Nothing in the game reads this file. The style of the drawings is still open (see `STYLE_DIRECTIONS.md`); this page fixes WHO the characters are, so every direction draws the same people.

Audience: kids 8 to 13 first (readable for a 7 year old), casual arcade adults second.

## Fixed rules for the whole cast

1. **Sit next to the sprites.** The in-play ships, enemies, bosses and pickups do not change. Every character colour scheme borrows from them: the hero side is sky blue + orange (`playership.png`), the wingmate is orange (`sidekickship.png`), the raiders are red + gunmetal (`enemy_grunt.png`).
2. **Silhouette first.** Each character must be named from a solid black shape at 96 px: Kai = spiky hair tuft + round goggles, Orbi = a ball with one antenna, Zibbo = wide pear shape + two curly antennae, Pepper = big round helmet + scarf tail, Captain Vex = huge tricorn-style space hat + cape.
3. **No money imagery.** Money is a gold coin with a star stamped on it and a number. Never "$", never banknotes, never piles of cash, chests of gold or crowns.
4. **Friendly, not grim.** No blood, no skulls, no glowing-eyed people, no one dying on screen. Ships **pop**, pilots float off in a bubble and come back.
5. **Words every child can read.** Lines are at most 7 words, simple present or past tense, no idioms, no puns that break in translation, no slang ("noob", "GG", "lit"). Each line must still make sense in all 20 languages after a literal translation.
6. **Never tease the player's skill.** Characters cheer, warn, boast about themselves, or laugh at themselves. "Watch out, left side!" is fine; "You missed again" is not.
7. **Names are short, easy to say in any script and not taken from other games or films.** None of them repeat the AI partner call signs in `scripts/net/AiPilot.gd` (VIPER, FALCON, ORION, NOVA, ECHO, TALON, ATLAS, LYNX, RAVEN, COMET).

## Cast overview

| Character | Role | One sentence | Shape | Main colours |
|---|---|---|---|---|
| **Kai** | the player's pilot, face of the game | A 12 year old ace who flies the blue ship and never gives up. | triangle tuft on a round head (brave + friendly) | sky blue, orange, white |
| **Orbi** | mission control voice | A small round helper robot who talks to Kai over the radio. | circle (safe, kind) | white, cyan, soft yellow |
| **Zibbo** | shopkeeper at the starbase | A chubby frog trader who loves gadgets and loves showing them off. | pear / wide oval (cosy, funny) | frog green, purple, orange |
| **Pepper** | wingmate (the orange sidekick ship) | Kai's best friend, a bit clumsy, always loyal. | round helmet + long scarf (playful) | orange, cream, teal |
| **Captain Vex** | rival, leader of the red raiders | A show-off space raider who wants to be the best, loses, and comes back louder. | big angular hat over a small body (bluster, not danger) | raider red, gunmetal, gold trim |

---

## 1. Kai (the pilot, the hero)

- **Age feel:** 12. Old enough to be cool for a 13 year old, young enough that an 8 year old wants to be her.
- **Personality in three words:** brave, cheerful, stubborn.
- **Way of speaking:** short, upbeat, first person. Calls the player's actions "we". Speaks to Orbi and Pepper by name. Never shouts angry words; when she loses she laughs and tries again.
- **Sample lines:**
  1. "Let's go! Sky, here we come!"
  2. "Nice shot! Keep it up!"
  3. "Big one ahead. Stay with me."
  4. "Shield is low. Careful now."
  5. "We did it! Next sector!"
  6. "Oops. One more try!"
- **Colours:** jacket sky blue `#2A9DF4`, jacket shade `#1767B8`, goggles orange `#FF8A1F` (same orange as the ship canopy), collar and headset white `#F4F7FF`, hair dark brown `#2B1A12` with one cyan streak `#35E0FF`, skin warm brown `#A86B45`, star patch yellow `#FFD23F`.
- **Silhouette:** round head with a spiky tuft on top, two round goggle lenses on the forehead (the strongest read), a headset antenna on one side, a short boxy jacket. Full body: slim, wide stance, big boots.
- **Signature prop:** the round orange flight goggles, pushed up on her forehead when she talks, pulled down over her eyes when a boss arrives. The goggles match the orange canopy of `playership.png`, so pilot and ship read as one.
- **When she wins:** pulls the goggles up, big grin, thumbs up, a star sparkle in one eye.
- **When she loses:** blows her hair tuft out of her face, shrugs with a small smile, cracks her knuckles: "One more try!"
- **Where she appears:**
  - Start screen: key art, big, with the blue ship flying up behind her through the cracked sky (replaces the frog-king art).
  - HUD: a small round portrait (about 120 px) slides in top-left for 2 seconds on events only: boss arrival, low shield, first pickup of each kind, sector clear. Never during normal fighting.
  - Shop: small, top-right, reacting to a purchase (thumbs up).
  - Result screens: Game Over (shrug face + "One more try!"), Victory (goggles up, arms raised).
  - Story: the "you" of the cutscenes, always seen from the front and smiling or focused, never hurt.

## 2. Orbi (mission control voice)

- **Age feel:** no age; behaves like a kind, slightly fussy older helper.
- **Personality in three words:** calm, kind, precise.
- **Way of speaking:** clear radio voice, gives one fact per line, uses Kai's name. Starts important warnings with "Kai," so a child learns to listen. A soft "beep" sound before each line (sound, not written).
- **Sample lines:**
  1. "Kai, enemy ships ahead."
  2. "The big ship has a shell. Hit the plates."
  3. "Pick up the green cross for health."
  4. "Starbase ahead. Time to shop!"
  5. "Great flying. Sector clear!"
  6. "Your ship is safe. Let's try again."
- **Colours:** shell white `#F4F7FF`, face screen dark navy `#14193D`, eye lights cyan `#35E0FF`, antenna tip soft yellow `#FFD23F`, band light blue `#7CC8FF`.
- **Silhouette:** a ball the size of a melon, one thin antenna with a ball tip, two tiny side fins. A face screen with two dot eyes that change shape (happy arcs, worried lines).
- **Signature prop:** the antenna light, which blinks yellow when Orbi has news.
- **When the player wins:** spins in a circle, eyes turn into happy arcs, confetti bits pop from the fins.
- **When the player loses:** floats down a little, eyes go round and soft, then bounces back up: "Let's try again."
- **Where it appears:** HUD radio portrait for tips and warnings (replaces small hard-to-read banners for the first few sectors), the first-time tips, the pause screen (holding the menu), story captions (Orbi reads the story, which makes grim beats softer), the loading screen.

## 3. Zibbo (shopkeeper)

The existing frog trader stays as the same kind of creature, named and cleaned up: no cash, no crown, no robe of money.

- **Age feel:** a jolly uncle, about 50 in human terms.
- **Personality in three words:** proud, chatty, generous.
- **Way of speaking:** loves his goods, not your money. Talks about what the gadget does and how shiny it is. Says "friend" a lot. Never mentions wallets, cash, bonuses or spending.
- **Sample lines (replace the wallet jokes in `StarbaseShop.gd`):**
  1. "Welcome, friend! Look at my gadgets!"
  2. "This shield is my favourite. So shiny!"
  3. "Good choice! It fits your ship."
  4. "Need more coins? Fly another sector!"
  5. "Fly safe. Come back soon!"
  6. "Ooh, you found a lot of coins!"
- **Colours:** skin frog green `#5BC94A`, belly pale green `#C8F08A`, vest purple `#7B3FC4`, patches orange `#FF8A1F`, goggles brass `#D9A441`, held item glow cyan `#35E0FF`.
- **Silhouette:** wide pear body, small legs, two curly antennae, round goggles on his forehead (echo of Kai's goggles, different colour), a vest bulging with pocket gadgets.
- **Signature prop:** whatever item the player is looking at, held up in both hands like a prize (energy cell, shield bubble, torpedo).
- **When the player buys:** holds the item up, sparkles, does a small happy hop.
- **When the player cannot afford something:** taps a coin icon and points to the sky: "Need more coins? Fly another sector!" (friendly, gives the way to earn).
- **Where he appears:** the shop banner (one pose per state: hello, buying, cannot afford, goodbye), the starbase arrival card. Not on the start screen.

## 4. Pepper (wingmate)

- **Age feel:** 11, a year younger than Kai.
- **Personality in three words:** loyal, clumsy, funny.
- **Way of speaking:** fast and excited, often starts with "Whoa" or "Hey". Laughs at herself.
- **Sample lines:**
  1. "Pepper here! I've got your back!"
  2. "Whoa, that was close!"
  3. "I'll take the left side!"
  4. "Hey, I got one! Did you see?"
  5. "My shield is gone. Cover me!"
  6. "Oops, wrong button. Sorry!"
- **Colours:** helmet and suit orange `#FF8A1F`, suit shade `#C85A12`, scarf teal `#1FB5A5`, visor cream `#FFF1D0`, freckles and hair copper `#B5502A`.
- **Silhouette:** a big round helmet (slightly too big for her), a long teal scarf that always flies behind her.
- **Signature prop:** the long teal scarf.
- **When she wins:** waves the scarf over her head.
- **When she loses:** pops out in a bubble, spins, gives a cheerful salute from inside it.
- **Where she appears:** when the player hires the sidekick (shop card portrait and a HUD hello), on the co-op lobby as the "friend" icon, in story beats about teamwork.

## 5. Captain Vex (rival, leader of the red raiders)

The red raider ships (grunts, strafers, lancers) need a face that is funny and beatable, not frightening. Vex is that face. The bosses keep their names; Vex announces some of them as "my best ship".

- **Age feel:** a teenager acting grown up, about 16.
- **Personality in three words:** boastful, dramatic, sporting.
- **Way of speaking:** big and theatrical, talks about himself, gets dramatic when he loses. Always admits a good fight.
- **Sample lines:**
  1. "Captain Vex is here! Fear my fleet!"
  2. "Meet my best ship. Isn't it great?"
  3. "Hmph. That was just a warm-up."
  4. "My hat! You knocked off my hat!"
  5. "Good flying, Kai. Next time I win!"
  6. "Raiders, back to base! Quickly!"
- **Colours:** coat raider red `#D7263D`, coat shade `#8E1426`, armour gunmetal `#4A4F5C`, trim gold `#FFC23D`, hat feather cyan `#35E0FF` (the one cool colour, so he is not all "danger").
- **Silhouette:** a huge pointed space captain hat with a feather, a short cape, a small body under it. The hat is twice the size of his head: the silhouette says "show-off", not "monster".
- **Signature prop:** the oversized hat, which falls off when his boss ship loses.
- **When he wins (player loses):** a short laugh and a bow, never a taunt about the player: "Good flying, Kai. Next time I win!" is said either way.
- **When he loses:** the hat falls over his eyes; he shakes his fist at the sky and flies off in a small escape pod.
- **Where he appears:** a HUD portrait when a boss arrives in acts 1 and 2 (one line), between-act story beats instead of the "dead colony" and "rewritten survivors" images, the Victory screen as a small waving loser in the corner.

## What this cast replaces

| Today | Replaced by |
|---|---|
| Frog king on cash, start screen (`ui/mainmenuphotoskybreaker.png`) | Kai + blue ship key art |
| Unnamed trader, wallet and cash jokes, banknotes (`shop/alien1-4.png`) | Zibbo, gadget lines, coin icon |
| Anonymous blue jet, no face | Kai portrait on events, start and results |
| Small grey banners with tips | Orbi radio portrait with one short line |
| Dying pilot, glowing-eyed survivors | Vex and his raiders as the comic opposition; Orbi tells the story |
