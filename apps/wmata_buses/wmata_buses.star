"""
Applet: WMATA Buses
Summary: Buses in the WMATA system
Description: This app tells you the next buses to arrive at 1-2 bus stops in in Washington, DC.
Author: abrahamrowe
"""

load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

API_KEY = "42585dc3f14741fa999f64f6458727fa"
API_HEADERS = {"api_key": API_KEY, "Accept": "application/json"}
PREDICTIONS_URL = "https://api.wmata.com/NextBusService.svc/json/jPredictions?StopID={}"
SCHEDULE_URL = "https://api.wmata.com/Bus.svc/json/jStopSchedule?StopID={}&Date={}"
POSITIONS_URL = "https://api.wmata.com/Bus.svc/json/jBusPositions"

TIMEZONE = "America/New_York"
WMATA_TIME_FORMAT = "2006-01-02T15:04:05"
DATE_FORMAT = "2006-01-02"

DEFAULT_STOP_N = "1002491"
DEFAULT_STOP_S = "1002493"

SCREEN_WIDTH = 64
ROW_HEIGHT = 14
BADGE_HEIGHT = 13
BADGE_COLOR = "#00f"
LIVE_COLOR = "#FFD580"
SCHEDULED_COLOR = "#999"

# Fonts to try for the route badge, largest first, and the widest the badge may get.
BADGE_FONTS = ["6x13", "5x8", "tom-thumb"]
MAX_BADGE_WIDTH = 27

def main(config):
    stop_n = config.str("busStopN", DEFAULT_STOP_N).strip()
    stop_s = config.str("busStopS", DEFAULT_STOP_S).strip()
    now = time.now().in_location(TIMEZONE)

    if not stop_s or stop_s == stop_n:
        # One stop: show its next two buses.
        arrivals = get_arrivals(stop_n, now)
        rows = [arrival_at(arrivals, 0), arrival_at(arrivals, 1)]
    else:
        rows = [arrival_at(get_arrivals(stop_n, now), 0), arrival_at(get_arrivals(stop_s, now), 0)]

    font, badge_width = badge_style([row["route"] for row in rows])

    return render.Root(
        child = render.Column(
            children = [
                render_row(rows[0], font, badge_width),
                render.Box(width = SCREEN_WIDTH, height = 1),
                render.Box(width = SCREEN_WIDTH, height = 1, color = "#ffffff"),
                render.Box(width = SCREEN_WIDTH, height = 2),
                render_row(rows[1], font, badge_width),
            ],
        ),
    )

def arrival_at(arrivals, index):
    if index < len(arrivals):
        return arrivals[index]
    return {"route": "--", "direction": "No buses scheduled", "minutes": None, "live": False}

def get_arrivals(stop_id, now):
    """Returns the upcoming buses at a stop, soonest first."""
    response = http.get(PREDICTIONS_URL.format(stop_id), headers = API_HEADERS, ttl_seconds = 60)
    if response.status_code == 200:
        return [
            {
                "route": p["RouteID"],
                "direction": p["DirectionText"],
                "minutes": int(p["Minutes"]),
                "live": True,
            }
            for p in response.json().get("Predictions") or []
        ]

    # WMATA's real-time predictions endpoint has been failing (HTTP 500) for every stop, so fall back
    # to estimating arrivals from the stop's schedule and how late each bus is running.
    print("WMATA predictions request failed with status {}; estimating from the schedule.".format(response.status_code))
    return estimate_arrivals(stop_id, now)

def estimate_arrivals(stop_id, now):
    buses = get_buses_by_trip()
    arrivals = []
    seen = {}
    for date in schedule_dates(now):
        for stop_time in get_schedule(stop_id, date):
            key = stop_time["TripID"] + stop_time["ScheduleTime"]
            if key in seen:
                continue
            seen[key] = True

            scheduled = time.parse_time(stop_time["ScheduleTime"], format = WMATA_TIME_FORMAT, location = TIMEZONE)
            bus = buses.get(stop_time["TripID"])
            delay_seconds = 0
            if bus:
                delay_seconds = int(bus["Deviation"] * 60)
                trip_start = time.parse_time(bus["TripStartTime"], format = WMATA_TIME_FORMAT, location = TIMEZONE)
                if delay_seconds < 0 and now < trip_start:
                    # A bus waiting at the start of its route reports itself as far ahead of schedule.
                    delay_seconds = 0

            arrival = scheduled + time.second * delay_seconds
            if arrival < now:
                continue

            arrivals.append({
                "route": stop_time["RouteID"],
                "direction": "{} to {}".format(stop_time["TripDirectionText"].title(), stop_time["TripHeadsign"].title()),
                "minutes": int((arrival - now).minutes),
                "live": bus != None,
            })

    return sorted(arrivals, key = lambda a: a["minutes"])

def schedule_dates(now):
    # A day's schedule runs until about 1am the next morning, so just after midnight
    # the next buses can still be on yesterday's schedule.
    dates = [now.format(DATE_FORMAT)]
    if now.hour < 3:
        dates.append((now - time.hour * 24).format(DATE_FORMAT))
    return dates

def get_schedule(stop_id, date):
    response = http.get(SCHEDULE_URL.format(stop_id, date), headers = API_HEADERS, ttl_seconds = 3600)
    if response.status_code != 200:
        fail("WMATA schedule request for stop {} failed with status {}".format(stop_id, response.status_code))
    return response.json().get("ScheduleArrivals") or []

def get_buses_by_trip():
    """Returns the live position of every bus, keyed by the trip it is running."""
    response = http.get(POSITIONS_URL, headers = API_HEADERS, ttl_seconds = 30)
    if response.status_code != 200:
        # Without live positions we can still show scheduled times.
        print("WMATA bus positions request failed with status {}".format(response.status_code))
        return {}
    return {bus["TripID"]: bus for bus in response.json().get("BusPositions") or []}

def badge_style(routes):
    """Picks the largest font that fits every route name, and a badge width that fits the longest."""
    for font in BADGE_FONTS:
        width = max([render.Text(route, font = font).size()[0] for route in routes]) + 2
        if width <= MAX_BADGE_WIDTH:
            return font, width
    return BADGE_FONTS[-1], MAX_BADGE_WIDTH

def render_row(arrival, font, badge_width):
    if arrival["minutes"] == None:
        minutes = ""
    else:
        minutes = "{} min".format(arrival["minutes"])

    return render.Row(
        children = [
            render.Box(
                color = BADGE_COLOR,
                width = badge_width,
                height = BADGE_HEIGHT,
                child = render.Text(content = arrival["route"], font = font),
            ),
            render.Box(width = 1, height = ROW_HEIGHT),
            render.Column(
                main_align = "start",
                cross_align = "left",
                children = [
                    render.Marquee(
                        width = SCREEN_WIDTH - badge_width - 1,
                        child = render.Text(arrival["direction"]),
                    ),
                    render.Text(
                        content = minutes,
                        font = "tom-thumb",
                        color = LIVE_COLOR if arrival["live"] else SCHEDULED_COLOR,
                    ),
                ],
            ),
        ],
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "busStopN",
                name = "Northbound Bus Stop ID",
                desc = "Go to https://buseta.wmata.com, and click on the stop. But the numbers only after the Bus Stop #. For example: 1002362.",
                icon = "bus",
            ),
            schema.Text(
                id = "busStopS",
                name = "Southbound Bus Stop ID",
                desc = "Same as the northbound instructions for the southbound stop. If you'd like to display the next two buses for a single stop, enter the Northbound stop ID again.",
                icon = "bus",
            ),
        ],
    )
