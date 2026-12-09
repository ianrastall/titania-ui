add_executable(titania_ui_tests ui_test.cpp)
target_link_libraries(titania_ui_tests PRIVATE titania::ui titania::settings Catch2::Catch2)
titania_set_warnings(titania_ui_tests)
add_test(NAME ui.theme_and_widgets COMMAND titania_ui_tests)
titania_qt_test_environment(ui.theme_and_widgets)

if(TITANIA_UI_DOCKING)
    add_executable(titania_ui_docking_tests docking_test.cpp)
    target_link_libraries(titania_ui_docking_tests PRIVATE titania::ui_docking)
    titania_set_warnings(titania_ui_docking_tests)
    add_test(NAME ui.docking COMMAND titania_ui_docking_tests)
    titania_qt_test_environment(ui.docking)
endif()

# The style check must pass clean sources and reject every rule in the violating fixture.
find_program(TITANIA_POWERSHELL NAMES pwsh powershell REQUIRED)
set(style_script "${PROJECT_SOURCE_DIR}/tools/Test-TitaniaStyle.ps1")
add_test(NAME style.accepts_clean_sources
    COMMAND "${TITANIA_POWERSHELL}" -NoProfile -ExecutionPolicy Bypass -File "${style_script}"
        "${CMAKE_CURRENT_SOURCE_DIR}/style/clean")
add_test(NAME style.rejects_violations
    COMMAND "${TITANIA_POWERSHELL}" -NoProfile -ExecutionPolicy Bypass -File "${style_script}"
        "${CMAKE_CURRENT_SOURCE_DIR}/style/violations")
set_tests_properties(style.rejects_violations PROPERTIES
    PASS_REGULAR_EXPRESSION "TIT001.*TIT002.*TIT003.*TIT004.*TIT005.*12 style findings")
