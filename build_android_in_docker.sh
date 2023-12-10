#!/bin/bash

# Clean up the build directory
rm -rf build
mkdir build
cd build

output=$(BUILD_ARCH=armv7 qt-cmake  ../ -G Ninja -B . 2>&1 | grep -m 1 "^-- arm")
version_code=$(echo "$output" | awk -F'-- ' '{print $2}')

echo "Version code: $version_code"

cmake --build ./

# Move the generated APK to the correct location
mv android-build/build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher_"$version_code".apk
