cmake_minimum_required(VERSION 3.24)

project(momosLauncher VERSION 0.1 LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(targetName MomosLauncher)

find_package(Qt6 6.8 COMPONENTS Quick REQUIRED)

if(APPLE)
find_package(Qt6 6.8 COMPONENTS Widgets REQUIRED)
endif()

qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(${targetName}
    ${CMAKE_CURRENT_SOURCE_DIR}/main.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/src/platform.h
    ${CMAKE_CURRENT_SOURCE_DIR}/src/platform.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/src/iconprovider.h
    ${CMAKE_CURRENT_SOURCE_DIR}/src/iconprovider.cpp
)

if(ANDROID)
    # ---------------------------------------------------------------------
    # Version identity — two independent identities, on purpose.
    #
    #   RELEASE  a tag vX.Y.Z sits exactly on HEAD.
    #            versionName = X.Y.Z
    #            versionCode = X*10000 + Y*100 + Z
    #            This is the ONLY kind of build Google Play ever sees. The
    #            code comes from the tag, never from git history, so a rebase
    #            or a squash merge can never make it go backwards (Play
    #            refuses a code it has already seen, permanently).
    #
    #   DEV      everything else (branches, the box, the emulator).
    #            versionName = X.Y.(Z+1)-dev.N+g<hash>.<date>
    #            versionCode = 100000 + total commits
    #            Never uploaded, so it only has to read well: which release
    #            it sits after, how many commits since, which commit, which day.
    #
    # A tag that does not parse as vX.Y.Z fails the configure in two seconds
    # instead of producing an un-uploadable bundle.
    # ---------------------------------------------------------------------
    function(git_out outVar)
        execute_process(
            COMMAND git ${ARGN}
            WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
            OUTPUT_VARIABLE _out
            ERROR_QUIET
            OUTPUT_STRIP_TRAILING_WHITESPACE
            RESULT_VARIABLE _rc
        )
        if(NOT _rc EQUAL 0)
            set(_out "")
        endif()
        set(${outVar} "${_out}" PARENT_SCOPE)
    endfunction()

    git_out(GIT_HASH rev-parse --short HEAD)
    git_out(TOTAL_COMMITS rev-list HEAD --count)
    git_out(RELEASE_TAG describe --tags --exact-match --match "v[0-9]*")
    string(TIMESTAMP BUILD_STAMP "%Y%m%d" UTC)

    set(IS_RELEASE FALSE)
    if(RELEASE_TAG MATCHES "^v([0-9]+)\\.([0-9]+)\\.([0-9]+)$")
        set(IS_RELEASE TRUE)
        math(EXPR VERSION_CODE "${CMAKE_MATCH_1}*10000 + ${CMAKE_MATCH_2}*100 + ${CMAKE_MATCH_3}")
        set(VERSION_NAME "${CMAKE_MATCH_1}.${CMAKE_MATCH_2}.${CMAKE_MATCH_3}")
    else()
        git_out(LAST_TAG describe --tags --abbrev=0 --match "v[0-9]*")
        if(LAST_TAG MATCHES "^v([0-9]+)\\.([0-9]+)\\.([0-9]+)$")
            math(EXPR NEXT_PATCH "${CMAKE_MATCH_3}+1")
            set(_base "${CMAKE_MATCH_1}.${CMAKE_MATCH_2}.${NEXT_PATCH}")
            git_out(SINCE_TAG rev-list --count "${LAST_TAG}..HEAD")
        else()
            set(_base "0.0.1")
            set(SINCE_TAG "")
        endif()
        if("${SINCE_TAG}" STREQUAL "")
            set(SINCE_TAG "${TOTAL_COMMITS}")
        endif()
        if("${TOTAL_COMMITS}" STREQUAL "")
            set(TOTAL_COMMITS 0)
        endif()
        math(EXPR VERSION_CODE "100000 + ${TOTAL_COMMITS}")
        set(VERSION_NAME "${_base}-dev.${SINCE_TAG}+g${GIT_HASH}.${BUILD_STAMP}")
    endif()

    if(DEFINED ENV{CI_COMMIT_TAG} AND NOT "$ENV{CI_COMMIT_TAG}" STREQUAL "" AND NOT IS_RELEASE)
        message(FATAL_ERROR
            "CI_COMMIT_TAG='$ENV{CI_COMMIT_TAG}' is not a release tag. "
            "A Play release needs a tag of the form vX.Y.Z (for example v0.1.0).")
    endif()

    message(STATUS "Version ${VERSION_NAME} (code ${VERSION_CODE})${IS_RELEASE}")

    set(android_package_dir ${CMAKE_CURRENT_SOURCE_DIR}/android)
    set_property(TARGET ${targetName} PROPERTY QT_ANDROID_PACKAGE_SOURCE_DIR "${android_package_dir}")
    # Google Play: since 31 August 2026 an Android TV app must target API 34 or higher to be
    # submitted (the TV/XR exception to the general API 36 rule), and existing apps must be at
    # 34+ to stay visible to new users. At 29 this app cannot be uploaded at all.
    # 34 is also inside what Qt 6.8 supports. Verify the behaviour change on an API 34
    # emulator, not only on the Android 9 box: the box cannot exercise API-34-only rules.
    set_property(TARGET ${targetName} PROPERTY QT_ANDROID_TARGET_SDK_VERSION 34)
    set_property(TARGET ${targetName} PROPERTY QT_ANDROID_MIN_SDK_VERSION 28)
    set_property(TARGET ${targetName} PROPERTY QT_ANDROID_VERSION_CODE ${VERSION_CODE})
    set_property(TARGET ${targetName} PROPERTY QT_ANDROID_VERSION_NAME ${VERSION_NAME})
    # set_property(TARGET ${targetName} PROPERTY QT_ANDROID_ABIS "armeabi-v7a;arm64-v8a")


    add_custom_target(android
        SOURCES
        ${android_package_dir}/AndroidManifest.xml
        ${android_package_dir}/src/com/momosLab/momosLauncher/Launcher.java
        ${android_package_dir}/src/com/momosLab/momosLauncher/Autostart.java
        ${android_package_dir}/src/com/momosLab/momosLauncher/PackagesChangedReceiver.java
        ${android_package_dir}/src/com/momosLab/keyScan/KeyAccessibilityService.java
        ${android_package_dir}/build.gradle
        ${android_package_dir}/gradle.properties
        ${android_package_dir}/proguard-rules.pro
    )

    if(CMAKE_SYSTEM_PROCESSOR MATCHES "^armv7")
        message(STATUS "armv7_${VERSION_NAME}")

        set(QT_ANDROID_EXTRA_LIBS
            # ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm/libcrypto_3.so
            # ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm/libssl_3.so
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/arm/libcrypto_3.so
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/arm/libssl_3.so

            CACHE INTERNAL "")
        set_property(TARGET ${targetName} PROPERTY QT_ANDROID_EXTRA_LIBS
            # ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm/libcrypto_3.so
            # ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm/libssl_3.so)
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/arm/libcrypto_3.so
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/arm/libssl_3.so)


    elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^x86_64"
            AND EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/x86_64/libssl_3.so)
        # The TV emulator (momos_tv, android-36 google-tv x86_64) is an x86_64 target, and it
        # was the only one with no OpenSSL: the plugin shipped, the libraries did not, so Qt
        # reported "No TLS backend is available" and every network-backed screen died --
        # background image (black home), weather, prayer times and the country list -- while
        # the armv7 build on the Mi Box worked. Measured 2026-11-21.
        message(STATUS "x86_64_${VERSION_NAME}")
        set(QT_ANDROID_EXTRA_LIBS
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/x86_64/libcrypto_3.so
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/x86_64/libssl_3.so
            CACHE INTERNAL "")
        set_property(TARGET ${targetName} PROPERTY QT_ANDROID_EXTRA_LIBS
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/x86_64/libcrypto_3.so
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/x86_64/libssl_3.so)
    elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^aarch64")
        message(STATUS "arm64_${VERSION_NAME}")

        set(QT_ANDROID_EXTRA_LIBS
            # ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm64/libcrypto_3.so
            # ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm64/libssl_3.so
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/arm64/libcrypto_3.so
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/arm64/libssl_3.so
            CACHE INTERNAL "")
        set_property(TARGET ${targetName} PROPERTY QT_ANDROID_EXTRA_LIBS
            # ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm64/libcrypto_3.so
            # ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm64/libssl_3.so)
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/arm64/libcrypto_3.so
            ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3/arm64/libssl_3.so)
    endif()
