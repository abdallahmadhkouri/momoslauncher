#include <QImage>
#include "platform.h"
#include <QCoreApplication>
#include <QGuiApplication>
#include <QInputMethod>
#ifdef Q_OS_ANDROID
#include <qnativeinterface.h>
#include <QJniObject>
#include <QJniEnvironment>
#elif defined(Q_OS_MAC)
#include <QDir>
#include <QProcess>
#endif

// return if accessibility is enabled
bool platform::isAccessEnabled()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    return activity.callMethod<jboolean>("isAccessEnabled");
#endif
}

#ifdef Q_OS_ANDROID
// Add JNIEnv* and jobject parameters to match the JNI function signature
// Java -> C++: the native city field changed on every keystroke.
void onCityTextChanged(JNIEnv *env, jobject /* this */, jstring text)
{
    const char *nativeString = env->GetStringUTFChars(text, 0);
    QString t = QString::fromUtf8(nativeString);
    env->ReleaseStringUTFChars(text, nativeString);
    QMetaObject::invokeMethod(&platform::instance(), "cityTextChanged", Qt::AutoConnection, Q_ARG(QString, t));
    QMetaObject::invokeMethod(&platform::instance(), "textInputChanged", Qt::AutoConnection, Q_ARG(QString, t));
}

// Java -> C++: DOWN/OK pressed on the native field.
void onCityInputDone(JNIEnv * /*env*/, jobject /* this */)
{
    QMetaObject::invokeMethod(&platform::instance(), "cityInputDone", Qt::AutoConnection);
    QMetaObject::invokeMethod(&platform::instance(), "textInputDone", Qt::AutoConnection);
}

// Java -> C++: BACK pressed while the native field holds Android's focus.
// It is reported separately because the two mean different things: "done" moves on inside
// the pane, "back" must be able to leave it.
void onCityInputBack(JNIEnv * /*env*/, jobject /* this */)
{
    QMetaObject::invokeMethod(&platform::instance(), "cityInputDone", Qt::AutoConnection);
    QMetaObject::invokeMethod(&platform::instance(), "textInputDone", Qt::AutoConnection);
    QMetaObject::invokeMethod(&platform::instance(), "textInputBack", Qt::AutoConnection);
}

// Java -> C++: a D-pad key the Activity forwarded because the QML popup owns the screen
// and Android has no focused view to deliver it to.
void onPickerKey(JNIEnv * /*env*/, jobject /* this */, jint keyCode)
{
    QMetaObject::invokeMethod(&platform::instance(), "pickerKey", Qt::AutoConnection,
                              Q_ARG(int, static_cast<int>(keyCode)));
}

void onPackagesChanged(JNIEnv *env, jobject /* this */, jstring packageName)
{
    // Convert jstring to QString
    const char *nativeString = env->GetStringUTFChars(packageName, 0);
    QString package = QString::fromUtf8(nativeString);
    env->ReleaseStringUTFChars(packageName, nativeString);

    // Emit the signal with the package name
    QMetaObject::invokeMethod(&platform::instance(), "packagesChanged", Qt::AutoConnection, Q_ARG(QString, package));
}


// called on JNI LOAD, register native methods to corresponding classes
jint JNICALL JNI_OnLoad(JavaVM* vm, void*)
{
    QJniEnvironment env;

    //  register native methods
    const JNINativeMethod methods[] {
        { "onPackagesChanged", "(Ljava/lang/String;)V", reinterpret_cast<void *>(onPackagesChanged)}
    };

    env.registerNativeMethods("com/momosLab/momosLauncher/PackagesChangedReceiver", methods, std::size(methods));

    // the native city field lives in the activity, so its callbacks register there
    const JNINativeMethod cityMethods[] {
        { "onCityTextChanged", "(Ljava/lang/String;)V", reinterpret_cast<void *>(onCityTextChanged) },
        { "onCityInputDone", "()V", reinterpret_cast<void *>(onCityInputDone) },
        { "onCityInputBack", "()V", reinterpret_cast<void *>(onCityInputBack) },
        { "onPickerKey", "(I)V", reinterpret_cast<void *>(onPickerKey) }
    };

    env.registerNativeMethods("com/momosLab/momosLauncher/Launcher", cityMethods, std::size(cityMethods));

    return JNI_VERSION_1_6;
}
#endif

// get application list from java and convert to QVariantList format that can be used directly in QML
QVariantList platform::applicationList()
{
    QVariantList appList;
#ifdef Q_OS_ANDROID

    QJniObject activity = QNativeInterface::QAndroidApplication::context();

    QJniObject  applications = activity.callObjectMethod("applicationList", "()Ljava/util/Map;");
    auto entriesSet = applications.callObjectMethod("entrySet", "()Ljava/util/Set;");
    auto entriesSetIterator = entriesSet.callObjectMethod("iterator", "()Ljava/util/Iterator;");
    while (entriesSetIterator.callMethod<jboolean>("hasNext"))
    {
        auto entry = entriesSetIterator.callObjectMethod("next", "()Ljava/lang/Object;");
        auto packageName = entry.callObjectMethod("getKey", "()Ljava/lang/Object;").toString();
        auto applicationName = entry.callObjectMethod("getValue", "()Ljava/lang/Object;").toString();

        QVariantMap data;
        data["packageName"] = packageName;
        data["applicationName"] = applicationName;
        appList.append(data);
    }
#elif defined(Q_OS_MAC)
    QDir directory("/Applications");
    QStringList macAppList = directory.entryList(QStringList() << "*.app", QDir::Dirs);

    for(const QString &appName : macAppList) {
        QString appNameCopy = appName;
        appNameCopy.remove(".app");

        QVariantMap data;
        data["packageName"] = appName;
        data["applicationName"] = appNameCopy;
        appList.append(data);
    }
#endif

    return appList;
}

