cmake_minimum_required(VERSION 3.16)

project(momosLauncher VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(targetName MomosLauncher)

find_package(Qt6 6.4 COMPONENTS Quick REQUIRED)

if(ANDROID)    
    include(cmake/android.cmake)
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
