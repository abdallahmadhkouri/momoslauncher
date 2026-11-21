import QtQuick
import QtCore

//import Qt.labs.settings

Item {
    id: modelData

    property alias allCountriesModel: allCountriesModel
    property bool autocompleteLoading
    property alias backgroundType: mainSettings.backgroundType
    property string city: ""
    property string cityLat: ""
    property string cityLng: ""
    // The country the chosen city belongs to, so changing the country can clear it.
    property string cityCountryCode
    property alias cityModel: cityModel
    property bool firstLaunch: true
    property alias gradColor1: mainSettings.gradColor1
    property alias gradColor2: mainSettings.gradColor2
    property bool homeBinding: false
    property alias imageUrl: mainSettings.imageUrl
    property alias imgAuthor: mainSettings.imgAuthor
    property alias imgSource: mainSettings.imgSource

    //    property alias cityLatLngReady: modelData.cityLatLngReady

    property bool manualCountry //: false
    property alias manuallyDisabledAccessibility: mainSettings.manuallyDisabledAccessibility
    property string selectedCountry: ""
    property string selectedCountryCode: ""
    property int selectedCountryIndex

    //    onSelectedCountryChanged: print(selectedCountry)

    property alias settingsModel: settingsModel

    // ---------------------------------------------------------------------------
    // Location: the country list, the city search, and the coordinates the widgets use.
    //
    // Three services this used to depend on are gone or unusable:
    //   * REST Countries v1-v4 were shut down in 2026 and v5 needs an account and a
    //     key. The country list now ships with the app - it also works offline.
    //   * ipapi.com's free tier is 100 requests/month on plain HTTP, which Android 9+
    //     blocks (cleartext). Replaced by ipwho.is: HTTPS, keyless.
    //   * Google Places needs a billed key. Replaced by Open-Meteo geocoding: HTTPS,
    //     keyless, and it returns the coordinates with the name - one request, not two.
    // ---------------------------------------------------------------------------

    readonly property string countryTable: "AF:Afghanistan|AL:Albania|DZ:Algeria|AS:American Samoa|AD:Andorra|AO:Angola|AI:Anguilla|AQ:Antarctica|AG:Antigua and Barbuda|AR:Argentina|AM:Armenia|AW:Aruba|AU:Australia|AT:Austria|AZ:Azerbaijan|BS:Bahamas|BH:Bahrain|BD:Bangladesh|BB:Barbados|BY:Belarus|BE:Belgium|BZ:Belize|BJ:Benin|BM:Bermuda|BT:Bhutan|BO:Bolivia, Plurinational State of|BQ:Bonaire, Sint Eustatius and Saba|BA:Bosnia and Herzegovina|BW:Botswana|BV:Bouvet Island|BR:Brazil|IO:British Indian Ocean Territory|BN:Brunei Darussalam|BG:Bulgaria|BF:Burkina Faso|BI:Burundi|CV:Cabo Verde|KH:Cambodia|CM:Cameroon|CA:Canada|KY:Cayman Islands|CF:Central African Republic|TD:Chad|CL:Chile|CN:China|CX:Christmas Island|CC:Cocos (Keeling) Islands|CO:Colombia|KM:Comoros|CG:Congo|CD:Congo, The Democratic Republic of the|CK:Cook Islands|CR:Costa Rica|HR:Croatia|CU:Cuba|CW:Curaçao|CY:Cyprus|CZ:Czechia|CI:Côte d'Ivoire|DK:Denmark|DJ:Djibouti|DM:Dominica|DO:Dominican Republic|EC:Ecuador|EG:Egypt|SV:El Salvador|GQ:Equatorial Guinea|ER:Eritrea|EE:Estonia|SZ:Eswatini|ET:Ethiopia|FK:Falkland Islands (Malvinas)|FO:Faroe Islands|FJ:Fiji|FI:Finland|FR:France|GF:French Guiana|PF:French Polynesia|TF:French Southern Territories|GA:Gabon|GM:Gambia|"
        + "GE:Georgia|DE:Germany|GH:Ghana|GI:Gibraltar|GR:Greece|GL:Greenland|GD:Grenada|GP:Guadeloupe|GU:Guam|GT:Guatemala|GG:Guernsey|GN:Guinea|GW:Guinea-Bissau|GY:Guyana|HT:Haiti|HM:Heard Island and McDonald Islands|VA:Holy See (Vatican City State)|HN:Honduras|HK:Hong Kong|HU:Hungary|IS:Iceland|IN:India|ID:Indonesia|IR:Iran, Islamic Republic of|IQ:Iraq|IE:Ireland|IM:Isle of Man|IL:Israel|IT:Italy|JM:Jamaica|JP:Japan|JE:Jersey|JO:Jordan|KZ:Kazakhstan|KE:Kenya|KI:Kiribati|KP:Korea, Democratic People's Republic of|KR:Korea, Republic of|KW:Kuwait|KG:Kyrgyzstan|LA:Lao People's Democratic Republic|LV:Latvia|LB:Lebanon|LS:Lesotho|LR:Liberia|LY:Libya|LI:Liechtenstein|LT:Lithuania|LU:Luxembourg|MO:Macao|MG:Madagascar|MW:Malawi|MY:Malaysia|MV:Maldives|ML:Mali|MT:Malta|MH:Marshall Islands|MQ:Martinique|MR:Mauritania|MU:Mauritius|YT:Mayotte|MX:Mexico|FM:Micronesia, Federated States of|MD:Moldova, Republic of|MC:Monaco|MN:Mongolia|ME:Montenegro|MS:Montserrat|MA:Morocco|MZ:Mozambique|MM:Myanmar|NA:Namibia|NR:Nauru|NP:Nepal|NL:Netherlands|NC:New Caledonia|NZ:New Zealand|NI:Nicaragua|NE:Niger|NG:Nigeria|NU:Niue|NF:Norfolk Island|MK:North Macedonia|MP:Northern Mariana Islands|NO:Norway|OM:Oman|PK:Pakistan|"
        + "PW:Palau|PS:Palestine, State of|PA:Panama|PG:Papua New Guinea|PY:Paraguay|PE:Peru|PH:Philippines|PN:Pitcairn|PL:Poland|PT:Portugal|PR:Puerto Rico|QA:Qatar|RO:Romania|RU:Russian Federation|RW:Rwanda|RE:Réunion|BL:Saint Barthélemy|SH:Saint Helena, Ascension and Tristan da Cunha|KN:Saint Kitts and Nevis|LC:Saint Lucia|MF:Saint Martin (French part)|PM:Saint Pierre and Miquelon|VC:Saint Vincent and the Grenadines|WS:Samoa|SM:San Marino|ST:Sao Tome and Principe|SA:Saudi Arabia|SN:Senegal|RS:Serbia|SC:Seychelles|SL:Sierra Leone|SG:Singapore|SX:Sint Maarten (Dutch part)|SK:Slovakia|SI:Slovenia|SB:Solomon Islands|SO:Somalia|ZA:South Africa|GS:South Georgia and the South Sandwich Islands|SS:South Sudan|ES:Spain|LK:Sri Lanka|SD:Sudan|SR:Suriname|SJ:Svalbard and Jan Mayen|SE:Sweden|CH:Switzerland|SY:Syrian Arab Republic|TW:Taiwan, Province of China|TJ:Tajikistan|TZ:Tanzania, United Republic of|TH:Thailand|TL:Timor-Leste|TG:Togo|TK:Tokelau|TO:Tonga|TT:Trinidad and Tobago|TN:Tunisia|TM:Turkmenistan|TC:Turks and Caicos Islands|TV:Tuvalu|TR:Türkiye|UG:Uganda|UA:Ukraine|AE:United Arab Emirates|GB:United Kingdom|US:United States|UM:United States Minor Outlying Islands|UY:Uruguay|UZ:Uzbekistan|"
        + "VU:Vanuatu|VE:Venezuela, Bolivarian Republic of|VN:Viet Nam|VG:Virgin Islands, British|VI:Virgin Islands, U.S.|WF:Wallis and Futuna|EH:Western Sahara|YE:Yemen|ZM:Zambia|ZW:Zimbabwe|AX:Åland Islands"

    // Bumped on every keystroke so a slow answer to an old query cannot overwrite
    // the results of a newer one.
    property int cityRequestSeq: 0
    // Temporary: what the last city search did, shown in the city pane while debugging.
    property string citySearchDebug: ""

    function fetchAutocomplete(city) {
        var query = (city || "").trim();
        if (query.length < 2) {
            cityModel.clear();
            modelData.autocompleteLoading = false;
            modelData.citySearchDebug = "query too short: '" + query + "'";
            return;
        }

        modelData.autocompleteLoading = true;
        modelData.cityRequestSeq += 1;
        var seq = modelData.cityRequestSeq;
        var url = "https://geocoding-api.open-meteo.com/v1/search?name=" + encodeURIComponent(query) + "&count=8&language=en&format=json";
        if (modelData.selectedCountryCode !== "")
            url += "&countryCode=" + encodeURIComponent(modelData.selectedCountryCode);

        modelData.citySearchDebug = "GET " + url;
        console.log("city search: " + url);
        var xhr = new XMLHttpRequest();
        xhr.open("GET", url);
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || seq !== modelData.cityRequestSeq)
                return;
            modelData.autocompleteLoading = false;
            if (xhr.status !== 200) {
                modelData.citySearchDebug = "HTTP " + xhr.status + " | " + String(xhr.responseText).substring(0, 80);
                console.log("city search: " + modelData.citySearchDebug);
                console.log("City search failed: HTTP " + xhr.status);
                return;
            }
            var results = [];
            try {
                results = JSON.parse(xhr.responseText).results || [];
            } catch (e) {
                modelData.citySearchDebug = "unparseable: " + String(xhr.responseText).substring(0, 80);
                console.log("City search: unreadable response");
                return;
            }
            cityModel.clear();
            for (var i = 0; i < results.length; i++) {
                var r = results[i];
                // The gazetteer answers a country name with the country itself
                // ("Tunisia", at the country's centroid). That is not a city.
                if (r.feature_code && r.feature_code.indexOf("PCL") === 0)
                    continue;
                var label = r.name;
                if (r.admin1 && r.admin1 !== r.name)
                    label = label + ", " + r.admin1;
                cityModel.append({
                        "city": r.name,
                        "label": label,
                        "placeId": String(r.id),
                        "lat": String(r.latitude),
                        "lng": String(r.longitude),
                        "countryCode": r.country_code || ""
                    });
            }
            modelData.citySearchDebug = cityModel.count + " result(s)";
            console.log("city search: " + modelData.citySearchDebug);
        };
        xhr.send();
    }
    // The country list is only needed when the settings pane is open. Building 249
    // ListModel rows at start-up cost ~95 ms of cold start (measured on the emulator:
    // 483 ms on main -> 578 ms with the rows built eagerly), so the rows are built on
    // first use and the IP/country lookup reads the packed table instead.
    function fetchData() {
        // The country name has to be on screen before the pane is ever opened, so it is
        // restored from the saved country code without building the 249 rows.
        var savedName = modelData.countryNameForCode(modelData.selectedCountryCode);
        if (savedName !== "")
            modelData.selectedCountry = savedName;
        getIpLocation();
    }
    function countryTableEntries() {
        return countryTable.split("|");
    }
    function countryNameForCode(code) {
        if (!code || code === "")
            return "";
        var entries = countryTableEntries();
        for (var i = 0; i < entries.length; i++) {
            var sep = entries[i].indexOf(":");
            if (sep > 0 && entries[i].substring(0, sep) === code)
                return entries[i].substring(sep + 1);
        }
        return "";
    }
    function countryIndex(code) {
        for (var i = 0; i < allCountriesModel.count; i++) {
            if (code && code !== "" && allCountriesModel.get(i).cca2 === code)
                return i;
        }
        return -1;
    }
    function ensureCountries() {
        if (allCountriesModel.count > 0)
            return;
        allCountriesModel.clear();
        var entries = countryTable.split("|");
        for (var i = 0; i < entries.length; i++) {
            var entry = entries[i];
            var sep = entry.indexOf(":");
            if (sep < 1)
                continue;
            var code = entry.substring(0, sep);
            allCountriesModel.append({
                    "id": i + 1,
                    "name": entry.substring(sep + 1),
                    "cca2": code,
                    "flagUrl": "",
                    "countryCode": code
                });
        }
        var idx = modelData.countryIndex(modelData.selectedCountryCode);
        if (idx >= 0) {
            modelData.selectedCountryIndex = idx;
            if (modelData.selectedCountry === "")
                modelData.selectedCountry = allCountriesModel.get(idx).name;
        }
    }
    function getIpLocation() {
        // A location the user chose always beats an address guess.
        if (modelData.manualCountry)
            return;
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "https://ipwho.is/");
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status !== 200) {
                console.log("Automatic location unavailable: HTTP " + xhr.status);
                return;
            }
            var data;
            try {
                data = JSON.parse(xhr.responseText);
            } catch (e) {
                console.log("Automatic location: unreadable response");
                return;
            }
            if (!data || data.success === false || modelData.manualCountry)
                return;
            modelData.selectedCountryCode = data.country_code || modelData.selectedCountryCode;
            var name = modelData.countryNameForCode(modelData.selectedCountryCode);
            modelData.selectedCountry = name !== "" ? name : (data.country || modelData.selectedCountry);
            var idx = modelData.countryIndex(modelData.selectedCountryCode);
            if (idx >= 0)
                modelData.selectedCountryIndex = idx;
            if (data.city)
                modelData.city = data.city;
            // The city's country, so changing the country clears it. Without this the
            // automatic city had no country and survived a country change that made it
            // foreign - the widgets kept showing another country's weather.
            modelData.cityCountryCode = data.country_code || modelData.selectedCountryCode;
            if (data.latitude)
                modelData.cityLat = String(data.latitude);
            if (data.longitude)
                modelData.cityLng = String(data.longitude);
        };
        xhr.send();
    }
    function selectCity(index) {
        if (index < 0 || index >= cityModel.count)
            return;
        var place = cityModel.get(index);
        modelData.city = place.city;
        modelData.cityLat = place.lat;
        modelData.cityLng = place.lng;
        modelData.cityCountryCode = place.countryCode || modelData.selectedCountryCode;
        // A chosen city outranks IP geolocation, and must survive a reboot.
        modelData.manualCountry = true;
    }
    function clearCity() {
        // Called when the country changes: the widgets must show nothing rather than
        // the weather and the prayer times of a city in the country we just left.
        modelData.city = "";
        modelData.cityLat = "";
        modelData.cityLng = "";
        modelData.cityCountryCode = "";
    }

    Settings {
        id: mainSettings

        property int backgroundType
        property alias city: modelData.city
        property alias cityCountryCode: modelData.cityCountryCode
        property alias cityLat: modelData.cityLat
        property alias cityLng: modelData.cityLng
        property alias firstLaunch: modelData.firstLaunch
        property color gradColor1
        property color gradColor2
        property url imageUrl
        property string imgAuthor
        property string imgSource
        property alias manualCountry: modelData.manualCountry
        property bool manuallyDisabledAccessibility: false
        property alias selectedCountry: modelData.selectedCountry
        property alias selectedCountryCode: modelData.selectedCountryCode
        property alias selectedCountryIndex: modelData.selectedCountryIndex
    }
    ListModel {
        id: settingsModel

        ListElement {
            submenu: false
            txt: "System settings"
            type: "button"
        }
        ListElement {
            submenu: true
            txt: "Select Country"
            type: "button"
        }
        ListElement {
            submenu: true
            txt: "Select your city"
            type: "menu"
        }
        ListElement {
            submenu: false
            txt: "Home button remapping"
            type: "switch"
        }
        ListElement {
            submenu: false
            txt: "UI tour"
            type: "button"
        }
        ListElement {
            submenu: false
            txt: "App version"
            type: "button"
        }
    }
    ListModel {
        id: allCountriesModel

    }
    ListModel {
        id: cityModel

    }
}
