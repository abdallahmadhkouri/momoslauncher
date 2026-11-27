#ifdef ISLAMIC_TIMES_AVAILABLE
#include "IslamicTimesBridge.h"

#include "chain/IslamicTimes.h"
#include "core/DayRules.h"
#include "core/EventCalendar.h"
#include "core/HijriYear.h"
#include "core/PrayerStateMachine.h"
#include "net/QNetworkTransport.h"
#include "providers/IqamahParser.h"
#include "store/PayloadCache.h"

#include <QMetaObject>
#include <QRunnable>
#include <QThreadPool>
#include <QTimer>

using namespace islamic;

namespace {

QString clock(const QTime &time)
{
    return time.isValid() ? time.toString(QStringLiteral("HH:mm")) : QString();
}

QString stateName(PrayerState state)
{
    switch (state) {
    case PrayerState::WaitingAdhan: return QStringLiteral("waitingAdhan");
    case PrayerState::WaitingIqama: return QStringLiteral("waitingIqama");
    case PrayerState::InPrayer: return QStringLiteral("inPrayer");
    case PrayerState::Idle: break;
    }
    return QStringLiteral("idle");
}

QString rowState(const Prayer &prayer, const QDateTime &now, int windowMinutes)
{
    const QDateTime adhan(QDate(now.date()), prayer.adhan);
    const QDateTime iqama(QDate(now.date()), prayer.iqama);
    if (!adhan.isValid())
        return QStringLiteral("absent");
    if (now < adhan)
        return QStringLiteral("later");
    if (prayer.hasIqama() && iqama.isValid() && now < iqama)
        return QStringLiteral("waitingIqama");
    const QDateTime start = prayer.hasIqama() && iqama.isValid() ? iqama : adhan;
    return start.secsTo(now) <= windowMinutes * 60 ? QStringLiteral("inPrayer")
                                                   : QStringLiteral("passed");
}

} // namespace

struct IslamicTimesBridge::Impl {
    QNetworkTransport transport;
    PayloadCache cache;
    IqamahClient client{ &transport };
    IslamicTimes times{ &client, &cache };
};

IslamicTimesBridge::IslamicTimesBridge(QObject *parent)
    : QObject(parent), d(new Impl())
{
    auto *ticker = new QTimer(this);
    ticker->setInterval(1000);
    connect(ticker, &QTimer::timeout, this, [this] {
        if (m_day.isValid())
            publish();
    });
    ticker->start();

    // A mosque republishes daily and may change its jamaa at any hour; six hours is
    // the policy the library documents.
    auto *refresher = new QTimer(this);
    refresher->setInterval(6 * 3600 * 1000);
    connect(refresher, &QTimer::timeout, this, &IslamicTimesBridge::refreshIfStale);
    refresher->start();
}

IslamicTimesBridge::~IslamicTimesBridge() { delete d; }

void IslamicTimesBridge::refresh(double latitude, double longitude)
{
    if (!qIsFinite(latitude) || !qIsFinite(longitude))
        return;
    if (qFuzzyCompare(latitude + 1.0, 1.0) && qFuzzyCompare(longitude + 1.0, 1.0))
        return;

    m_lat = latitude;
    m_lon = longitude;
    m_haveLocation = true;

    // The fetch can take seconds on a bad network. It runs on the pool and comes
    // back through a queued call, so the first frame is never blocked by it.
    QThreadPool::globalInstance()->start(QRunnable::create([this, latitude, longitude] {
        const DayResult result = d->times.dayFor(latitude, longitude, QDate::currentDate(), true);
        QMetaObject::invokeMethod(this, [this, result] {
            if (!result.ok()) {
                emit failed(result.notice.isEmpty() ? QStringLiteral("no times") : result.notice);
                return;
            }
            m_day = result.day;
            m_hijriYear = result.hijriYear;
            m_method = result.method;
            m_mosque = result.mosque;
            m_notice = result.notice;
            m_fetchedAt = QDateTime::currentDateTime();
            publish();
        }, Qt::QueuedConnection);
    }));
}

void IslamicTimesBridge::refreshIfStale()
{
    if (!m_haveLocation)
        return;
    if (!m_fetchedAt.isValid() || m_fetchedAt.secsTo(QDateTime::currentDateTime()) > 6 * 3600)
        refresh(m_lat, m_lon);
}

void IslamicTimesBridge::publish()
{
    emit dayChanged(buildMap(QDateTime::currentDateTime()));
}

