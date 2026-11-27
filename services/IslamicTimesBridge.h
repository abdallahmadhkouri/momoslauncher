#pragma once

#ifdef ISLAMIC_TIMES_AVAILABLE

#include "core/HijriYear.h"
#include "core/Types.h"
#include "providers/IqamahClient.h"

#include <QDateTime>
#include <memory>
#include <QObject>
#include <QVariantMap>

// Owns the library inside the launcher: one cache, one client, one day. It fetches
// and parses on a worker thread, never on the GUI thread, and republishes the day as
// a plain map so the tiles stay free of C++.
class IslamicTimesBridge : public QObject
{
    Q_OBJECT
    Q_DISABLE_COPY(IslamicTimesBridge)

public:
    explicit IslamicTimesBridge(QObject *parent = nullptr);
    ~IslamicTimesBridge() override;

    // Called by QML when the chosen city is known (or changes).
    Q_INVOKABLE void refresh(double latitude, double longitude);
    Q_INVOKABLE void refreshIfStale();

signals:
    void dayChanged(const QVariantMap &day);
    void failed(const QString &why);

private:
    void publish();
    QVariantMap buildMap(const QDateTime &now) const;

    struct Impl;
    Impl *d = nullptr;   // owned; complete type lives in the .cpp

    islamic::PrayerDay m_day;
    islamic::MethodPreset m_method;
    islamic::MosqueInfo m_mosque;
    islamic::HijriYear m_hijriYear;
    QString m_notice;
    double m_lat = 0;
    double m_lon = 0;
    bool m_haveLocation = false;
    QDateTime m_fetchedAt;
};

#endif // ISLAMIC_TIMES_AVAILABLE
