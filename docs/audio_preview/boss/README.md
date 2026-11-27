# Boss audio previews (27/11)

Made by `scripts/tools/make_boss_audio.py` (numpy + scipy, ffmpeg libmp3lame, every random source seeded). Plan: `docs/quality/REEL_BOSSES_BRIEF.md` section 4. Rules: `docs/AUDIO_PASS.md`. **No person has listened to any of this.** Everything below is measured, not heard.

## Files

- Music, `assets/audio/music/`: `boss_intro.wav` (2 bars, stereo), `boss_a.mp3`, `boss_b.mp3` (16 bars each, stereo 192k, same layout as `bg_music_b.mp3`: 0.25 s pre-roll, 16 bars, 0.45 s tail, first downbeat 0.25 s), `boss_defeated.wav` (jingle, stereo).
- Effects, `assets/audio/sfx/boss/` (mono 16-bit 44.1 kHz WAV, normalised to -10 dB phone level, peak at most -0.9 dBFS).
- Bar = 240 / 129.995 = 1.846225 s. Bar line k at round(k x 81418.516) samples; 16 bars = 1302696 samples, 2 bars = 162837.

## Hand-over and loop settings (for whoever wires them)

- `.import` files for the MP3s match `bg_music_b.mp3.import`: `loop=false`, `loop_offset=0`, `bpm=0`, `beat_count=0`, `bar_beats=4`. AudioManager sets looping at runtime, as it does for bg_music_b.
- First downbeat of boss_a / boss_b: 0.25 s (like `BG_B_FIRST_DOWNBEAT_SEC`). End bar line: 29.7896 s.
- Runtime safety-net loop: `loop = true`, `loop_offset = 0.70` (= pre-roll + tail). The loops are rendered on a circular buffer, so the file end (30.2396 s) continues exactly at 0.70 s; a bar-line hand-over between decks is still the main path.
- boss_a and boss_b share the bar grid: swap at bar line k by starting the other deck at `0.25 + k x bar` (0.15 s early, equal power, as the main track).
- `boss_intro.wav` starts on its downbeat (sample 0) and is exactly 2 bars; boss_a's first downbeat follows it on the next bar line.
- `boss_roar`: the crash lands 1.2 s into the file, start it 1.2 s before boss_a's downbeat. `boss_roar_short`: crash at 0.6 s, start it 0.6 s before the boss_b bar line.
- `boss_phase_enraged` is the stab only; the brief pairs it with `boss_roar_short`, play both.
- `boss_windup` ends on D5 (rings, fans), `boss_windup_spiral` on G5 (spirals).

## Music measurements

Main track body (bars 8-46): RMS -13.6 dB, below 150 Hz 71% (the main track itself breaks the phone rule), tuning -5 cents, pentatonic share 74%. Section B below 150 Hz 73%.

| File | Dur s | Peak dBFS | RMS dB | Phone dB | <150 Hz | Pentatonic / F# / Bb | Tuning | Notes |
|---|---:|---:|---:|---:|---:|---|---:|---|
| boss_a.mp3 | 30.240 | -0.9 | -13.9 | -12.3 | 17% | 83% / 4.2% / 1.5% | +0 c | bars 1-8 -14.3 / 9-16 -13.5 dB; low band cut -2.9 dB; seam vs one loop earlier -31 dB (codec noise); 50 ms levels at seam -17.0 to -9.1 (other bar lines -24.4 to -8.3); native wrap at 0.70 s -32 dB; decoded 1333566 = file 1333566 samples; PCM before encoding repeats exactly across the seam: True |
| boss_b.mp3 | 30.240 | -0.8 | -13.9 | -12.5 | 17% | 80% / 4.1% / 1.7% | -0 c | bars 1-8 -14.1 / 9-16 -13.7 dB; low band cut -6.3 dB; seam vs one loop earlier -22 dB (codec noise); 50 ms levels at seam -19.0 to -9.6 (other bar lines -21.3 to -8.5); native wrap at 0.70 s -26 dB; decoded 1333566 = file 1333566 samples; PCM before encoding repeats exactly across the seam: True |
| boss_intro.wav | 3.692 | -1.5 | -15.1 | -13.1 | 14% | 55% / 7.5% / 5.2% |  | strongest note B3 -2 c; 162837 samples |
| boss_defeated.wav | 2.800 | -0.9 | -16.3 | -12.4 | 11% | 92% / 1.8% / 0.9% |  | strongest note D4 +2 c; 123479 samples |

