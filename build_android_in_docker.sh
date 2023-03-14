#!/bin/bash

mkdir build
cd build
/opt/Qt/6.4.0/android_arm64_v8a/bin/qt-cmake -DCMAKE_BUILD_TYPE=Debug ../ -G Ninja -B .
cmake --build .
mv /builds/company31/momoslauncher/build/android-build//build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher-armv7.apk
