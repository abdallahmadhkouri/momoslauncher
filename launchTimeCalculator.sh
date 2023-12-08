#!/bin/bash

# Path to the APK file
APK_PATH="../build-momoslauncher-Android_Qt_6_6_0_Clang_arm64_v8a-Debug/android-build/build/outputs/apk/debug/android-build-debug.apk"

# Number of warm-up launches and actual launches
NUM_WARMUPS=5
NUM_LAUNCHES=30

# Package and activity names
PACKAGE_NAME="com.momoslab.momosLauncher"
ACTIVITY_NAME="com.momosLab.momosLauncher.Launcher"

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

# Uninstall and install the app
adb uninstall "$PACKAGE_NAME"
adb install "$APK_PATH"

# Warm-up phase
for i in $(seq 1 $NUM_WARMUPS); do
  adb shell am start -W -n "${PACKAGE_NAME}/${ACTIVITY_NAME}" > /dev/null
  adb shell am force-stop "$PACKAGE_NAME"
  sleep 2
done

# Array to hold all the startup times
startup_times=()

# Main loop to launch the app and record startup times
for i in $(seq 1 $NUM_LAUNCHES); do
  # Clear logcat buffer
  adb logcat -c

  # Start the app and wait for it to launch, then get the TotalTime
  startup_time=$(adb shell am start -W -n "${PACKAGE_NAME}/${ACTIVITY_NAME}" | grep 'TotalTime' | awk '{print $2}')
  startup_times+=($startup_time)

  # Display the startup time for this launch
  echo "Launch $i startup time: $startup_time ms"

  # Wait for a moment to let the system settle down
  sleep 2

  # Optionally, force-stop the app to simulate a cold start for the next launch
  adb shell am force-stop "$PACKAGE_NAME"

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
