# 1.1.1 co-op link lanes (30/11/2026)

Problem (Yaniv's son, real iPhone, build 46 = 1.1.0): in-game QR scan, camera did not start. Wishes: scan the
invite QR with the phone's own camera app and land IN the game in that room; if the game is not installed, go to
the right store.

Shared rules for every lane:
- Repo ~/Skybreaker, branch quality-pass. Do NOT commit, push, or run git write commands; the supervisor commits.
- Touch ONLY the files your lane owns (below). If you need a change elsewhere, write it in your report instead.
- Every Godot run: HOME=<your own new folder in the scratchpad> (isolates the save folder). Godot binary:
  /Applications/Godot.app/Contents/MacOS/Godot (4.6.3). New class_name or autoload: run --headless --import first.
  Tests: scenes/tools/*Test.tscn, exit code + summary line. ScriptLoadTest must stay green.
- New player-facing text: tr("...") + key in i18n/keys_q_coop_links.txt (lane A owns that file; lanes B/C list
  needed strings in their report) - keep new text to a minimum.
- Contract between lanes:
  - New invite URL: https://playskybreaker.shimonster.com/join/?c=<CODE> (CODE = 6 chars, existing room codes).
    Old URL https://yanipan.github.io/skybreaker/join/?c=<CODE> must keep working (redirect).
  - Custom scheme: skybreaker://join?c=<CODE>
  - In the game: autoload `DeepLink` (scripts/net/DeepLink.gd, lane C) with `signal room_code(code: String)` and
    `func take_pending() -> String` (returns and clears a code received before the start screen was ready).
  - Joining = the existing CoopLobbyUI join flow for a code (read CoopLobbyUI.gd `_join`); lane C calls it from
    StartScreen.gd, never edits CoopLobbyUI.gd.
- App ids: iOS bundle com.origami.skybreaker, team B6Z86P8XXQ, App Store id 6827568754. Android package
  com.origami.skybreaker. ASC API helper: scripts/store/asc/asc.py (`call(method, path, body)`).
- Report at the end: files changed, tests run with results, what still needs a real phone, open questions.
