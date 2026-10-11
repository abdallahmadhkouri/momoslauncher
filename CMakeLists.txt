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
    function(generate_version_code outVar)
        # Get the number of git commits
        execute_process(
            COMMAND git rev-list HEAD --count
            WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
            OUTPUT_VARIABLE commit_count
            OUTPUT_STRIP_TRAILING_WHITESPACE
        )
    # Convert the commit count to an integer and add 1
    math(EXPR version_code "${commit_count}+1")
    # Set the output variable
    set(${outVar} ${version_code} PARENT_SCOPE)
    endfunction()

    generate_version_code(VERSION_CODE)

    function(generate_version_name outVar)
        # Get the current git commit hash
        execute_process(
            COMMAND git rev-parse --short HEAD
            WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
            OUTPUT_VARIABLE commit_hash
            OUTPUT_STRIP_TRAILING_WHITESPACE
        )
        # Get the current timestamp
        string(TIMESTAMP current_timestamp "%Y%m%d-%H%M%S" UTC)
        # Combine the version name
        set(version_name "0.0.${VERSION_CODE}-dev-${commit_hash}-${current_timestamp}")
        set(${outVar} ${version_name} PARENT_SCOPE)
    endfunction()

    generate_version_name(VERSION_NAME)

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
    pages/SettingsMenu.qml
    pages/HeaderController.qml
    pages/UITour.qml
    pages/AccessibilityPopup.qml
    controls/FocusZone.qml
    controls/TeleCommande.qml
    controls/MomosButton.qml
    controls/HighLighter.qml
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
