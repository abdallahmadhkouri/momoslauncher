# Emulator testing — the contract

> Every pixel test is only worth what its starting state is worth. This file is the contract
> between the tests and the machines they run on. If a device does not match
> `tools/emulator-manifest.json`, the run is **NOT RUN** — never green, never red.

## The three devices

| Device | adb | Role | Notes |
|---|---|---|---|
| **Asus** (Windows 11) | `adb -H 100.105.138.39 -P 5037` | **primary**: every fix, every bug, MR suite, nightly, weekly | 64 GB RAM, 24 threads, RTX 2060 SUPER, WHPX. Emulator is headless (`-no-window`) so it never takes focus from the desktop. Can be off during a power cut — the health probe decides. |
| **VM** (`qt-runner`) | `adb` (localhost) | build farm; fallback emulator | No GPU → software renderer. Used for builds and as the second opinion. |
| **MacBook** | `adb` (localhost) | backup | Apple Silicon: **no arm64 TV system image exists**, no Play Store on its image, app icons do not render. Layout/text checks only — **never** a pixel reference. |

## Pinned versions

- emulator **36.6.11.0** (build 15507667) on all three. The VM keeps 37.2.12 at
  `/srv/android/emulator-37.2.12-backup` for rollback; the Asus keeps 35.2.10 at
  `C:\AndroidEmu36\emulator-35.2.10-backup`.
- system image `android-36 google-tv x86_64`, TV 1080p profile, 1920×1080 @ 320 dpi.
- Asus AVD `momos_tv_win`; VM AVD `momos_tv`.

## The seeded state (one command)

```bash
tools/emulator-seed.sh --adb "adb -H 100.105.138.39 -P 5037" --serial emulator-5554
```

It pins: **colour background `#1b2735`**, dock rebuilt from the installed test-app pack, screen
kept awake, launcher in the foreground, and it **verifies** `backgroundType=0` in the app's own
settings file, printing a state hash you can compare across devices.

Why a colour and not a photo: a photo background pulls a remote JPEG. Colour is identical
everywhere, needs no network, and photographs a correct screen — measured on all three devices.

`--reset` clears the app first (use after a reinstall or when a test needs a virgin state).
`--pack-dir <dir>` installs the pinned test-app pack: small leanback APKs kept by version, so
the dock is the same on every device. Play Store is *optional* (the Mac image has none), so the
dock is anchored on the pack, never on Play Store.

## What runs when

| Trigger | Suite | Device |
|---|---|---|
| fix / bug / MR | smoke: launch, dock, settings, picker | Asus |
| before merge | full walk + nav graph + a11y asserts | Asus |
| nightly | full walk + resilience + perf | VM (nobody waiting) |
| weekly | the same suite on all three, compared per device | all |
| weekly | **self-test**: a deliberately wrong build must fail the suite | Asus |

A failure counts as an app bug only if it reproduces on a **second device**; otherwise it is
booked against that device and the device leaves the gate until fixed.

## Determinism rules

1. **UTC everywhere**; the clock, date, weather, prayer times and version stamp are masked.
2. **The app dims itself** (IDLE ~1–2 min at 40–50 %, DEEP IDLE ~10 min). The harness sends a
   key before each capture and asserts the screen is ACTIVE — otherwise a slow scene can be
   photographed dimmed and read as a pixel regression.
3. **No remote assets** in default scenes: colour background, and network-dependent widgets are
   masked or asserted by text.
4. Screenshot comparisons only within one image + renderer. Never Mac vs x86_64.
5. A blank or torn capture fails even at 0.000 % diff — `ci/screenshot-audit.py` grades content,
   not only the difference.

## Known open defect

**Photo backgrounds tear the scene on the VM** (diagonal black wedge over the tiles; measured
fill 0.26 of the tile box). Not reproducible with a colour background, nor on the Asus or the
Mac. Kept as its own scene — the colour background must never become a way to hide it.

## Autostart (Asus)

Scheduled Task **`MomosEmulator`**: at logon, and every 10 minutes as a watchdog, it runs
`C:\AndroidEmu36\start-emu.ps1`, which starts the emulator headless only if it is not already
running. Log: `C:\AndroidEmu36\emulator-autostart.log`.

After a power cut, Windows must log the user in for the task to fire. If it does not, CI reports
**NOT RUN** — the nightly is never silently green.
