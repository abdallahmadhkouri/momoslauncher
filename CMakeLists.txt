cmake_minimum_required(VERSION 3.16)

project(momosLauncher VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(targetName MomosLauncher)

find_package(Qt6 6.3 COMPONENTS Quick REQUIRED)

if(ANDROID)
    qt_add_executable(${targetName}
        ${CMAKE_CURRENT_SOURCE_DIR}/main.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform.h
        ${CMAKE_CURRENT_SOURCE_DIR}/src/platform.cpp
        ${CMAKE_CURRENT_SOURCE_DIR}/src/iconprovider.h
        ${CMAKE_CURRENT_SOURCE_DIR}/src/iconprovider.cpp
    )
    include(cmake/android.cmake)
else()
    qt_add_executable(${targetName}
        ${CMAKE_CURRENT_SOURCE_DIR}/main.cpp
    )
endif()

include(cmake/module.cmake)
include(cmake/widget.cmake)

target_link_libraries(${targetName} PRIVATE Qt6::Quick)




