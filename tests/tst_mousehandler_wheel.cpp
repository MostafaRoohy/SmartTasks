#include <QGuiApplication>
#include <QQuickView>
#include <QQuickItem>
#include <QQmlEngine>
#include <QTest>
#include <QtTest/qtestwheel.h>
#include <QWindow>
#include <QDir>
#include <QUrl>
#include <QFileInfo>
#include <QDebug>
#include <QMetaObject>
#include <QVariant>
#include <cstdio>

// End-to-end test of the real package/contents/ui/MouseHandler.qml wheel path.
// It instantiates the actual QML file in QQuickView with a stub
// org.kde.plasma.plasmoid module (tests/fakemods) providing Plasmoid.configuration,
// and a small mock task list/model, then sends real QWheelEvents through Qt's
// window-system event path (QTest::wheelEvent) and asserts which tasks get
// activated with the wrap-around checkbox enabled and disabled.

namespace {

int g_passed = 0;
int g_failed = 0;
QStringList g_failures;
QStringList g_messages;

void messageHandler(QtMsgType type, const QMessageLogContext &, const QString &msg)
{
    if (type != QtDebugMsg && type != QtInfoMsg) {
        g_messages.append(msg);
    }
    std::fprintf(stderr, "%s\n", qPrintable(msg));
}

void check(bool condition, const QString &name, const QString &detail = QString())
{
    if (condition) {
        ++g_passed;
        std::printf("PASS: %s\n", qPrintable(name));
    } else {
        ++g_failed;
        g_failures.append(name + (detail.isEmpty() ? QString() : QStringLiteral(" (") + detail + QLatin1Char(')')));
        std::printf("FAIL: %s%s\n", qPrintable(name), detail.isEmpty() ? "" : qPrintable(QStringLiteral(" - ") + detail));
    }
}

} // namespace

