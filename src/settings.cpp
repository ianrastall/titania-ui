#include <titania/settings.hpp>

#include <QCoreApplication>
#include <QPromise>
#include <QThreadPool>

#include <deque>
#include <exception>
#include <functional>
#include <mutex>
#include <type_traits>
#include <utility>

namespace {

class SettingsQueue final {
public:
    ~SettingsQueue()
    {
        pool_.waitForDone();
    }

    void submit(std::move_only_function<void()> task)
    {
        const std::scoped_lock lock(mutex_);
        tasks_.push_back(std::move(task));
        if (!draining_) {
            draining_ = true;
            pool_.start([this] { drain(); });
        }
    }

private:
    void drain()
    {
        for (;;) {
            std::move_only_function<void()> task;
            {
                const std::scoped_lock lock(mutex_);
                if (tasks_.empty()) {
                    draining_ = false;
                    return;
                }
                task = std::move(tasks_.front());
                tasks_.pop_front();
            }
            task();
        }
    }

    QThreadPool pool_;
    std::mutex mutex_;
    std::deque<std::move_only_function<void()>> tasks_;
    bool draining_ = false;
};

SettingsQueue& settingsQueue()
{
    static SettingsQueue queue;
    return queue;
}

template<class Operation>
auto enqueue(Operation operation)
{
    using Result = std::invoke_result_t<Operation, QSettings&>;
    QPromise<Result> promise;
    auto future = promise.future();
    promise.start();
    settingsQueue().submit([format = QSettings::defaultFormat(), organization = QCoreApplication::organizationName(),
                     application = QCoreApplication::applicationName(), promise = std::move(promise),
                     operation = std::move(operation)]() mutable {
        try {
            QSettings settings(format, QSettings::UserScope, organization, application);
            promise.addResult(operation(settings));
        } catch (...) {
            promise.setException(std::current_exception());
        }
        promise.finish();
    });
    return future;
}

}

QFuture<QVariantMap> titania::readSettings(QVariantMap defaults)
{
    return enqueue([values = std::move(defaults)](QSettings& settings) mutable {
        for (auto it = values.begin(); it != values.end(); ++it) {
            it.value() = settings.value(it.key(), it.value());
        }
        return std::move(values);
    });
}

QFuture<QSettings::Status> titania::writeSettings(QVariantMap values, QStringList removals)
{
    return enqueue([values = std::move(values), removals = std::move(removals)](QSettings& settings) {
        for (const auto& key : removals) {
            settings.remove(key);
        }
        for (const auto& [key, value] : values.asKeyValueRange()) {
            settings.setValue(key, value);
        }
        settings.sync();
        return settings.status();
    });
}
