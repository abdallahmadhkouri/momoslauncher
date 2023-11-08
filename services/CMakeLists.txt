set_source_files_properties(Http.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)
qt6_add_library(momosServiceModule STATIC)
qt6_add_qml_module(momosServiceModule
    URI services
    # ENABLE_TYPE_COMPILER
    VERSION 1.0
    QML_FILES
        Http.qml
)
