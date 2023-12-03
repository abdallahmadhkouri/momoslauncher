#include "appsmodel.h"

//AppsModel::AppsModel(QObject *parent)
//    : QAbstractListModel(parent) {
//}

AppsModel::AppsModel(QObject *parent)
    : QAbstractListModel(parent) {
    connect(this, &AppsModel::dataChanged, this, &AppsModel::saveModel);
    connect(this, &AppsModel::rowsInserted, this, &AppsModel::saveModel);
    connect(this, &AppsModel::rowsRemoved, this, &AppsModel::saveModel);
    connect(this, &AppsModel::rowsMoved, this, &AppsModel::saveModel);
    connect(this, &AppsModel::modelReset, this, &AppsModel::saveModel);
    loadModel(); // Load the model data at startup
    if (m_apps.isEmpty() ) {
        beginInsertRows(QModelIndex(), m_apps.count(), m_apps.count());
        m_apps.append(defaultItem);
        endInsertRows();
    }
}

int AppsModel::rowCount(const QModelIndex &parent) const {
    if (parent.isValid())
        return 0;
    return m_apps.count();
}

QVariant AppsModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_apps.count())
        return QVariant();

    const AppItem &item = m_apps.at(index.row());
    switch (role) {
    case ApplicationNameRole:
        return item.applicationName;
    case PackageNameRole:
        return item.packageName;
    default:
        return QVariant();
    }
}

QHash<int, QByteArray> AppsModel::roleNames() const {
    QHash<int, QByteArray> roles;
    roles[ApplicationNameRole] = "applicationName";
    roles[PackageNameRole] = "packageName";
    return roles;
}

QVariantMap AppsModel::get(int index) const {
    QVariantMap map;
    if (index >= 0 && index < m_apps.count()) {
        const AppItem &item = m_apps.at(index);
        map["applicationName"] = item.applicationName;
        map["packageName"] = item.packageName;
    }
    return map;
}

//void AppsModel::append(const QString &applicationName, const QString &packageName) {
//    const int index = m_apps.count();
//    beginInsertRows(QModelIndex(), index, index);
//    m_apps.append({applicationName, packageName});
//    endInsertRows();
//}

void AppsModel::append(const QVariantMap &data) {
    const int index = m_apps.count();
    beginInsertRows(QModelIndex(), index, index);
    AppItem item;
    item.applicationName = data.value("applicationName").toString();
    item.packageName = data.value("packageName").toString();
    m_apps.append(item);
    endInsertRows();
}

void AppsModel::remove(int index, int count) {
    if (index < 0 || count <= 0 || index + count > m_apps.count()) {
        return; // Optionally, handle invalid ranges as needed
    }

    beginRemoveRows(QModelIndex(), index, index + count - 1);
    for (int i = 0; i < count; ++i) {
        m_apps.removeAt(index);
    }
    endRemoveRows();
}

void AppsModel::move(int fromIndex, int toIndex, int count) {
    if (count <= 0 || fromIndex < 0 || toIndex < 0 || fromIndex == toIndex ||
        fromIndex + count > m_apps.count() || toIndex + count > m_apps.count()) {
        return; // Optionally, handle invalid ranges and no-op moves as needed
    }

    if (!beginMoveRows(QModelIndex(), fromIndex, fromIndex + count - 1, QModelIndex(), toIndex > fromIndex ? toIndex + count : toIndex)) {
        return; // Move operation is not valid, return without moving
    }

    if (fromIndex < toIndex) {
        for (int i = 0; i < count; ++i) {
            m_apps.move(fromIndex, toIndex + count - 1);
        }
    } else {
        for (int i = 0; i < count; ++i) {
            m_apps.move(fromIndex + i, toIndex + i);
        }
    }

    endMoveRows();
}


void AppsModel::insert(int index, const QVariantMap &data) {
    if (index < 0 || index > m_apps.count()) {
        return; // Optionally, handle the out-of-range index as needed
    }

    AppItem item;
    item.applicationName = data.value("applicationName").toString();
    item.packageName = data.value("packageName").toString();

    beginInsertRows(QModelIndex(), index, index);
    m_apps.insert(index, item);
    endInsertRows();
}

void AppsModel::clear() {
    if (!m_apps.isEmpty()) {
        beginRemoveRows(QModelIndex(), 0, m_apps.count() - 1);
        m_apps.clear();
        endRemoveRows();
    }
}

void AppsModel::loadModel() {
    QSettings settings;
    int size = settings.beginReadArray("apps");
    for (int i = 0; i < size; ++i) {
        settings.setArrayIndex(i);
        AppItem item;
        item.applicationName = settings.value("applicationName").toString();
        item.packageName = settings.value("packageName").toString();
        m_apps.append(item);
    }
    settings.endArray();
}

void AppsModel::saveModel() {
    QSettings settings;
    settings.beginWriteArray("apps");

    for (int i = 0; i < m_apps.size(); ++i) {
        settings.setArrayIndex(i);
        settings.setValue("applicationName", m_apps.at(i).applicationName);
        settings.setValue("packageName", m_apps.at(i).packageName);
    }

    settings.endArray();
}
