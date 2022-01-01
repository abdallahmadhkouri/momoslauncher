var BASE = "http://api.pray.zone/v2/times/today.json"

function getToday(cb) {
    // GET https://api.pray.zone/v2/times/today.json?city=paris
    request('GET', null, null, cb)
}

function createColor(entry, cb) {
    // POST http://localhost:5000/colors
    request('POST', null, entry, cb)
}

function prayertimesToday(name, cb) {
    // GET http://localhost:5000/colors/${name}
    //GET https://api.pray.zone/v2/times/today.json?city=paris
    request('GET', name, null, cb)
}

function updateColor(name, entry, cb) {
    // PUT http://localhost:5000/colors/${name}
    request('PUT', name, entry, cb)
}

function deleteColor(name, cb) {
    // DELETE http://localhost:5000/colors/${name}
    request('DELETE', name, null, cb)
}

function request(verb, endpoint, obj, cb) {
    //print('request: ' + verb + ' ' + BASE + (endpoint ? '?' + endpoint : ''))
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
    print (verb, BASE + (endpoint ? '?' + "city" + '=' + endpoint : ''))
    xhr.open(verb, BASE + (endpoint ? '?' + "city" + '=' + endpoint + "&school=" + 4 : ''))
    xhr.setRequestHeader('Content-Type', 'application/json')
    xhr.setRequestHeader('Accept', 'application/json')
    var data = obj ? JSON.stringify(obj) : ''
    xhr.send(data)
}

