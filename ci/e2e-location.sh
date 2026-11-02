#!/usr/bin/env bash
# End-to-end check of the location settings and the two widgets on a real device.
#
# The emulator walk cannot cover this: it has no network, so a working geocoder and a
# dead one look identical there. This job drives the app with a remote, types a city,
# picks it, reads the app's own settings file, greps the app's log lines, and screenshots
# the home screen before and after - then force-stops and relaunches to prove the choice
# survived.
#
# Manual job: it needs the emulator, and it is a diagnostic, not a gate.
set -uo pipefail

SERIAL="${SERIAL:-emulator-5554}"
PKG=com.momosLab.momosLauncher
ACT=com.momosLab.momosLauncher.Launcher
OUT="${CI_PROJECT_DIR:-.}/ci-out/e2e-location"
mkdir -p "$OUT"
FAIL=0

say() { printf '\n── %s ──\n' "$*"; }
row() { printf '  %-46s %s\n' "$1" "$2"; }
bad() { row "$1" "FAIL ($2)"; FAIL=$((FAIL + 1)); }
ok() { row "$1" "OK${2:+ ($2)}"; }

k() { adb -s "$SERIAL" shell input keyevent "$1" >/dev/null 2>&1; sleep 0.7; }
type_text() { adb -s "$SERIAL" shell input text "$1" >/dev/null 2>&1; sleep 3; }
shot() { adb -s "$SERIAL" exec-out screencap -p > "$OUT/$1.png" 2>/dev/null; }
dump() {
  adb -s "$SERIAL" shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb -s "$SERIAL" exec-out cat /sdcard/ui.xml > "$OUT/$1.xml" 2>/dev/null
}
settings_files() {
  adb -s "$SERIAL" shell run-as "$PKG" sh -c 'ls files shared_prefs 2>/dev/null; find . -name "*.conf" -o -name "*.xml" 2>/dev/null' 2>/dev/null | tr -d '\r'
}
settings_dump() {
  adb -s "$SERIAL" shell run-as "$PKG" sh -c 'for f in $(find . -name "*.conf" -o -name "*.xml" 2>/dev/null); do echo "== $f"; cat "$f"; done' 2>/dev/null | tr -d '\r'
}

say "device"
adb devices -l | grep -v "^List"
adb -s "$SERIAL" shell getprop ro.build.version.sdk | tr -d '\r' | sed 's/^/  sdk: /'

say "network reachable from the device (the whole point)"
for target in 8.8.8.8 api.openweathermap.org geocoding-api.open-meteo.com ipwho.is api.aladhan.com; do
  if adb -s "$SERIAL" shell ping -c 1 -W 3 "$target" >/dev/null 2>&1; then ok "ping $target"; else bad "ping $target" "no answer"; fi
done
adb -s "$SERIAL" shell dumpsys connectivity 2>/dev/null | grep -m3 -E "NetworkAgentInfo.*VALIDATED|Active default network" | sed 's/^/  /'

say "install"
QT_ANDROID=/srv/qt/6.12.0/android_x86_64 QT_ANDROID_ABIS=x86_64 tests/run-emulator.sh --install-only > "$OUT/install.log" 2>&1
if [ $? -eq 0 ]; then ok "APK installed"; else bad "APK install" "see ci-out/e2e-location/install.log"; tail -5 "$OUT/install.log" | sed 's/^/    /'; exit 1; fi

