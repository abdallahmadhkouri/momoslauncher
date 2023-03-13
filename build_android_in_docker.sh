#!/bin/bash

mkdir build
cd build
qt-cmake -DCMAKE_BUILD_TYPE=Debug -DQT_ANDROID_ABIS="armeabi-v7a;arm64-v8a" ../ -G Ninja -B .
cmake --build .
ls /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug
cat /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug/output-metadata.json
mv /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher-armv7.apk
