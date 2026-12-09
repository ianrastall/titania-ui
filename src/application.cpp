#include <titania/application.hpp>
#include <titania/theme.hpp>

#include "theme_p.hpp"

#include <QApplication>
#include <QMessageBox>
#include <QSettings>

#ifdef Q_OS_WIN
#include <shobjidl.h>
#endif

namespace {

titania::AppIdentity& currentIdentity()
{
    static titania::AppIdentity identity;
    return identity;
}

}

void titania::prepareProcess(const AppIdentity& identity)
{
#ifdef Q_OS_WIN
    if (!identity.appUserModelId.isEmpty()) {
        SetCurrentProcessExplicitAppUserModelID(reinterpret_cast<PCWSTR>(identity.appUserModelId.utf16()));
    }
#else
    (void)identity;
#endif
}

void titania::initialize(QApplication& app, const AppIdentity& identity)
{
    currentIdentity() = identity;
    // No application display name: Qt would append it to every window title.
    QApplication::setOrganizationName(QStringLiteral("Titania"));
    QApplication::setApplicationName(identity.name);
    QApplication::setApplicationVersion(identity.version);
    applyTheme(app);
}

int titania::importLegacySettings(const QString& organization, const QString& application)
{
    QSettings current;
    if (!current.allKeys().isEmpty()) {
        return 0;
    }
    const QSettings legacy(organization, application);
    const QStringList keys = legacy.allKeys();
    for (const QString& key : keys) {
        current.setValue(key, legacy.value(key));
    }
    current.sync();
    if (!keys.isEmpty()) reloadStoredAccent();
    return static_cast<int>(keys.size());
}

const titania::AppIdentity& titania::identity()
{
    return currentIdentity();
}

void titania::showAbout(QWidget* parent)
{
    const AppIdentity& app = identity();
    QMessageBox box(parent);
    box.setWindowTitle(QStringLiteral("About %1").arg(app.name));
    box.setIconPixmap(QApplication::windowIcon().pixmap(64, 64));
    box.setTextFormat(Qt::PlainText);
    box.setText(app.name);
    QString details = QStringLiteral("Part of Titania\nVersion %1").arg(app.version);
    if (!app.license.isEmpty()) {
        details += QStringLiteral("\nLicense: %1").arg(app.license);
    }
    box.setInformativeText(details);
    box.setStandardButtons(QMessageBox::Close);
    box.exec();
}
