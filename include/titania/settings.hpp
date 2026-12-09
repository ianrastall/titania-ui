#pragma once

#include <QFuture>
#include <QSettings>
#include <QStringList>
#include <QVariantMap>

namespace titania {

// Capture the current app's settings scope and queue the operation on a worker.
// Requests in the same process run in submission order. The map supplies a
// default for every requested key.
QFuture<QVariantMap> readSettings(QVariantMap defaults);

// The future completes after QSettings syncs. Removals precede the updates in
// the same request. Use a watcher to await the final write before closing a window.
QFuture<QSettings::Status> writeSettings(QVariantMap values, QStringList removals = {});

}
