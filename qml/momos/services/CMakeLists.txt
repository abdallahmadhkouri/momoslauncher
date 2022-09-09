set_source_files_properties(Http.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)
qt6_add_library(momosService STATIC)
qt6_add_qml_module(momosService
    URI qml.momos.services
    VERSION 1.0
    QML_FILES
        Http.qml
)
