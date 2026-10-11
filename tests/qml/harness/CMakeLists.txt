cmake_minimum_required(VERSION 3.21)
project(momoslauncher-tests LANGUAGES CXX)

# QML unit-test harness for the app's own QML components.
# Builds a small Qt Quick Test binary that injects context-property stubs
# (__platform, …) and then runs tst_*.qml files passed with -input.
#
# Configure/build on the Mac:
#   cmake -S tests/qml/harness -B tests/qml/harness/build-mac \
#     -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=$QT_MACOS

set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS QuickTest Quick Qml)

add_executable(tst_appunits main.cpp)
target_link_libraries(tst_appunits PRIVATE Qt6::QuickTest Qt6::Quick Qt6::Qml)
