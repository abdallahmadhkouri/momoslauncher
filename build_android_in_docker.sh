#!/bin/bash

# Clean up the build directory
rm -rf build
mkdir build
cd build

# Capture the output of the qt-cmake command
output=$(BUILD_ARCH=armv7 qt-cmake ../ -G Ninja -B .)

# Extract the line starting with "-- arm"
#version_name=$(echo "$output" | grep -m 1 -- "-- arm" | awk '{print $0}')
version_name=$(echo "$output" | grep -m 1 -- "-- arm" | sed 's/^-- //')

cmake --build ./

# Move the generated APK to the correct location
mv android-build/build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher_armv7.apk
# Save the extracted line to a text file
echo "$version_name" > /builds/company31/momoslauncher/version_name.txt
