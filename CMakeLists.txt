cmake_minimum_required(VERSION 3.16)

project(momosLauncher VERSION 0.1 LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.3 COMPONENTS Quick REQUIRED)

if(ANDROID)
    #SAA : from example qws21 presentation
    qt_add_executable(appmomosLauncher
        main.cpp
        platform.h
        platform.cpp
        iconprovider.h
        iconprovider.cpp
    )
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
else()
    qt_add_executable(appmomosLauncher
        main.cpp
    )
endif()

qt_add_qml_module(appmomosLauncher
    URI momosLauncher
    VERSION 1.0
    QML_FILES
        main.qml
#    RESOURCES
#        images/background.jpg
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

