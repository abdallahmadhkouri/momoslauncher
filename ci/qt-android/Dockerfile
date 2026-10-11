# Qt 6.12 for Android — the project-owned CI image for MomosLauncher.
#
# Replaces `stateoftheartio/qt6:6.8-android-aqt` in the two Android build jobs, so CI builds
# with the same Qt the Mac and the emulator walk use (one version everywhere).
#
# Build & push: run the manual "CI image: Qt 6.12 Android" job on any pipeline
# (it is never triggered automatically and never blocks a pipeline).
#
# Qt bump: change QT_VERSION here AND the paths in qt-cmake-wrapper.sh, then re-run that job.
#
# Pinned per Qt 6.12's own Android specs (doc.qt.io/qt-6.12/android.html):
#   NDK r27c = 27.2.12479018, JDK 21, SDK platform 34 (targetSdk 34 of the app).
FROM ubuntu:24.04

ARG QT_VERSION=6.12.0
ARG ANDROID_API=34
ARG ANDROID_BUILD_TOOLS=34.0.0
ARG NDK_VERSION=27.2.12479018

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl git unzip zip file \
        python3 python3-pip \
        cmake ninja-build g++ \
        openjdk-21-jdk-headless \
    && rm -rf /var/lib/apt/lists/*
ENV JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64

# Qt for Android via aqt — the same installer the Mac uses; one prefix per ABI.
RUN pip3 install --quiet --break-system-packages aqtinstall \
 && aqt install-qt linux android ${QT_VERSION} android_armv7     --outputdir /opt/Qt \
 && aqt install-qt linux android ${QT_VERSION} android_arm64_v8a --outputdir /opt/Qt

# Android SDK: cmdline-tools, then platform + build-tools + the NDK Qt recommends.
ENV ANDROID_SDK_ROOT=/opt/android-sdk \
    ANDROID_HOME=/opt/android-sdk
RUN mkdir -p ${ANDROID_SDK_ROOT}/cmdline-tools \
 && curl -sSLo /tmp/clt.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip \
 && unzip -q /tmp/clt.zip -d ${ANDROID_SDK_ROOT}/cmdline-tools \
 && mv ${ANDROID_SDK_ROOT}/cmdline-tools/cmdline-tools ${ANDROID_SDK_ROOT}/cmdline-tools/latest \
 && rm /tmp/clt.zip
ENV PATH=${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools:${PATH}
RUN yes | sdkmanager --licenses > /dev/null \
 && sdkmanager "platform-tools" "platforms;android-${ANDROID_API}" "build-tools;${ANDROID_BUILD_TOOLS}" "ndk;${NDK_VERSION}"
ENV ANDROID_NDK_ROOT=${ANDROID_SDK_ROOT}/ndk/${NDK_VERSION}

# qt-cmake resolves the target ABI from BUILD_ARCH — the contract the CI scripts rely on.
COPY qt-cmake-wrapper.sh /usr/local/bin/qt-cmake
RUN chmod +x /usr/local/bin/qt-cmake

# aqt's 7z extraction can strip executable bits off Qt's tools (seen in the first pipeline
# run in this image, 2026-10-11: "qt-cmake: Permission denied"). Restore them, and prove
# it during the build so a broken image can never be pushed silently.
RUN find /opt/Qt -type f \( -path "*/bin/*" -o -path "*/libexec/*" -o -name "*.sh" \) -exec chmod a+x {} + \
 && test -x /opt/Qt/${QT_VERSION}/android_armv7/bin/qt-cmake \
 && test -x /opt/Qt/${QT_VERSION}/android_arm64_v8a/bin/qt-cmake \
 && echo "Qt tools are executable: OK"

# Runtime libraries Qt's host tools actually NEED to run — without glib and friends even
# `qmake` dies ("libglib-2.0.so.0: cannot open shared object file", CI 2026-10-11) and aqt
# then exits 1, killing the build. This is the exact set the unit-test job proved sufficient.
RUN apt-get update && apt-get install -y --no-install-recommends \
        libgl-dev libegl-dev libgles-dev libgl1 libegl1 libglib2.0-0 \
        libfontconfig1 libfreetype6 libdbus-1-3 libxkbcommon0 libx11-6 libxcb1 libsm6 libice6 \
    && rm -rf /var/lib/apt/lists/*

# A host Qt (desktop linux, same version) is REQUIRED to cross-compile for Android:
# CMake needs the host-side tools — moc, rcc, uic, qmlcachegen, qsb. Qt 6.12 fails hard
# without it (CI 2026-10-11: "please set the QT_HOST_PATH cache variable"). Installed
# last so the apt / android-Qt / SDK layers above stay cached across this change.
RUN aqt install-qt linux desktop ${QT_VERSION} linux_gcc_64 --outputdir /opt/Qt \
 && find /opt/Qt/${QT_VERSION}/gcc_64 -type f \( -path "*/bin/*" -o -path "*/libexec/*" -o -name "*.sh" \) -exec chmod a+x {} +

# Qt 6 keeps the code generators (moc/rcc/uic) in libexec/ — bin/ has the GUI tools.
# Check both locations so a future Qt layout change fails loudly here, not in the build.
RUN { test -x /opt/Qt/${QT_VERSION}/gcc_64/libexec/moc || test -x /opt/Qt/${QT_VERSION}/gcc_64/bin/moc; } \
 && echo "host Qt for cross-compiling is executable: OK" \
 || { echo "FAIL: host Qt tools missing"; ls -la /opt/Qt/${QT_VERSION}/gcc_64/libexec/ /opt/Qt/${QT_VERSION}/gcc_64/bin/ 2>/dev/null | head -30; exit 1; }
ENV QT_HOST_PATH=/opt/Qt/${QT_VERSION}/gcc_64
