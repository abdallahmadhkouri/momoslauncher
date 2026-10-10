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
#include <QPair>
#include <QSettings>
#include <QTimer>
#include <QVariant>
#include <QVector>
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
        // Wait for the first frames to settle, then walk the app and photograph it.
        // The delay is generous on purpose: a capture that fires too early photographs
        // an empty window, and a false alarm costs more than three seconds of a machine
        // nobody is watching.
        //
        // A frame is never saved directly after a fixed delay: async content (app icons
        // through image://icon, remote images) can still be missing from it — this is
        // exactly how the intermittent "half-empty dock" flake appeared. For every
        // scene we instead grab repeatedly and save only once two consecutive frames
        // are identical (content settled), with a hard cap so a blinking animation can
        // never stall the run forever. Scenes beyond 0 are opened by Main.qml's
        // __captureScene(): the app drives its own overlays, the runner just watches.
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

        // State for the capture walk, heap-allocated and intentionally never freed: the
        // timers below fire after this block — during app.exec() — so block-scope
        // captures would dangle (learned the hard way: SIGBUS). The process exits
        // right after the capture, so the small leak is intentional and harmless.
        struct Settler {
            QQmlApplicationEngine *engine = nullptr;
            QString dir;
            int settleIntervalMs = 400;
            int maxExtraGrabs = 16; // ≈ 6.4 s of settling per scene
            QImage prev;
            int scene = 0;
            int inSceneGrabs = 0;
            // The walk: (QML scene index, file name). Scene 0 is the clean home; each
            // further entry opens one overlay through __captureScene().
            QVector<QPair<int, QString>> scenes = {
                {0, QStringLiteral("01-home")},
                {1, QStringLiteral("02-settings")},
                {2, QStringLiteral("03-drawer")},
                {3, QStringLiteral("04-widgets")},
            };

            QObject *rootObject() const {
                const auto roots = engine->rootObjects();
                return roots.isEmpty() ? nullptr : roots.first();
            }

            bool goToScene(int index) const {
                QObject *root = rootObject();
                if (!root)
                    return false;
                return QMetaObject::invokeMethod(root, "__captureScene",
                                                 Q_ARG(QVariant, QVariant(index)));
            }

            QImage grabFrame() const {
                const auto roots = engine->rootObjects();
                for (QObject *root : roots) {
                    if (auto *window = qobject_cast<QQuickWindow *>(root))
                        return window->grabWindow();
                }
                return QImage();
            }

            void saveCurrent(const QImage &frame, const QString &note) {
                const QString path = dir + QStringLiteral("/") + scenes[scene].second
                                     + QStringLiteral(".png");
                if (frame.isNull() || !frame.save(path)) {
                    qWarning() << "visual-test: capture failed for" << scenes[scene].second;
                    QCoreApplication::exit(2);
                    return;
                }
                qInfo() << "visual-test: saved" << path
                        << QStringLiteral("%1x%2").arg(frame.width()).arg(frame.height())
                        << note;
                advance();
            }

            void advance() {
                ++scene;
                if (scene >= scenes.size()) {
                    QCoreApplication::exit(0);
                    return;
                }
                prev = QImage();
                inSceneGrabs = 0;
                if (!goToScene(scenes[scene].first))
                    qWarning() << "visual-test: __captureScene failed for scene" << scene;
                QTimer::singleShot(settleIntervalMs, QCoreApplication::instance(),
                                   [this]() { step(); });
            }

            void step() {
                const QImage current = grabFrame();
                if (!current.isNull() && !prev.isNull() && current == prev) {
                    saveCurrent(current, QStringLiteral("(settled)"));
                    return;
                }
                if (inSceneGrabs >= maxExtraGrabs) {
                    // Never achieved two identical frames: save the freshest anyway and go on.
                    saveCurrent(current.isNull() ? prev : current,
                                QStringLiteral("(settle cap hit — saved anyway)"));
                    return;
                }
                ++inSceneGrabs;
                prev = current;
                QTimer::singleShot(settleIntervalMs, QCoreApplication::instance(),
                                   [this]() { step(); });
            }
        };

        auto *settler = new Settler;
        settler->engine = &engine;
        settler->dir = QString::fromLocal8Bit(shotDir);
        QTimer::singleShot(delayMs, &app, [settler]() { settler->goToScene(0); settler->step(); });
    }
#endif
    #ifndef QT_NO_DEBUG
    qDebug() << "--------- Startup time:" << timer.elapsed() << "milliseconds";
    #endif

    return app.exec();
}
