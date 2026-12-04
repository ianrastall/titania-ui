#include <titania/docking.hpp>

#include <QString>
#include <QWidget>

void titania::styleDockManager(QWidget& manager)
{
    manager.setStyleSheet(QStringLiteral(R"(
        ads--CDockAreaTitleBar { background: palette(window); }
        ads--CDockWidgetTab { background: palette(button); color: palette(button-text); }
        ads--CDockWidgetTab[activeTab="true"] { background: palette(base); }
    )"));
}
