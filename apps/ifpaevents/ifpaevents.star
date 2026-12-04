"""
Applet: IFPAEvents
Summary: See Upcoming IFPA Events
Description: Display a list of upcoming International Flipper Pinball Association events based on location.
Author: coreyhulse
"""

load("encoding/json.star", "json")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("secret.star", "secret")
load("time.star", "time")

# The app's shared IFPA API key, encrypted for Tidbyt's servers. It only decrypts
# there; when developing locally, set your own key in the app settings instead.
API_KEY = """
AV6+xWcE4xLjY/trQeMvjONNAgvyskvkqA+t3Q4t34QxwhTG8d6V2ZbNoPF6TBDjR4+e/OaPLNBdbYvvfXEHo01QvJRhx/CnheVFJ/oSteVb6VtLOhG0yLxdGZW93qaR6kV4aSHVm/75EboCOC/U/imIPgPeVkT5f/7LEOWlnKE+x5wXPvk=
"""

IFPA_CALENDAR_URL = "https://api.ifpapinball.com/v2/calendar/search"
CACHE_TIME_IN_SECONDS = 3600
DEFAULT_MAX_DISTANCE = "50"

# Frames to wait before event rows start scrolling (40 x 50ms = 2 seconds).
SCROLL_DELAY_FRAMES = 40

WIDTH = 64
MAX_EVENTS = 3

FONT = "tom-thumb"
HEADER_COLOR = "#ff0"
LOCALITY_COLOR = "#c50"
DATE_COLOR = "#ff0"
CITY_COLOR = "#48f"
NAME_COLOR = "#fff"
MESSAGE_COLOR = "#aaa"

# Default location is the old PAPA Headquarters in Carnegie, PA
DEFAULT_LOCATION = json.encode({
    "lat": "40.400046",
    "lng": "-80.095728",
    "description": "Carnegie, PA, USA",
    "locality": "Carnegie",
    "place_id": "ChIJTR1tUdj3NIgRtGxUcq5Luk4",
    "timezone": "America/New_York",
})

def get_api_key(config):
    # A key set in the app settings wins over the shared one.
    return config.str("ifpa_api_key", "").strip() or secret.decrypt(API_KEY) or ""

def get_max_distance(config):
    value = config.str("max_distance", DEFAULT_MAX_DISTANCE).strip()
    if not value.isdigit() or int(value) == 0:
        return DEFAULT_MAX_DISTANCE
    return value

def get_locality(location):
    locality = location.get("locality")
    if not locality:
        description = location.get("description", "")
        locality = description.split(",")[0] if description else "Nearby"

    # "IFPA " plus the locality has to fit on one line, with a character to spare
    # (tom-thumb is 4px per character).
    max_chars = WIDTH // 4 - 6
    return locality[:max_chars].strip()

def format_date(start_date):
    if not start_date:
        return "TBD"
    return time.parse_time(start_date, format = "2006-01-02").format("Jan 2")

def fetch_events(location, max_distance, api_key):
    """Returns (events, error). error is None, "rejected_key" or "unavailable"."""
    url = "%s?latitude=%s&longitude=%s&distance=%s&distance_type=Miles&api_key=%s" % (
        IFPA_CALENDAR_URL,
        location["lat"],
        location["lng"],
        max_distance,
        api_key,
    )
    response = http.get(url, ttl_seconds = CACHE_TIME_IN_SECONDS)

    if response.status_code != 200:
        print("IFPA request failed with status %d" % response.status_code)
        return [], "unavailable"

    print("Cache hit!" if response.headers.get("Tidbyt-Cache-Status") == "HIT" else "Cache miss!")

    data = json.decode(response.body(), None)
    if type(data) != "dict":
        print("IFPA returned a response that is not JSON")
        return [], "unavailable"

    # IFPA answers a bad key with HTTP 200 and {"error": "API_KEY was not found"}.
    error = data.get("error")
    if error:
        print("IFPA returned an error: %s" % error)
        if "API_KEY" in str(error).upper():
            return [], "rejected_key"
        return [], "unavailable"

    events = data.get("calendar") or []
    return sorted(events, key = lambda e: e.get("start_date", "")), None

def event_row(event):
    name = event.get("tournament_name") or event.get("event_name") or "IFPA event"
    city = event.get("city")

    # Date (yellow), then city (blue), then tournament name (white).
    parts = [render.Text(format_date(event.get("start_date")), font = FONT, color = DATE_COLOR)]
    if city:
        parts.append(render.Text(" %s" % city, font = FONT, color = CITY_COLOR))
    parts.append(render.Text(" %s" % name, font = FONT, color = NAME_COLOR))

    return render.Marquee(
        width = WIDTH,
        # Start with the date on screen, so the first frame (and the app's preview) shows it.
        offset_start = 0,
        offset_end = 32,
        # Hold still before scrolling, so the date can be read first.
        delay = SCROLL_DELAY_FRAMES,
        align = "start",
        child = render.Row(children = parts),
    )

def message_rows(text):
    return [
        render.WrappedText(
            content = text,
            font = FONT,
            color = MESSAGE_COLOR,
            width = WIDTH,
            align = "center",
        ),
    ]

def layout(locality, rows):
    return render.Root(
        child = render.Column(
            expanded = True,
            children = [
                render.Row(
                    main_align = "center",
                    expanded = True,
                    children = [
                        render.Text("IFPA", font = FONT, color = HEADER_COLOR),
                        render.Text(" %s" % locality, font = FONT, color = LOCALITY_COLOR),
                    ],
                ),
                render.Column(
                    children = rows,
                    expanded = True,
                    main_align = "space_evenly",
                    cross_align = "center",
                ),
            ],
        ),
    )

def main(config):
    location = json.decode(config.str("location", DEFAULT_LOCATION))
    locality = get_locality(location)
    max_distance = get_max_distance(config)
    api_key = get_api_key(config)

    if not api_key:
        return layout(locality, message_rows("Add your IFPA API key in the app settings"))

    events, error = fetch_events(location, max_distance, api_key)

    if error == "rejected_key":
        return layout(locality, message_rows("IFPA did not accept the API key"))

    if error == "unavailable":
        # IFPA is down or unreachable: skip this cycle instead of showing an error.
        return []

    if not events:
        return layout(locality, message_rows("No events within %s miles" % max_distance))

    return layout(locality, [event_row(event) for event in events[:MAX_EVENTS]])

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Location(
                id = "location",
                name = "Location",
                desc = "Show IFPA events near this location",
                icon = "locationDot",
            ),
            schema.Text(
                id = "max_distance",
                name = "Max Distance",
                desc = "How far away to look for events, in miles (default 50)",
                icon = "rulerHorizontal",
                default = DEFAULT_MAX_DISTANCE,
            ),
            schema.Text(
                id = "ifpa_api_key",
                name = "IFPA API Key (optional)",
                desc = "Your own IFPA API key, if you have one; the app works without it",
                icon = "key",
            ),
        ],
    )
