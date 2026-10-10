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


    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("momoslaunchermain", "Main");

    #ifndef QT_NO_DEBUG
    qDebug() << "--------- Startup time:" << timer.elapsed() << "milliseconds";
    #endif

    return app.exec();
}
