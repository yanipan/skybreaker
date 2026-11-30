# Store privacy forms for Skybreaker 1.1.1 (draft, 30/11/2026)

Fill these by hand; neither form has an API we use. Facts are from the code (Telemetry.gd, Online.gd, Net.gd,
LobbyApi.gd, QR scanner) and match the new privacy policy in this folder.

## Apple: App Store Connect > Skybreaker > App Privacy > Edit

**Do you or your third-party partners collect data from this app?** Yes.

Declare these data types (for every one: **Linked to the user: Yes**, because the same random install id is stored
with the pilot name and scores; **Used for tracking: No**):

| Category > Type | What it is in Skybreaker | Purposes to tick |
|---|---|---|
| Identifiers > User ID | Random install id made by the game (not IDFA, not IDFV) | App Functionality, Analytics |
| User Content > Gameplay Content | Pilot name, scores, sector, co-op ship position and shots | App Functionality |
| Usage Data > Product Interaction | Game events: runs, sectors, deaths, purchases with game coins, settings | Analytics |
| Diagnostics > Performance Data | Frame rate in the statistics | Analytics |
| Diagnostics > Other Diagnostic Data | App version, OS version, device model, device language | Analytics |

Do NOT declare: Contact Info, Location, Contacts, Photos or Videos (the camera picture never leaves the phone,
Apple does not count on-device processing), Audio, Purchases (no real-money purchases), Financial Info,
Browsing/Search History, Sensitive Info, Health, Device ID (we use no IDFA/IDFV).

Note: the pilot name is free text, so a child could type a real name. Apple's "Name" type is for a person's real
name; we ask for a nickname and filter names, so Gameplay Content is the honest fit. If Apple review disagrees, add
Contact Info > Name (Linked: Yes, Tracking: No, App Functionality).

After saving: **Publish** the privacy answers (they apply to the live listing, not to the version).

## Google: Play Console > Skybreaker > Policy and programs > App content > Data safety

**Does your app collect or share any of the required user data types?** Yes.
**Is all of the user data collected by your app encrypted in transit?** **No.** Statistics, leaderboard and
lobby use HTTPS, but co-op game traffic (pilot name, ship position, shots, score) is sent over UDP without
encryption. (Making this Yes would need DTLS on the co-op server; worth doing later.)
**Do you provide a way for users to request that their data is deleted?** Yes: by email with the player id from
Settings (yaniv@origami.ms). Account deletion URL question: no accounts; give the privacy policy URL.

Data types (Shared with third parties: **No** for all; our hosting providers act on our behalf, which Play does
not count as sharing):

| Category > Type | Collected | Optional? | Ephemeral? | Purposes |
|---|---|---|---|---|
| Personal info > Name | Yes (pilot name, free text, public on the leaderboard) | Optional (Pilot-XXXX until chosen) | No | App functionality |
| App activity > App interactions | Yes (game events) | Optional (Play stats switch) | No | Analytics |
| App activity > Other user-generated content | Yes (pilot name and scores on the public leaderboard; co-op positions) | Optional | No | App functionality |
| App info and performance > Diagnostics | Yes (frame rate, app version, OS, device model) | Optional (Play stats switch) | No | Analytics |
| Device or other IDs | Yes (random install id, not the Android ID or advertising id) | Required for leaderboard and co-op | No | App functionality, Analytics |

Not collected: location, financial info, health, messages, photos/videos (camera images stay on the phone and are
never stored or sent), audio, files, calendar, contacts, web browsing, advertising id.

Also check on App content, since 1.1.1 changes the facts:
- **Target audience and content:** 13 and up stays. The questionnaire must say users can interact (co-op, public
  pilot names), there is no chat, names are filtered and reportable.
- **Ads:** No ads.
- **Privacy policy URL:** https://yanipan.github.io/skybreaker/privacy.html (publish the new policy first).

## Order when you are home
1. Read docs/privacy_1_1/PRIVACY_POLICY.md (the HTML page is the same text). Say "publish" and I copy both
   over docs/PRIVACY_POLICY.md and docs/privacy.html and push (GitHub Pages updates in about a minute).
2. Apple App Privacy form, then Publish.
3. Play Data safety form, then Submit (it goes through Google review separately from the 1.1.1 release).
