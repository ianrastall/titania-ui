cmake_minimum_required(VERSION 3.28)
project(TitaniaUi VERSION 0.3.0 LANGUAGES CXX)

include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/TitaniaBuild.cmake")

if(PROJECT_IS_TOP_LEVEL)
    titania_configure_project()
    include(CTest)
endif()

option(TITANIA_UI_DOCKING "Build titania::ui_docking with Qt Advanced Docking System" ${PROJECT_IS_TOP_LEVEL})

add_library(titania_ui STATIC
    src/application.cpp
    src/theme.cpp
    src/accent_setting.cpp
    src/icons.cpp
    src/settings_window.cpp
    include/titania/application.hpp
    include/titania/theme.hpp
    include/titania/accent_setting.hpp
    include/titania/icons.hpp
    include/titania/settings_window.hpp
)
add_library(titania::ui ALIAS titania_ui)
target_include_directories(titania_ui PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_compile_features(titania_ui PUBLIC cxx_std_23)
target_link_libraries(titania_ui PUBLIC Qt6::Widgets)
if(WIN32)
    target_link_libraries(titania_ui PRIVATE shell32 advapi32)
endif()
set_target_properties(titania_ui PROPERTIES AUTOMOC ON)
titania_set_warnings(titania_ui WARNINGS_AS_ERRORS)

if(TITANIA_UI_DOCKING)
    include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/TitaniaDocking.cmake")
endif()

if(PROJECT_IS_TOP_LEVEL AND BUILD_TESTING)
    find_package(Catch2 3 CONFIG REQUIRED)
    add_subdirectory(tests)
endif()