// launch application by package name
void platform::launchApplication(const QString &packageName)
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>(
        //"hr/envizia/letihome/LetiHome",
        "launchApplication",
        "(Ljava/lang/String;)V",
        QJniObject::fromString(packageName).object<jstring>());
#elif defined(Q_OS_MAC)
    QProcess::startDetached("open", QStringList() << "-a" << packageName);
#endif
}


// launch system settings by package name
void platform::launchAccessibilitySettings()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    int sdkVersion = QNativeInterface::QAndroidApplication::sdkVersion();
    if (sdkVersion>=33)
        activity.callMethod<void>("launchAccessibilitySettings");
    else
        activity.callMethod<void>("launchSettings");
#endif
}

// launch system settings by package name
void platform::launchSettings()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("launchSettings");
#endif
}

void platform::sendCode(int code)
{
    #ifdef Q_OS_ANDROID
    QJniObject::callStaticMethod<void>("com/momosLab/keyScan/KeyAccessibilityService", "setCode", "(I)V", code);
    #endif
}

void platform::crashlyticsSetCustomKey(const QString &property, const QString &value)
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();

    activity.callMethod<void>(
        "crashlyticsSetCustomKey",
        "(Ljava/lang/String;Ljava/lang/String;)V",
        QJniObject::fromString(property).object<jstring>(),
        QJniObject::fromString(value).object<jstring>());
#endif
}

void platform::crashlyticsLog(const QString &message)
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>(
        "crashlyticsLog",
        "(Ljava/lang/String;)V",
        QJniObject::fromString(message).object<jstring>());
#endif

}

void platform::stopFullStartuptrace()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("stopFullStartuptrace");
#endif
}

// The system keyboard. On a TV nothing raises the IME by itself: there is no tap to
// bring it up, and a remote cannot summon it, so a focused TextField sat empty with no
// way to type. The city field asks for it when it takes focus.
void platform::showKeyboard()
{
    // Qt's own input-method call, on every platform. On Android it is what creates the
    // InputConnection the IME needs and then raises it; asking Android directly does
    // nothing here, because a Qt window is not a text editor and showSoftInput has no
    // connection to attach to (measured on the Mi Box: the IME never appeared).
    QGuiApplication::inputMethod()->show();
}

void platform::hideKeyboard()
{
    QGuiApplication::inputMethod()->hide();
#ifdef Q_OS_ANDROID
    // The IME was toggled in by forceSystemKeyboard; Qt's hide does not always close it.
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("hideKeyboard");
#endif
}

void platform::forceSystemKeyboard()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("showKeyboard");
#endif
}

void platform::openCityInput(const QString &initial, double x, double y, double w, double h)
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("openCityInput",
                              "(Ljava/lang/String;FFFF)V",
                              QJniObject::fromString(initial).object<jstring>(),
                              (jfloat)x, (jfloat)y, (jfloat)w, (jfloat)h);
#else
    Q_UNUSED(initial)
    Q_UNUSED(x)
    Q_UNUSED(y)
    Q_UNUSED(w)
    Q_UNUSED(h)
#endif
}

void platform::closeCityInput()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("closeCityInput");
#endif
}

// Same editor, generic name — the channel search shares it with the city field.
void platform::openTextInput(const QString &initial, double x, double y, double w, double h)
{
    openCityInput(initial, x, y, w, h);
}

void platform::closeTextInput()
{
    closeCityInput();
}

void platform::setPickerKeyCapture(bool on)
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("setPickerKeyCapture", "(Z)V", on);
#else
    Q_UNUSED(on)
#endif
}

// Resolve, then pin: the Java side asks the PackageManager which app claims this URL on
// this device and starts it with setPackage(). False = nothing claims it.
bool platform::openYouTubeUrl(const QString &url)
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    return activity.callMethod<jboolean>("openYouTubeUrl",
                                         "(Ljava/lang/String;)Z",
                                         QJniObject::fromString(url).object<jstring>());
#else
    Q_UNUSED(url)
    return false;
#endif
}

bool platform::isPackageInstalled(const QString &packageName)
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    return activity.callMethod<jboolean>("isPackageInstalled",
                                         "(Ljava/lang/String;)Z",
                                         QJniObject::fromString(packageName).object<jstring>());
#else
    Q_UNUSED(packageName)
    return false;
#endif
}
