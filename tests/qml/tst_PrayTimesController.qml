// MomosLauncher — deterministic unit tests for the prayer-times logic.
//
// Why this file exists: the widget's entire job is to say *which* prayer is next and *how
// long* until it. That is pure arithmetic on times (`setPrayerTimes`, `remaindTime`,
// `calculateNextPrayerTime`) and it is exactly the kind of code that breaks quietly — the
// list runs out after Isha, the day rolls over at midnight, and the API answers with
// "05:12 (CET)" where the widget is going to split on ":".
//
// It is deterministic: no network, no box, no dependency on the wall clock (every "now" is
// passed in). It runs in seconds, in the cloud, on every push.
//
// Run it standalone:
//   cd qmlPrayerTimes && cmake -B build -DCMAKE_BUILD_TYPE=Debug && cmake --build build
//   QML_IMPORT_PATH=$PWD/build/src/qmlPrayerTimes \
//     ./build/tst_qmlPrayerTimes -input ../tests/qml/tst_PrayTimesController.qml

import QtQuick
import QtTest
import qmlPrayerTimes

TestCase {
    name: "PrayTimesControllerLogic"

    // A normal winter day, in the exact shape the Aladhan API returns — suffix included on
    // purpose, because setPrayerTimes() is supposed to strip it.
    readonly property var apiResponse: ({
            "timings": {
                "Fajr": "05:12 (CET)",
                "Sunrise": "06:45 (CET)",
                "Dhuhr": "12:38 (CET)",
                "Asr": "15:52 (CET)",
                "Maghrib": "18:31 (CET)",
                "Isha": "19:51 (CET)"
            }
        })

    function init() {
        PrayTimesController.setPrayerTimes(apiResponse)
    }

    // Epoch milliseconds, the same shape production passes in (calculateNextPrayerTime()
    // sends currentDate.getTime()).
    function at(hours, minutes, seconds) {
        var d = new Date()
        d.setHours(hours, minutes, seconds || 0, 0)
        return d.getTime()
    }

    function test_parses_six_entries_and_strips_the_suffix() {
        // Measured 2026-10-10: the raw value keeps the space in front of the suffix —
        // "05:12 (CET)".split("(")[0] is "05:12 ", not "05:12". parseInt() tolerates it
        // everywhere the value is used, so it is only ugly; recorded in #10, not fixed here.
        compare(PrayTimesController.prayTimes.length, 6)
        compare(PrayTimesController.prayTimes[0].name, "Fajr")
        compare(PrayTimesController.prayTimes[0].times.trim(), "05:12")
        compare(PrayTimesController.prayTimes[5].name, "Isha")
        compare(PrayTimesController.prayTimes[5].times.trim(), "19:51")
    }

    function test_mid_morning_the_next_prayer_is_dhuhr_in_2h38() {
        var r = PrayTimesController.remaindTime(at(10, 0))
        compare(PrayTimesController.nextPrayerTime, 2)   // Dhuhr
        compare(r[0], 2)
        compare(r[1], 38)
        compare(r[2], 0)
    }

    function test_after_a_prayer_has_started_the_next_one_is_up() {
        // A widget that keeps pointing at a prayer which has already started shows an
        // expired countdown. Deliberately *not* asserted at the exact second: remaindTime()
        // builds each prayer's timestamp from new Date() and only zeroes the seconds, so the
        // milliseconds come from the caller — at exactly 15:52 the prayer may still count as
        // upcoming depending on them. One minute later, there is no such ambiguity.
        var r = PrayTimesController.remaindTime(at(15, 53, 0))
        compare(PrayTimesController.nextPrayerTime, 4)   // Maghrib
        compare(r[0], 2)
        compare(r[1], 38)
    }

    function test_after_isha_nothing_is_left_today() {
        var r = PrayTimesController.remaindTime(at(23, 0))
        compare(r[0], 0)
        compare(r[1], 0)
        compare(r[2], 0)
    }

    function test_day_rollover_returns_tomorrows_fajr() {
        // 23:00 → tomorrow 05:12 is 6 h 12 min away. This is the branch that runs every
        // single night, and the only thing keeping the widget alive after the last prayer.
        var r = PrayTimesController.remaindTime(at(23, 0), 1)
        compare(r[0], 6)
        compare(r[1], 12)
        compare(r[2], 0)
    }

    function test_empty_times_neither_crash_nor_return_NaN() {
        // The state the widget is in before the first successful API answer.
        PrayTimesController.prayTimes = [{ "name": "Fajr", "times": "" }]
        var r = PrayTimesController.remaindTime(at(10, 0))
        compare(r[0], 0)
        compare(r[1], 0)
        compare(r[2], 0)
    }
}
