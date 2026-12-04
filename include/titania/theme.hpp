#pragma once

#include <QColor>

#include <optional>

class QApplication;

namespace titania {

// Fixed palette values (design-specs/style.md section 2).
namespace colors {
inline constexpr QRgb window = 0xFF222528;
inline constexpr QRgb base = 0xFF1B1E21;
inline constexpr QRgb alternateBase = 0xFF212528;
inline constexpr QRgb button = 0xFF2D3135;
inline constexpr QRgb text = 0xFFE6E8E9;
inline constexpr QRgb placeholderText = 0xFFA2ABB1;
inline constexpr QRgb disabledText = 0xFF828B92;
inline constexpr QRgb highlightedText = 0xFFFFFFFF;
inline constexpr QRgb fallbackAccent = 0xFF326560;
inline constexpr QRgb error = 0xFFFF99A4;
inline constexpr QRgb warning = 0xFFFCE100;
inline constexpr QRgb success = 0xFF6CCB5F;
}

// WCAG 2 contrast ratio between two opaque colors, 1 to 21.
[[nodiscard]] double contrastRatio(const QColor& a, const QColor& b);

// The Windows accent color, or colors::fallbackAccent where none is available.
[[nodiscard]] QColor windowsAccentColor();

// The accent the user chose in Settings for this app, or nullopt for the Windows accent.
[[nodiscard]] std::optional<QColor> storedAccent();
void storeAccent(std::optional<QColor> accent);

// The accent in effect: storedAccent() or windowsAccentColor().
[[nodiscard]] QColor effectiveAccent();

// The selection color derived from an accent: darkened until white text reaches 4.5:1.
[[nodiscard]] QColor selectionColor(const QColor& accent);

// The link color derived from an accent: lightened until it reaches 4.5:1 on Base.
[[nodiscard]] QColor linkColor(const QColor& accent);

// Fusion, dark color scheme and the Titania palette with the effective accent.
// Safe to call again after the accent changes.
void applyTheme(QApplication& app);

}