int main(int argc, char **argv)
{
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) {
        qputenv("QT_QPA_PLATFORM", "offscreen");
    }
    if (qEnvironmentVariableIsEmpty("QT_QUICK_BACKEND")) {
        qputenv("QT_QUICK_BACKEND", "software");
    }
    qInstallMessageHandler(messageHandler);

    QGuiApplication app(argc, argv);

    if (argc < 2) {
        std::fprintf(stderr, "usage: %s <repo-root>\n", argv[0]);
        return 2;
    }

    const QString rootDir = QDir(QString::fromLocal8Bit(argv[1])).absolutePath();
    const QString scenePath = rootDir + QStringLiteral("/tests/scene/wheel_scene.qml");
    const QString fakeModulesPath = rootDir + QStringLiteral("/tests/fakemods");
    if (!QFileInfo::exists(scenePath)) {
        std::fprintf(stderr, "error: scene not found: %s\n", qPrintable(scenePath));
        return 2;
    }

    QQuickView view;
    QStringList importPaths = view.engine()->importPathList();
    importPaths.prepend(fakeModulesPath);
    view.engine()->setImportPathList(importPaths);
    view.setResizeMode(QQuickView::SizeRootObjectToView);
    view.resize(300, 60);
    view.setSource(QUrl::fromLocalFile(scenePath));
    if (view.status() != QQuickView::Ready) {
        qCritical().noquote() << "failed to load wheel_scene.qml:" << view.errors();
        return 1;
    }
    view.show();
    QTest::qWait(100);

    QObject *root = view.rootObject();
    if (!root) {
        std::fprintf(stderr, "error: root object is null\n");
        return 1;
    }

    auto reset = [&](int active, bool wrap) {
        QMetaObject::invokeMethod(root, "reset",
                                  Q_ARG(QVariant, QVariant(active)),
                                  Q_ARG(QVariant, QVariant(wrap)));
        QCoreApplication::processEvents();
    };

    auto setWrap = [&](bool wrap) {
        root->setProperty("wrapAround", wrap);
        QCoreApplication::processEvents();
    };

    auto activationString = [&]() {
        QVariant result;
        QMetaObject::invokeMethod(root, "activationString", Q_RETURN_ARG(QVariant, result));
        return result.toString();
    };

    // Negative angle delta scrolls forward (next task); positive scrolls backward
    // (previous task), matching a standard mouse wheel.
    auto wheel = [&](int angleDeltaY, const QPointF &pos = QPointF(25, 30)) {
        QTest::wheelEvent(&view, pos, QPoint(0, angleDeltaY), QPoint(0, 0),
                          Qt::NoModifier, Qt::NoScrollPhase);
        QCoreApplication::processEvents();
    };

    // ---- Wrap around enabled (default) ----
    reset(0, true);
    wheel(-120);
    wheel(-120);
    wheel(-120);
    check(activationString() == QLatin1String("1,2,0"),
          QStringLiteral("wrap on: forward 0 -> 1 -> 2 -> wraps to 0"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    reset(0, true);
    wheel(120);
    check(activationString() == QLatin1String("2"),
          QStringLiteral("wrap on: backward at first wraps to last"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    reset(1, true);
    wheel(-120);
    wheel(120);
    check(activationString() == QLatin1String("2,1"),
          QStringLiteral("wrap on: middle forward then backward"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    // ---- Wrap around disabled (new checkbox unticked) ----
    reset(0, false);
    wheel(-120);
    wheel(-120);
    wheel(-120);
    check(activationString() == QLatin1String("1,2"),
          QStringLiteral("wrap off: forward 0 -> 1 -> 2 stops at last"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    reset(2, false);
    wheel(120);
    wheel(120);
    wheel(120);
    check(activationString() == QLatin1String("1,0"),
          QStringLiteral("wrap off: backward 2 -> 1 -> 0 stops at first"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    reset(0, false);
    wheel(120);
    check(activationString().isEmpty(),
          QStringLiteral("wrap off: backward at first is a no-op"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    reset(2, false);
    wheel(-120);
    check(activationString().isEmpty(),
          QStringLiteral("wrap off: forward at last is a no-op"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    reset(1, false);
    wheel(-120);
    wheel(120);
    check(activationString() == QLatin1String("2,1"),
          QStringLiteral("wrap off: middle forward then backward"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    // ---- Toggling the checkbox (Plasmoid.configuration) at runtime ----
    reset(0, true);
    setWrap(false);
    wheel(120);
    check(activationString().isEmpty(),
          QStringLiteral("toggle: turning wrap off immediately stops backward wrap"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    wheel(-120);
    check(activationString() == QLatin1String("1"),
          QStringLiteral("toggle: forward scrolling still works after toggle"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    reset(0, false);
    setWrap(true);
    wheel(120);
    check(activationString() == QLatin1String("2"),
          QStringLiteral("toggle: turning wrap on immediately restores backward wrap"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    // ---- Wheel events over another task button ----
    reset(0, true);
    wheel(-120, QPointF(125, 30));
    check(activationString() == QLatin1String("1"),
          QStringLiteral("wheel over third task button cycles from active task"),
          QStringLiteral("got [") + activationString() + QLatin1Char(']'));

    // ---- No QML runtime errors (e.g. wrong function argument order) ----
    const QStringList errorNeedles = {
        QStringLiteral("TypeError"),
        QStringLiteral("ReferenceError"),
        QStringLiteral("SyntaxError"),
        QStringLiteral("TaskTools.js"),
        QStringLiteral("MouseHandler.qml"),
        QStringLiteral("wheel_scene.qml"),
    };
    for (const QString &message : std::as_const(g_messages)) {
        for (const QString &needle : errorNeedles) {
            if (message.contains(needle)) {
                ++g_failed;
                g_failures.append(QStringLiteral("unexpected QML message: ") + message);
                std::printf("FAIL: unexpected QML message: %s\n", qPrintable(message));
                break;
            }
        }
    }

    std::printf("\nMouseHandler wheel tests: %d passed, %d failed\n", g_passed, g_failed);
    for (const QString &failure : std::as_const(g_failures)) {
        std::printf("  - %s\n", qPrintable(failure));
    }

    return g_failed == 0 ? 0 : 1;
}
