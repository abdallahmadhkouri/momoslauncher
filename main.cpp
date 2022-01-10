#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#if defined(Q_OS_ANDROID)
#include "platform.h"
#include "iconprovider.h"
#endif

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    QQmlApplicationEngine engine;
    #if defined(Q_OS_ANDROID)
    engine.addImageProvider(QLatin1String("icon"), new ImageProvider());
    engine.rootContext()->setContextProperty("__platform", &platform::instance());
    #endif


    const QUrl url(u"qrc:/momosLauncher/main.qml"_qs);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);
    engine.load(url);

    return app.exec();
}
