#!/bin/sh
# The CI scripts call `BUILD_ARCH=armv7 qt-cmake …` and `BUILD_ARCH=arm64_v8a qt-cmake …`.
# The old stateoftheartio image resolved BUILD_ARCH inside its own qt-cmake wrapper; we keep
# that exact contract so the .gitlab-ci.yml job scripts need no change — each ABI simply has
# its own Qt prefix.
#
# When QT_VERSION in the Dockerfile is bumped, update the two paths below to match.
case "${BUILD_ARCH:-arm64_v8a}" in
    armv7|armeabi-v7a)  exec /opt/Qt/6.12.0/android_armv7/bin/qt-cmake "$@" ;;
    arm64_v8a|arm64)    exec /opt/Qt/6.12.0/android_arm64_v8a/bin/qt-cmake "$@" ;;
    *) echo "qt-ci: unsupported BUILD_ARCH='${BUILD_ARCH}' (expected: armv7 | arm64_v8a)" >&2; exit 2 ;;
esac
