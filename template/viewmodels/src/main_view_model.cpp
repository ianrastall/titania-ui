#include <__APP_NS__/main_view_model.hpp>
#include <__APP_NS__/version.hpp>

__APP_NS__::MainViewModel::MainViewModel(QObject* parent)
    : QObject(parent)
    , status_(QStringLiteral("Ready"))
{
}

QString __APP_NS__::MainViewModel::applicationVersion()
{
    const auto value = __APP_NS__::version();
    return QString::fromUtf8(value.data(), static_cast<qsizetype>(value.size()));
}

QString __APP_NS__::MainViewModel::version() const
{
    return applicationVersion();
}

QString __APP_NS__::MainViewModel::status() const
{
    return status_;
}

void __APP_NS__::MainViewModel::setStatus(const QString& status)
{
    if (status_ != status) {
        status_ = status;
        emit statusChanged();
    }
}
