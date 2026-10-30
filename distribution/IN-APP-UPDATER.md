# In-app updater — design note

Status: **planned, not built.** The channel that makes a TV beta survive. Nothing here needs a
store, an account or a review.

## Why this is the feature, not a nicety

A tester on a TV will not re-sideload a new APK every week. Without updates, the beta is a
photograph of one evening: every bug fixed afterwards never reaches the person who reported it, and
the feedback loop dies. `version.json` is already produced by the "Testers build" job, so half the
contract exists.

## The contract (already generated)

```json
{
  "version": "0.1.2-dev.7+gf4e9a9b.20261030",
  "code": 100372,
  "date": "2026-10-30",
  "url": "",                       // empty today: filling it is publishing
  "sha256": "1b89c1…",
  "feedback": "",
  "files": [
    {"abi": "arm64_v8a", "name": "momoslauncher-arm64_v8a.apk", "size": 26853401, "sha256": "ae279c…"},
    {"abi": "armv7",     "name": "momoslauncher-armv7.apk",     "size": 21859931, "sha256": "1b89c1…"}
  ]
}
```

Rules the app can rely on: `code` is the number Android compares, `files[]` is keyed by ABI, every
file carries its own hash. The landing page reads the same file, so one artefact serves both.

## The flow

1. **When.** Once at startup (delayed ~30 s so the home screen wins the race), then at most every
   24 h, and on demand from Settings → About.
2. **Check.** `GET <base>/version.json`, 5 s timeout, no cookies. Compare `code` with
   `Application.versionCode`.
3. **Decide.** Newer, and the file for this ABI exists → offer it. Equal or older → say nothing.
   Never downgrade.
4. **Ask.** A remote-friendly dialog: *"Version 0.1.3 is available (you have 0.1.2). Update now /
   Later."* Two buttons, focus on "Later" — a launcher must never trap someone in a dialog.
5. **Download.** To the app's cache directory, with progress. Then verify **both** the SHA-256 from
   `version.json` **and** that the APK is signed with the same certificate as the installed app
   (`PackageManager` → `GET_SIGNING_CERTIFICATES`). A mismatch deletes the file and stops quietly.
6. **Install.** `FileProvider` + `ACTION_INSTALL_PACKAGE`. Android always shows its own installer
   prompt; the user taps Install. There is no silent path and there should not be one.
7. **After.** The app restarts as the home screen. The old version's data is kept (`-r` semantics).

## What it costs in the manifest

- `INTERNET` — the app currently declares none, so this is a real change; the privacy policy
  already reserves the wording for it.
- `REQUEST_INSTALL_PACKAGES` — required to launch the installer on Android 8+. Fine outside Play,
  restricted inside it.
- A `FileProvider` entry with a cache path.

## The Play conflict (must be handled, not ignored)

Google Play requires apps distributed **through Play** to update through Play's own
In-App Updates API; a self-updater there is a policy violation. So:

```
installer = packageManager.getInstallSourceInfo(packageName).installingPackageName
if installer == "com.android.vending"  ->  use Play's in-app update API (or do nothing)
else                                   ->  our updater
```

That single branch keeps the same code correct on both channels, and it must exist before the first
Play upload, not after.

## Build it in two steps

| Step | What ships | Effort | What it proves |
|---|---|---|---|
| 1 | check + notify only ("a newer build exists, download it here") | ~2 h | the version file is reachable and comparable from a TV |
| 2 | download + verify + hand to the installer | ~1 day | the loop closes without a store |

Step 1 is worth shipping before any tester is recruited: it turns "is there a new build?" into a
question the app answers itself.

## Failure modes, and what each does

| Situation | Behaviour |
|---|---|
| no network / DNS fails | silent, retry tomorrow |
| JSON malformed or missing fields | silent, keep the last known state |
| `url` empty (as today) | treat as "no update published" |
| hash mismatch | delete the download, log one line, tell the user "download failed, try again" |
| signature mismatch | refuse, delete, and say the file is not ours |
| older `code` than installed | ignore — a rollback is a manual reinstall, never automatic |

## Testing without a store

The emulator can do the whole loop: build a testers APK with `code` N, publish a `version.json`
with `code` N+1 pointing at a local file server, and watch the dialog appear, the download run and
the installer open. That is a CI scene like any other — and it is the only way to know the feature
works before a stranger's TV is the test case.
