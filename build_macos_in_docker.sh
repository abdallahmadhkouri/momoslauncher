#!/bin/bash

mkdir build
cd build
qt-cmake -DCMAKE_BUILD_TYPE=Debug ../ -G Ninja -B .
cmake --build .
tar -zcvf MomosLauncher-MacOS.tar.gz .
mv /builds/company31/momoslauncher/build/MomosLauncher-MacOS.tar.gz /builds/company31/momoslauncher/MomosLauncher-MacOS.tar.gz
