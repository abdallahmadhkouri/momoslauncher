# Distribution — how a stranger installs MomosLauncher

Status: **prepared, nothing published.** This folder holds what gets shipped the day we open a
channel, and the reasoning behind the order.

## The constraint nobody expects (checked 2026-10-28)

Google's **Android developer verification** is now part of distributing *outside* Play too:

- **30 Sep 2026** — protections start for apps installed from participating stores, in Brazil,
  Indonesia, Singapore and Thailand only, on certified devices running Android 7+.
- **2027** — expanded globally to all apps on certified Android devices.
- Google's "**limited distribution account**" lets a hobby developer share with **up to 20
  devices** without a government ID or a fee; the "**advanced flow**" lets a power user opt into
  installing unverified apps.
- Registering a package name is separate from verifying identity, and can be done through the
  **Android Developer Console** without a Play account.

Practical reading: a direct APK works normally today in France and Tunisia, and stays possible
later only with developer verification or the advanced flow. This does not block the first
wave — it decides that the wave must be small, deliberate and personal.

## How it is served today: GitLab Pages, code private

The repository stays **private**. The `Testers build` job publishes its `public/` folder to
GitLab Pages, and the site's visibility is a project setting, not a repository setting:

| `pages_access_level` | Anonymous visitor |
|---|---|
| `private` (today) | `302` to a GitLab login — the site exists, nobody outside can open it |
| `public` | `200` — page, `version.json`, `favorites.txt`, `privacy.html` and both APKs |

Verified end to end on 2026-11-02: the downloaded APK's SHA-256 matched the one published in
`version.json` byte for byte, `favorites.txt` listed both ABIs, and `privacy.html` rendered from
`PRIVACY.md`. The switch was then set back to `private`, so nothing is public at rest.

That site is also what an in-app updater will read (`version.json`), which is why it beats
Obtainium on a TV: no third app, no URL typed twice.

## Channels, in the order that actually gets installs

| Channel | What the tester does | Update path | What it needs from us | Reality |
|---|---|---|---|---|
| **Downloader** (AFTVnews, on Play, works on Google TV) | types a short URL into a TV app, browser opens, APK installs | none — re-download | one short, typeable URL that serves the APK directly | the default sideload vehicle on Android TV; the URL must be short enough to type with a remote |
| **Aptoide TV** | installs the Aptoide TV store, searches the app | through Aptoide | Aptoide Connect submission: identity verification + proof of ownership + APK + metadata; free | the main alternative TV store; also mirrors to partner stores |
| **Obtainium** | adds the app's release URL once, then gets updates automatically | automatic | a stable release URL serving versioned APKs | **works on TV now** (remote/focus support merged Apr 2026; the "unusable on TV" reports are closed) — but entering a URL with a remote is the pain point |
| **In-app updater** (not built) | nothing — the app offers an update itself | automatic | a `version.json` next to the APK; `REQUEST_INSTALL_PACKAGES` permission | the best TV UX by far; a launcher is exactly the app that can do this |
| **APKMirror / Uptodown / APKPure** | search the app on a website | manual | upload per version | discoverability for the APK crowd, zero update story, and a curation queue |
| **Play internal testing** | accepts an invite, installs from Play | through Play | new developer account ($25, identity verification) + app setup | the only channel with real install UX *and* updates; internal is not gated by the 12-tester rule |
| **F-Droid** | adds a repo or searches the F-Droid app | through F-Droid | FLOSS license, source-only builds, verbose Qt recipe | weeks away at best; not an early channel |

## The sequencing this implies

1. **Now → first wave (small):** a direct APK behind a short URL + this landing page. Recruit a
   handful of real Android TV owners (Reddit, Telegram), one at a time, with a feedback channel.
   Twenty devices is the ceiling of a limited-distribution account, and that is enough for a beta.
2. **First wave → honest updates:** turn on Obtainium for testers who ask for it, or build the
   in-app updater. A beta that never updates becomes stale in a week.
3. **Then Aptoide TV:** it costs nothing but a submission and gives the app a place to be *found*.
4. **Then Play:** new account → internal testing → 12 testers / 14 days → production. Keep it last
   because it is the slowest, and because a launcher that asks for the whole device benefits from
   having public evidence (testers, changelog, reviews) before it meets Play review.

## What must exist before the first link is shared

- [ ] The APK signed with a key we keep (a debug-signed beta is fine, but the key must not rotate
      or every tester loses their data on the next install).
- [ ] `version.json` next to the APK: `{"version": "0.1.2", "code": 102, "date": "...", "url":
      "...", "sha256": "...", "notes": [...]}`.
- [ ] A landing page (this folder) with the download button, install steps and the sha256.
- [ ] A short URL that lands on the landing page, short enough to type with a TV remote.
- [ ] TV assets: 320×180 banner, 512×512 icon, 1920×1080 screenshots (required by Aptoide, and by
      Play later).
- [ ] A privacy policy URL — Aptoide and Play both ask; a launcher with an accessibility service
      must be explicit about what it reads.
- [ ] A feedback channel: one Telegram group, or the GitLab issues of a public mirror.
- [ ] A decision on Android developer verification: nothing today, but the package name
      (`com.momoslab.momosLauncher`) will need registering before global enforcement.

## Files here

- `landing/index.html` — the one-page site. No external dependencies; open it locally to see it.
- `SHARE-reddit.md` — the post and the DM, written to survive a moderator's read.
- Nothing here is deployed. Hosting is a decision, not a build step.
