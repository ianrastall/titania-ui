#include <__APP_NS__/version.hpp>

#include <cstdio>
#include <print>
#include <string_view>

int main(int argc, char* argv[])
{
    const std::string_view command = argc > 1 ? argv[1] : "";
    if (command == "--version") {
        std::println("__APP_SLUG__-cli {}", __APP_NS__::version());
        return 0;
    }
    std::println(stderr, "Usage: __APP_SLUG__-cli --version");
    return command.empty() || command == "--help" ? 0 : 2;
}
