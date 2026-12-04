#include "main_window.hpp"

#include <__APP_NS__/main_view_model.hpp>
#include <__APP_NS__/version.hpp>

#include <titania/application.hpp>

#include <QApplication>
#include <QCommandLineParser>
#include <QTimer>

int main(int argc, char* argv[])
{
    const auto version = __APP_NS__::version();
    const titania::AppIdentity identity{
        QStringLiteral("__APP_NAME__"),
        QStringLiteral("__APP_ID__"),
        QString::fromUtf8(version.data(), static_cast<qsizetype>(version.size())),
        QStringLiteral("MIT"),
    };
    titania::prepareProcess(identity);
    QApplication app(argc, argv);
    titania::initialize(app, identity);

    QCommandLineParser arguments;
    arguments.addHelpOption();
    arguments.addVersionOption();
    QCommandLineOption smokeTest(QStringLiteral("smoke-test"));
    smokeTest.setFlags(QCommandLineOption::HiddenFromHelp);
    arguments.addOption(smokeTest);
    arguments.process(app);

    __APP_NS__::MainViewModel viewModel;
    __APP_NS__::ui::MainWindow window(viewModel);
    window.show();
    if (arguments.isSet(smokeTest)) {
        QTimer::singleShot(0, &app, [&] { app.exit(window.smokeTest() ? 0 : 1); });
    }
    return app.exec();
}
