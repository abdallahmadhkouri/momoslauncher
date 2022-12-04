set_source_files_properties(controls/TeleCommande.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)
qt6_add_library(momos STATIC)
qt6_add_qml_module(momos
    URI momos
    VERSION 1.0
    QML_FILES
        pages/Home.qml
        pages/BackgroundManager.qml
        controls/MWindow.qml
        controls/FocusZone.qml
        controls/TeleCommande.qml
)
add_subdirectory(services)
add_subdirectory(utils)

target_link_libraries(momos PRIVATE
    momosServiceplugin
    momosUtilsplugin)
