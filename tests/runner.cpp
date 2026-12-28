#include <QGuiApplication>
#include <QQmlEngine>
#include <QQmlComponent>
#include <QMetaObject>
#include <QDebug>
#include <QUrl>
#include <QVariant>

// Minimal test runner for QML/JS unit tests. Loads the given QML file, calls
// its run() function and treats the returned "PASS" string as success.
int main(int argc, char **argv)
{
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) {
        qputenv("QT_QPA_PLATFORM", "offscreen");
    }
    QGuiApplication app(argc, argv);
    if (argc < 2) {
        qCritical() << "usage:" << argv[0] << "<test.qml>";
        return 2;
    }
    QQmlEngine engine;
    QQmlComponent component(&engine, QUrl::fromLocalFile(QString::fromLocal8Bit(argv[1])));
    if (component.isError()) {
        qCritical().noquote() << "COMPONENT ERROR:" << component.errorString();
        return 1;
    }
    QObject *obj = component.create();
    if (!obj) {
        qCritical().noquote() << "CREATE ERROR:" << component.errorString();
        return 1;
    }
    QVariant ret;
    QMetaObject::invokeMethod(obj, "run", Q_RETURN_ARG(QVariant, ret));
    const QString result = ret.toString();
    qInfo().noquote() << "RESULT:" << result;
    delete obj;
    return result == QLatin1String("PASS") ? 0 : 1;
}
