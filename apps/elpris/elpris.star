"""
Elpris - a Tidbyt (Pixlet) tile.

Swedish electricity spot price for your zone (SE1-SE4) - the price right now, the
cheapest upcoming slot today and the day's peak. Colour-coded cheap/mid/dear.
Free, no key (elprisetjustnu.se). Dims at night.
"""

load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

TZ = "Europe/Stockholm"
FONT = "CG-pixel-3x5-mono"
URL = "https://www.elprisetjustnu.se/api/v1/prices/{y}/{m}-{d}_{zone}.json"

DAY = {
    "amber": "#ffa000",
    "green": "#5ae664",
    "red": "#ff3b30",
    "grey": "#9a9a9a",
    "white": "#e6e6e6",
    "div": "#333333",
}
NIGHT = {
    "amber": "#4a2f00",
    "green": "#1b3d20",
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

def ore(sek):
    return int(sek * 100 + 0.5)

def is_night(hour, on, dfrom, dto):
    if not on or dfrom == dto:
        return False
    if dfrom < dto:
        return hour >= dfrom and hour < dto
    return hour >= dfrom or hour < dto

def main(config):
    zone = config.get("zone", "SE1").upper()
    now = time.now().in_location(TZ)
    dim_on = config.get("dim", "true") != "false"
    dim_from = int(config.get("dim_from", "23"))
    dim_to = int(config.get("dim_to", "8"))
    night = is_night(now.hour, dim_on, dim_from, dim_to)
    p = NIGHT if night else DAY

    url = URL.format(y = now.format("2006"), m = now.format("01"), d = now.format("02"), zone = zone)
    r = http.get(url, ttl_seconds = 1800)
    if r.status_code != 200:
        return msg("elpris %d" % r.status_code, p["grey"])
    prices = r.json()
    if not prices:
        return msg("no prices", p["grey"])

    now_hm = now.format("15:04")
    cur = prices[0]
    lo = prices[0]
    hi = prices[0]
    upc = None
    for e in prices:
        hm = e["time_start"][11:16]
        s = e["SEK_per_kWh"]
        if hm <= now_hm:
            cur = e
        if s < lo["SEK_per_kWh"]:
            lo = e
        if s > hi["SEK_per_kWh"]:
            hi = e
        if hm >= now_hm and (upc == None or s < upc["SEK_per_kWh"]):
            upc = e
    if upc == None:
        upc = lo

    span = hi["SEK_per_kWh"] - lo["SEK_per_kWh"]
    frac = 0.0 if span <= 0 else (cur["SEK_per_kWh"] - lo["SEK_per_kWh"]) / span
    nowcol = p["green"] if frac < 0.34 else (p["amber"] if frac < 0.67 else p["red"])

    def row(label, value, col):
        return render.Row(children = [cell(label, 5, p["white"]), cell(value, 10, col, right = True)])

    return render.Root(
        child = render.Column(children = [
            render.Row(children = [
                cell("EL " + zone, 9, p["amber"]),
                cell(now.format("15:04"), 6, p["grey"], right = True),
            ]),
            render.Box(width = 64, height = 1, color = p["div"]),
            row("Nu", "%d ore" % ore(cur["SEK_per_kWh"]), nowcol),
            row("Min", "%d  %s:00" % (ore(upc["SEK_per_kWh"]), upc["time_start"][11:13]), p["green"]),
            row("Max", "%d  %s:00" % (ore(hi["SEK_per_kWh"]), hi["time_start"][11:13]), p["red"]),
        ]),
    )

def msg(text, color):
    return render.Root(child = render.Box(child = render.WrappedText(text, font = FONT, color = color)))

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "zone",
                name = "Price zone",
                icon = "bolt",
                default = "SE1",
                desc = "Swedish electricity area",
                options = [schema.Option(display = z, value = z) for z in ("SE1", "SE2", "SE3", "SE4")],
            ),
            schema.Toggle(
                id = "dim",
                name = "Dim overnight",
                icon = "moon",
                default = True,
                desc = "Dim the tile overnight",
            ),
            schema.Dropdown(
                id = "dim_from",
                name = "Dim from",
                icon = "moon",
                default = "23",
                desc = "Hour dimming starts",
                options = [schema.Option(display = ("0" + str(h))[-2:] + ":00", value = str(h)) for h in range(24)],
            ),
            schema.Dropdown(
                id = "dim_to",
                name = "Dim to",
                icon = "sun",
                default = "8",
                desc = "Hour dimming ends",
                options = [schema.Option(display = ("0" + str(h))[-2:] + ":00", value = str(h)) for h in range(24)],
            ),
        ],
    )
