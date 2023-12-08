#!/bin/bash

# Clean up the build directory
rm -rf build
mkdir build
cd build

#sudo chmod +x  /opt/Qt/6.6.0/android_armv7/bin/qt-cmake
# Set up CMake configuration for Android ARMv7
#sudo chmod +x /opt/Qt/Tools/CMake/bin/cmake
#sudo /opt/Qt/6.6.0/android_armv7/bin/qt-cmake -DCMAKE_BUILD_TYPE=Debug -DCMAKE_TOOLCHAIN_FILE=/opt/Qt/6.6.0/android_armv7/lib/cmake/Qt6/Qt6Android.cmake ../ -G Ninja -B .
#/opt/Qt/Tools/CMake/bin/cmake -DCMAKE_BUILD_TYPE=Debug ../ -G Ninja -B .
#/opt/Qt/Tools/CMake/bin/cmake --build ../ --target all

qt-cmake -BUILD_ARCH="armv7" ../ -G Ninja -B .
cmake --build .

# Build the project in parallel
#cmake --build . -j $(nproc)
#/opt/Qt/Tools/CMake/bin/cmake --build . -j $(nproc)

# Move the generated APK to the correct location
mv android-build/build/outputs/apk/debug/android-build-debug.apk /builds/company31/momoslauncher/momoslauncher-armv7.apk
