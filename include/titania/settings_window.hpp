#pragma once

#include <QWidget>

class QVBoxLayout;

namespace titania {

// The one non-modal "Settings - App" window: a scrolling column, margin 24, maximum width 640.
// Appearance with the accent setting is always the first section.
class SettingsWindow final : public QWidget {
    Q_OBJECT

public:
    explicit SettingsWindow(QWidget* parent = nullptr);

    // Adds a titled section below the existing ones and returns its layout.
    QVBoxLayout* addSection(const QString& title);

    // Shows the window, or brings it forward when it is already open.
    void present();

private:
    QVBoxLayout* column_ = nullptr;
};

}
