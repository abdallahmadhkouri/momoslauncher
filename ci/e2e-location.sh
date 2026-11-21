#!/usr/bin/env bash
# End-to-end check of the location settings and the two widgets, on a real device.
#
# The walk cannot cover this: its scenes assert pixels, while the location flow needs a
# type-ahead, a network answer and a settings file. This job runs two scenes through the
# SAME replay machinery the walk uses (launch, cold-start warm-up, stable-frame capture,
# a11y dump), then reads the app's own settings file, greps the app's log lines, and
# force-stops + relaunches to prove the choice survived.
#
# Manual job: it owns the emulator, it is a diagnostic, and it reports rather than gates.
set -uo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
SERIAL="${SERIAL:-emulator-5554}"
PKG=com.momoslab.momosLauncher          # the installed package is lowercase-l (the class is not)
ACT=com.momosLab.momosLauncher.Launcher
OUT="$HERE/ci-out/e2e-location"
mkdir -p "$OUT"
FAIL=0

say() { printf '\n── %s ──\n' "$*"; }
row() { printf '  %-48s %s\n' "$1" "${2:-}"; }
bad() { row "$1" "FAIL ($2)"; FAIL=$((FAIL + 1)); }
ok() { row "$1" "OK${2:+ ($2)}"; }
cr() { printf '%s' "$1" | tr -d '\r'; }

say "device"
cr "$(adb devices -l | grep -v '^List')" | sed 's/^/  /'
row "android sdk" "$(cr "$(adb -s "$SERIAL" shell getprop ro.build.version.sdk)")"

say "network reachable from the device (nothing here works without it)"
for target in 8.8.8.8 api.openweathermap.org geocoding-api.open-meteo.com ipwho.is api.aladhan.com; do
  if adb -s "$SERIAL" shell ping -c 1 -W 3 "$target" >/dev/null 2>&1; then ok "ping $target"; else bad "ping $target" "no answer"; fi
done

say "build and install this commit"
QT_ANDROID=/srv/qt/6.12.0/android_x86_64 QT_ANDROID_ABIS=x86_64 "$HERE/tests/run-emulator.sh" --install-only > "$OUT/install.log" 2>&1
if [ $? -eq 0 ]; then ok "APK installed"; else bad "APK install" "see ci-out/e2e-location/install.log"; tail -8 "$OUT/install.log" | sed 's/^/    /'; exit 1; fi
APK="$(find "$HERE/build-android" -name '*.apk' -path '*outputs/apk*' 2>/dev/null | head -1)"
[ -f "$APK" ] || { bad "APK path" "none under build-android"; exit 1; }

say "does this build even carry TLS?"
ls /srv/qt/6.12.0/android_x86_64/plugins/tls/ 2>&1 | sed 's/^/  qt plugin: /'
unzip -l "$APK" 2>/dev/null | grep -iE "libssl|libcrypto|tls_" | sed 's/^/  apk: /'
adb -s "$SERIAL" shell "dumpsys package $PKG | grep -iE 'debuggable|versionName'" | tr -d '\r' | sed 's/^/  /'

say "first run: wipe the app so the IP guess has to do the work"
adb -s "$SERIAL" shell pm clear "$PKG" >/dev/null 2>&1
adb -s "$SERIAL" logcat -c

say "driving the app through the walk's own machinery"
SERIAL="$SERIAL" "$HERE/tests/emulator/emulator-replay.sh" "$APK" "$OUT/replay" "$HERE/ci/e2e-scenes" > "$OUT/replay-stdout.log" 2>&1
REPLAY_RC=$?
row "replay exit" "$REPLAY_RC"
sed 's/^/    /' "$OUT/replay/replay.log" 2>/dev/null | tail -12

dump_texts() { grep -o 'text="[^"]*"' "$1" 2>/dev/null | sed 's/text=//' | tr '\n' ' '; }

say "Select Country"
CP="$OUT/replay/10-location-country/country-pane.xml"
ROWS=$(grep -o '<node[^>]*text="[^"]\+"' "$CP" 2>/dev/null | wc -l)
if [ "$ROWS" -ge 8 ]; then ok "country rows rendered" "$ROWS visible text nodes"; else bad "country list" "only $ROWS text nodes (an empty pane renders none)"; fi
if grep -qi 'Tunisia' "$CP" 2>/dev/null; then ok "list jumped to the current country (Tunisia visible)"; else row "list jumped to the current country" "no - the IP guess did not resolve a country"; fi

