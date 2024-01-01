#include "iconprovider.h"

#if defined(Q_OS_ANDROID)
//#include <QtAndroidExtras>
//#include <QtAndroid>
#include <QCoreApplication>
#include <qnativeinterface.h>
#include <QtCore/private/qandroidextras_p.h>
#else
#include <QRandomGenerator>
#include <QFileIconProvider>
#endif

ImageProvider::ImageProvider()
    : QQuickImageProvider(QQuickImageProvider::Image)
{
}
QImage ImageProvider::requestImage(const QString &id, QSize *size, const QSize &requestedSize)
{
    Q_UNUSED(size);
    Q_UNUSED(requestedSize);

    return getApplicationIcon(id);
}

QImage ImageProvider::getApplicationIcon(const QString &packageName)
{
    QImage image;

#ifdef Q_OS_ANDROID
    QJniObject activity = QNativeInterface::QAndroidApplication::context();

    QJniObject appIcon = activity.callObjectMethod("getApplicationIcon",
    "(Ljava/lang/String;)[B",
    QJniObject::fromString(packageName).object<jstring>());

    QJniEnvironment env;
    jbyteArray iconDataArray = appIcon.object<jbyteArray>();

    if (!iconDataArray)
    {
        qWarning() << Q_FUNC_INFO << "No icon data";

        return image;
    }

    jsize iconSize = env->GetArrayLength(iconDataArray);

    if (iconSize > 0)
    {
        jbyte *icon = env->GetByteArrayElements(iconDataArray, 0);
        image = QImage(QImage::fromData((uchar *)icon, iconSize, "PNG"));
        env->ReleaseByteArrayElements(iconDataArray, icon, JNI_ABORT);
    }

#elif defined(Q_OS_MAC)
    // Create a QFileIconProvider
    QFileIconProvider iconProvider;

    // Get the icon for the application with the given package name
    // qDebug()<<"packageName";
    QIcon icon = iconProvider.icon(QFileInfo("/Applications/" + packageName));

    // Convert the QIcon to a QPixmap
    // QPixmap pixmap = icon.pixmap(icon.availableSizes().first());
    QList<QSize> sizes = icon.availableSizes();
    if (!sizes.isEmpty()) {
        QPixmap pixmap = icon.pixmap(sizes.first());
        // Convert the QPixmap to a QImage
        QImage img = pixmap.toImage();
        image = img;
    }
// #else
//     Q_UNUSED(packageName);
//     QImage img(100, 100, QImage::Format_RGB32);
//     // img.fill(Qt::red);
//     // Generate random RGB values
//     int r = QRandomGenerator::global()->bounded(256);
//     int g = QRandomGenerator::global()->bounded(256);
//     int b = QRandomGenerator::global()->bounded(256);

//     // Fill the image with the random color
//     img.fill(QColor(r, g, b));

//     image = img;

#endif
    return image;
}