Jingle notes (fine Goertzel, cents off): G4 -8, B4 -12, D5 +8, G5 -8, G6 +4.

Band balance above 150 Hz (dB of the energy above 150 Hz in 150-300 / 300-600 / 600-1.2k / 1.2-2.5k / 2.5-5k / 5-10k / 10-20k Hz):

- main body: -4 -6 -9 -11 -11 -12 -19
- section B: -4 -5 -8 -13 -15 -16 -21
- boss_a.mp3: -4 -6 -8 -11 -14 -15 -23
- boss_b.mp3: -3 -6 -9 -10 -13 -16 -22
- boss_intro.wav: -2 -8 -11 -13 -14 -14 -19
- boss_defeated.wav: -11 -5 -3 -9 -16 -17 -22

## Effects measurements

Played dB = phone level + suggested volume (the class level of AUDIO_PASS). Strongest note = SfxTest's Goertzel scan (loudest 8192 samples, MIDI 54-99), cents off the intended note; segments = fine Goertzel inside each note's time window.

| Name | Dur s | Peak dBFS | RMS dB | Phone dB | Volume dB | Played dB | <150 | 2-5 kHz | >6 kHz | Intended | Strongest | Cents | Segments | OK |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---|---:|---|---|
| boss_warning | 2.100 | -3.8 | -11.1 | -10.0 | +0.0 | -10.0 | 0% | 1% | 0% | D5 | D5 | -2.0 | A4 -3, D5 -3 | yes |
| boss_step | 0.250 | -0.9 | -10.4 | -14.3 | +2.3 | -12.0 | 15% | 0% | 0% | G3 | G3 | +0.0 | G3 -0, D4 +2 | yes |
| boss_roar | 2.200 | -0.9 | -13.6 | -13.6 | +3.6 | -10.0 | 9% | 2% | 2% | B3 | B3 | +0.0 | E3 +5, B3 -1, D3 -3, A3 -0 | yes |
| boss_roar_short | 1.600 | -0.9 | -14.6 | -14.9 | +4.9 | -10.0 | 10% | 2% | 3% | B3 | B3 | +0.0 | B3 +3, A3 -11 | yes |
| boss_name | 0.750 | -0.9 | -17.5 | -10.9 | +0.9 | -10.0 | 3% | 1% | 0% | G5 | G5 | -8.0 | G3 +4, D4 -0, G5 -8 | yes |
| boss_bar_fill | 1.620 | -0.9 | -17.6 | -13.5 | -0.5 | -14.0 | 0% | 1% | 0% | G6 | G6 | -0.0 | G4 +0, E5 +0, D6 +0, G6 +3 | yes |
| boss_windup | 0.620 | -4.5 | -14.6 | -10.0 | -7.0 | -17.0 | 0% | 0% | 0% | D5 | D5 | -8.0 | D5 +0 | yes |
| boss_windup_spiral | 0.620 | -4.7 | -14.8 | -10.0 | -7.0 | -17.0 | 0% | 0% | 0% | G5 | G5 | -2.0 | G5 +0 | yes |
| boss_phase_enraged | 1.050 | -0.9 | -15.4 | -10.0 | +0.0 | -10.0 | 3% | 5% | 1% | G4 | G4 | -6.0 | E4 -3, G4 -7, D5 +0 | yes |
| boss_hit_1 | 0.045 | -0.9 | -11.4 | -14.9 | -9.1 | -24.0 | 0% | 4% | 0% | B5 | B5 | -0.0 | - | yes |
| boss_hit_2 | 0.045 | -0.9 | -11.1 | -14.6 | -9.4 | -24.0 | 0% | 4% | 1% | D6 | D6 | -0.0 | - | yes |
| boss_hit_3 | 0.045 | -0.9 | -10.8 | -14.3 | -9.7 | -24.0 | 0% | 4% | 1% | E6 | E6 | -0.0 | - | yes |
| boss_block | 0.080 | -0.9 | -11.8 | -13.6 | -8.4 | -22.0 | 0% | 0% | 0% | A4 | A4 | -0.0 | - | yes |
| boss_part_hit_1 | 0.120 | -0.9 | -12.4 | -11.7 | -8.3 | -20.0 | 0% | 9% | 0% | D6 | D6 | +10.0 | - | yes |
| boss_part_hit_2 | 0.120 | -0.9 | -12.3 | -11.6 | -8.4 | -20.0 | 0% | 9% | 0% | E6 | E6 | +4.0 | - | yes |
| boss_part_hit_3 | 0.120 | -0.9 | -13.6 | -13.0 | -7.0 | -20.0 | 0% | 10% | 1% | G6 | G6 | +6.0 | - | yes |
| boss_loot | 0.750 | -0.9 | -20.3 | -13.1 | +2.1 | -11.0 | 0% | 7% | 1% | G6 | G6 | -0.0 | D6 +0, E6 +0, G6 +4 | yes |

