titania_add_app(app
    OUTPUT_NAME __APP_EXE__
    DISPLAY_NAME "__APP_NAME__"
    ICON resources/app.ico
    SOURCES main.cpp main_window.cpp main_window.hpp
)
target_link_libraries(app PRIVATE viewmodels)