endif()

set_source_files_properties(controls/TeleCommande.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)

qt_add_qml_module(${targetName}
    URI momoslaunchermain
    VERSION 1.0
    # ENABLE_TYPE_COMPILER
    QML_FILES
    Main.qml
    DataModel.qml
    pages/WidgetManager.qml
    pages/BackgroundManager.qml
    pages/BackgroundSurface.qml
    pages/LivingScene.qml
    pages/SettingsMenu.qml
    pages/HeaderController.qml
    pages/UITour.qml
    pages/AccessibilityPopup.qml
    controls/FocusZone.qml
    controls/TeleCommande.qml
    controls/MomosButton.qml
    controls/HighLighter.qml
    controls/TvKeyboard.qml
    RESOURCES
    images/cog-custom.png
    images/home-alert-custom.png
    images/widgets-custom.png
    images/image-custom.png
)

# set_target_properties(${targetName} PROPERTIES
#     QT_QMLCACHEGEN_ARGUMENTS "--verbose"
# )

add_subdirectory(services)
add_subdirectory(launcher)

add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/digitalClock)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/simpleWeather)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/qmlPrayerTimes)

# --- Islamic prayer widgets ------------------------------------------------------
# The tiles arrive through the existing `widgets` submodule (company31/widgets); the
# library behind them is a generic dependency with no UI, pointed at by ISLAMIC_TIMES_DIR.
set(ISLAMIC_TIMES_DIR "" CACHE PATH "checkout of islamic-times (generic prayer library)")
if(ISLAMIC_TIMES_DIR AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/widgets/islamicCommon/CMakeLists.txt")
    add_subdirectory(${ISLAMIC_TIMES_DIR} islamic-times-build)
    add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/islamicCommon islamic-common-build)
    add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/prayerBoard prayer-board-build)
    add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/nextPrayer next-prayer-build)
    add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/nextPrayerEvent next-prayer-event-build)
    add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/ramadan ramadan-build)
    add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/hijriEvent hijri-event-build)
    add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/jumua jumua-build)

    target_compile_definitions(${targetName} PRIVATE ISLAMIC_TIMES_AVAILABLE)
    target_sources(${targetName} PRIVATE
        services/IslamicTimesBridge.cpp
        services/IslamicTimesBridge.h
    )
    target_link_libraries(${targetName} PRIVATE
        islamic-times-net
        islamicCommonModuleplugin
        prayerBoardModuleplugin
        nextPrayerModuleplugin
        nextPrayerEventModuleplugin
        ramadanModuleplugin
        hijriEventModuleplugin
        jumuaModuleplugin
    )
endif()

set_target_properties(${targetName} PROPERTIES
    MACOSX_BUNDLE_GUI_IDENTIFIER my.example.com
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(${targetName} PRIVATE
    Qt6::Quick
    digitalClockModuleplugin
    simpleWeatherModuleplugin
    momosServiceModuleplugin
    prayerTimesModuleplugin
    launcherModuleplugin
)

if(APPLE)
    target_link_libraries(${targetName}
        PRIVATE Qt6::Widgets
    )
endif()

if(QT_VERSION_MAJOR GREATER_EQUAL 6)
    qt_import_qml_plugins(${PROJECT_NAME})
    qt_finalize_target(${PROJECT_NAME})
endif()

# --- QML unit-test harness (opt-in) ---------------------------------------------------------
# tests/qml/harness links the app's static QML modules so `import launcher` etc. resolve
# inside the test binary (a standalone binary cannot — the qmldir plugin only exists in
# this tree's link). Off by default; enabled by tests/run-unit-app.sh and the CI job.
option(MOMOS_BUILD_TEST_HARNESS "Build the QML unit-test harness (tests/qml/harness)" OFF)
if(MOMOS_BUILD_TEST_HARNESS)
    add_subdirectory(tests/qml/harness)
endif()
