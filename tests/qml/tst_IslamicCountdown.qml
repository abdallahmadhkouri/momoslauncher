// MomosLauncher — deterministic unit tests for the Islamic-countdown widget.
//
// Why this file exists: the widget's whole job is to answer "which event is
// next and how long until it", and the answer changes shape five times inside
// one Ramadan (Ramadan → the last ten nights → Laylat al-Qadr → Eid al-Fitr →
// the next event in the table). That sequence is pure arithmetic on dates and
// is exactly what breaks quietly: an off-by-one at the 21st, a month length of
// 29 against 30, the year wrapping into Muharram.
//
// It is deterministic: no network, no box, no wall clock — every "now" is
// passed in. The Gregorian anchors below are the Umm al-Qura dates published by
// the Aladhan calendar API (city Tunis, method 4, retrieved 2026-11-21), so a
// regression in the shipped table shows up here rather than on a television.
//
// Run:  tests/run-unit-app.sh tests/qml/tst_IslamicCountdown.qml

import QtQuick
import QtTest
import widgets.islamicCountdown
import "../../widgets/islamicCountdown/qml/ArabicText.js" as Arabic

TestCase {
    name: "IslamicCountdown"

    Component {
        id: viewComponent

        IslamicCountdown {
            width: 320
            height: 260
        }
    }

    // Local noon: the widget reads the device's local date, so the tests do too.
    function at(year, month, day) {
        return IslamicCountdownController.at(new Date(year, month - 1, day, 12, 0, 0));
    }

    function init() {
        IslamicCountdownController.today = new Date();
        IslamicCountdownController.adjustDays = 0;
        IslamicCountdownController.minorEvents = false;
    }

    function test_today_is_where_the_table_says_it_is() {
        var s = at(2026, 11, 21);
        compare(s.hijri.year, 1448);
        compare(s.hijri.month, 6);
        compare(s.hijri.day, 11);
    }

    function test_before_ramadan_it_counts_to_ramadan() {
        var s = at(2026, 11, 21);
        compare(s.next.event.id, "ramadan");
        compare(s.daysToNext, 79);
        compare(s.current, null);
    }

    function test_the_day_before_it_says_tomorrow() {
        var s = at(2027, 2, 7);
        compare(s.next.event.id, "ramadan");
        compare(s.daysToNext, 1);
        compare(Arabic.countdownPhrase(s.daysToNext, false, "days").unit, "غدًا");
    }

    function test_inside_ramadan_it_counts_to_the_last_ten_nights() {
        var s = at(2027, 2, 8);            // 1 Ramadan 1448
        compare(s.current.event.id, "ramadan");
        compare(s.current.spanLength, 29);
        compare(s.arrivedToday, true);
        compare(s.next.event.id, "lastten");
        compare(s.daysToNext, 20);
    }

    function test_the_eve_of_the_last_ten_nights() {
        var s = at(2027, 2, 27);           // 20 Ramadan
        compare(s.current.event.id, "ramadan");
        compare(s.next.event.id, "lastten");
        compare(s.daysToNext, 1);
    }

    function test_inside_the_last_ten_it_counts_to_laylat_al_qadr() {
        var s = at(2027, 2, 28);           // 21 Ramadan
        compare(s.current.event.id, "lastten");
        compare(s.dayInSpan, 1);
        compare(s.next.event.id, "qadr");
        compare(s.daysToNext, 6);
    }

    function test_the_27th_is_the_night_itself() {
        var s = at(2027, 3, 6);            // 27 Ramadan
        compare(s.current.event.id, "qadr");
        compare(s.arrivedToday, true);
        compare(s.next.event.id, "fitr");
        compare(s.daysToNext, 3);
    }

    function test_eid_al_fitr_then_the_next_event() {
        var s = at(2027, 3, 9);
        compare(s.current.event.id, "fitr");
        compare(s.arrivedToday, true);
        compare(s.next.event.id, "arafah");
    }

    function test_eid_al_adha_and_the_year_wrap() {
        compare(at(2027, 5, 16).current.event.id, "adha");
        var s = at(2027, 6, 6);            // 1 Muharram 1449
        compare(s.current.event.id, "newyear");
        compare(s.next.event.id, "ashura");
        compare(s.daysToNext, 9);
    }

    function test_adjust_days_moves_the_reckoning_by_a_day() {
        IslamicCountdownController.adjustDays = 1;
        var s = at(2027, 2, 8);
        compare(s.hijri.day, 2);
        IslamicCountdownController.adjustDays = 0;
        compare(at(2027, 2, 8).hijri.day, 1);
    }

    function test_minor_nights_are_off_unless_asked_for() {
        compare(at(2026, 12, 11).next.event.id, "ramadan");    // 2 Rajab 1448
        var withMinor = IslamicCountdownController.at(new Date(2026, 11, 11, 12, 0, 0), {
            "minorEvents": true
        });
        compare(withMinor.next.event.id, "isra");
    }

    function test_progress_rises_and_stays_bounded() {
        var previous = -1;
        for (var day = 1; day <= 20; ++day) {
            var p = at(2027, 2, 7 + day).progress;
            verify(p >= previous);
            verify(p >= 0 && p <= 1);
            previous = p;
        }
        verify(previous > 0.6 && previous < 1);
    }

    // ---- the two optional inputs the live widget passes in ----

    function test_an_authoritative_hijri_date_replaces_the_table() {
        // 5 Ramadan 1448 says nothing about the Gregorian date; the override is
        // what the tile uses when Aladhan has answered.
        var s = IslamicCountdownController.at(new Date(2026, 10, 21, 12, 0, 0), {
            "hijri": {
                "year": 1448,
                "month": 9,
                "day": 5
            }
        });
        compare(s.hijri.month, 9);
        compare(s.hijri.day, 5);
        compare(s.current.event.id, "ramadan");
    }

    function test_a_network_target_moves_the_day_within_a_small_band() {
        // The table says 1 Ramadan 1448 is 2027-02-08. A network answer two days
        // later must move the countdown with it…
        var moved = IslamicCountdownController.at(new Date(2026, 10, 21, 12, 0, 0), {
            "targetGregorian": new Date(2027, 1, 10, 12, 0, 0)
        });
        compare(moved.next.event.id, "ramadan");
        compare(moved.daysToNext, 81);

        // …but an answer three whole weeks away is a bad payload, and the table
        // must win rather than move Eid by a month.
        var ignored = IslamicCountdownController.at(new Date(2026, 10, 21, 12, 0, 0), {
            "targetGregorian": new Date(2027, 2, 1, 12, 0, 0)
        });
        compare(ignored.daysToNext, 79);
    }

    function test_arabic_day_grammar() {
        compare(Arabic.countdownPhrase(0, false, "days").unit, "اليوم");
        compare(Arabic.countdownPhrase(1, false, "days").unit, "غدًا");
        compare(Arabic.countdownPhrase(2, false, "days").unit, "بعد يومين");
        compare(Arabic.countdownPhrase(3, false, "days").number, "3");
        compare(Arabic.countdownPhrase(3, false, "days").unit, "أيام");
        compare(Arabic.countdownPhrase(11, false, "days").unit, "يومًا");
        compare(Arabic.countdownPhrase(100, false, "days").unit, "يوم");
        compare(Arabic.countdownPhrase(5, true, "days").spoken, "٥ أيام");
        compare(Arabic.countdownPhrase(0, false, "nights").unit, "الليلة");
    }

    function test_the_view_reads_the_controller() {
        IslamicCountdownController.today = new Date(2027, 1, 7, 12, 0, 0);
        var view = createTemporaryObject(viewComponent, null, {
            "width": 320,
            "height": 260
        });
        verify(view !== null);
        compare(view.heroId, "ramadan");
        compare(view.days, 1);
        compare(view.phrase.unit, "غدًا");
        compare(view.arrived, false);
        compare(view.bigText, "غدًا");
        compare(view.nextLine, "");
        IslamicCountdownController.today = new Date();
    }

    // The event day is the one moment the tile is not a countdown: the event is
    // the hero, and the next event becomes a line underneath it.
    function test_on_the_event_day_the_event_is_the_hero() {
        IslamicCountdownController.today = new Date(2027, 2, 6, 12, 0, 0);   // 27 Ramadan
        var view = createTemporaryObject(viewComponent, null, {
            "width": 320,
            "height": 260
        });
        verify(view !== null);
        compare(view.heroId, "qadr");
        compare(view.arrived, true);
        compare(view.bigText, "الليلة");
        compare(view.nextLine, "3 أيام على عيد الفطر");
        IslamicCountdownController.today = new Date();
    }
}
