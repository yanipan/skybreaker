"""Listening previews for the 27/11 sound pass, for a person with a phone. Needs numpy (+ scipy) and ffmpeg.

    python3 scripts/tools/make_audio_previews.py

Writes MP3s into docs/audio_preview/ (Godot ignores it: .gdignore):
  sounds/<name>.mp3     every new sound alone, at its in-game level
  all_new_sounds.mp3    all of them in a row, 0.7 s apart (order printed and in docs/AUDIO_PASS.md)
  mix_*.mp3             20 s scenes over the real music, with AudioManager's voice pools, priorities,
                        cooldowns, music ducks and weapon dip simulated (tables below mirror AudioManager.gd)
  seam_*.mp3            the music hand-overs: body -> B, B -> body, body -> body
and prints the wash and masking measurements used in docs/AUDIO_PASS.md.
Keep the volumes and pools here in step with AudioManager.gd.
"""
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sfx_measure as ms   # noqa: E402

SR = 44100
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
A = os.path.join(ROOT, "assets/audio") + "/"
OUT = os.path.join(ROOT, "docs/audio_preview")
BAR = 240.0 / 129.995
BG_START, BG_END = 0.0115 + 8 * BAR, 0.0115 + 47 * BAR
B_START, B_END = 0.25, 0.25 + 16 * BAR
LEAD, FADE_OUT = 0.15, 0.30
MUSIC_DB = -8.0
_cache = {}


def dec(rel):
    if rel not in _cache:
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", A + rel, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                             capture_output=True, check=True).stdout
        _cache[rel] = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
    return _cache[rel]


def g(d):
    return 10 ** (d / 20)


def enc(sig, path, peak_guard=True):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    pcm = np.clip(sig, -1, 1).astype(np.float32).tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libmp3lame", "-b:a", "160k", path], input=pcm, check=True)


# ── routing, mirrors AudioManager.gd ─────────────────────────────────────────────────────
W, I, R, U, B = range(5)
POOL_SIZES = [6, 6, 6, 3, 5]
# name -> (file, volume dB, cooldown ms, pool, prio, duck (dB, ms) or None, weapon dip)
NAMED = {
    "tap": ("sfx/ui/ui_click.wav", -7, 40, U, 1, None, False),
    "back": ("sfx/ui/ui_back.wav", -7, 60, U, 1, None, False),
    "open": ("sfx/ui/ui_open.wav", -7, 60, U, 1, None, False),
    "close": ("sfx/ui/ui_close.wav", -7, 60, U, 1, None, False),
    "toggle_on": ("sfx/ui/ui_toggle_on.wav", -7, 60, U, 1, None, False),
    "toggle_off": ("sfx/ui/ui_toggle_off.wav", -7, 60, U, 1, None, False),
    "count_tick": ("sfx/ui/ui_count_tick.wav", -7, 45, U, 0, None, False),
    "error": ("sfx/ui/ui_error.wav", -4, 250, U, 2, None, False),
    "cannot_afford": ("sfx/ui/ui_cannot_afford.wav", -4, 300, U, 2, None, False),
    "maxed": ("sfx/ui/ui_maxed.wav", -4, 300, U, 2, None, False),
    "buy": ("sfx/arcade/shop_buy.wav", -4, 80, R, 2, None, False),
    "reward": ("sfx/ui/ui_reward.wav", -1, 400, R, 3, (-4, 900), False),
    "new_badge": ("sfx/ui/ui_new_badge.wav", -1, 400, R, 3, (-4, 1000), False),
    "coach_show": ("sfx/ui/ui_coach_show.wav", -4, 500, U, 2, None, False),
    "shield_hit": ("sfx/events/shield_hit.wav", 2, 90, I, 3, None, True),
    "shield_break": ("sfx/events/shield_break.wav", 2, 90, I, 3, None, True),
    "hull_hit": ("sfx/events/hull_hit.wav", 2, 90, I, 3, None, True),
    "low_hull_on": ("sfx/events/low_hull_on.wav", -2, 1500, B, 2, None, False),
    "boss_arrive": ("sfx/events/boss_arrive.wav", 0, 3000, B, 3, (-5, 2600), False),
    "boss_phase": ("sfx/events/boss_phase.wav", 0, 1500, B, 3, (-3, 1000), False),
    "sector_clear": ("sfx/events/sector_clear.wav", 0, 2000, B, 3, (-5, 2100), False),
    "warp": ("sfx/events/warp.wav", 0, 2000, B, 3, (-3, 1500), False),
    "countdown_3": ("sfx/events/countdown_3.wav", -2, 300, B, 2, None, False),
    "countdown_2": ("sfx/events/countdown_2.wav", -2, 300, B, 2, None, False),
    "countdown_1": ("sfx/events/countdown_1.wav", -2, 300, B, 2, None, False),
    "countdown_go": ("sfx/events/countdown_go.wav", -2, 300, B, 2, (-3, 600), False),
    "death": ("sfx/events/death.wav", 0, 1500, B, 3, (-4, 1500), False),
    "game_over": ("sfx/events/game_over.wav", 0, 3000, B, 3, (-8, 3700), False),
    "new_best": ("sfx/events/new_best.wav", 0, 3000, B, 3, (-6, 2600), False),
    "victory": ("sfx/events/victory.wav", 0, 5000, B, 3, (-8, 5100), False),
    "extra_life": ("sfx/arcade/extra_life.wav", -2, 500, B, 3, (-3, 1000), False),
}
# raw streams (play_sfx / play_pickup / play_explosion): file -> (pool, prio, min gap ms, trim dB)
RAW = {
    "sfx/playershot1.mp3": (W, 1, 40, 0), "sfx/missilelaunch.mp3": (W, 1, 0, 0),
    "sfx/weapons/missile_launch.wav": (W, 1, 150, -1.5), "sfx/beamsound.mp3": (W, 2, 120, -1.5),
    "sfx/fire1.mp3": (W, 1, 45, 0), "sfx/fire2.mp3": (W, 1, 45, 0), "sfx/fire3.mp3": (W, 1, 45, 0),
    "sfx/fire4.mp3": (W, 1, 45, 0), "sfx/spaceship_exploding.mp3": (B, 3, 0, 0),
    "sfx/takingimpact.mp3": (I, 3, 60, 0),
}


