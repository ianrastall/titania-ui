#include <__APP_NS__/main_view_model.hpp>
#include <__APP_NS__/version.hpp>

#include <catch2/catch_session.hpp>
#include <catch2/catch_test_macros.hpp>

#include <QCoreApplication>

TEST_CASE("main view model reports version and status")
{
    const __APP_NS__::MainViewModel viewModel;
    CHECK(viewModel.version().toStdString() == __APP_NS__::version());
    CHECK(viewModel.status() == QStringLiteral("Ready"));
}

int main(int argc, char* argv[])
{
    QCoreApplication app(argc, argv);
    return Catch::Session().run(argc, argv);
}
