#include <QImage>
#include "platform.h"
#include <QCoreApplication>
#include <qnativeinterface.h>
#include <QtCore/private/qandroidextras_p.h>

//platform::platform(QObject *parent)
//    : QObject{parent}
//{

//}

/*
 these are JNI functions called from java
*/

void onPackagesChanged(JNIEnv /* *env */, jobject /* self */)
{
    QMetaObject::invokeMethod(&platform::instance(), "packagesChanged", Qt::AutoConnection);
}

// called on JNI LOAD, register native methods to corresponding classes
jint JNICALL JNI_OnLoad(JavaVM* vm, void*)
{
    JNIEnv* env;

    qDebug("JNI_OnLoad 1");

    if (vm->GetEnv(reinterpret_cast<void**>(&env), JNI_VERSION_1_6) != JNI_OK)
        return JNI_ERR;

    // get main receiver class
    QJniObject receiver = QJniObject("com/momosLab/momosLauncher/PackagesChangedReceiver");
    jclass receiverClass = env->GetObjectClass(receiver.object<jobject>());
    if (!receiverClass)
    {
        // this should never happen
        qWarning() << "receiver class found!";
        return JNI_ERR;
    }
    qDebug("JNI_OnLoad 2");
    // register native methods
    JNINativeMethod packagesMethods[] {{ "onPackagesChanged", "()V", reinterpret_cast<void *>(onPackagesChanged) }};
    env->RegisterNatives(receiverClass, packagesMethods, sizeof(packagesMethods) / sizeof(packagesMethods[0]));
    env->DeleteLocalRef(receiverClass);
    qDebug("JNI_OnLoad 3");
    return JNI_VERSION_1_6;
}

// get application list from java and convert to QVariantList format that can be used directly in QML
QVariantList platform::applicationList()
{
    QVariantList appList;
    qDebug("applicationList 1");
#ifdef Q_OS_ANDROID

    QJniObject activity = QNativeInterface::QAndroidApplication::context();

    QJniObject  applications = activity.callObjectMethod("applicationList", "()Ljava/util/Map;");
    auto entriesSet = applications.callObjectMethod("entrySet", "()Ljava/util/Set;");
    auto entriesSetIterator = entriesSet.callObjectMethod("iterator", "()Ljava/util/Iterator;");
    qDebug("applicationList 2");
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
    qDebug("applicationList 3");
#endif

    return appList;
}

// launch application by package name
void platform::launchApplication(const QString &packageName)
{
    qDebug("launchApplication 1");
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();
    qDebug("launchApplication 2");

    qDebug()<<"activity.className()"<<activity.className();
    qDebug()<<"activity.isValid()"<<activity.isValid();
    qDebug()<<"activity.toString()"<<activity.toString();
    qDebug()<<"<<isActivityContext()"<<QNativeInterface::QAndroidApplication::isActivityContext();

    //QJniEnvironment env;
    //jclass javaClass = env.findClass("hr/envizia/letihome/LetiHome");
    //QJniObject classObject(javaClass);


    activity.callMethod<void>(
                //"hr/envizia/letihome/LetiHome",
                "launchApplication",
                "(Ljava/lang/String;)V",
                QJniObject::fromString(packageName).object<jstring>());

    //QJniObject::runOnAndroidThread([]{
    //        QJniObject myJavaObject("com/ieio/finger/Finger");
    //        myJavaObject.callMethod<void>("callNative","()V");
    //    });

    qDebug("launchApplication 3");
#else

    Q_UNUSED(packageName);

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

// return if system clock is in 24 hour format
bool platform::is24HourFormat()
{
#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();

    return activity.callMethod<jboolean>("is24HourFormat");

#endif

    return true;
}

void platform::sendCode(int code)
{
    QJniObject::callStaticMethod<void>("com/momosLab/keyScan/KeyAccessibilityService", "setCode", "(I)V", code);
}
