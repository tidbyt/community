"""
LLA Departures - a Tidbyt (Pixlet) tile.

Next flights departing Luleå (LLA) - flight, destination, time - via the Swedavia
FlightInfo API. Fixed-width columns, sorted by time, upcoming only. Rolls into
tomorrow (with a date divider) when today runs low. Dims automatically at night.

API usage: cached 1 h; tomorrow is only fetched when today is thin - well inside
the FlightInfo Free tier (10k requests / 30 days).

Free Swedavia key: https://apideveloper.swedavia.se  (subscribe to FlightInfo Free)
Set airport to any Swedavia IATA (LLA, ARN, GOT, BMA, MMX...).
"""

load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

TZ = "Europe/Stockholm"
FONT = "tom-thumb"
URL = "https://api.swedavia.se/flightinfo/v2/{airport}/departures/{date}"
MIN_TODAY = 6  # if fewer upcoming than this today, also fetch tomorrow
NIGHT_FROM, NIGHT_TO = 23, 8  # dim between 23:00 and 08:00 local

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
    # Fixed-width pixel column (tom-thumb glyph = 4px), aligned within its box.
    return render.Box(
        width = width * 4,
        height = 6,
        child = render.Row(
            expanded = True,
            main_align = "end" if right else "start",
            children = [render.Text(text[:width], font = FONT, color = color)],
        ),
    )

def iata(name):
    # Swedavia gives "Paris ORY" - take the trailing 3-letter code if present.
    if not name:
        return "---"
    parts = name.split(" ")
    last = parts[-1] if parts else ""
    if len(last) == 3 and last.isupper():
        return last
    return name[:3].upper()

def fetch_day(airport, key, date):
    resp = http.get(
        URL.format(airport = airport, date = date),
        headers = {"Ocp-Apim-Subscription-Key": key, "Accept": "application/json"},
        ttl_seconds = 3600,  # cache 1 h (flights change slowly)
    )
    if resp.status_code != 200:
        return resp.status_code, []
    body = resp.json()
    return 200, (body.get("flights", body) if type(body) == "dict" else body)

def category(status, est, sched):
    status = (status or "").upper()
    if status in ("CAN", "DEL"):
        return "cancel"
    if status in ("DEP", "ACT", "AIR", "GTO", "LAN", "ARR"):
        return "done"
    if est and sched and est > sched:
        return "delay"
    return "sched"

def to_item(f, day):
    # Swedavia field names vary by API version - verify against live JSON.
    dt = f.get("departureTime", {}) if type(f.get("departureTime")) == "dict" else {}
    sched = dt.get("scheduledUtc") or f.get("scheduledTime") or ""
    est = dt.get("estimatedUtc") or f.get("estimatedTime") or ""
    t = est or sched
    if not t:
        return None
    dest = (f.get("arrivalAirportSwedish") or f.get("arrivalAirportEnglish") or "")
    status = (f.get("locationAndStatus") or {}).get("flightLegStatus") or ""
    return (t, day, f.get("flightId", "----"), iata(dest), t[11:16], category(status, est, sched))

def main(config):
    key = config.get("swedavia_key", "")
    airport = config.get("airport", "LLA").upper()
    if not key:
        return msg("set swedavia key", "#ffa000")

    now = time.now().in_location(TZ)
    night = now.hour >= NIGHT_FROM or now.hour < NIGHT_TO
    p = NIGHT if night else DAY

    now_key = now.in_location("UTC").format("2006-01-02T15:04")
    nxt = now + time.parse_duration("24h")
    tmrw_label = nxt.format("Mon Jan 2")

    st, f_today = fetch_day(airport, key, now.format("2006-01-02"))
    items = [it for it in [to_item(f, 0) for f in f_today] if it != None]

    # Only spend a second API call on tomorrow when today is running low.
    upcoming_today = [it for it in items if it[0][:16] >= now_key]
    if len(upcoming_today) < MIN_TODAY:
        _, f_tmrw = fetch_day(airport, key, nxt.format("2006-01-02"))
        items += [it for it in [to_item(f, 1) for f in f_tmrw] if it != None]

    if not items and st != 200:
        return msg("flights %d" % st, p["grey"])

    items = sorted(items, key = lambda x: x[0])  # sort by time
    upcoming = [it for it in items if it[0][:16] >= now_key]  # drop past ones
    show = (upcoming if upcoming else items)[:10]

    colmap = {"cancel": p["red"], "delay": p["amber"], "done": p["green"], "sched": p["cyan"]}
    rows = []
    shown_tmrw = False
    for _, day, fid, code, hhmm, cat in show:
        if day == 1 and not shown_tmrw:
            rows.append(render.Text("-- " + tmrw_label + " --", font = FONT, color = p["amber"]))
            shown_tmrw = True
        tcol = colmap[cat]
        fcol = p["red"] if cat == "cancel" else p["grey"]  # whole row reads red if cancelled
        rows.append(render.Row(children = [
            cell(fid, 6, fcol),  # flight no.
            cell(code, 4, p["white"]),  # destination
            cell(hhmm, 5, tcol, right = True),
        ]))

    if not rows:
        rows = [render.Text("no departures", font = FONT, color = p["grey"])]

    return render.Root(
        delay = 90,
        child = render.Column(children = [
            render.Row(children = [
                cell(airport + " DEP", 10, p["amber"]),
                cell(now.format("15:04"), 5, p["grey"], right = True),
            ]),
            render.Box(width = 64, height = 1, color = p["div"]),
            render.Marquee(
                height = 25,
                scroll_direction = "vertical",
                child = render.Column(children = rows),
            ),
        ]),
    )

def msg(text, color):
    return render.Root(child = render.Box(child = render.WrappedText(text, font = FONT, color = color)))

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "swedavia_key",
                name = "Swedavia API key",
                desc = "Free from apideveloper.swedavia.se (FlightInfo)",
                icon = "key",
            ),
            schema.Text(
                id = "airport",
                name = "Airport IATA",
                desc = "Default LLA (Luleå)",
                icon = "plane",
                default = "LLA",
            ),
        ],
    )
