cmake_minimum_required(VERSION 3.19)

project(momosLauncher VERSION 0.1 LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(targetName MomosLauncher)

find_package(Qt6 6.4 COMPONENTS Quick REQUIRED)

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
message(STATUS "Version code: ${VERSION_CODE}")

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
message(STATUS "Version name: ${VERSION_NAME}")


qt_add_executable(${targetName}
    ${CMAKE_CURRENT_SOURCE_DIR}/main.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/src/platform.h
    ${CMAKE_CURRENT_SOURCE_DIR}/src/platform.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/src/iconprovider.h
    ${CMAKE_CURRENT_SOURCE_DIR}/src/iconprovider.cpp
)
set(android_package_dir ${CMAKE_CURRENT_SOURCE_DIR}/android)
set_property(TARGET ${targetName} PROPERTY QT_ANDROID_PACKAGE_SOURCE_DIR "${android_package_dir}")
set_property(TARGET ${targetName} PROPERTY QT_ANDROID_TARGET_SDK_VERSION 29)
set_property(TARGET ${targetName} PROPERTY QT_ANDROID_MIN_SDK_VERSION 28)
set_property(TARGET ${targetName} PROPERTY QT_ANDROID_VERSION_CODE ${VERSION_CODE})
set_property(TARGET ${targetName} PROPERTY QT_ANDROID_VERSION_NAME ${VERSION_NAME})


add_custom_target(android
    SOURCES
    ${android_package_dir}/AndroidManifest.xml
    ${android_package_dir}/src/com/momosLab/momosLauncher/Launcher.java
    ${android_package_dir}/src/com/momosLab/momosLauncher/Autostart.java
    ${android_package_dir}/src/com/momosLab/momosLauncher/PackagesChangedReceiver.java
    ${android_package_dir}/src/com/momosLab/keyScan/KeyAccessibilityService.java
    ${android_package_dir}/build.gradle
    ${android_package_dir}/gradle.properties
)

if(CMAKE_SYSTEM_PROCESSOR MATCHES "^armv7")
    message("------armv7------")
    set(QT_ANDROID_EXTRA_LIBS
        #    ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/arm/libcrypto_1_1.so
        #    ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/arm/libssl_1_1.so
        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm/libcrypto_3.so
        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm/libssl_3.so
        CACHE INTERNAL "")
    set_property(TARGET ${targetName} PROPERTY QT_ANDROID_EXTRA_LIBS
        #    ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/arm/libcrypto_1_1.so
        #    ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/arm/libssl_1_1.so)
        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm/libcrypto_3.so
        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm/libssl_3.so)

elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "^aarch64")
    message("------arm64------")
    set(QT_ANDROID_EXTRA_LIBS
        #        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/arm64/libcrypto_1_1.so
        #        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/arm64/libssl_1_1.so
        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm64/libcrypto_3.so
        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm64/libssl_3.so
        CACHE INTERNAL "")
    set_property(TARGET ${targetName} PROPERTY QT_ANDROID_EXTRA_LIBS
        #        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/arm64/libcrypto_1_1.so
        #        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/arm64/libssl_1_1.so)
        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm64/libcrypto_3.so
        ${CMAKE_CURRENT_SOURCE_DIR}/android/ssl/3.1/arm64/libssl_3.so)

endif()

else()

    qt_add_executable(${targetName}
        ${CMAKE_CURRENT_SOURCE_DIR}/main.cpp
    )
endif()

set_source_files_properties(controls/TeleCommande.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)

set_source_files_properties(mdi/Mdi.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)

qt_add_qml_module(${targetName}
    URI launcher
    VERSION 1.0
    RESOURCE_PREFIX /momoslab/imports
    QML_FILES
    main.qml
    DataModel.qml
    pages/Home.qml
    pages/WidgetManager.qml
    pages/BackgroundManager.qml
    pages/BackgroundSurface.qml
    pages/SettingsMenu.qml
    pages/HeaderController.qml
    controls/MWindow.qml
    controls/FocusZone.qml
    controls/TeleCommande.qml
    mdi/Mdi.qml
    mdi/materialdesignicons-webfont.ttf
)

add_subdirectory(services)

add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/digitalClock)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/simpleWeather)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/prayerTimes)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/launcher)

target_link_libraries(${targetName} PRIVATE
    launcherModuleplugin
    digitalClockModuleplugin
    simpleWeatherModuleplugin
    prayerTimesModuleplugin
    momosServiceModuleplugin
)

target_link_libraries(${targetName} PRIVATE Qt6::Quick)

if(QT_VERSION_MAJOR GREATER_EQUAL 6)
    qt_import_qml_plugins(${PROJECT_NAME})
    qt_finalize_target(${PROJECT_NAME})
endif()
