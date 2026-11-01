# MomosLauncher — privacy policy

_Last updated: 2026-11-01 · applies to the beta builds distributed outside Google Play_

MomosLauncher is a home screen for Android TV. It has no accounts, no advertising, no analytics
and no crash reporting. This page lists every permission it asks for, and what each one is used
for. It is written to be checkable against the source, not to sound reassuring.

## What the app does with your device

**It replaces the home screen.** It declares itself as a home screen app (`HOME` intent category),
so Android may launch it instead of the stock launcher when you press Home. You can always return
to the stock launcher from the system settings.

**Package visibility — `QUERY_ALL_PACKAGES`**
Used to list the apps installed on the device so you can launch them, and to draw their icons and
names. The app reads the list of installed packages and their launcher activities. It does not read
another app's data, files or settings.

**Accessibility service — `BIND_ACCESSIBILITY_SERVICE`**
The app registers an accessibility service to receive remote-control key events (direction keys,
OK, Back) while the home screen is showing. It reads **key codes only**. It does not read the
content of the screen, the text of other apps, or your input fields, and it does not perform actions
in other apps.

**Package-removal broadcast — `BROADCAST_PACKAGE_REMOVED`**
Android tells the app when an app is uninstalled, so the icon disappears from the drawer instead of
staying behind as a dead tile.

## Network

The build **does** declare `INTERNET`: the Qt Android toolchain adds it at build time, not a line in
the manifest, which is why an earlier version of this page could say otherwise. It is used for these
hosts and nothing else:

| Host | Used for | What leaves the device |
|---|---|---|
| `geocoding-api.open-meteo.com` | turning the city you type in Settings into a name and coordinates | the text you type in the city field |
| `ipwho.is` | guessing your country and city on first run, so the widgets are not empty | the IP address the request comes from; nothing of ours is added |
| `api.openweathermap.org` | the weather widget | the coordinates of the city you chose (or its name, if no coordinates are known), plus a fixed app key shared by every install |
| `api.aladhan.com` | the prayer-times widget | the coordinates of the city you chose, and the date |

No account, cookie, advertising or analytics identifier is attached to any of these requests. The app
asks for **no location permission** and never reads the device's own location service: the first-run
guess comes from the public IP address alone, and it is skipped for good as soon as you pick a
country or a city yourself. That choice is stored on the device and is never sent anywhere — only the
city name is, to the weather host above.

Two things are planned, and this policy will be updated **before** either ships:

- **Background images.** The source already contains a list of optional background images hosted on
  a Firebase Realtime Database. If it is enabled, the app will download only images, and only from
  that one host — no account, no identifier, no upload.
- **In-app updates.** The app will fetch a small version file and, if you choose to update, an APK.
  That request carries no identifier beyond what any HTTP request carries, and the update is only
  downloaded when you tap it.

## What is stored, and where

Only on your device, in the app's private storage: your settings, the widget layout, the chosen
city for the prayer-times widget, and the background you picked. Nothing is uploaded. Removing the
app removes all of it.

## What the app does not do

- No account, no sign-in, no email.
- No analytics SDK, no advertising SDK, no crash reporter (verifiable: the repository contains no
  Firebase Analytics, Crashlytics, Amplitude, AppsFlyer or Facebook SDK).
- No tracking of which apps you open, and no data sold, shared or transferred.

## Permissions the app deliberately does not request

`SYSTEM_ALERT_WINDOW`, `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`
and location are not requested. If a future build needs one, this page will say why before it ships.

## Children

The app collects nothing, so it collects nothing from children.

## Changes

Every change to this policy is committed to the project's repository with a date. If a build ever
sends something to a server, this page will name the host, the field and the reason.

## Contact

Open an issue on the project page, or reply in the thread where you found the beta.
