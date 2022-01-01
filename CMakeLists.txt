cmake_minimum_required(VERSION 3.16)

project(momosLauncher VERSION 0.1 LANGUAGES CXX)

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.2 COMPONENTS Quick REQUIRED)

qt_add_executable(appmomosLauncher
    main.cpp
)

qt_add_qml_module(appmomosLauncher
    URI momosLauncher
    VERSION 1.0
    QML_FILES main.qml 
    digitalClock/digitalClock.qml
    prayerTimes/prayerTimes.qml
    prayerTimes/restService.js
    simpleWeather/simpleWeather.qml
    simpleWeather/restService.js
)

target_compile_definitions(appmomosLauncher
    PRIVATE $<$<OR:$<CONFIG:Debug>,$<CONFIG:RelWithDebInfo>>:QT_QML_DEBUG>)
target_link_libraries(appmomosLauncher
    PRIVATE Qt6::Quick)
