#include <QImage>
#include "platform.h"
#include <QCoreApplication>
#include <qnativeinterface.h>
#include <QtCore/private/qandroidextras_p.h>
#include <QJniObject>
#include <QJniEnvironment>

// return if accessibility is enabled
bool platform::isAccessEnabled()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    return activity.callMethod<jboolean>("isAccessEnabled");
#endif
}

// Add JNIEnv* and jobject parameters to match the JNI function signature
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

    return JNI_VERSION_1_6;
}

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
#else

    Q_UNUSED(packageName);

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
    QJniObject::callStaticMethod<void>("com/momosLab/keyScan/KeyAccessibilityService", "setCode", "(I)V", code);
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

#else

    Q_UNUSED(packageName);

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
#else

    Q_UNUSED(packageName);

#endif

}

void platform::stopFullStartuptrace()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    activity.callMethod<void>("stopFullStartuptrace");
#endif
}
