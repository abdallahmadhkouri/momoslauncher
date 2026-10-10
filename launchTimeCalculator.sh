#!/bin/bash

# Path to the APK file
#APK_PATH="../build-momoslauncher-Android_Qt_6_6_0_Clang_arm64_v8a-Debug/android-build/build/outputs/apk/debug/android-build-debug.apk"
#APK_PATH="../build-momoslauncher-Android_Qt_6_6_0_Clang_armeabi_v7a-Debug/android-build/build/outputs/apk/debug/android-build-debug.apk"
APK_PATH="momoslauncher_armv7.apk"

# Number of warm-up launches and actual launches
NUM_WARMUPS=5
NUM_LAUNCHES=20

# Package and activity names
PACKAGE_NAME="com.momoslab.momosLauncher"
ACTIVITY_NAME="com.momosLab.momosLauncher.Launcher"

# Default ADB port
#DEFAULT_ADB_PORT=5037
DEFAULT_ADB_PORT=5555

# Get IP address and port from command-line arguments
IP_ADDRESS=$1
PORT=${2:-$DEFAULT_ADB_PORT}

# Function to calculate a specific percentile
function percentile() {
  local p=$1
  local data=("${@:2}")
  local index=$(echo "scale=2; $p/100 * (${#data[@]} - 1)" | bc)
  local lower=$(printf "%.0f" $index)
  local upper=$(printf "%.0f" $(echo "$index + 1" | bc))
  local percentile_value
  if [ "$lower" -eq "$upper" ]; then
    percentile_value=${data[$lower]}
  else
    # Interpolate between the two surrounding values
    local lower_value=${data[$lower]}
    local upper_value=${data[$upper]}
    local fraction=$(echo "$index - $lower" | bc)
    percentile_value=$(echo "$lower_value + ($upper_value - $lower_value) * $fraction" | bc)
  fi
  echo $percentile_value
}

# If an IP address is provided, connect to the device at that IP address
if [ -n "$IP_ADDRESS" ]; then
  adb connect "$IP_ADDRESS:$PORT"
  DEVICE="-s $IP_ADDRESS:$PORT"
else
  DEVICE=""
fi

# Get the device on the line — with retries.
# The box is on Wi-Fi and adb-over-TCP drops: measured 2026-10-10, a branch run went red
# at 11:01 on a link that was answering again a minute later (same day, a VPS→HC4 scp
# timed out too). One blip must not cost a red pipeline. It must also never hang: adb
# waits for a missing device forever, and a dead IP once burned a full hour of CI.
# So: up to six bounded attempts (~2.5 min), re-opening the TCP connection in between —
# then fail loudly.
connected=0
for attempt in 1 2 3 4 5 6; do
  adb disconnect "$IP_ADDRESS:$PORT" >/dev/null 2>&1
  adb connect "$IP_ADDRESS:$PORT" >/dev/null 2>&1
  if timeout 20 adb $DEVICE get-state >/dev/null 2>&1; then
    connected=1
    [ "$attempt" -gt 1 ] && echo "box reachable again on attempt $attempt"
    break
  fi
  echo "attempt $attempt/6: box $IP_ADDRESS:$PORT not answering yet — retrying in 15 s"
  sleep 15
done
if [ "$connected" -ne 1 ]; then
  echo "FATAL: device $IP_ADDRESS:$PORT did not answer after 6 attempts (~2.5 min) — aborting instead of waiting"
  exit 1
fi

# Replace the APK in place. `-r` keeps the app's data (settings, widgets, wallpaper);
# `-d` tolerates a lower versionCode so a branch build never fails the job for a reason
# that is not about the app. The box is Saif's daily driver — a pipeline must never wipe
# it. The clean-install path (first-run tour) is tested on the emulator instead.
# Changed 2026-10-10: was `uninstall` + `install`, which reset the box on every push.
if ! INSTALL_OUT=$(timeout 180 adb $DEVICE install -r -d "$APK_PATH" 2>&1); then
  # The one legitimate reason an in-place install fails is a signature change: the APK
  # was signed with a different key than the installed app. That costs exactly ONE wipe
  # (the transition to the fixed key in android/debug.keystore). It must never be silent.
  echo "$INSTALL_OUT"
  echo "WARNING: in-place install failed (signature change) - falling back to a clean install."
  echo "WARNING: this WIPES the app's data on the box, once. Every later update keeps its data,"
  echo "WARNING: because CI now signs debug builds with the fixed key in android/debug.keystore."
  adb $DEVICE uninstall "$PACKAGE_NAME" >/dev/null 2>&1 || true
  timeout 180 adb $DEVICE install "$APK_PATH" || { echo "FATAL: could not install $APK_PATH"; exit 1; }
else
  echo "$INSTALL_OUT"
fi