def raw_route(f):
    if f in RAW:
        return RAW[f]
    n = os.path.basename(f).rsplit(".", 1)[0]
    if n in ("explosion_boss", "extra_life", "sidekick_join", "health_full", "combo_max"):
        return (B, 3, 0, 0)
    if n.startswith("explosion_") or n.startswith("rock_"):
        return (I, 1, 0, 0)
    if n.startswith("coin_"):
        return (R, 1, 0, 0)
    return (R, 2, 0, 0)


class Mixer:
    """Voice pools as AudioManager runs them (shared=True: the old 16-voice round robin)."""

    def __init__(self, dur, shared=False):
        self.n = int(SR * dur)
        self.shared = shared
        self.voices = [[None] * POOL_SIZES[p] for p in range(5)] + [[None] * 16]
        self.rr = 0
        self.events = []        # [start s, x, gain, pool, cut s]
        self.cool = {}
        self.last = {}
        self.ducks = []         # (t, db, secs)
        self.wdip = []          # t of the player's own hits
        self.dropped = 0

    def _claim(self, pool, prio, t, dur):
        if self.shared:
            i = self.rr
            self.rr = (self.rr + 1) % 16
            return 5, i
        vs = self.voices[pool]
        victim = None
        for i, v in enumerate(vs):
            if v is None or v[0] <= t:
                return pool, i
            if victim is None or (v[1], v[2]) < (vs[victim][1], vs[victim][2]):
                victim = i
        if vs[victim][1] <= prio:
            return pool, victim
        return pool, None

    def play(self, t, x, vol, pool, prio):
        dur = len(x) / SR
        p, i = self._claim(pool, prio, t, dur)
        if i is None:
            self.dropped += 1
            return False
        old = self.voices[p][i]
        if old is not None and old[0] > t:
            self.events[old[3]][4] = t          # stolen: the old sound is cut here
        self.events.append([t, x, g(vol), pool, None])
        self.voices[p][i] = (t + dur, prio, t, len(self.events) - 1)
        return True

    def raw(self, t, f, vol=0.0):
        pool, prio, gap, trim = raw_route(f)
        if gap and t - self.last.get(f, -99) < gap / 1000:
            return False
        self.last[f] = t
        return self.play(t, dec(f), vol + trim, pool, prio)

    def named(self, t, name):
        f, vol, cd, pool, prio, duck, dip = NAMED[name]
        key = {"shield_break": "shield_hit", "back": "nav", "open": "nav", "close": "nav"}.get(name, name)
        if t < self.cool.get(key, -99):
            return False
        self.cool[key] = t + cd / 1000
        ok = self.play(t, dec(f), vol, pool, prio)
        if ok and duck:
            self.ducks.append((t, duck[0], duck[1] / 1000))
        if ok and dip:
            self.wdip.append(t)
        return ok

    def render(self, music=None):
        sfx = np.zeros(self.n + SR * 6)
        wpn = np.zeros_like(sfx)
        for start, x, gain, pool, cut in self.events:
            i = int(start * SR)
            y = x * gain
            if cut is not None:
                m = max(0, int((cut - start) * SR))
                y = y[:m].copy()
                f = min(len(y), int(0.005 * SR))
                if f:
                    y[-f:] *= np.linspace(1, 0, f)
            (wpn if pool == W else sfx)[i:i + len(y)] += y
        t = np.arange(len(sfx)) / SR
        dip = np.ones_like(sfx)
        for h in self.wdip:
            dip = np.minimum(dip, np.where((t >= h) & (t < h + 0.28), g(-6), 1.0))
        out = (sfx + wpn * dip)[:self.n]
        if music is not None:
            env = np.zeros(self.n)
            tt = t[:self.n]
            for t0, d, secs in self.ducks:
                a = np.clip((tt - t0) / 0.12, 0, 1)
                r = np.clip(1 - (tt - (t0 + secs)) / 0.6, 0, 1)
                env = np.minimum(env, d * np.minimum(a, r))
            out = out + music[:self.n] * g(MUSIC_DB) * g(env)
        return out


