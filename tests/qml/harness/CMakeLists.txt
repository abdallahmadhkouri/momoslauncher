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
    Qt6::QuickTest
    Qt6::Quick
    Qt6::Qml
)

qt_import_qml_plugins(tst_appunits)

# Fixtures for the parser tests. They are cut from real pages (2026-11-22) and live in
# the resource system rather than on disk: a test binary launched with `-input` can read
# a qrc:/ path anywhere, while a file:// XHR relative to the test file depends on how the
# runner was started (measured: it returns an empty body from the CI harness).
qt_add_resources(tst_appunits "testfixtures"
    PREFIX "/"
    BASE "${CMAKE_SOURCE_DIR}/tests/qml"
    FILES
        "${CMAKE_SOURCE_DIR}/tests/qml/fixtures/yt_live_search.html"
        "${CMAKE_SOURCE_DIR}/tests/qml/fixtures/yt_channel_search.html"
        "${CMAKE_SOURCE_DIR}/tests/qml/fixtures/yt_channel_live_page.html"
)
