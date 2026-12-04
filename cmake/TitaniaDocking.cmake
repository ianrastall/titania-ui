# titania::ui_docking: Qt Advanced Docking System 4.5.0 (LGPL-2.1, shared) with the Titania dock style.

include(FetchContent)
set(ADS_VERSION 4.5.0)
set(BUILD_STATIC OFF)
set(BUILD_EXAMPLES OFF)
set(QT_VERSION_MAJOR 6)
set(QT_DIR "${Qt6_DIR}")
FetchContent_Declare(qtads
    GIT_REPOSITORY https://github.com/githubuser0xFFFF/Qt-Advanced-Docking-System.git
    GIT_TAG 87cffe5d40307c61141c88b88c10c5e7d181d880
    PATCH_COMMAND "${CMAKE_COMMAND}" "-DADS_SOURCE_DIR=<SOURCE_DIR>"
        -P "${CMAKE_CURRENT_LIST_DIR}/FixAdsVersioning.cmake"
    EXCLUDE_FROM_ALL
    SYSTEM
)
# ADS skips its module-path setup when the source version is supplied explicitly.
set(qtads_source "${FETCHCONTENT_BASE_DIR}/qtads-src")
if(FETCHCONTENT_SOURCE_DIR_QTADS)
    set(qtads_source "${FETCHCONTENT_SOURCE_DIR_QTADS}")
endif()
list(PREPEND CMAKE_MODULE_PATH "${qtads_source}/cmake/modules")
FetchContent_MakeAvailable(qtads)
# ADS writes its DLL to its own x64/bin; keep it beside the app like every other runtime file.
set_target_properties(qtadvanceddocking-qt6 PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${CMAKE_RUNTIME_OUTPUT_DIRECTORY}")

add_library(titania_ui_docking STATIC
    "${CMAKE_CURRENT_LIST_DIR}/../src/docking.cpp"
    "${CMAKE_CURRENT_LIST_DIR}/../include/titania/docking.hpp"
)
add_library(titania::ui_docking ALIAS titania_ui_docking)
target_link_libraries(titania_ui_docking PUBLIC titania::ui ads::qtadvanceddocking-qt6)
target_include_directories(titania_ui_docking SYSTEM PUBLIC "${qtads_SOURCE_DIR}/src")
titania_set_warnings(titania_ui_docking WARNINGS_AS_ERRORS)
