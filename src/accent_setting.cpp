#include <titania/accent_setting.hpp>
#include <titania/theme.hpp>

#include <QApplication>
#include <QButtonGroup>
#include <QColorDialog>
#include <QLabel>
#include <QPainter>
#include <QPixmap>
#include <QPushButton>
#include <QRadioButton>
#include <QVBoxLayout>

titania::AccentColorSetting::AccentColorSetting(QWidget* parent)
    : QWidget(parent)
{
    auto* layout = new QVBoxLayout(this);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(8);

    auto* header = new QLabel(QStringLiteral("Accent color"), this);
    windows_ = new QRadioButton(QStringLiteral("Use Windows accent color"), this);
    custom_ = new QRadioButton(QStringLiteral("Custom color"), this);
    choose_ = new QPushButton(QStringLiteral("Choose color…"), this);
    reset_ = new QPushButton(QStringLiteral("Reset to Windows accent"), this);
    choose_->setSizePolicy(QSizePolicy::Maximum, QSizePolicy::Fixed);
    reset_->setSizePolicy(QSizePolicy::Maximum, QSizePolicy::Fixed);

    auto* group = new QButtonGroup(this);
    group->addButton(windows_);
    group->addButton(custom_);

    layout->addWidget(header);
    layout->addWidget(windows_);
    layout->addWidget(custom_);
    layout->addWidget(choose_);
    layout->addWidget(reset_);

    connect(windows_, &QRadioButton::clicked, this, &AccentColorSetting::useWindowsAccent);
    connect(reset_, &QPushButton::clicked, this, &AccentColorSetting::useWindowsAccent);
    connect(custom_, &QRadioButton::clicked, this, &AccentColorSetting::chooseColor);
    connect(choose_, &QPushButton::clicked, this, &AccentColorSetting::chooseColor);
    refresh();
}

void titania::AccentColorSetting::chooseColor()
{
    const QColor chosen = QColorDialog::getColor(effectiveAccent(), window(), QStringLiteral("Accent color"));
    if (chosen.isValid()) {
        storeAccent(chosen);
        applyTheme(*qApp);
    }
    refresh();
}

void titania::AccentColorSetting::useWindowsAccent()
{
    storeAccent(std::nullopt);
    applyTheme(*qApp);
    refresh();
}

void titania::AccentColorSetting::refresh()
{
    const bool isCustom = storedAccent().has_value();
    windows_->setChecked(!isCustom);
    custom_->setChecked(isCustom);
    reset_->setEnabled(isCustom);

    QPixmap swatch(16, 16);
    swatch.fill(Qt::transparent);
    QPainter painter(&swatch);
    painter.setRenderHint(QPainter::Antialiasing);
    painter.setPen(palette().color(QPalette::WindowText));
    painter.setBrush(effectiveAccent());
    painter.drawRoundedRect(QRectF(0.5, 0.5, 15, 15), 3, 3);
    painter.end();
    choose_->setIcon(QIcon(swatch));
}
