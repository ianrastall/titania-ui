#include <__APP_NS__/version.hpp>

#include "version_config.hpp"

std::string_view __APP_NS__::version() noexcept
{
    return __APP_MACRO___PROJECT_VERSION;
}
