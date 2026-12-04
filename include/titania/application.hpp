#pragma once

#include <QString>

class QApplication;
class QWidget;

namespace titania {

struct AppIdentity {
    QString name;            // Display and Start-menu name, such as "Homebase"
    QString appUserModelId;  // Shared with the Start shortcut, such as "Titania.Homebase"
    QString version;         // The project version
    QString license;         // SPDX identifier shown in About, such as "GPL-3.0-only"
};

// Call before constructing QApplication: sets the process AppUserModelID for taskbar grouping and pinning.
void prepareProcess(const AppIdentity& identity);

// Call after constructing QApplication: names, QSettings scope (Titania/<name>) and the theme.
void initialize(QApplication& app, const AppIdentity& identity);

// The identity passed to initialize().
[[nodiscard]] const AppIdentity& identity();

// Help > About: product name, "Part of Titania", version and license.
void showAbout(QWidget* parent);

}
