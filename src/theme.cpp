#include <titania/theme.hpp>
#include <titania/settings.hpp>

#include "theme_p.hpp"

#include <QApplication>
#include <QPalette>
#include <QSettings>
#include <QStyle>
#include <QStyleHints>

#include <algorithm>
#include <cmath>

namespace {

constexpr auto accentKey = "appearance/accent";
constexpr double minimumContrast = 4.5;

struct AccentPreference {
    QString organization, application;
    QColor color;
};

AccentPreference& accentPreference()
{
    static AccentPreference preference;
    return preference;
}

double channel(double value)
{
    value /= 255.0;
    return value <= 0.04045 ? value / 12.92 : std::pow((value + 0.055) / 1.055, 2.4);
}

double luminance(const QColor& color)
{
    const QColor rgb = color.toRgb();
    return 0.2126 * channel(rgb.red()) + 0.7152 * channel(rgb.green()) + 0.0722 * channel(rgb.blue());
}

// Steps HSL lightness toward black or white until the contrast requirement holds.
QColor adjustLightness(QColor color, const QColor& against, int step)
{
    color = color.toHsl();
    for (int i = 0; i < 256 && titania::contrastRatio(color, against) < minimumContrast; ++i) {
        const int lightness = std::clamp(color.lightness() + step, 0, 255);
        color.setHsl(color.hslHue(), color.hslSaturation(), lightness);
        if (lightness == 0 || lightness == 255) {
            break;
        }
    }
    return color.toRgb();
}

}

double titania::contrastRatio(const QColor& a, const QColor& b)
{
    const double first = luminance(a);
    const double second = luminance(b);
    return (std::max(first, second) + 0.05) / (std::min(first, second) + 0.05);
}

QColor titania::windowsAccentColor()
{
#ifdef Q_OS_WIN
    // DWM stores the accent as 0xAABBGGRR.
    const QSettings dwm(QStringLiteral("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\DWM"), QSettings::NativeFormat);
    bool ok = false;
    const auto value = dwm.value(QStringLiteral("AccentColor")).toUInt(&ok);
    if (ok) {
        return QColor(static_cast<int>(value & 0xFF), static_cast<int>((value >> 8) & 0xFF),
            static_cast<int>((value >> 16) & 0xFF));
    }
#endif
    return QColor::fromRgb(colors::fallbackAccent);
}

void titania::reloadStoredAccent()
{
    accentPreference() = {QCoreApplication::organizationName(), QCoreApplication::applicationName(),
        QColor::fromString(QSettings().value(accentKey, QString()).toString())};
}

std::optional<QColor> titania::storedAccent()
{
    const auto& preference = accentPreference();
    if (preference.organization != QCoreApplication::organizationName()
        || preference.application != QCoreApplication::applicationName()) {
        reloadStoredAccent();
    }
    return preference.color.isValid() ? std::optional(preference.color) : std::nullopt;
}

void titania::storeAccent(std::optional<QColor> accent)
{
    const auto previous = storedAccent();
    const auto next = accent && accent->isValid() ? QColor::fromRgb(accent->rgb()) : QColor();
    if (previous.value_or(QColor()) == next) {
        return;
    }
    accentPreference().color = next;
    if (next.isValid()) {
        writeSettings({{QString::fromLatin1(accentKey), next.name(QColor::HexRgb)}});
    } else {
        writeSettings({}, {QString::fromLatin1(accentKey)});
    }
}

QColor titania::effectiveAccent()
{
    return storedAccent().value_or(windowsAccentColor());
}

QColor titania::selectionColor(const QColor& accent)
{
    return adjustLightness(accent, QColor::fromRgb(colors::highlightedText), -4);
}

QColor titania::linkColor(const QColor& accent)
{
    return adjustLightness(accent, QColor::fromRgb(colors::base), 4);
}

void titania::applyTheme(QApplication& app)
{
    if (app.style()->name().compare(QStringLiteral("fusion"), Qt::CaseInsensitive) != 0) {
        app.setStyle(QStringLiteral("Fusion"));
    }
    app.styleHints()->setColorScheme(Qt::ColorScheme::Dark);

    const QColor accent = effectiveAccent();
    const QColor selection = selectionColor(accent);

    QPalette palette;
    palette.setColor(QPalette::Window, QColor::fromRgb(colors::window));
    palette.setColor(QPalette::WindowText, QColor::fromRgb(colors::text));
    palette.setColor(QPalette::Base, QColor::fromRgb(colors::base));
    palette.setColor(QPalette::AlternateBase, QColor::fromRgb(colors::alternateBase));
    palette.setColor(QPalette::Text, QColor::fromRgb(colors::text));
    palette.setColor(QPalette::Button, QColor::fromRgb(colors::button));
    palette.setColor(QPalette::ButtonText, QColor::fromRgb(colors::text));
    palette.setColor(QPalette::BrightText, QColor::fromRgb(colors::highlightedText));
    palette.setColor(QPalette::Highlight, selection);
    palette.setColor(QPalette::HighlightedText, QColor::fromRgb(colors::highlightedText));
    palette.setColor(QPalette::Accent, selection);
    palette.setColor(QPalette::Link, linkColor(accent));
    palette.setColor(QPalette::LinkVisited, linkColor(accent));
    palette.setColor(QPalette::ToolTipBase, QColor::fromRgb(colors::button));
    palette.setColor(QPalette::ToolTipText, QColor::fromRgb(colors::text));
    palette.setColor(QPalette::PlaceholderText, QColor::fromRgb(colors::placeholderText));
    for (const auto role : {QPalette::WindowText, QPalette::Text, QPalette::ButtonText}) {
        palette.setColor(QPalette::Disabled, role, QColor::fromRgb(colors::disabledText));
    }
    palette.setColor(QPalette::Disabled, QPalette::Highlight, QColor::fromRgb(colors::button));
    app.setPalette(palette);
}
