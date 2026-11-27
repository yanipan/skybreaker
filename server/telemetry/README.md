# Skybreaker telemetry stats (server copy)

Live at `englishapp.shimonster.com/skybreaker/api/` (deployed by FTP, see the Shimmy backend notes).
Only `stats.php` and `_real.php` are kept here. `_common.php`, `track.php`, `lb.php`, `admin.php` live on the server only because `_common.php` holds keys and this repo is public.

- `stats.php?k=<ADMIN_KEY>[&format=html][&include_test=1]`: growth sections count real players only.
- `_real.php`: the rules for "real". **When a platform goes live in its store, set its date in `SB_PUBLIC_SINCE` and upload the file**, or every player on that platform stays hidden as a tester.
- `backup/`: the live `stats.php` as it was before the filter (20 Nov 2026).
