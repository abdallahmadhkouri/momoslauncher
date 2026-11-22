# QML unit-test harness — built from the app's CMake tree with
#     cmake -S . -B build-mac -DMOMOS_BUILD_TEST_HARNESS=ON
# and built with
#     cmake --build build-mac --target tst_appunits
#
# Why in-tree: the app's QML modules are STATIC (qt_add_library(... STATIC)). A separate
# binary cannot import them through QML_IMPORT_PATH — the qmldir points at a plugin that
# only exists inside the app's own link. Here we link the module plugin targets directly
# and let qt_import_qml_plugins() register them, exactly like the app executable does.

find_package(Qt6 REQUIRED COMPONENTS QuickTest Quick Qml)

add_executable(tst_appunits main.cpp)
set_target_properties(tst_appunits PROPERTIES AUTOMOC ON)

target_link_libraries(tst_appunits PRIVATE
    launcherModuleplugin
    islamicCountdownModuleplugin
    Qt6::QuickTest
    Qt6::Quick
    Qt6::Qml
)

qt_import_qml_plugins(tst_appunits)