Classes: stings -10 (warning, roar, roar_short, name, phase_enraged), warnings -12 (step), answers -14 (bar fill), rewards -11 (loot), soft -17 (wind-ups, ten a minute), ticks far lower: part hit -20, block -22, core hit -24 (rock tick is -27). Cooldowns from the brief: hit 70 ms, part hit 70 ms, block 90 ms, low priority.

## Previews here

- `<sfx name>.mp3`: each effect alone at its suggested played level.
- `boss_a_twice.mp3`, `boss_b_twice.mp3`: the 16 bars twice, to hear the loop seam. `boss_intro.mp3`, `boss_defeated.mp3`.
- `boss_flow_demo.wav` (46.9 s, peak -0.9 dBFS, music at -8 dB as in AudioManager): 
  -   0.20 s main track body (bar 8)
  -   4.35 s boss_warning
  -   5.74 s boss_step x4
  -   7.58 s boss_intro (2 bars)
  -  10.08 s boss_roar (crash on the downbeat)
  -  11.28 s boss_a bars 1-8
  -  13.12 s boss_name
  -  14.05 s boss_bar_fill
  -  14.97 s boss_hit ticks (bursts, bars 3-7)
  -  18.16 s boss_windup
  -  18.96 s boss_block x3
  -  20.71 s boss_part_hit x4
  -  25.12 s boss_phase_enraged
  -  25.45 s boss_roar_short, switch to boss_b
  -  25.90 s boss_b from its bar 9 (4 bars)
  -  28.35 s boss_windup_spiral
  -  33.43 s kill: boss track out 0.3 s, explosion_boss
  -  34.43 s boss_loot
  -  35.03 s boss_defeated (played as a sting, 0 dB)
  -  38.82 s main track body (bar 8) again

## Only ears can judge

- Whether boss_a / boss_b sound low, heavy and menacing and still like the same band as the main track (the shared parts are the key, tempo, bar grid, the coin bell motif and a band balance pulled toward the main body; the instruments themselves are new synth voices, not the main track's).
- Whether the roar reads as a creature on a phone speaker, and whether the boss_hit tick is audible at all over gunfire.
- MP3 decoder delay in Godot (about 25 ms, see AUDIO_PASS): the hand-over constants may need the same adjustment as bg_music_b.
