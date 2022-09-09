add_subdirectory(${CMAKE_CURRENT_SOURCE_DIR}/qml/momos)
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