# Reboot before measuring — Saif, 2026-10-10: "for precise performance measuring you should
# reboot the box just before the tests". A cold box is the only box comparable to the last
# cold box. This is the reason the job only runs at night: a reboot plus 25 launches would
# yank anyone out of what they are watching.
# It runs AFTER the install on purpose: if the box never comes back, the delivery still
# happened — a reboot can only cost the measurement, never the build.
# Guarded, because this box has no `persist.adb.tcp.port` and no root to set one: if it
# does not come back on TCP, say so loudly — it then needs one manual step with the remote.
# Set REBOOT_BEFORE_TEST=0 (pipeline variable) to skip the reboot.
if [ "${REBOOT_BEFORE_TEST:-1}" = "1" ]; then
  echo "rebooting the box before measuring (night window)"
  timeout 30 adb $DEVICE reboot >/dev/null 2>&1
  sleep 20

  # Wait for it to actually go down first: a stale sys.boot_completed=1 from the still
  # running system would otherwise make us think the reboot already finished.
  for i in $(seq 1 12); do
    timeout 10 adb $DEVICE shell true >/dev/null 2>&1 || break
    sleep 5
  done

  back=0
  for attempt in $(seq 1 16); do
    adb connect "$IP_ADDRESS:$PORT" >/dev/null 2>&1
    if [ "$(timeout 15 adb $DEVICE shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; then
      back=1
      echo "box is back after the reboot (attempt $attempt)"
      break
    fi
    sleep 15
  done
  if [ "$back" -ne 1 ]; then
    echo "FATAL: the box did not come back on $IP_ADDRESS:$PORT within ~4 min of the reboot."
    echo "       One manual step with the remote fixes it: Settings -> Device Preferences ->"
    echo "       About -> tap Build 7 times -> Developer options -> Network debugging ON."
    exit 1
  fi

  # Let the boot storm settle before the first launch, so the number means something.
  sleep 20
fi

# Wake the box before measuring anything. A dozing device makes `am start -W` return
# nonsense — measured 2026-10-10: 2 146 520 ms instead of ~880 ms, while the same
# command on an awake box gave 887/868 ms. Never measure a sleeping device.
adb $DEVICE shell input keyevent KEYCODE_WAKEUP >/dev/null 2>&1
sleep 2

# Warm-up phase
for i in $(seq 1 $NUM_WARMUPS); do
  adb $DEVICE shell am start -W -n "${PACKAGE_NAME}/${ACTIVITY_NAME}" > /dev/null
  adb $DEVICE shell am force-stop "$PACKAGE_NAME"
  sleep 2
done

# Main loop to launch the app and record startup times
for i in $(seq 1 $NUM_LAUNCHES); do
  # Clear logcat buffer
  adb $DEVICE logcat -c

  # Start the app and wait for it to launch, then get the TotalTime
  startup_time=$(adb $DEVICE shell am start -W -n "${PACKAGE_NAME}/${ACTIVITY_NAME}" | grep 'TotalTime' | awk '{print $2}')

  # A missing measurement must fail the run, never be averaged into a number.
  # A wrong median in the trend database is worse than a red pipeline.
  if [ -z "$startup_time" ]; then
    echo "FATAL: launch $i produced no TotalTime — the app did not start"
    exit 1
  fi

  # Sanity band. A number outside [200, 5000] ms is not a launch measurement, it is a
  # broken one (dozing device, resumed activity, wrong field). Reject the run loudly:
  # a bogus median in the trend is worse than a red pipeline.
  case "$startup_time" in
    ''|*[!0-9]*)
      echo "FATAL: launch $i returned a non-numeric TotalTime ('$startup_time')"
      exit 1 ;;
  esac
  if [ "$startup_time" -lt 200 ] || [ "$startup_time" -gt 5000 ]; then
    echo "FATAL: launch $i reported ${startup_time} ms — outside the sane band [200, 5000]. Rejecting the run."
    exit 1
  fi

  startup_times+=($startup_time)

  # Display the startup time for this launch
  echo "Launch $i startup time: $startup_time ms"

  # Wait for a moment to let the system settle down
  sleep 2

  # Optionally, force-stop the app to simulate a cold start for the next launch
  adb $DEVICE shell am force-stop "$PACKAGE_NAME"

  # Wait for a moment before the next launch
  sleep 4
done

# Sort the startup times
IFS=$'\n' sorted_times=($(sort -n <<<"${startup_times[*]}"))
unset IFS

# Calculate median (50th percentile) startup time
median_time=$(percentile 50 "${sorted_times[@]}")

# Calculate 75th percentile startup time
p75_time=$(percentile 75 "${sorted_times[@]}")

# Calculate 95th percentile startup time
p95_time=$(percentile 95 "${sorted_times[@]}")

# Get the minimum startup time
min_time=${sorted_times[0]}

# Output the results
echo "Median (50th percentile) startup time: $median_time ms"
echo "75th percentile startup time: $p75_time ms"
echo "95th percentile startup time: $p95_time ms"
echo "Minimum startup time: $min_time ms"

# Write the median and minimum startup times to a file
echo $median_time > median_time.txt
echo $min_time > min_time.txt

# --- what can the app be identified BY, other than its pixels? -------------------------
# This is the P1 evidence ("make the app speak"): every future UI assertion needs the tree
# to say *what* a node is, not just where it is. Until 2026-10-10 the dump showed ten nodes
# with an empty content-desc, so a test could see a rectangle but never name it.
# Non-fatal on purpose: this run REPORTS the count (and keeps the raw dump as an artifact);
# the assertion itself belongs to the P2 replay, not to the timing harness.
adb $DEVICE shell am start -n "${PACKAGE_NAME}/${ACTIVITY_NAME}" >/dev/null 2>&1
sleep 6
adb $DEVICE shell uiautomator dump /sdcard/a11y.xml >/dev/null 2>&1
adb $DEVICE shell cat /sdcard/a11y.xml > a11y-dump.xml 2>/dev/null
NAMED=$(grep -o 'content-desc="[^"]*"' a11y-dump.xml 2>/dev/null | grep -vc 'content-desc=""')
echo "a11y: $NAMED named node(s) in the UI tree"
if [ "$NAMED" -gt 0 ]; then
  grep -o 'content-desc="[^"]*"' a11y-dump.xml | grep -v 'content-desc=""' | sort | uniq -c | head -24
else
  echo "a11y: no named nodes yet — the app does not name its UI elements (TESTING-SYSTEM-V2, P1)"
fi
adb $DEVICE shell am force-stop "$PACKAGE_NAME" >/dev/null 2>&1