QVariantMap IslamicTimesBridge::buildMap(const QDateTime &now) const
{
    QVariantMap state;
    state.insert(QStringLiteral("now"), now.time().toString(QStringLiteral("HH:mm")));

    QVariantMap hijri;
    hijri.insert(QStringLiteral("day"), m_day.hijri.day);
    hijri.insert(QStringLiteral("month"), m_day.hijri.month);
    hijri.insert(QStringLiteral("year"), m_day.hijri.year);
    state.insert(QStringLiteral("hijri"), hijri);
    state.insert(QStringLiteral("isFriday"), DayRules::isFriday(m_day.date));

    QVariantMap mosqueMap;
    mosqueMap.insert(QStringLiteral("name"), m_mosque.isValid() ? m_mosque.name : QString());
    mosqueMap.insert(QStringLiteral("distanceKm"), m_mosque.distanceKm);
    mosqueMap.insert(QStringLiteral("has"), m_mosque.isValid());
    state.insert(QStringLiteral("mosque"), mosqueMap);

    QVariantList prayers;
    for (const Prayer &prayer : m_day.prayers) {
        QVariantMap row;
        row.insert(QStringLiteral("key"), prayerKeyId(prayer.key));
        row.insert(QStringLiteral("adhan"), clock(prayer.adhan));
        row.insert(QStringLiteral("iqama"), clock(prayer.iqama));
        row.insert(QStringLiteral("state"), rowState(prayer, now, 20));
        prayers.append(row);
    }
    state.insert(QStringLiteral("prayers"), prayers);

    PrayerDay tomorrow = m_day;
    tomorrow.date = m_day.date.addDays(1);
    const PrayerSnapshot snapshot = evaluate(m_day, &tomorrow, now, 20);
    QVariantMap next;
    next.insert(QStringLiteral("key"), snapshot.state == PrayerState::Idle ? QString() : prayerKeyId(snapshot.key));
    next.insert(QStringLiteral("at"), snapshot.target.isValid()
                  ? snapshot.target.time().toString(QStringLiteral("HH:mm")) : QString());
    next.insert(QStringLiteral("seconds"), snapshot.seconds);
    next.insert(QStringLiteral("state"), stateName(snapshot.state));
    state.insert(QStringLiteral("next"), next);

    // the event table needs a Hijri year; the day itself only needs the events that
    // fall around it, and the payload's own pair is enough for the current month
    const CalendarSnapshot calendar = EventCalendar::around(m_day.hijri, m_day.date, m_hijriYear);
    QVariantMap event;
    event.insert(QStringLiteral("currentId"), calendar.current ? calendar.current->event.id : QString());
    event.insert(QStringLiteral("daysAgo"), calendar.current ? calendar.current->daysAway : -1);
    event.insert(QStringLiteral("nextId"), calendar.next ? calendar.next->event.id : QString());
    event.insert(QStringLiteral("daysAway"), calendar.next ? calendar.next->daysAway : -1);
    state.insert(QStringLiteral("event"), event);

    if (m_day.hijri.month == 9) {
        const QTime imsak = m_day.prayer(PrayerKey::Fajr)->adhan;
        const QTime iftar = m_day.prayer(PrayerKey::Maghrib)->adhan;
        QVariantMap ramadan;
        ramadan.insert(QStringLiteral("day"), m_day.hijri.day);
        ramadan.insert(QStringLiteral("imsak"), clock(imsak));
        ramadan.insert(QStringLiteral("iftar"), clock(iftar));
        double progress = 0.0;
        if (imsak.isValid() && iftar.isValid()) {
            const double total = imsak.secsTo(iftar);
            if (total > 0)
                progress = qBound(0.0, imsak.secsTo(now.time()) / total, 1.0);
        }
        ramadan.insert(QStringLiteral("progress"), progress);
        ramadan.insert(QStringLiteral("toIftar"), iftar.isValid()
                       ? now.secsTo(QDateTime(m_day.date, iftar)) : -1);
        ramadan.insert(QStringLiteral("toImsak"), imsak.isValid()
                       ? now.secsTo(QDateTime(m_day.date.addDays(1), imsak)) : -1);
        state.insert(QStringLiteral("ramadan"), ramadan);
    } else {
        state.insert(QStringLiteral("ramadan"), QVariant());
    }

    QVariantMap jumuah;
    const bool friday = DayRules::isFriday(m_day.date);
    jumuah.insert(QStringLiteral("isToday"), friday);
    jumuah.insert(QStringLiteral("daysAway"), (5 - m_day.date.dayOfWeek() + 7) % 7);
    if (friday) {
        QTime khutbah;
        if (!m_day.jumuah.isEmpty())
            khutbah = m_day.jumuah.first().khutbah;
        if (!khutbah.isValid())
            khutbah = m_day.prayer(PrayerKey::Dhuhr)->adhan;
        jumuah.insert(QStringLiteral("khutbah"), clock(khutbah));
        jumuah.insert(QStringLiteral("seconds"), khutbah.isValid()
                      ? now.secsTo(QDateTime(m_day.date, khutbah)) : -1);
    }
    state.insert(QStringLiteral("jumuah"), jumuah);

    state.insert(QStringLiteral("sunrise"), clock(m_day.prayer(PrayerKey::Sunrise)->adhan));
    state.insert(QStringLiteral("method"), m_method.id);
    state.insert(QStringLiteral("notice"), m_notice);
    return state;
}

#endif // ISLAMIC_TIMES_AVAILABLE
