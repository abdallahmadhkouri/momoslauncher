cmake_minimum_required(VERSION 3.16)

project(momosLauncher VERSION 0.1 LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.2 COMPONENTS Quick REQUIRED)

qt_add_executable(appmomosLauncher
    main.cpp
#    platform.h
#    platform.cpp
#    iconprovider.h
#    iconprovider.cpp
)

if(ANDROID)
#SAA : from example qws21 presentation
set(android_package_dir ${CMAKE_CURRENT_SOURCE_DIR}/android)
set_property(TARGET appmomosLauncher APPEND PROPERTY QT_ANDROID_PACKAGE_SOURCE_DIR
             "${android_package_dir}")
add_custom_target(android
    SOURCES
    ${android_package_dir}/AndroidManifest.xml
    ${android_package_dir}/src/com/momosLab/momosLauncher/Launcher.java
    ${android_package_dir}/src/com/momoslab/momoslauncher/PackagesChangedReceiver.java
    ${android_package_dir}/build.gradle
    ${android_package_dir}/gradle.properties
    )
endif()

qt_add_qml_module(appmomosLauncher
    URI momosLauncher
    VERSION 1.0
    QML_FILES main.qml 
#    digitalClock/digitalClock.qml
#    prayerTimes/prayerTimes.qml
#    prayerTimes/restService.js
#    simpleWeather/simpleWeather.qml
#    simpleWeather/restService.js
#    weekWeather/weekWeather.qml
#    weekWeather/restService.js
#    launcher/launcher.qml
    images/background.jpg
#    images/moon.png
#    images/star.png
#    images/sun.png
#    images/plus.png
)

target_compile_definitions(appmomosLauncher
    PRIVATE $<$<OR:$<CONFIG:Debug>,$<CONFIG:RelWithDebInfo>>:QT_QML_DEBUG>)
target_link_libraries(appmomosLauncher
    PRIVATE Qt6::Quick)
target_link_libraries(appmomosLauncher
    PRIVATE digitalClockModule)
target_link_libraries(appmomosLauncher
    PRIVATE simpleWeatherModule)
target_link_libraries(appmomosLauncher
    PRIVATE prayerTimesModule)
target_link_libraries(appmomosLauncher
    PRIVATE launcherModule)

add_subdirectory(widgets/digitalClock)
add_subdirectory(widgets/simpleWeather)
add_subdirectory(widgets/prayerTimes)
add_subdirectory(widgets/launcher)