def game_music(dur, from_s=30.0):
    m = dec("music/basic-bg-music.mp3")
    return m[int(from_s * SR):int((from_s + dur) * SR)]


def seam(a_rel, a_end, b_rel, b_start, before=4.0, after=4.0):
    a, b = dec(a_rel), dec(b_rel)
    n = int((before + after) * SR)
    out = np.zeros(n)
    sw = before - LEAD                                    # the hand-over starts here
    seg_a = a[int((a_end - before) * SR):int((a_end - before) * SR) + n]
    ta = np.arange(len(seg_a)) / SR
    ga = np.where(ta < sw, 1.0, np.cos(np.clip((ta - sw) / FADE_OUT, 0, 1) * np.pi / 2))
    out[:len(seg_a)] += seg_a * ga
    seg_b = b[int((b_start - LEAD) * SR):int((b_start - LEAD) * SR) + (n - int(sw * SR))]
    tb = np.arange(len(seg_b)) / SR
    gb = np.sin(np.clip(tb / LEAD, 0, 1) * np.pi / 2)
    i = int(sw * SR)
    out[i:i + len(seg_b)] += seg_b * gb
    return out * g(MUSIC_DB), a[int((a_end - before) * SR):int((a_end - before) * SR) + n] * g(MUSIC_DB)


def phone_rms(x):
    y = ms.biquad_hp(x)
    return ms.db(np.sqrt(np.mean(y * y)))


