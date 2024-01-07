qt_add_library(launcherModule STATIC)
set_target_properties(launcherModule PROPERTIES AUTOMOC ON)
target_link_libraries(launcherModule PRIVATE Qt6::Quick)

qt6_add_qml_module(launcherModule
    URI "launcher"
    VERSION 1.0
    QML_FILES
        Launcher.qml
        LauncherAppMenu.qml
        LauncherDataModel.qml
        AddingListDrawer.qml
        FavlistDelegate.qml
        FavgridDelegate.qml
        LauncherHighLighter.qml
    RESOURCES
        images/star-remove-outline-custom.png
        images/swap-horizontal-custom.png
)
