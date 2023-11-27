#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

#if defined(Q_OS_ANDROID)
#include "src/platform.h"
#include "src/iconprovider.h"
#endif

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    app.setOrganizationName("Momos Company");
    app.setOrganizationDomain("somecompany.com");
    app.setApplicationName("Amazing Application");

    QQmlApplicationEngine engine;
    #if defined(Q_OS_ANDROID)
    engine.addImageProvider(QLatin1String("icon"), new ImageProvider());
    engine.rootContext()->setContextProperty("__platform", &platform::instance());
    #endif

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
    engine.loadFromModule("momoslaunchermain", "Main");

    return app.exec();
}
