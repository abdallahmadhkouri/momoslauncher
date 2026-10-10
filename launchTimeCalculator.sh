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

# Fail fast when the device is not actually there.
# adb waits for a missing device forever ("- waiting for device -"); a dead IP
# once burned a full hour of CI that way. Never again.
if ! timeout 30 adb $DEVICE get-state >/dev/null 2>&1; then
  echo "FATAL: device $IP_ADDRESS:$PORT is not reachable — aborting instead of waiting"
  exit 1
fi

# Uninstall and install the app. Uninstall legitimately fails if not installed.
adb $DEVICE uninstall "$PACKAGE_NAME" >/dev/null 2>&1 || true
timeout 180 adb $DEVICE install "$APK_PATH" || { echo "FATAL: could not install $APK_PATH"; exit 1; }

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
