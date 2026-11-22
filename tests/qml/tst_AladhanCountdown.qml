// MomosLauncher — deterministic unit tests for the live (Aladhan) countdown.
//
// Why this file exists: two things can rot here and neither is visible on a
// screen. The payload parsers, because Aladhan can change a field name and the
// widget would silently fall back for ever; and the override contract, because
// the live widget is the same view as the offline one and must never show a
// different number for the same day.
//
// Nothing here touches the network. The payloads below are the exact shapes
// measured on 2026-11-22 with curl, pasted as literals.
//
// Run:  tests/run-unit-app.sh tests/qml/tst_AladhanCountdown.qml

import QtQuick
import QtTest
import widgets.islamicCountdown
import "../../widgets/islamicCountdown/qml/AladhanService.js" as Service

TestCase {
    name: "AladhanCountdown"

    // Measured: GET /v1/gToH/22-11-2026 → 12 Jumada al-Akhirah 1448
    readonly property var gToHPayload: ({
            "code": 200,
            "status": "OK",
            "data": {
                "hijri": {
                    "date": "12-06-1448",
                    "day": "12",
                    "month": {
                        "number": 6,
                        "en": "Jumada al-akhirah",
                        "ar": "Jumada al-akhirah",
                        "days": 29
                    },
                    "year": "1448"
                },
                "gregorian": {
                    "date": "22-11-2026"
                }
            }
        })

    // Measured: GET /v1/hToG/01-09-1448 → 08-02-2027
    readonly property var hToGPayload: ({
            "code": 200,
            "status": "OK",
            "data": {
                "hijri": {
                    "date": "01-09-1448"
                },
                "gregorian": {
                    "date": "08-02-2027"
                }
            }
        })

    Component {
        id: viewComponent

        LiveIslamicCountdown {
            width: 320
            height: 260
            autoRefresh: false
        }
    }

    function init() {
        AladhanCountdownController.live = null;
        AladhanCountdownController.source = "local";
        AladhanCountdownController.today = new Date();
    }

    // ---- parsing, no network ----

    function test_parses_the_hijri_answer_it_receives() {
        var h = Service.parseHijri(gToHPayload);
        verify(h !== null);
        compare(h.year, 1448);
        compare(h.month, 6);
        compare(h.day, 12);
    }

    function test_parses_the_gregorian_conversion() {
        var d = Service.parseGregorian(hToGPayload);
        verify(d instanceof Date);
        compare(d.getFullYear(), 2027);
        compare(d.getMonth(), 1);
        compare(d.getDate(), 8);
    }

    function test_a_bad_or_empty_answer_is_null_not_an_exception() {
        compare(Service.parseHijri(null), null);
        compare(Service.parseHijri({
            "code": 400,
            "data": "Please specify a latitude, longitude, year and/or year."
        }), null);
        compare(Service.parseHijri({
            "code": 200,
            "data": {
                "hijri": {}
            }
        }), null);
        compare(Service.parseGregorian({
            "code": 200,
            "data": {
                "gregorian": {
                    "date": "not-a-date"
                }
            }
        }), null);
    }

    // ---- the state contract shared with the offline widget ----

    function test_with_no_network_answer_it_matches_the_offline_widget() {
        // Same day, same table: the two widgets must never disagree.
        var live = AladhanCountdownController.at(new Date(2026, 10, 21, 12, 0, 0), {
            "hijri": null,
            "targetGregorian": null
        });
        var offline = IslamicCountdownController.at(new Date(2026, 10, 21, 12, 0, 0), {});
        compare(live.daysToNext, offline.daysToNext);
        compare(live.daysToNext, 79);
        compare(live.next.event.id, "ramadan");
        compare(AladhanCountdownController.source, "local");
    }

    function test_a_network_answer_overrides_today_and_the_target() {
        AladhanCountdownController.live = {
            "hijri": Service.parseHijri(gToHPayload),
            "target": Service.parseGregorian(hToGPayload)
        };
        AladhanCountdownController.today = new Date(2026, 10, 22, 12, 0, 0);

        var s = AladhanCountdownController.at(new Date(2026, 10, 22, 12, 0, 0), {});
        compare(s.hijri.year, 1448);
        compare(s.hijri.month, 6);
        compare(s.hijri.day, 12);
        // 22 Nov 2026 → 8 Feb 2027 is 78 days.
        compare(s.next.event.id, "ramadan");
        compare(s.daysToNext, 78);
    }

    // ---- the widget itself ----

    function test_the_live_view_renders_the_shared_view() {
        AladhanCountdownController.live = {
            "hijri": Service.parseHijri(gToHPayload),
            "target": Service.parseGregorian(hToGPayload)
        };
        AladhanCountdownController.today = new Date(2026, 10, 22, 12, 0, 0);

        var view = createTemporaryObject(viewComponent, null, {
            "width": 320,
            "height": 260
        });
        verify(view !== null);
        compare(view.heroId, "ramadan");
        compare(view.days, 78);
        compare(view.arrived, false);
        compare(view.phrase.unit, "يومًا");
    }
}