say "Choose City: type-ahead"
CT="$OUT/replay/11-location-city/city-typed.xml"
if grep -qi 'Tunis' "$CT" 2>/dev/null; then ok "typing produced suggestions"; else bad "city autocomplete" "no suggestion in the dump"; fi
row "city pane text" "$(dump_texts "$CT" | cut -c1-160)"

say "the app's own files (raw, unfiltered)"
adb -s "$SERIAL" shell "run-as $PKG ls -laR . 2>&1" | head -40 | sed 's/^/  /'
adb -s "$SERIAL" shell "run-as $PKG ls -la files files/settings 2>&1" | head -20 | sed 's/^/  /'
FILES="$(cr "$(adb -s "$SERIAL" shell "run-as $PKG find files -type f 2>/dev/null" | head -30)")"
printf '%s\n' "$FILES" | sed 's/^/  /'
collect_settings() {
  local acc="" f
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    case "$f" in
      *.conf|*.xml|*.ini|*.json) acc="$acc
# $f
$(cr "$(adb -s "$SERIAL" exec-out run-as "$PKG" cat "$f" 2>/dev/null)")" ;;
    esac
  done <<< "$FILES"
  printf '%s' "$acc"
}
SETTINGS_BEFORE="$(collect_settings)"
printf '%s\n' "$SETTINGS_BEFORE" | sed 's/^/  /' | head -40
printf '%s\n' "$SETTINGS_BEFORE" > "$OUT/settings-before.txt"
for key in city cityLat cityLng cityCountryCode selectedCountry; do
  if grep -qi "$key" "$OUT/settings-before.txt"; then ok "saved: $key"; else bad "not saved: $key" "absent from the app's files"; fi
done

say "force-stop, relaunch, same files?"
adb -s "$SERIAL" shell am force-stop "$PKG" >/dev/null 2>&1
sleep 2
adb -s "$SERIAL" shell am start -W -n "$PKG/$ACT" >/dev/null 2>&1
sleep 10
SETTINGS_AFTER="$(collect_settings)"
printf '%s\n' "$SETTINGS_AFTER" > "$OUT/settings-after.txt"
if [ -z "$SETTINGS_BEFORE" ]; then
  bad "settings file" "the app wrote no file at all - nothing to survive a reboot"
elif [ "$SETTINGS_BEFORE" = "$SETTINGS_AFTER" ]; then ok "settings identical after a force-stop"; else bad "settings changed by a force-stop" "diff ci-out/e2e-location/settings-*.txt"; fi
for key in city cityLat cityLng; do
  if grep -qi "$key" "$OUT/settings-after.txt"; then ok "survived restart: $key"; else bad "lost on restart: $key"; fi
done

say "what the app logged (raw logcat, app lines only)"
adb -s "$SERIAL" logcat -d -v brief > "$OUT/logcat-all.txt" 2>&1
grep -iE "momoslab|momosLab|qml: |weather:|prayer times:|City search|Automatic location" "$OUT/logcat-all.txt" | tail -40 > "$OUT/logcat.txt"
sed 's/^/  /' "$OUT/logcat.txt"
say "TLS / DNS failures (the usual silent killer for https on Android)"
grep -iE "ssl|tls|certificate|handshake|unknownhost|econnrefused|ENETUNREACH|SslHandshake" "$OUT/logcat-all.txt" | tail -15 | sed 's/^/  /'

say "screenshots (look at them, do not trust the assertions alone)"
# The app is on the home screen when scene 11 ends: capture the live state and its dump,
# so the widget text can be read even when a per-capture dump came back empty.
adb -s "$SERIAL" exec-out screencap -p > "$OUT/home-live.png" 2>/dev/null
adb -s "$SERIAL" shell uiautomator dump /sdcard/live.xml >/dev/null 2>&1
adb -s "$SERIAL" exec-out cat /sdcard/live.xml > "$OUT/home-live.xml" 2>/dev/null
row "home, live text" "$(dump_texts "$OUT/home-live.xml" | cut -c1-160)"
ls "$OUT"/replay/*/*.png 2>/dev/null | sed 's/^/  /'

say "verdict"
if [ "$FAIL" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "$FAIL CHECK(S) FAILED"; fi
echo "artifacts: ci-out/e2e-location/"
exit 0