def main():
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, ".gdignore"), "w").close()
    rng = np.random.default_rng(5)
    # 1. each new sound alone, at its in-game level (missile at Player.gd's -4 dB + trim)
    order = list(NAMED.keys()) + ["missile_launch"]
    row = []
    for name in order:
        if name == "missile_launch":
            x = dec("sfx/weapons/missile_launch.wav") * g(-4 - 1.5)
        else:
            f, vol = NAMED[name][0], NAMED[name][1]
            x = dec(f) * g(vol)
        enc(np.concatenate([np.zeros(int(0.15 * SR)), x, np.zeros(int(0.3 * SR))]), os.path.join(OUT, "sounds", name + ".mp3"))
        row += [x, np.zeros(int(0.7 * SR))]
    enc(np.concatenate(row), os.path.join(OUT, "all_new_sounds.mp3"))
    print("all_new_sounds.mp3 order:", ", ".join(order))

    dur = 20.0
    music = game_music(dur + 1)

    # 2. firefight with hits taken: phaser at its cap, kills, enemy fire, coins, then hits and an extra life
    mx = Mixer(dur)
    for i in range(int(dur * 12)):
        mx.raw(i / 12, "sfx/playershot1.mp3", -6)
    for i in range(int(dur * 3)):
        t = 0.2 + i / 3 + rng.uniform(0, 0.1)
        mx.raw(t, f"sfx/arcade/explosion_small_{1 + i % 4}.wav", -8)
        mx.raw(t + 0.15, f"sfx/fire{1 + i % 4}.mp3", -8)
    for j, t in enumerate(np.arange(1.0, 3.0, 0.22)):
        mx.raw(t, f"sfx/arcade/coin_step_{min(j, 8)}.wav", -6 - 0.25 * min(j, 8))
    for t, name in ((4.0, "shield_hit"), (6.5, "shield_hit"), (8.5, "shield_break"), (11.0, "hull_hit"),
                    (13.0, "hull_hit"), (13.05, "low_hull_on"), (15.5, "hull_hit"), (16.0, "low_hull_on")):
        mx.named(t, name)
    mx.raw(6.0, "sfx/arcade/explosion_large_1.wav", -4)
    mx.named(17.5, "extra_life")
    enc(mx.render(music), os.path.join(OUT, "mix_firefight_hits.mp3"))
    fire_dropped = mx.dropped

    # 3. shop visit with three purchases (one not affordable, one maxed)
    mx = Mixer(dur)
    music_shop = game_music(dur + 1, 45.0)
    script = [(0.5, "open"), (1.6, "tap"), (2.4, "tap"), (3.0, "buy"), (4.6, "tap"), (5.4, "buy"),
              (7.0, "tap"), (7.8, "cannot_afford"), (9.0, "tap"), (9.6, "maxed"), (11.0, "toggle_on"),
              (11.8, "toggle_off"), (12.8, "tap"), (13.5, "buy"), (15.0, "coach_show"), (16.6, "back"),
              (17.6, "close"), (18.6, "reward")]
    for t, n in script:
        mx.named(t, n)
    for j in range(12):                                   # the money counter rolling down after each purchase
        for t0 in (3.1, 5.5, 13.6):
            mx.named(t0 + 0.05 * j, "count_tick")
    enc(mx.render(music_shop), os.path.join(OUT, "mix_shop_three_buys.mp3"))

    # 4. countdown 3-2-1-GO, then play resumes
    mx = Mixer(dur)
    for t, n in ((1.0, "countdown_3"), (2.0, "countdown_2"), (3.0, "countdown_1"), (4.0, "countdown_go")):
        mx.named(t, n)
    for i in range(int((dur - 4.3) * 12)):
        mx.raw(4.3 + i / 12, "sfx/playershot1.mp3", -6)
    for i in range(int((dur - 5) * 2)):
        mx.raw(5 + i / 2 + rng.uniform(0, 0.2), f"sfx/arcade/explosion_small_{1 + i % 4}.wav", -8)
    enc(mx.render(music), os.path.join(OUT, "mix_countdown.mp3"))

    # 5. game over: hits, the death, then the game-over sting and a new best
    mx = Mixer(dur)
    for i in range(int(7 * 12)):
        mx.raw(i / 12, "sfx/playershot1.mp3", -6)
    for t in (1.5, 3.0, 4.5, 6.0):
        mx.named(t, "hull_hit")
    mx.named(3.05, "low_hull_on")
    mx.raw(7.0, "sfx/spaceship_exploding.mp3", 0)
    mx.named(7.1, "death")
    mx.named(9.5, "game_over")
    mx.named(14.5, "new_best")
    enc(mx.render(music), os.path.join(OUT, "mix_game_over.mp3"))

    # 6. victory: last boss blows up under fire, sector clear, victory, reward
    mx = Mixer(dur)
    for i in range(int(4 * 12)):
        mx.raw(i / 12, "sfx/playershot1.mp3", -6)
    mx.named(0.2, "boss_phase")
    mx.raw(3.0, "sfx/arcade/explosion_boss.wav", 0)
    for i in range(30):                                   # keep firing through the boss death
        mx.raw(3.0 + i / 12, "sfx/playershot1.mp3", -6)
    mx.named(6.5, "sector_clear")
    mx.named(9.0, "warp")
    mx.named(11.0, "victory")
    mx.named(17.0, "reward")
    enc(mx.render(music), os.path.join(OUT, "mix_victory.mp3"))
    vic_ok = all(c is None for s, x, gg, p, c in mx.events if x is dec("sfx/arcade/explosion_boss.wav"))
    mx2 = Mixer(dur, shared=True)
    for i in range(int(4 * 12)):
        mx2.raw(i / 12, "sfx/playershot1.mp3", -6)
    mx2.raw(3.0, "sfx/arcade/explosion_boss.wav", 0)
    for i in range(30):
        mx2.raw(3.0 + i / 12, "sfx/playershot1.mp3", -6)
    vic_old = all(c is None for s, x, gg, p, c in mx2.events if x is dec("sfx/arcade/explosion_boss.wav"))

    # 7. missile fire before and after (salvo 4 a second, kills, enemy fire, one coin streak)
    for tag, f, shared in (("before", "sfx/missilelaunch.mp3", True), ("after", "sfx/weapons/missile_launch.wav", False)):
        mx = Mixer(dur, shared=shared)
        for i in range(int(dur * 4)):
            mx.raw(i / 4, f, -4)
        for i in range(int(dur * 2)):
            mx.raw(0.3 + i / 2, f"sfx/arcade/explosion_small_{1 + i % 4}.wav", -8)
            mx.raw(0.45 + i / 2, f"sfx/fire{1 + i % 4}.mp3", -8)
        for j, t in enumerate(np.arange(8.0, 10.0, 0.22)):
            mx.raw(t, f"sfx/arcade/coin_step_{min(j, 8)}.wav", -6 - 0.25 * min(j, 8))
        mx.named(12.0, "shield_hit")
        mx.named(14.0, "hull_hit")
        y = mx.render(music)
        enc(y / max(1.0, np.max(np.abs(y))) if tag == "after" else y, os.path.join(OUT, f"mix_missile_{tag}.mp3"))
        print(f"missile {tag}: peak {ms.db(np.max(np.abs(y))):+.1f} dBFS, samples over full scale {int((np.abs(y) > 1).sum())}, "
              f"phone-band RMS {phone_rms(y):.1f} dB")

    # 8. music seams
    for name, a, ae, b, bs in (("body_to_b", "music/basic-bg-music.mp3", BG_END, "music/bg_music_b.mp3", B_START),
                               ("b_to_body", "music/bg_music_b.mp3", B_END, "music/basic-bg-music.mp3", BG_START),
                               ("body_to_body", "music/basic-bg-music.mp3", BG_END, "music/basic-bg-music.mp3", BG_START)):
        y, _ = seam(a, ae, b, bs)
        enc(y, os.path.join(OUT, f"seam_{name}.mp3"))
        w = int(0.05 * SR)
        lv = [ms.db(np.sqrt(np.mean(y[i:i + w] ** 2))) for i in range(int(3.5 * SR), int(4.6 * SR), w)]
        print(f"seam {name}: 50 ms levels around the bar line {min(lv):.1f} .. {max(lv):.1f} dB")
    y = np.concatenate([dec("music/basic-bg-music.mp3")[int((BG_END - 20) * SR):int((BG_END - LEAD) * SR)] * g(MUSIC_DB),
                        dec("music/bg_music_b.mp3")[int((B_START - LEAD) * SR):int((B_END - LEAD) * SR)] * g(MUSIC_DB),
                        dec("music/basic-bg-music.mp3")[int((BG_START - LEAD) * SR):int((BG_START + 12) * SR)] * g(MUSIC_DB)])
    enc(y, os.path.join(OUT, "music_body_b_body.mp3"))

    # measurements for the doc
    def wash(events, d=4.0):
        mx = Mixer(d)
        for t, f, v in events:
            mx.raw(t, f, v)
        return mx.render()
    ph = wash([(i / 12, "sfx/playershot1.mp3", -6) for i in range(48)] +
              [(0.13 + i * 0.27, f"sfx/arcade/explosion_small_{1 + i % 4}.wav", -8) for i in range(14)])
    mi_new = wash([(i / 4, "sfx/weapons/missile_launch.wav", -4) for i in range(16)] +
                  [(0.13 + i * 0.27, f"sfx/arcade/explosion_small_{1 + i % 4}.wav", -8) for i in range(14)])
    mus = game_music(4.0) * g(MUSIC_DB)
    for nm, base in (("phaser 12/s + kills", ph), ("missiles 4/s + kills (new)", mi_new)):
        for hit in ("shield_hit", "shield_break", "hull_hit"):
            f, vol = NAMED[hit][0], NAMED[hit][1]
            x = dec(f) * g(vol)
            seg = slice(int(2.0 * SR), int(2.0 * SR) + len(x))
            rest = base[seg] * g(-6) + mus[seg]
            hy, ry = ms.biquad_hp(x), ms.biquad_hp(rest)
            print(f"{hit} vs {nm} wash (weapons dipped 6 dB), phone band: margin {ms.db(np.sqrt(np.mean(hy ** 2))) - ms.db(np.sqrt(np.mean(ry ** 2))):+.1f} dB")
    print(f"firefight mix: {fire_dropped} sounds dropped by full pools (all low priority)")
    print(f"boss death survives 30 shots: role pools {vic_ok}, old shared pool {vic_old}")


if __name__ == "__main__":
    main()
