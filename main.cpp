#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

#ifndef QT_NO_DEBUG
#include <QElapsedTimer>
#endif

#ifdef Q_OS_MACOS
#include <QDebug>
#include <QDir>
#include <QImage>
#include <QSettings>
#include <QTimer>
#include <QQuickWindow>> //only for gammaray (doesn't support Metal)
#endif

// #if defined(Q_OS_ANDROID)
// #endif

#include "src/platform.h"
#include "src/iconprovider.h"

int main(int argc, char *argv[])
{
    #ifndef QT_NO_DEBUG    
    QElapsedTimer timer;
    timer.start();
    #endif

    #ifdef Q_OS_MACOS
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL); //only for gammaray (doesn't support Metal)
    #endif

    QGuiApplication app(argc, argv);

    app.setOrganizationName("Momos Company");
    app.setOrganizationDomain("somecompany.com");
    app.setApplicationName("Amazing Application");

#ifdef Q_OS_MACOS
    // --- Visual testing (2026-10-10) -------------------------------------------------
    // When MOMOS_SCREENSHOT_DIR is set, the app renders, writes one frame to
    // <dir>/home.png and exits. The window is created but never shown (see
    // Main.qml), so nothing appears on screen and nobody is disturbed. With that
    // variable unset, nothing below does anything.
    // QSettings are redirected to a scratch directory first, so a capture run can never
    // overwrite the preferences of the real app on this machine.
    const QByteArray shotDir = qgetenv("MOMOS_SCREENSHOT_DIR");
    if (!shotDir.isEmpty()) {
        QSettings::setDefaultFormat(QSettings::IniFormat);
        QSettings::setPath(QSettings::IniFormat, QSettings::UserScope,
                           QDir::tempPath() + QStringLiteral("/momos-visual-settings"));
    }
#endif

    QQmlApplicationEngine engine;

    // Defined in every run so the QML never depends on the environment: in a capture
    // run the root window stays invisible (see Main.qml), so nothing can appear on
    // anybody's screen.
#ifdef Q_OS_MACOS
    engine.rootContext()->setContextProperty("__captureMode", !shotDir.isEmpty());
#else
    engine.rootContext()->setContextProperty("__captureMode", false);
#endif

    // #if defined(Q_OS_ANDROID)
    // #endif

    engine.addImageProvider(QLatin1String("icon"), new ImageProvider());
    engine.rootContext()->setContextProperty("__platform", &platform::instance());


    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("momoslaunchermain", "Main");

#ifdef Q_OS_MACOS
    if (!shotDir.isEmpty()) {
        // Wait for the first frames to settle, then grab. The delay is generous on
        // purpose: a capture that fires too early photographs an empty window, and a
        // false alarm costs more than three seconds of a machine nobody is watching.
        int delayMs = 3000;
        bool ok = false;
        const int envDelay = qEnvironmentVariableIntValue("MOMOS_SCREENSHOT_DELAY_MS", &ok);
        if (ok && envDelay > 0)
            delayMs = envDelay;
        // An invisible window still has to exist at the platform level for the frame to
        // be renderable, and its scene graph must not be released for the same reason.
        const auto roots = engine.rootObjects();
        for (QObject *root : roots) {
            if (auto *window = qobject_cast<QQuickWindow *>(root)) {
                window->setPersistentSceneGraph(true);
                window->create();
            }
        }
        QTimer::singleShot(delayMs, &app, [&engine, shotDir]() {
            const QString path = QString::fromLocal8Bit(shotDir) + QStringLiteral("/home.png");
            const auto roots = engine.rootObjects();
            for (QObject *root : roots) {
                if (auto *window = qobject_cast<QQuickWindow *>(root)) {
                    const QImage frame = window->grabWindow();
                    if (!frame.isNull() && frame.save(path)) {
                        qInfo() << "visual-test: saved" << path
                                << QStringLiteral("%1x%2").arg(frame.width()).arg(frame.height());
                        QCoreApplication::exit(0);
                        return;
                    }
                }
            }
            qWarning() << "visual-test: capture failed";
            QCoreApplication::exit(2);
        });
    }
#endif
    #ifndef QT_NO_DEBUG
    qDebug() << "--------- Startup time:" << timer.elapsed() << "milliseconds";
    #endif

    return app.exec();
}
