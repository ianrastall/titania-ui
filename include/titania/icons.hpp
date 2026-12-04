#pragma once

#include <QIcon>

namespace titania {

// Segoe Fluent Icons code points for common commands.
namespace glyph {
inline constexpr char16_t add = 0xE710;
inline constexpr char16_t cancel = 0xE711;
inline constexpr char16_t settings = 0xE713;
inline constexpr char16_t search = 0xE721;
inline constexpr char16_t refresh = 0xE72C;
inline constexpr char16_t remove = 0xE738;
inline constexpr char16_t del = 0xE74D;
inline constexpr char16_t save = 0xE74E;
inline constexpr char16_t play = 0xE768;
inline constexpr char16_t stop = 0xE71A;
inline constexpr char16_t open = 0xE8E5;
inline constexpr char16_t filter = 0xE71C;
inline constexpr char16_t undo = 0xE7A7;
inline constexpr char16_t redo = 0xE7A6;
inline constexpr char16_t info = 0xE946;
inline constexpr char16_t warning = 0xE7BA;
inline constexpr char16_t error = 0xE783;
}

// A command icon drawn from Segoe Fluent Icons (Segoe MDL2 Assets on Windows 10) at any size,
// in the palette's text color, and its disabled color for disabled actions.
[[nodiscard]] QIcon fluentIcon(char16_t codePoint);

}
