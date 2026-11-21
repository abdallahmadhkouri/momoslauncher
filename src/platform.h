#ifndef PLATFORM_H
#define PLATFORM_H

#include <QObject>
#include <QPointer>
#include <QQmlApplicationEngine>

class platform : public QObject
{
    Q_OBJECT

public slots:
    // return if accessibility is enabled
    bool isAccessEnabled();

    // get application list from java and convert to QVariantList format that can be used directly in QML
    QVariantList applicationList();

    // launch application by package name
    void launchApplication(const QString &packageName);

    // open wallpaper picker menu
    //void pickWallpaper();
    void launchAccessibilitySettings();

    // launch application by package name
    void launchSettings();

    void sendCode(int code);

    // launch application by package name
    void crashlyticsSetCustomKey(const QString &property, const QString &value);

    // launch application by package name
    void crashlyticsLog(const QString &message);

    // stop the startup trace from qml
    void stopFullStartuptrace();

    // raise / dismiss the system keyboard (the Android IME, e.g. Gboard)
    void showKeyboard();
    void hideKeyboard();

    // second attempt: ask Android itself to display the IME, once Qt owns the
    // input connection (it does nothing on its own - measured on the Mi Box)
    void forceSystemKeyboard();

    // A real Android EditText behind the city field. Qt hands the IME an EditorInfo
    // with inputType NULL (measured: Gboard starts its input view and draws nothing),
    // so typing has to happen in a native editor. Fractions of the screen, so the two
    // sides do not have to agree on pixels.
    void openCityInput(const QString &initial, double x, double y, double w, double h);
    void closeCityInput();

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

    // the native text field's content changed (every keystroke)
    void cityTextChanged(const QString &text);

    // the user pressed DOWN/OK on the native field: leave it for the suggestions
    void cityInputDone();


private:
};

#endif // PLATFORM_H
