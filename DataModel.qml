import QtQuick
import QtCore
//import Qt.labs.settings


Item {
    id: modelData
    property bool firstLaunch: true
    property bool askedForAccessibility: false
    property alias manuallyDisabledAccessibility: mainSettings.manuallyDisabledAccessibility
    property bool homeBinding : true

    property alias  backgroundType : mainSettings.backgroundType
    property alias gradColor1 : mainSettings.gradColor1
    property alias gradColor2 : mainSettings.gradColor2
    property alias imageUrl : mainSettings.imageUrl
    property alias imgAuthor : mainSettings.imgAuthor
    property alias imgSource : mainSettings.imgSource

    property alias allCountriesDatastore: mainSettings.allCountriesDatastore

//    property alias cityLatLngReady: modelData.cityLatLngReady

    property bool manualCountry //: false
    property string selectedCountry: ""
    property int selectedCountryIndex
    property string selectedCountryCode: ""


//    onSelectedCountryChanged: print(selectedCountry)

    property alias settingsModel : settingsModel
    property alias allCountriesModel : allCountriesModel
    property alias cityModel : cityModel

    property bool autocompleteLoading

    property string city: ""
    property string cityLat: ""
    property string cityLng: ""

    property string googleApiKey: "REMOVED"
    property string ipApiApiKey: "REMOVED"


    onHomeBindingChanged: if (Qt.platform.os === "android") {
                              if (homeBinding === true) {
                                  __platform.sendCode(25)
                              } else {
                                  __platform.sendCode(26)
                              }
                              __platform.crashlyticsSetCustomKey("modelData.homeBinding",homeBinding)
                          }

    Settings{
        id : mainSettings
        property alias firstLaunch : modelData.firstLaunch
        property bool manuallyDisabledAccessibility: false

        property int backgroundType : 0
        property color gradColor1 : "#1e213a"
        property color gradColor2 : "#1e213a"
        property url imageUrl
        property string imgAuthor
        property string imgSource

        property string allCountriesDatastore: ""

        property alias homeBinding : modelData.homeBinding

        property alias manualCountry : modelData.manualCountry
        property alias selectedCountry: modelData.selectedCountry
        property alias selectedCountryIndex : modelData.selectedCountryIndex
        property alias selectedCountryCode : modelData.selectedCountryCode

        property alias city: modelData.city
        property alias cityLat: modelData.cityLat
        property alias cityLng: modelData.cityLng
    }

    ListModel {
        id: settingsModel
        ListElement {
            txt: "System settings"
            type: "button"
            submenu: false
        }
        ListElement {
            txt: "Select Country"
            type: "button"
            submenu: true
        }
        ListElement {
            txt: "Select your city"
            type: "menu"
            submenu: true
        }
        ListElement {
            txt: "Home button remapping"
            type: "switch"
            submenu: false
        }
        ListElement {
            txt: "UI tour"
            type: "button"
            submenu: false
        }
        ListElement {
            txt: "App version"
            type: "button"
            submenu: false
        }
    }

    ListModel {
        id: allCountriesModel
    }

    ListModel {
        id: cityModel
    }

    function fetchData() {
//        modelData.manualCountry = false
        getAllCountries()
    }

    function getAllCountries() {
        if (mainSettings.allCountriesDatastore) {
            loadAllCountriesFromCache()
        } else {
            loadAllCountriesFromNetwork()
        }
    }
    function loadAllCountriesFromCache() {
        allCountriesModel.clear()
        var allCountriesTempModel = JSON.parse(mainSettings.allCountriesDatastore)
        for (var i = 0; i < allCountriesTempModel.length; i++) {
            allCountriesModel.append({
                                         "id": allCountriesTempModel[i].id,
                                         "name": allCountriesTempModel[i].name,
                                         "cca2": allCountriesTempModel[i].cca2,
                                         "flagUrl": allCountriesTempModel[i].flagUrl,
                                         "countryCode": allCountriesTempModel[i].cca2
                                     })
        }
        getIpLocation()
    }
    function loadAllCountriesFromNetwork() {
        allCountriesModel.clear()
        mainSettings.allCountriesDatastore = ""
        var allCountriesUrl = "https://restcountries.com/v3.1/all"
        var allCountriesXhr = new XMLHttpRequest();
        var allCountriesTempModel = []
        allCountriesXhr.open("GET", allCountriesUrl);
        allCountriesXhr.onreadystatechange = function() {
            if (allCountriesXhr.readyState === XMLHttpRequest.DONE) {
                if (allCountriesXhr.status === 200) {
                    var allCountriesData = JSON.parse(allCountriesXhr.responseText);

                    // Sort the countries alphabetically by name
                    allCountriesData.sort((a, b) => a.name.common.localeCompare(b.name.common));

                    for (var i = 0; i < allCountriesData.length; i++) {
                        allCountriesModel.append({
                                                     "id": i+1,
                                                     "name": allCountriesData[i].name.common,
                                                     "cca2": allCountriesData[i].cca2,
                                                     "flagUrl": allCountriesData[i].flags.png,
                                                     "countryCode": allCountriesData[i].cca2
                                                 })
                        allCountriesTempModel.push((allCountriesModel.get(i)))
                    }
                    mainSettings.allCountriesDatastore = JSON.stringify(allCountriesTempModel)
                    getIpLocation()
                } else {
                    console.error("Error getting allcountries");
                }
            }
        }
        allCountriesXhr.send();
    }

    function getIpLocation() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "http://api.ipapi.com/api/check?access_key="+ipApiApiKey);
