#!/bin/bash

mkdir build
cd build
qt-cmake -DCMAKE_BUILD_TYPE=Debug -DQT_ANDROID_BUILD_ALL_ABIS=TRUE ../ -G Ninja -B .
cmake --build .
ls
ls /builds/company31/momoslauncher/build/android-build//build/outputs/
ls /builds/company31/momoslauncher/build/android-build//build/outputs/apk/
ls /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug
mv /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher-armv7.apk
qt-cmake -DCMAKE_BUILD_TYPE=Debug -DQT_ANDROID_BUILD_ALL_ABIS=TRUE ../ -G Ninja -B .
cmake --build .
mv /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher-x86.apk
