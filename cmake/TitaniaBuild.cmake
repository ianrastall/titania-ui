# Shared build conventions for Titania applications.
# Include through FetchContent (see README.md); call titania_configure_project() first.

include_guard(GLOBAL)

set(TITANIA_UI_CMAKE_DIR "${CMAKE_CURRENT_LIST_DIR}" CACHE INTERNAL "")
set(TITANIA_UI_ROOT "${CMAKE_CURRENT_LIST_DIR}/.." CACHE INTERNAL "")

# C++23, the pinned compiler and Qt kit, and a single bin/ folder for every executable and DLL.
# A macro so the settings land in the caller's scope. Extra Qt components may follow.
macro(titania_configure_project)
    cmake_parse_arguments(_titania "" "" "QT_COMPONENTS" ${ARGN})

    set(CMAKE_CXX_STANDARD 23)
    set(CMAKE_CXX_STANDARD_REQUIRED ON)
    set(CMAKE_CXX_EXTENSIONS OFF)
    if(CMAKE_CXX_COMPILER_ID STREQUAL "MSVC" AND MSVC_VERSION GREATER_EQUAL 1952)
        # Older CMake releases still use the preview switch for MSVC's C++23 mode.
        set(CMAKE_CXX23_STANDARD_COMPILE_OPTION "/std:c++23")
    endif()

    option(TITANIA_REQUIRE_MSVC_1452 "Require the production MSVC 14.52 toolset" OFF)
    if(TITANIA_REQUIRE_MSVC_1452 AND NOT (CMAKE_CXX_COMPILER_ID STREQUAL "MSVC" AND MSVC_VERSION EQUAL 1952))
        message(FATAL_ERROR "This preset requires MSVC 14.52. Run D:\\titania\\toolchain\\Enter-Toolchain.ps1 before configuring.")
    endif()

    # Executables, DLLs and tests share one folder, so tests and the installer need no PATH juggling.
    if(NOT CMAKE_RUNTIME_OUTPUT_DIRECTORY)
        set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
    endif()

    option(TITANIA_BUILD_GUI "Build the Qt layers" ON)
    if(TITANIA_BUILD_GUI)
        find_package(Qt6 6.12 REQUIRED COMPONENTS Core Gui Widgets ${_titania_QT_COMPONENTS})
        if(Qt6_VERSION VERSION_GREATER_EQUAL 6.13)
            message(FATAL_ERROR "Titania requires a Qt 6.12.x kit. Found Qt ${Qt6_VERSION}.")
        endif()
    endif()
endmacro()

# Warnings for a target. WARNINGS_AS_ERRORS for core and ABI targets.
function(titania_set_warnings target)
    cmake_parse_arguments(arg "WARNINGS_AS_ERRORS" "" "" ${ARGN})
    if(CMAKE_CXX_COMPILER_ID STREQUAL "MSVC")
        target_compile_options(${target} PRIVATE /W4 /utf-8
            "$<$<COMPILE_LANGUAGE:CXX>:/permissive-;/Zc:__cplusplus>")
    else()
        target_compile_options(${target} PRIVATE -Wall -Wextra -Wpedantic)
    endif()
    if(arg_WARNINGS_AS_ERRORS)
        set_target_properties(${target} PROPERTIES COMPILE_WARNING_AS_ERROR ON)
    endif()
endfunction()

# The desktop executable: WIN32 subsystem, icon (also the default window icon), version resource,
# titania::ui and warnings.
#   titania_add_app(app OUTPUT_NAME Homebase DISPLAY_NAME "Homebase" ICON resources/app.ico SOURCES ...)
function(titania_add_app target)
    cmake_parse_arguments(arg "" "OUTPUT_NAME;DISPLAY_NAME;ICON" "SOURCES" ${ARGN})
    foreach(required OUTPUT_NAME DISPLAY_NAME ICON)
        if(NOT arg_${required})
            message(FATAL_ERROR "titania_add_app: ${required} is required.")
        endif()
    endforeach()

    qt_add_executable(${target} WIN32 ${arg_SOURCES})
    set_target_properties(${target} PROPERTIES OUTPUT_NAME "${arg_OUTPUT_NAME}" AUTOMOC ON)
    target_link_libraries(${target} PRIVATE titania::ui)
    titania_set_warnings(${target})

    if(WIN32)
        cmake_path(ABSOLUTE_PATH arg_ICON BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE OUTPUT_VARIABLE TITANIA_ICON)
        set(TITANIA_DISPLAY_NAME "${arg_DISPLAY_NAME}")
        set(TITANIA_FILE_NAME "${arg_OUTPUT_NAME}.exe")
        foreach(part MAJOR MINOR PATCH)
            if("${PROJECT_VERSION_${part}}" STREQUAL "")
                set(TITANIA_VERSION_${part} 0)
            else()
                set(TITANIA_VERSION_${part} "${PROJECT_VERSION_${part}}")
            endif()
        endforeach()
        set(TITANIA_VERSION "${TITANIA_VERSION_MAJOR}.${TITANIA_VERSION_MINOR}.${TITANIA_VERSION_PATCH}")
        set(rc "${CMAKE_CURRENT_BINARY_DIR}/${target}_version.rc")
        configure_file("${TITANIA_UI_CMAKE_DIR}/app.rc.in" "${rc}" @ONLY)
        target_sources(${target} PRIVATE "${rc}")
    endif()
endfunction()

# Offscreen Qt and the kit's DLLs for tests that construct Qt applications.
function(titania_qt_test_environment)
    foreach(test IN LISTS ARGN)
        set_property(TEST ${test} APPEND PROPERTY ENVIRONMENT
            "QT_QPA_PLATFORM=offscreen"
            "QT_PLUGIN_PATH=$<TARGET_FILE_DIR:Qt6::Core>/../plugins")
        if(WIN32)
            set_property(TEST ${test} PROPERTY ENVIRONMENT_MODIFICATION
                "PATH=path_list_prepend:$<TARGET_FILE_DIR:Qt6::Core>")
        endif()
    endforeach()
endfunction()

# app.smoke: start the app offscreen with --smoke-test; it must build its windows and exit 0.
function(titania_add_smoke_test target)
    add_test(NAME app.smoke COMMAND ${target} --smoke-test)
    set_tests_properties(app.smoke PROPERTIES TIMEOUT 30)
    titania_qt_test_environment(app.smoke)
endfunction()

# style.check: design-specs/style.md section 10 over the given source folders.
function(titania_add_style_check)
    find_program(TITANIA_POWERSHELL NAMES pwsh powershell REQUIRED)
    set(paths)
    foreach(path IN LISTS ARGN)
        cmake_path(ABSOLUTE_PATH path BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE)
        list(APPEND paths "${path}")
    endforeach()
    add_test(NAME style.check
        COMMAND "${TITANIA_POWERSHELL}" -NoProfile -ExecutionPolicy Bypass
            -File "${TITANIA_UI_ROOT}/tools/Test-TitaniaStyle.ps1" ${paths})
endfunction()
