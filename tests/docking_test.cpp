#include <titania/application.hpp>
#include <titania/docking.hpp>

#include <DockManager.h>
#include <DockWidget.h>

#include <QApplication>
#include <QLabel>
#include <QMainWindow>

int main(int argc, char* argv[])
{
    QApplication app(argc, argv);
    titania::initialize(app, {QStringLiteral("Titania Docking Tests"), {}, QStringLiteral("0.1.0"), {}});

    QMainWindow window;
    auto* manager = new ads::CDockManager(&window);
    titania::styleDockManager(*manager);
    auto* dock = new ads::CDockWidget(manager, QStringLiteral("Pane"));
    dock->setWidget(new QLabel(QStringLiteral("Content")));
    manager->addDockWidget(ads::LeftDockWidgetArea, dock);
    window.show();
    QApplication::processEvents();
    return manager->dockWidgetsMap().contains(QStringLiteral("Pane")) && !manager->styleSheet().isEmpty() ? 0 : 1;
}
