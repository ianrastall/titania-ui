#pragma once

#include <QWidget>

class QPushButton;
class QRadioButton;

namespace titania {

// Settings > Appearance > Accent color. Changes apply immediately and persist per app.
class AccentColorSetting final : public QWidget {
    Q_OBJECT

public:
    explicit AccentColorSetting(QWidget* parent = nullptr);

private:
    void chooseColor();
    void useWindowsAccent();
    void refresh();

    QRadioButton* windows_ = nullptr;
    QRadioButton* custom_ = nullptr;
    QPushButton* choose_ = nullptr;
    QPushButton* reset_ = nullptr;
};

}