say "clean start"
adb -s "$SERIAL" shell pm clear "$PKG" >/dev/null 2>&1
adb -s "$SERIAL" logcat -c
adb -s "$SERIAL" shell am start -n "$PKG/$ACT" >/dev/null 2>&1
sleep 12
k 21; k 21          # warm-up: the cold start eats the first injected key
sleep 2
shot home-1
dump home-1
row "home, before choosing a city" "$(grep -o 'text="[^"]*"' "$OUT/home-1.xml" 2>/dev/null | head -6 | tr '\n' ' ')"

say "settings → Select Country (the list must not be empty)"
k 19; k 23          # UP (open dock) then OK (settings)
sleep 2
k 20                # DOWN: System settings -> Select Country
sleep 3
shot country-pane
dump country-pane
COUNTRIES=$(grep -o '<node[^>]*text="[^"]\+"' "$OUT/country-pane.xml" 2>/dev/null | wc -l)
if [ "$COUNTRIES" -ge 8 ]; then ok "country rows rendered" "$COUNTRIES visible text nodes"; else bad "country list" "only $COUNTRIES text nodes (an empty pane renders none)"; fi
# The list jumps to the saved/guessed country, so a Tunisian IP shows Tunisia in the
# visible window. Absent is a hint that the IP guess failed, not proof the list is short.
if grep -qi 'Tunisia' "$OUT/country-pane.xml" 2>/dev/null; then
  ok "list scrolled to the current country (Tunisia visible)"
else
  row "list scrolled to the current country" "no - IP guess probably failed (see ping above)"
fi

say "Select your city → type Tunis → pick the first suggestion"
k 20                # DOWN: Select your city (the pane opens on focus)
sleep 2
k 23                # OK: focus the text field
sleep 1
type_text "Tunis"
shot city-typed
dump city-typed
RESULT=$(grep -o 'text="[^"]*"' "$OUT/city-typed.xml" 2>/dev/null | wc -l)
row "city pane text nodes" "$RESULT"
if grep -qi 'Tunis' "$OUT/city-typed.xml" 2>/dev/null; then
  ok "typing produced a suggestion"
  k 20              # DOWN: move into the results
  sleep 1
  k 23              # OK: choose it
  sleep 2
else
  bad "city autocomplete" "no suggestion in the dump - the device cannot reach the geocoder"
fi

say "app settings file (this is what must survive a reboot)"
settings_files | sed 's/^/  /'
SETTINGS_BEFORE=$(settings_dump)
echo "$SETTINGS_BEFORE" | sed 's/^/  /'
echo "$SETTINGS_BEFORE" > "$OUT/settings-before.txt"
for key in city cityLat cityLng cityCountryCode selectedCountry selectedCountryCode; do
  if grep -qi "$key" "$OUT/settings-before.txt"; then ok "saved: $key"; else bad "not saved: $key" "missing from the settings file"; fi
done

say "back home, give the widgets time to fetch"
k 4; sleep 1; k 4
sleep 12
shot home-2
dump home-2
adb -s "$SERIAL" logcat -d | grep -E "weather:|prayer times:|City search|Automatic location" | tail -20 | sed 's/^/  /' > "$OUT/logcat.txt"
cat "$OUT/logcat.txt"

say "force-stop, relaunch: the choice must still be there"
adb -s "$SERIAL" shell am force-stop "$PKG" >/dev/null 2>&1
sleep 2
adb -s "$SERIAL" shell am start -n "$PKG/$ACT" >/dev/null 2>&1
sleep 12
shot home-3
dump home-3
SETTINGS_AFTER=$(settings_dump)
echo "$SETTINGS_AFTER" > "$OUT/settings-after.txt"
if [ "$SETTINGS_BEFORE" = "$SETTINGS_AFTER" ]; then ok "settings identical after a force-stop"; else bad "settings changed by a force-stop" "diff in ci-out/e2e-location/settings-*.txt"; fi
for key in city cityLat cityLng; do
  if grep -qi "$key" "$OUT/settings-after.txt"; then ok "survived restart: $key"; else bad "lost on restart: $key" "missing after force-stop"; fi
done

say "verdict"
if [ "$FAIL" -eq 0 ]; then echo "ALL CHECKS PASSED"; exit 0; else echo "$FAIL CHECK(S) FAILED"; fi
echo "artifacts: ci-out/e2e-location/"
exit 0
