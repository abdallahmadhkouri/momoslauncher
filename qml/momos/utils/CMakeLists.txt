set_source_files_properties(CityInfo.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)
set_source_files_properties(Util.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)

qt6_add_library(momosUtils STATIC)
qt6_add_qml_module(momosUtils
    URI qml.momos.utils
    VERSION 1.0
    QML_FILES
        CityInfo.qml
        Util.qml
)
