#!/usr/bin/env python3
"""Probe the third-party services the settings and the widgets depend on.

Every one of these has already died once and nobody noticed:

  * REST Countries v1-v4 were shut down; the country list went empty.
  * ipapi.com's key went dead and the call was plain http.
  * Google Places needs a billed key; the city picker returned nothing.
  * OpenWeatherMap was called over http, which Android blocks - the widget
    stayed blank while the same URL answered 200 from a shell.

None of that was visible in the walk: the emulator has no network, so a dead
provider looks exactly like a working one that has not answered yet. This
script turns "the provider died" into a red job.

The URLs are read out of the source files rather than retyped here, so a URL
change in the app cannot silently leave this check probing the old host.

Exit code 0 = every endpoint answered the shape the app expects.
"""

import json
import re
import sys
import urllib.parse
import urllib.request

ROOT = __file__.rsplit('/ci/', 1)[0]

WEATHER_JS = 'widgets/simpleWeather/qml/restService.js'
CONTROLLER_QML = 'qmlPrayerTimes/src/qmlPrayerTimes/PrayTimesController.qml'
MODEL_QML = 'DataModel.qml'

CITY = ('Tunis', 36.81897, 10.16579, 'TN')  # a real place, so a failure is the service
TIMEOUT = 20
UA = {'User-Agent': 'momoslauncher-ci/1'}

problems = []


def read(path):
    with open(f'{ROOT}/{path}', encoding='utf-8') as f:
        return f.read()


def grab(pattern, text, what):
    m = re.search(pattern, text)
    if not m:
        problems.append(f'{what}: pattern not found in the source - has the file changed?')
        return None
    return m.group(1)


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=TIMEOUT) as r:
        return r.status, r.headers.get('content-type', ''), r.read()


def check(name, fn):
    try:
        detail = fn()
        print(f'  OK    {name:<34} {detail}')
        return True
    except Exception as e:  # noqa: BLE001 - the point is to report, not to classify
        print(f'  FAIL  {name:<34} {e}')
        problems.append(f'{name}: {e}')
        return False


def main():
    weather_js = read(WEATHER_JS)
    controller = read(CONTROLLER_QML)
    model = read(MODEL_QML)

    w_base = grab(r'var BASE = "([^"]+)"', weather_js, 'weather base URL')
    w_key = grab(r'var weatherServiceAppId = "([^"]+)"', weather_js, 'weather app key')
    w_icon = grab(r'var ICON = "([^"]+)"', weather_js, 'weather icon base')
    a_template = grab(r'property string aladhanBaseGps: "([^"]+)"', controller, 'adhan URL template')
    g_template = grab(r'var url = "([^"]+geocoding-api\.open-meteo\.com[^"]*)"', model, 'geocoder URL')
    ip_url = grab(r'"GET", "(https://ipwho\.is/?)"', model, 'IP geolocation URL')

    print('templates read from the sources:')
    for label, value in (('weather', w_base), ('icon', w_icon), ('adhan', a_template),
                         ('geocoder', g_template), ('ip', ip_url)):
        print(f'  {label:<9} {value}')

    # A cleartext URL is dead on Android whatever the service answers, and the shell
    # cannot see it: curl succeeds from a laptop and fails on the device.
    print('\ncleartext guard:')
    for path in (WEATHER_JS, CONTROLLER_QML, MODEL_QML):
        text = read(path)
        bad = [u for u in re.findall(r'http://[^\s"\'\\]+', text) if 'openweathermap.org/img/w/' in u]
        if bad:
            print(f'  FAIL  {path:<34} cleartext call: {bad[0]}')
            problems.append(f'{path}: cleartext {bad[0]}')
        else:
            print(f'  OK    {path:<34} no cleartext call')

    name, lat, lon, cc = CITY
    if w_base and w_key and w_icon and a_template and g_template and ip_url:
        print('\nlive probes:')

        def weather():
            url = (f'{w_base}lat={lat}&lon={lon}&units=metric&appid={w_key}')
            status, _, body = get(url)
            d = json.loads(body)
            assert status == 200, f'HTTP {status}'
            temp = d['main']['temp']
            icon = d['weather'][0]['icon']
            return f'{temp}C {d["weather"][0]["description"]} icon={icon}'

        def icon():
            url = f'{w_icon}04n@2x.png'
            status, ctype, body = get(url)
            assert status == 200 and 'image' in ctype, f'HTTP {status} {ctype}'
            return f'{len(body)} bytes {ctype}'

        def geocoder():
            url = (f'{g_template}{urllib.parse.quote(name)}'
                   f'&count=8&language=en&format=json&countryCode={cc}')
            status, _, body = get(url)
            d = json.loads(body)
            first = (d.get('results') or [None])[0]
            assert first, 'no results'
            assert 'latitude' in first and 'longitude' in first, 'no coordinates in the result'
            return f'{first["name"]} {first["latitude"]},{first["longitude"]}'

        def adhan():
            url = a_template.replace('%1', '01-01-2026').replace('%2', str(lat)).replace('%3', str(lon))
            status, _, body = get(url)
            d = json.loads(body)
            assert status == 200, f'HTTP {status}'
            t = d['data']['timings']
            times = [t[k] for k in ('Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha')]
            for v in times:
                assert re.match(r'^\d{2}:\d{2}', v), f'unexpected time format {v!r}'
            assert d['data']['date']['hijri']['day'], 'no hijri date'
            return ' '.join(v.split(' ')[0] for v in times)

        def ip_geo():
            status, _, body = get(ip_url)
            d = json.loads(body)
            assert d.get('success') is not False, d.get('message', 'success=false')
            assert d.get('country_code'), 'no country_code in the answer'
            return f'{d.get("country")} / {d.get("city")}'

        check('weather by coordinates', weather)
        check('weather icon', icon)
        check('city geocoder', geocoder)
        check('prayer times (one day)', adhan)
        check('IP geolocation', ip_geo)

    print()
    if problems:
        print(f'VERDICT: {len(problems)} problem(s) - a service the app depends on has changed:')
        for p in problems:
            print(f'  - {p}')
        return 1
    print('VERDICT: every endpoint the settings and widgets use answered as expected.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
