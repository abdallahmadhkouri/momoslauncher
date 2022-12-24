cmake_minimum_required(VERSION 3.16)

project(momosLauncher VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(targetName MomosLauncher)

find_package(Qt6 6.6 COMPONENTS Quick REQUIRED)

if(ANDROID)
    #    include(cmake/android.cmake)
    qt_add_executable(${targetName}
        ${CMAKE_CURRENT_SOURCE_DIR}/main.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform.h
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/src/iconprovider.h
        ${CMAKE_CURRENT_SOURCE_DIR}/src/iconprovider.cpp
    )
set(android_package_dir ${CMAKE_CURRENT_SOURCE_DIR}/android)
set_property(TARGET ${targetName} PROPERTY QT_ANDROID_PACKAGE_SOURCE_DIR "${android_package_dir}")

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

set(QT_ANDROID_EXTRA_LIBS
    ${CMAKE_CURRENT_SOURCE_DIR}/android/libcrypto_1_1.so
    ${CMAKE_CURRENT_SOURCE_DIR}/android/libssl_1_1.so
    CACHE INTERNAL "")
set_property(TARGET ${targetName} PROPERTY QT_ANDROID_EXTRA_LIBS
    ${CMAKE_CURRENT_SOURCE_DIR}/android/libcrypto_1_1.so
    ${CMAKE_CURRENT_SOURCE_DIR}/android/libssl_1_1.so)
else()
    qt_add_executable(${targetName}
        ${CMAKE_CURRENT_SOURCE_DIR}/main.cpp
    )
endif()


qt_add_qml_module(${targetName}
    URI "Main"
    VERSION 1.0
    QML_FILES main.qml
)


add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/momos)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/digitalClock)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/simpleWeather)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/prayerTimes)
add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/widgets/launcher)

target_link_libraries(${targetName} PRIVATE
    launcherModuleplugin
    digitalClockModuleplugin
    simpleWeatherModuleplugin
    prayerTimesModuleplugin
    momosplugin
)


target_link_libraries(${targetName} PRIVATE Qt6::Quick)
