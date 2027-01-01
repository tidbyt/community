"""
LLT Bus - a Tidbyt (Pixlet) tile.

Next departures from a Luleå (or any Swedish) stop, via ResRobot v2.1.
Type your stop by name - the app resolves it to a stop id for you.
Fixed-width columns, sorted by time, upcoming only, dims at night.
Green time = real-time data, cyan = scheduled.

Free ResRobot key: https://www.trafiklab.se  (ResRobot v2.1)
"""

load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

TZ = "Europe/Stockholm"
FONT = "tom-thumb"
LOOKUP_URL = "https://api.resrobot.se/v2.1/location.name"
DEPART_URL = "https://api.resrobot.se/v2.1/departureBoard"
NIGHT_FROM, NIGHT_TO = 23, 8

DAY = {
    "amber": "#ffa000",
    "green": "#5ae664",
    "cyan": "#00c8ff",
    "grey": "#9a9a9a",
    "white": "#e6e6e6",
    "div": "#333333",
}
NIGHT = {
    "amber": "#4a2f00",
    "green": "#1b3d20",
    "cyan": "#063845",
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

def resolve_stop(stop, key):
    if stop.isdigit():
        return stop
    resp = http.get(
        LOOKUP_URL,
        params = {"input": stop, "accessId": key, "format": "json"},
        ttl_seconds = 86400,
    )
    if resp.status_code != 200:
        return None
    for item in resp.json().get("stopLocationOrCoordLocation", []):
        sl = item.get("StopLocation")
        if sl:
            return sl.get("extId") or sl.get("id")
    return None

def main(config):
    key = config.get("resrobot_key", "")
    stop = config.get("stop", "")
    if not key or not stop:
        return msg("set key + stop", "#ffa000")

    now = time.now().in_location(TZ)
    night = now.hour >= NIGHT_FROM or now.hour < NIGHT_TO
    p = NIGHT if night else DAY

    stop_id = resolve_stop(stop, key)
    if not stop_id:
        return msg("stop not found", p["grey"])

    resp = http.get(DEPART_URL, params = {
        "id": stop_id,
        "accessId": key,
        "format": "json",
        "duration": "180",
        "maxJourneys": "12",
    }, ttl_seconds = 900)
    if resp.status_code != 200:
        return msg("bus %d" % resp.status_code, p["grey"])

    now_key = now.format("2006-01-02 15:04")
    items = []
    for dep in resp.json().get("Departure", []):
        sched = dep.get("time") or ""
        rt = dep.get("rtTime")
        t = rt or sched
        if not t:
            continue
        d = dep.get("rtDate") or dep.get("date") or now.format("2006-01-02")
        if rt and sched and rt > sched:
            cat = "late"  # realtime later than timetable
        elif rt:
            cat = "live"  # realtime, on time
        else:
            cat = "sched"  # timetable only (no realtime from operator)
        line = dep.get("transportNumber") or dep.get("name", "?").split(" ")[-1]
        dest = (dep.get("direction") or "").split(" (")[0][:8]  # drop "(Luleå kn)"
        items.append((d + " " + t, line, dest, t[:5], cat))

    items = sorted(items, key = lambda x: x[0])
    upcoming = [it for it in items if it[0][:16] >= now_key]
    show = (upcoming if upcoming else items)[:10]

    colmap = {"late": p["amber"], "live": p["green"], "sched": p["cyan"]}
    rows = []
    for _, line, dest, hhmm, cat in show:
        tcol = colmap[cat]
        rows.append(render.Row(children = [
            cell(line, 2, p["amber"]),  # line no.
            cell(dest, 8, p["white"]),  # destination
            cell(hhmm, 5, tcol, right = True),
        ]))

    if not rows:
        rows = [render.Text("no departures", font = FONT, color = p["grey"])]

    return render.Root(
        delay = 90,
        show_full_animation = True,
        child = render.Column(children = [
            render.Row(children = [
                cell("BUS", 10, p["amber"]),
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
                id = "resrobot_key",
                name = "ResRobot API key",
                desc = "Free from trafiklab.se (ResRobot v2.1)",
                icon = "key",
            ),
            schema.Text(
                id = "stop",
                name = "Stop",
                desc = "Stop name (e.g. Luleå Centrum) or a ResRobot stop id",
                icon = "bus",
            ),
        ],
    )
