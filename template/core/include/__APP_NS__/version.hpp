#pragma once

#include <string_view>

namespace __APP_NS__ {

// The release version from the CMake project.
[[nodiscard]] std::string_view version() noexcept;

}
