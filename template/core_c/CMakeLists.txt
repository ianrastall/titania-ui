add_library(core_c SHARED src/__APP_NS___c.cpp include/__APP_NS___c.h)
set_target_properties(core_c PROPERTIES
    OUTPUT_NAME __APP_NS___c
    CXX_VISIBILITY_PRESET hidden
    VISIBILITY_INLINES_HIDDEN ON
)
target_include_directories(core_c PUBLIC include)
target_compile_definitions(core_c PRIVATE __APP_MACRO___C_BUILD)
target_link_libraries(core_c PRIVATE core)
titania_set_warnings(core_c WARNINGS_AS_ERRORS)
