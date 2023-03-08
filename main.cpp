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

    const QUrl url(u"qrc:momoslab/imports/launcher/main.qml"_qs);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated,
                     &app, [url](QObject *obj, const QUrl &objUrl) {
        if (!obj && url == objUrl)
            QCoreApplication::exit(-1);
    }, Qt::QueuedConnection);

    //TODO: why? the second is usefull for Android
//    engine.addImportPath(QCoreApplication::applicationDirPath() + "/qml");
    engine.addImportPath(":/momoslab/imports");

    engine.load(url);

    return app.exec();
}
