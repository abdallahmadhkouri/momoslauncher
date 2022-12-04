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
