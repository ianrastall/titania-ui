#include <titania/accent_setting.hpp>
#include <titania/application.hpp>
#include <titania/settings_window.hpp>

#include <QFont>
#include <QLabel>
#include <QScrollArea>
#include <QVBoxLayout>

titania::SettingsWindow::SettingsWindow(QWidget* parent)
    : QWidget(parent, Qt::Window)
{
    setWindowTitle(QStringLiteral("Settings - %1").arg(identity().name));
    resize(560, 480);

    auto* outer = new QVBoxLayout(this);
    outer->setContentsMargins(0, 0, 0, 0);
    auto* scroll = new QScrollArea(this);
    scroll->setWidgetResizable(true);
    scroll->setFrameShape(QFrame::NoFrame);
    outer->addWidget(scroll);

    auto* content = new QWidget(scroll);
    content->setMaximumWidth(640);
    column_ = new QVBoxLayout(content);
    column_->setContentsMargins(24, 24, 24, 24);
    column_->setSpacing(16);
    column_->addStretch();
    scroll->setWidget(content);
    scroll->setAlignment(Qt::AlignLeft | Qt::AlignTop);

    addSection(QStringLiteral("Appearance"))->addWidget(new AccentColorSetting(this));
}

QVBoxLayout* titania::SettingsWindow::addSection(const QString& title)
{
    auto* heading = new QLabel(title);
    QFont font = heading->font();
    font.setPointSizeF(font.pointSizeF() * 1.25);
    font.setWeight(QFont::DemiBold);
    heading->setFont(font);

    auto* section = new QVBoxLayout;
    section->setSpacing(8);
    section->addWidget(heading);
    column_->insertLayout(column_->count() - 1, section);
    return section;
}

void titania::SettingsWindow::present()
{
    if (isMinimized()) {
        showNormal();
    }
    show();
    raise();
    activateWindow();
}
