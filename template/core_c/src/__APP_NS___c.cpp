#include <__APP_NS___c.h>

#include <__APP_NS__/version.hpp>

#include <cstring>

namespace {

constexpr uint32_t abiVersion = 1;
thread_local const char* lastError = "";

__APP_NS___status fail(__APP_NS___status status, const char* message) noexcept
{
    lastError = message;
    return status;
}

}

__APP_NS___status __APP_MACRO___CALL __APP_NS___get_abi_version(uint32_t* version) noexcept
{
    lastError = "";
    if (!version) {
        return fail(__APP_MACRO___INVALID_ARGUMENT, "An ABI version output is required.");
    }
    *version = abiVersion;
    return __APP_MACRO___OK;
}

__APP_NS___status __APP_MACRO___CALL __APP_NS___get_version(char* buffer, size_t capacity, size_t* required) noexcept
{
    lastError = "";
    if (!required || (!buffer && capacity != 0)) {
        return fail(__APP_MACRO___INVALID_ARGUMENT, "Provide a size output and a valid buffer or zero capacity.");
    }

    const auto version = __APP_NS__::version();
    *required = version.size() + 1;
    if (!buffer) {
        return __APP_MACRO___OK;
    }
    if (capacity < *required) {
        return fail(__APP_MACRO___BUFFER_TOO_SMALL, "The version buffer is too small.");
    }

    std::memcpy(buffer, version.data(), version.size());
    buffer[version.size()] = '\0';
    return __APP_MACRO___OK;
}

const char* __APP_MACRO___CALL __APP_NS___last_error(void) noexcept
{
    return lastError;
}
