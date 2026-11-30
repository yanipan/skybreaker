# Lane B deploy: invite page + app-link files on the co-op VM

What goes live: `https://playskybreaker.shimonster.com/join/?c=CODE` (invite page),
`/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json`.
Caddy serves them from `/opt/skybreaker/web`. The lobby (`reverse_proxy 127.0.0.1:24600`) is not touched and
**not restarted**: running games keep going. Only `caddy reload` (graceful, keeps connections).

Repo files:
- `server/web/join/index.html` + `icon.png`: the page (one static file, no external requests).
- `server/web/.well-known/apple-app-site-association`, `server/web/.well-known/assetlinks.json`.
- `server/deploy/web.caddy`: the Caddy snippet, imported inside the `playskybreaker.shimonster.com` block.
  It only matches `/join`, `/join/*` and the two `.well-known` files; every other path still reaches the lobby.

`T` below = the SSH target from the private project memory (same one `push_build.sh` uses), e.g. `T=user@35.246.144.83`.
Add `-i <key>` to ssh/scp if the key is not the default.

## 1. Copy the files (from ~/Skybreaker)

```bash
T=<user>@<server>
ssh "$T" 'rm -rf /tmp/sb_web && mkdir -p /tmp/sb_web'
scp -r server/web/join server/web/.well-known server/deploy/web.caddy "$T":/tmp/sb_web/
ssh "$T" 'sudo mkdir -p /opt/skybreaker/web &&
  sudo rm -rf /opt/skybreaker/web/join /opt/skybreaker/web/.well-known &&
  sudo cp -r /tmp/sb_web/join /tmp/sb_web/.well-known /opt/skybreaker/web/ &&
  sudo chown -R root:root /opt/skybreaker/web && sudo chmod -R a+rX,go-w /opt/skybreaker/web &&
  sudo install -o root -g root -m 644 /tmp/sb_web/web.caddy /etc/caddy/skybreaker-web.caddy &&
  ls -la /opt/skybreaker/web /opt/skybreaker/web/join /opt/skybreaker/web/.well-known'
```

Caddy runs as user `caddy`: `/opt/skybreaker` must be world-readable/executable (it is 755 after setup_vm.sh;
check with `ls -ld /opt/skybreaker`).

## 2. Add ONE import line to the live Caddyfile (first deploy only)

Look first. The live block may list two hosts (`playskybreaker.shimonster.com, 35-246-144-83.sslip.io {`) or have
two blocks; the line goes into the block that serves `playskybreaker.shimonster.com`, above `reverse_proxy`.

```bash
ssh "$T" 'cat /etc/caddy/Caddyfile'
ssh "$T" 'sudo cp /etc/caddy/Caddyfile /etc/caddy/Caddyfile.bak-$(date +%Y%m%d-%H%M) &&
  grep -q skybreaker-web.caddy /etc/caddy/Caddyfile ||
  sudo sed -i "/playskybreaker\.shimonster\.com.*{/a\\	import /etc/caddy/skybreaker-web.caddy" /etc/caddy/Caddyfile;
  cat /etc/caddy/Caddyfile'
```

Expected result (shape):

```
playskybreaker.shimonster.com[, 35-246-144-83.sslip.io] {
	import /etc/caddy/skybreaker-web.caddy
	reverse_proxy 127.0.0.1:24600
}
```

## 3. Validate, then reload Caddy (no lobby restart)

```bash
ssh "$T" 'sudo caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile && sudo systemctl reload caddy && systemctl is-active caddy skybreaker-lobby'
```

If validate fails: do NOT reload; restore the backup (`sudo cp /etc/caddy/Caddyfile.bak-<stamp> /etc/caddy/Caddyfile`).

## 4. Check from the Mac

```bash
H=https://playskybreaker.shimonster.com
for p in "/join/?c=ABC123" "/join?c=ABC123" "/join/icon.png" "/.well-known/apple-app-site-association" "/.well-known/assetlinks.json" "/health"; do
  curl -s -o /dev/null -w "$p -> %{http_code} %{content_type} %{redirect_url}\n" "$H$p"; done
python3 scripts/net/cloud_smoke.py $H          # the lobby still plays a friend room
```

Expected: page 200 `text/html`, `/join?c=` 308 to `/join/?c=ABC123`, icon 200 `image/png`, both `.well-known`
files 200 `application/json` with NO redirect, `/health` 200 from the lobby.

Platform checks (they cache, so run them some minutes/hours later):
- Apple CDN copy: `curl -s https://app-site-association.cdn-apple.com/a/v1/playskybreaker.shimonster.com`
  (Apple fetches through its CDN, can take up to ~24 h after the first install of a build with the entitlement).
- Google: `curl -s "https://digitalassetlinks.googleapis.com/v1/assetlinks:check?source.web.site=https://playskybreaker.shimonster.com&relation=delegate_permission/common.handle_all_urls&target.android_app.package_name=com.origami.skybreaker&target.android_app.certificate.sha256_fingerprint=9E:2E:E2:25:91:DD:F5:46:CC:8B:6B:8C:9C:AC:DC:1D:A4:BC:45:62:86:42:7C:C6:5D:1F:D8:F8:31:8A:64:EE"` -> `"linked": true`.
  On a phone with the Play build: `adb shell pm get-app-links com.origami.skybreaker` -> `verified`.

## 5. Old page (GitHub Pages)

`docs/join/index.html` now forwards `https://yanipan.github.io/skybreaker/join/?c=CODE` to the new page with the
same code (visible link kept, `<noscript>` refresh). It goes live with the next push of `docs/` to GitHub Pages.
**Deploy steps 1-3 first**, or old QR codes will land on a 404/lobby error page.

## Rollback

```bash
ssh "$T" 'sudo sed -i "/skybreaker-web.caddy/d" /etc/caddy/Caddyfile && sudo caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile && sudo systemctl reload caddy'
```

## Fingerprints in assetlinks.json (checked 30/11/2026)
- `9E:2E:E2:25:...:8A:64:EE` = Play App Signing key (read with the Play Developer API `generatedApks.list` for
  versionCode 35; the same value is in Play Console > Test and release > App integrity > App signing).
  This is the key on every phone that installed from Google Play.
- `18:A8:3E:ED:...:D9:43` = upload key (`~/keys/skybreaker-release.keystore`, alias skybreaker): only for APKs we
  sign and sideload ourselves. Harmless to keep.
If Play ever rotates the app signing key, add the new SHA-256 here and redeploy step 1.
