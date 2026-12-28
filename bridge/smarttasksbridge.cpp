/*
    SPDX-FileCopyrightText: 2026 Smart Tasks contributors
    SPDX-License-Identifier: GPL-2.0-or-later

    Tiny QML bridge module that makes the system Task Manager plugin's QML
    types available to the Smart Tasks plasmoid package.

    Plasma's system Task Manager plugin (org.kde.plasma.taskmanager) registers
    its C++ QML types (Backend, SmartLauncherItem) and its LayoutMetrics /
    TaskTools script types under the URI
    "plasma.applet.org.kde.plasma.taskmanager".  That registration only happens
    once the plugin's shared object is loaded.  A third-party plasmoid package
    cannot normally trigger that, so this bridge is imported as a local QML
    directory (contents/ui/bridge).  Its module registration callback merely
    loads the system plugin, which installs the plugin's own QML module
    registration, and registers this bridge module's URI so the directory
    import is accepted.

    The bridge does not call the Task Manager registration function itself, so
    there are no duplicate type registrations when the plasmoid imports
    "plasma.applet.org.kde.plasma.taskmanager".
*/

#include <QtQml/qqmlextensionplugin.h>
#include <QtQml/QQmlEngineExtensionPlugin>
#include <QtQml/qqmlmoduleregistration.h>
#include <QtQml/qqml.h>

#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLibraryInfo>
#include <QStringList>

#include <dlfcn.h>

namespace {

constexpr char kTaskManagerPluginRelativePath[] = "plasma/applets/org.kde.plasma.taskmanager.so";
constexpr char kTaskManagerPluginEnvVar[] = "SMARTTASKS_TASKMANAGER_PLUGIN";

QStringList taskManagerPluginCandidates()
{
    QStringList candidates;

    // Escape hatch for custom installations; see README.
    const QString overridePath = qEnvironmentVariable(kTaskManagerPluginEnvVar);
    if (!overridePath.isEmpty()) {
        candidates.append(overridePath);
    }

    const auto addPluginDir = [&candidates](const QString &pluginDir) {
        if (pluginDir.isEmpty()) {
            return;
        }
        const QString candidate = QDir(pluginDir).filePath(QString::fromLatin1(kTaskManagerPluginRelativePath));
        if (!candidates.contains(candidate)) {
            candidates.append(candidate);
        }
    };

    // QLibraryInfo resolves to the distribution's Qt 6 plugin directory
    // (for example /usr/lib/x86_64-linux-gnu/qt6/plugins on Debian/Ubuntu or
    // /usr/lib/qt6/plugins on Fedora/Arch).
    addPluginDir(QLibraryInfo::path(QLibraryInfo::PluginsPath));

    const QStringList libraryPaths = QCoreApplication::libraryPaths();
    for (const QString &libraryPath : libraryPaths) {
        addPluginDir(libraryPath);
    }

    // Fallbacks for systems that do not expose Qt's plugin directory to
    // third-party processes.
    addPluginDir(QStringLiteral("/usr/lib/qt6/plugins"));
    addPluginDir(QStringLiteral("/usr/lib64/qt6/plugins"));
    addPluginDir(QStringLiteral("/usr/lib/x86_64-linux-gnu/qt6/plugins"));
    addPluginDir(QStringLiteral("/usr/lib/aarch64-linux-gnu/qt6/plugins"));

    return candidates;
}

void *loadTaskManagerPlugin()
{
    const QStringList candidates = taskManagerPluginCandidates();

    for (const QString &candidate : candidates) {
        if (!QFileInfo::exists(candidate)) {
            continue;
        }
        if (void *handle = dlopen(QFile::encodeName(candidate).constData(), RTLD_NOW | RTLD_GLOBAL)) {
            return handle;
        }
        qWarning().noquote() << "SmartTasksBridge: failed to load" << candidate << ":" << dlerror();
    }

    qWarning().noquote() << "SmartTasksBridge: could not find the Plasma Task Manager plugin"
                         << QString::fromLatin1(kTaskManagerPluginRelativePath);
    qWarning().noquote() << "SmartTasksBridge: searched:" << candidates.join(QStringLiteral(", "));
    qWarning().noquote() << "SmartTasksBridge: set" << kTaskManagerPluginEnvVar
                         << "to the full path of org.kde.plasma.taskmanager.so and restart plasmashell.";

    return nullptr;
}

} // namespace

class SmartTasksBridgePlugin : public QQmlEngineExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlEngineExtensionInterface_iid FILE "metadata.json")
public:
    void initializeEngine(QQmlEngine *engine, const char *uri) override
    {
        Q_UNUSED(engine);
        Q_UNUSED(uri);
    }
};

static const QQmlModuleRegistration smartTasksBridgeRegistration(
    "org.kde.plasma.smarttasks.bridge",
    []() {
        // Keep the handle open for the lifetime of the process so the Task
        // Manager plugin's QML type registrations stay valid.
        static void *handle = loadTaskManagerPlugin();
        Q_UNUSED(handle);
        qmlRegisterModule("org.kde.plasma.smarttasks.bridge", 1, 0);
    });

#include "smarttasksbridge.moc"
