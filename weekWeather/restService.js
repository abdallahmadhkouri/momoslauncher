const baseUrl = 'http://api.openweathermap.org'
const appid = '5b56c4ea0c390fe2a3aaee477c423906'

var BASE = "http://api.openweathermap.org/data/2.5/weather?"
var weatherServiceAppId = "5b56c4ea0c390fe2a3aaee477c423906"

function requestWeather(city, cb) {
    var xhr = new XMLHttpRequest()
    xhr.onreadystatechange = function() {
        print('xhr: on ready state change: ' + xhr.readyState)
        if(xhr.readyState === XMLHttpRequest.DONE) {
            if(cb) {
                var res = JSON.parse(xhr.responseText.toString())
                cb(res)
            }
        }
    }
    var params = "q=" + city + "&units=metric&appid=" + weatherServiceAppId
    print (BASE + params)
    xhr.open("GET", BASE + params)
    xhr.setRequestHeader('Content-Type', 'application/json')
    xhr.setRequestHeader('Accept', 'application/json')
    var data = ''
    xhr.send(data)
}




function getForecast(city)
{
    const uri = `${baseUrl}/data/2.5/forecast/daily?q=${city}&units=metric&appid=${appid}`;
    return getJSON(uri)
}

function getJSON(uri)
{
    return new Promise((resolve, reject) => {
       const xhr = new XMLHttpRequest();

       xhr.onreadystatechange = () => {
           if (xhr.readyState === XMLHttpRequest.DONE) {
               const { status, responseText } = xhr
               if(status === 200) {
                   resolve(JSON.parse(responseText))
               }
               else {
                   reject({ code: status, msg: responseText })
               }
           };
       }

       xhr.open("GET", uri)
       xhr.setRequestHeader('Accept', 'application/json');
       xhr.send()
   })
}
