#ifndef PLATFORM_H
#define PLATFORM_H

#include <QObject>
#include <QPointer>
#include <QQmlApplicationEngine>

class platform : public QObject
{
    Q_OBJECT

public slots:

        // get application list from java and convert to QVariantList format that can be used directly in QML
        QVariantList applicationList();

        // launch application by package name
        void launchApplication(const QString &packageName);

        // open wallpaper picker menu
        //void pickWallpaper();

        // launch application by package name
        void launchSettings();

        // return if system clock is in 24 hour format
        bool is24HourFormat();

        void sendCode(int code);

public:

    // singleton, so we can propagate notifications from java
    static platform &instance()
    {
        static platform platform;
        return platform;
    }

signals:
    // signal when packages have changed (installed/uninstalled)
    void packagesChanged(const QString &packageName);


private:
};

#endif // PLATFORM_H