//        print("http://api.ipapi.com/api/check?access_key="+ipApiApiKey)
        //url : http://api.ipapi.com/api/check?access_key=9dc8c064acdd72e38f81a436e83b8eeb
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                if (xhr.status === 200) {
                    var data = JSON.parse(xhr.responseText);
                    if(!modelData.manualCountry){
                        modelData.selectedCountry = data.country_name
                        modelData.selectedCountryCode = data.country_code
                        modelData.city = data.city
                        cityLat = data.latitude
                        cityLng = data.longitude
                        for (var i = 0; i < allCountriesModel.count ; i++) {
                            if (allCountriesModel.get(i).name === modelData.selectedCountry) {
                                modelData.selectedCountryIndex = i
                                break
                            }
                        }
                    }
                } else {
                    console.error("Error getting automatic location data");
                }
            }
        }
        xhr.send();
    }
    function fetchAutocomplete(city) {
        modelData.autocompleteLoading = true
        var xhr = new XMLHttpRequest()
        var autoComleteUrl = "https://maps.googleapis.com/maps/api/place/autocomplete/json?input=" + city + "&types=(cities)" + "&components=country:" + modelData.selectedCountryCode + "&key="+googleApiKey
        xhr.open("GET", autoComleteUrl)

        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                var response = JSON.parse(xhr.responseText)
                if (response.status === "OK") {
                    cityModel.clear()
                    for (var i = 0; i < response.predictions.length; i++) {
                        cityModel.append({"city": response.predictions[i].description.split(',')[0] , "placeId":response.predictions[i].place_id})
                    }
                } else {
                    console.log("Error: " + response.status)
                }
                modelData.autocompleteLoading = false
            }
        }
        xhr.send()
    }

    function getPlaceDetails(placeId) {
        var placeDetailsUrl = "https://maps.googleapis.com/maps/api/place/details/json?placeid=" + placeId + "&fields=name,geometry&key=" + googleApiKey;
        var xhr = new XMLHttpRequest();
        xhr.open("GET", placeDetailsUrl);
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE) {
                var response = JSON.parse(xhr.responseText);
                if (response.status === "OK") {
                    var place = response.result;
                    cityLat = place.geometry.location.lat
                    cityLng = place.geometry.location.lng
                } else {
                    console.log("Error retrieving place details: " + response.status);
                }
            }
        };
        xhr.send();
    }
}
