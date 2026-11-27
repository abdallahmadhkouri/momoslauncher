#include <QDir>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

#ifndef QT_NO_DEBUG
#include <QElapsedTimer>
#endif

#ifdef Q_OS_MACOS
#include <QDebug>
#include <QQuickWindow>> //only for gammaray (doesn't support Metal)
#endif

// #if defined(Q_OS_ANDROID)
// #endif

#ifdef ISLAMIC_TIMES_AVAILABLE
#include "services/IslamicTimesBridge.h"
#endif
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

    QQmlApplicationEngine engine;

    // #if defined(Q_OS_ANDROID)
    // #endif

    engine.addImageProvider(QLatin1String("icon"), new ImageProvider());
    engine.rootContext()->setContextProperty("__platform", &platform::instance());

#ifdef ISLAMIC_TIMES_AVAILABLE
    // Arabic display fonts ship inside the widgets module's resources
    const QDir fonts(QStringLiteral(":/qt/qml/widgets/islamicCommon/fonts"));
    for (const QString &file : fonts.entryList({ QStringLiteral("*.ttf") }, QDir::Files))
        QFontDatabase::addApplicationFont(fonts.filePath(file));

    // One day, published as data. The tiles read it; nothing in QML talks to the
    // network or holds prayer logic.
    auto *islamicTimes = new IslamicTimesBridge(&app);
    engine.rootContext()->setContextProperty(QStringLiteral("islamicTimes"), islamicTimes);
    engine.rootContext()->setContextProperty(QStringLiteral("dayData"), QVariantMap());
    QObject::connect(islamicTimes, &IslamicTimesBridge::dayChanged, &engine,
                     [&engine](const QVariantMap &day) {
                         engine.rootContext()->setContextProperty(QStringLiteral("dayData"), day);
                     });
#endif // ISLAMIC_TIMES_AVAILABLE


    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("momoslaunchermain", "Main");

    #ifndef QT_NO_DEBUG
    qDebug() << "--------- Startup time:" << timer.elapsed() << "milliseconds";
    #endif

    return app.exec();
}
