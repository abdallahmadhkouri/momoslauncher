#!/bin/bash

mkdir build
cd build
qt-cmake -DCMAKE_BUILD_TYPE=Debug -DQT_ANDROID_ABIS="armeabi-v7a" ../ -G Ninja -B .
cmake --build .
mv /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher-armv7.apk
qt-cmake -DCMAKE_BUILD_TYPE=Debug -DQT_ANDROID_ABIS="arm64-v8a" ../ -G Ninja -B .
cmake --build .
mv /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher-x86.apk
