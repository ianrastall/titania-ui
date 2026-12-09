#include <titania/application.hpp>
#include <titania/icons.hpp>
#include <titania/settings.hpp>
#include <titania/settings_window.hpp>
#include <titania/theme.hpp>

#include <catch2/catch_session.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_floating_point.hpp>

#include <QApplication>
#include <QSettings>
#include <QStyle>

namespace {

// Keeps the test's accent choice out of real app settings.
struct AccentScope {
    AccentScope() { titania::storeAccent(std::nullopt); }
    ~AccentScope()
    {
        titania::storeAccent(std::nullopt);
        titania::writeSettings({}, {QStringLiteral("appearance")}).waitForFinished();
    }
};

}

TEST_CASE("contrast ratio follows WCAG 2")
{
    using Catch::Matchers::WithinAbs;
    CHECK_THAT(titania::contrastRatio(Qt::white, Qt::black), WithinAbs(21.0, 0.01));
    CHECK_THAT(titania::contrastRatio(Qt::black, Qt::white), WithinAbs(21.0, 0.01));
    CHECK_THAT(titania::contrastRatio(QColor(0x77, 0x77, 0x77), QColor(0x77, 0x77, 0x77)), WithinAbs(1.0, 0.001));
}

TEST_CASE("accent-derived colors keep text readable")
{
    const QColor white = QColor::fromRgb(titania::colors::highlightedText);
    const QColor base = QColor::fromRgb(titania::colors::base);
    for (const QColor accent : {QColor(0xFF, 0xD7, 0x00), QColor(0x00, 0x78, 0xD4), QColor(0x00, 0x33, 0x66),
             QColor(0xFF, 0xFF, 0xFF), QColor(0x00, 0x00, 0x00), QColor::fromRgb(titania::colors::fallbackAccent)}) {
        CAPTURE(accent.name());
        CHECK(titania::contrastRatio(titania::selectionColor(accent), white) >= 4.5);
        CHECK(titania::contrastRatio(titania::linkColor(accent), base) >= 4.5);
    }
}

TEST_CASE("theme applies Fusion, the palette and a stored accent")
{
    AccentScope scope;
    auto& app = *qApp;
    titania::storeAccent(QColor(0xE8, 0x11, 0x23));
    titania::applyTheme(app);

    CHECK(app.style()->name().compare(QStringLiteral("fusion"), Qt::CaseInsensitive) == 0);
    const QPalette palette = QApplication::palette();
    CHECK(palette.color(QPalette::Window) == QColor::fromRgb(titania::colors::window));
    CHECK(palette.color(QPalette::Base) == QColor::fromRgb(titania::colors::base));
    CHECK(palette.color(QPalette::Highlight) == titania::selectionColor(QColor(0xE8, 0x11, 0x23)));
    CHECK(palette.color(QPalette::Disabled, QPalette::Text) == QColor::fromRgb(titania::colors::disabledText));
    const auto accentKey = QStringLiteral("appearance/accent");
    const QVariantMap defaultAccent{{accentKey, QString()}};
    CHECK(titania::readSettings(defaultAccent).result().value(accentKey).toString() == QStringLiteral("#e81123"));

    titania::storeAccent(std::nullopt);
    CHECK_FALSE(titania::storedAccent().has_value());
    CHECK(titania::effectiveAccent() == titania::windowsAccentColor());
    CHECK(titania::readSettings(defaultAccent).result().value(accentKey).toString().isEmpty());
}

TEST_CASE("glyph icons render at any size")
{
    const QIcon icon = titania::fluentIcon(titania::glyph::settings);
    for (const int size : {16, 20, 32}) {
        const QPixmap pixmap = icon.pixmap(size, size);
        CHECK(pixmap.width() >= size);
        CHECK_FALSE(pixmap.isNull());
    }
}

TEST_CASE("settings window titles itself and accepts sections")
{
    AccentScope scope;
    titania::SettingsWindow window;
    CHECK(window.windowTitle() == QStringLiteral("Settings - Titania UI Tests"));
    REQUIRE(window.addSection(QStringLiteral("Data")) != nullptr);
    window.present();
    CHECK(window.isVisible());
}

TEST_CASE("legacy settings import once into an empty Titania scope")
{
    QSettings current;
    current.clear();
    QSettings legacy(QStringLiteral("TitaniaUiTestsLegacy"), QStringLiteral("Legacy"));
    legacy.clear();
    legacy.setValue(QStringLiteral("tools/polyglot"), QStringLiteral("C:/polyglot.exe"));
    legacy.setValue(QStringLiteral("games/columns/Event"), false);
    legacy.sync();

    CHECK(titania::importLegacySettings(QStringLiteral("TitaniaUiTestsLegacy"), QStringLiteral("Legacy")) == 2);
    CHECK(QSettings().value(QStringLiteral("tools/polyglot")).toString() == QStringLiteral("C:/polyglot.exe"));
    CHECK_FALSE(QSettings().value(QStringLiteral("games/columns/Event")).toBool());
    CHECK(legacy.contains(QStringLiteral("tools/polyglot")));

    legacy.setValue(QStringLiteral("tools/polyglot"), QStringLiteral("D:/changed.exe"));
    CHECK(titania::importLegacySettings(QStringLiteral("TitaniaUiTestsLegacy"), QStringLiteral("Legacy")) == 0);
    CHECK(QSettings().value(QStringLiteral("tools/polyglot")).toString() == QStringLiteral("C:/polyglot.exe"));

    current.clear();
    legacy.clear();
}

TEST_CASE("settings requests preserve write, read and removal order")
{
    const auto key = QStringLiteral("writer/order");
    const auto other = QStringLiteral("writer/other");
    const QVariantMap defaults{{key, -1}, {other, QStringLiteral("default")}};

    auto first = titania::writeSettings({{key, 1}});
    auto observed = titania::readSettings(defaults);
    auto second = titania::writeSettings({{key, 2}, {other, QStringLiteral("saved")}});
    auto latest = titania::readSettings(defaults);
    auto removed = titania::writeSettings({}, {key, other});
    auto reset = titania::readSettings(defaults);

    REQUIRE(first.result() == QSettings::NoError);
    REQUIRE(second.result() == QSettings::NoError);
    REQUIRE(removed.result() == QSettings::NoError);
    CHECK(observed.result().value(key).toInt() == 1);
    CHECK(observed.result().value(other).toString() == QStringLiteral("default"));
    CHECK(latest.result().value(key).toInt() == 2);
    CHECK(latest.result().value(other).toString() == QStringLiteral("saved"));
    CHECK(reset.result() == defaults);
}

int main(int argc, char* argv[])
{
    QApplication app(argc, argv);
    titania::initialize(app, {QStringLiteral("Titania UI Tests"), QStringLiteral("Titania.UiTests"), QStringLiteral("0.1.0"), {}});
    return Catch::Session().run(argc, argv);
}
