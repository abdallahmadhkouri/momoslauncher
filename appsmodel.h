#ifndef APPSMODEL_H
#define APPSMODEL_H
#include <QAbstractListModel>
#include <QList>
#include <QHash>
#include <QByteArray>
#include <QtCore/qobject.h>
#include <QtQmlIntegration/qqmlintegration.h>
#include <QSettings>


class AppItem {
public:
    QString applicationName;
    QString packageName;
};

class AppsModel : public QAbstractListModel {
    Q_OBJECT
    QML_ELEMENT

public:
    enum AppRoles {
        ApplicationNameRole = Qt::UserRole + 1,
        PackageNameRole
    };

    AppsModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

//    Q_INVOKABLE void append(const QString &applicationName, const QString &packageName);
    Q_INVOKABLE QVariantMap get(int index) const;
    Q_INVOKABLE void append(const QVariantMap &data);
    Q_INVOKABLE void insert(int index, const QVariantMap &data);
    Q_INVOKABLE void remove(int index, int count);
    Q_INVOKABLE void move(int fromIndex, int toIndex, int count);
    Q_INVOKABLE void clear();
    void loadModel();
    void saveModel();

private:
    QList<AppItem> m_apps;
    const AppItem defaultItem = {"Add application", "plus"};

};

#endif // APPSMODEL_H
