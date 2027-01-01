"""
Aurora - a Tidbyt (Pixlet) tile for Luleå.

Shows the current planetary Kp index (NOAA SWPC), cloud cover and temperature
(Open-Meteo), and a one-word verdict on whether it's worth looking up tonight.
No API key needed. Dims at night.

Kp    - NOAA:       https://services.swpc.noaa.gov/json/planetary_k_index_1m.json
Cloud - Open-Meteo: https://api.open-meteo.com/v1/forecast
"""

load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

TZ = "Europe/Stockholm"
FONT = "tom-thumb"
NIGHT_FROM, NIGHT_TO = 23, 8
KP_URL = "https://services.swpc.noaa.gov/json/planetary_k_index_1m.json"
WX_URL = "https://api.open-meteo.com/v1/forecast"

DAY = {
    "amber": "#ffa000",
    "green": "#5ae664",
    "cyan": "#00c8ff",
    "red": "#ff3b30",
    "grey": "#9a9a9a",
    "white": "#e6e6e6",
    "div": "#333333",
}
NIGHT = {
    "amber": "#4a2f00",
    "green": "#1b3d20",
    "cyan": "#063845",
    "red": "#6e1a12",
    "grey": "#242424",
    "white": "#3a3a3a",
    "div": "#0f0f0f",
}

def cell(text, width, color, right = False):
    return render.Box(
        width = width * 4,
        height = 6,
        child = render.Row(
            expanded = True,
            main_align = "end" if right else "start",
            children = [render.Text(text[:width], font = FONT, color = color)],
        ),
    )

def rnd(x):
    return int(x + 0.5) if x >= 0 else -int(-x + 0.5)

def main(config):
    lat = config.get("lat", "65.58")
    lon = config.get("lon", "22.15")
    now = time.now().in_location(TZ)
    night = now.hour >= NIGHT_FROM or now.hour < NIGHT_TO
    p = NIGHT if night else DAY

    # Kp
    kp = None
    r = http.get(KP_URL, ttl_seconds = 1800)
    if r.status_code == 200:
        arr = r.json()
        if arr:
            kp = arr[-1].get("estimated_kp", arr[-1].get("kp_index", 0)) or 0

    # Cloud + temp
    cloud, temp = None, None
    r2 = http.get(WX_URL, params = {
        "latitude": lat,
        "longitude": lon,
        "current": "cloud_cover,temperature_2m",
    }, ttl_seconds = 1800)
    if r2.status_code == 200:
        c = r2.json().get("current", {})
        cloud = c.get("cloud_cover")
        temp = c.get("temperature_2m")

    # Colours + verdict
    kpcol = p["grey"]
    if kp != None:
        kpcol = p["green"] if kp >= 4 else (p["amber"] if kp >= 2 else p["grey"])
    cloudcol = p["grey"]
    if cloud != None:
        cloudcol = p["green"] if cloud <= 30 else (p["amber"] if cloud <= 70 else p["grey"])

    if kp == None or cloud == None:
        verdict, vcol = "NO DATA", p["grey"]
    elif cloud > 70:
        verdict, vcol = "CLOUDY", p["grey"]
    elif kp >= 4:
        verdict, vcol = "STRONG", p["green"]
    elif kp >= 2:
        verdict, vcol = "MAYBE", p["amber"]
    else:
        verdict, vcol = "QUIET", p["grey"]

    k10 = rnd(kp * 10) if kp != None else 0
    kp_s = ("%d.%d" % (k10 // 10, k10 % 10)) if kp != None else "--"
    cloud_s = ("%d%%" % cloud) if cloud != None else "--"
    temp_s = ("%dC" % rnd(temp)) if temp != None else "--"

    def line(label, value, vc):
        return render.Row(children = [cell(label, 9, p["white"]), cell(value, 6, vc, right = True)])

    return render.Root(
        child = render.Column(children = [
            render.Row(children = [
                cell("AURORA", 10, vcol),
                cell(now.format("15:04"), 5, p["grey"], right = True),
            ]),
            render.Box(width = 64, height = 1, color = p["div"]),
            line("Kp", kp_s, kpcol),
            line("Cloud", cloud_s, cloudcol),
            line("Temp", temp_s, p["grey"]),
            render.Text(verdict, font = FONT, color = vcol),
        ]),
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(id = "lat", name = "Latitude", desc = "Default Luleå 65.58", icon = "locationDot", default = "65.58"),
            schema.Text(id = "lon", name = "Longitude", desc = "Default Luleå 22.15", icon = "locationDot", default = "22.15"),
        ],
    )
