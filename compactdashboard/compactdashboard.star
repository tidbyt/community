load("http.star", "http")
load("math.star", "math")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

DEFAULT_ZIP = "10001"
ZIPPOPOTAM = "https://api.zippopotam.us/us/"
OPEN_METEO = "https://api.open-meteo.com/v1/forecast"

# Forecast columns: today + 4 days. Every column value is at most two
# 4px-advance characters (8px), so five columns always fit the 64px
# width with ~4px between them.
FORECAST_DAYS = 5

# Cache TTLs
TTL_GEOCODE = 86400  # 24h — zip-to-coords almost never changes
TTL_WEATHER = 1800  # 30min — ECMWF runs every 6h, but be polite

# Fonts
FONT_SMALL = "tom-thumb"  # 4x6, used for the header row (date, time, temp)
FONT_TINY = "CG-pixel-3x5-mono"  # 3x5 mono, used for forecast columns

# Colors
# Chosen for legibility
COLOR_HI = "#f88"  # daily high — warm red
COLOR_LO = "#88f"  # daily low  — cool blue
COLOR_PR = "#8cf"  # precipitation — cyan

# Header
# 1px buffer + 5px tom-thumb glyphs + 1px buffer
HEADER_WIDTH = 64
HEADER_HEIGHT = 7

# ---------------------------------------------------------------------------
# Animated header sky
#
# The header text sits on a subtly animated 64x7 background chosen from
# the current conditions: Open-Meteo's `is_day` (1 between sunrise and
# sunset) and its WMO `weather_code`. Day skies are light with black
# text; night skies are dark with white text. Each scene is a loop of
# frames shown ANIM_DELAY_MS apart, built so the last frame flows back
# into the first.
# ---------------------------------------------------------------------------

ANIM_DELAY_MS = 100

# WMO weather-code groups. Fog counts as clouds; drizzle, freezing rain,
# showers and thunderstorms count as rain; snow grains and snow showers
# count as snow. Anything else (0 clear, 1 mainly clear) is clear.
WMO_CLOUDS = [2, 3, 45, 48]
WMO_RAIN = [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82, 95, 96, 99]
WMO_SNOW = [71, 73, 75, 77, 85, 86]

# Per-scene colors. fg is the header text color
SKY = {
    "day_clear": struct(bg = "#6cf", fg = "#000", a = "#fd2", b = "#ff9"),  # a: sun, b: rays
    "day_clouds": struct(bg = "#9ab", fg = "#000", a = "#ddd", b = None),  # a: light cloud on a blue-grey sky
    "day_rain": struct(bg = "#8ab", fg = "#000", a = "#def", b = None),  # a: rain line
    "day_snow": struct(bg = "#abc", fg = "#000", a = "#fff", b = None),  # a: flake
    "night_clear": struct(bg = "#012", fg = "#fff", a = "#ffc", b = "#553"),  # a: moon (pale yellow), b: glow; stars use STAR_FADE
    "night_clouds": struct(bg = "#234", fg = "#fff", a = "#567", b = None),  # a: cloud; a darker day_clouds
    "night_rain": struct(bg = "#123", fg = "#fff", a = "#58b", b = None),  # a: rain line
    "night_snow": struct(bg = "#123", fg = "#fff", a = "#667", b = None),  # dim, so flakes don't read as text
}

def sky_scene(weather_code, is_day):
    code = int(weather_code)
    if code in WMO_SNOW:
        kind = "snow"
    elif code in WMO_RAIN:
        kind = "rain"
    elif code in WMO_CLOUDS:
        kind = "clouds"
    else:
        kind = "clear"
    return ("day_" if is_day else "night_") + kind

# A filled rectangle at (x, y), clipped to the header
# None if off-band
def _rect(x, y, w, h, color):
    x0, y0 = max(x, 0), max(y, 0)
    x1, y1 = min(x + w, HEADER_WIDTH), min(y + h, HEADER_HEIGHT)
    if x1 <= x0 or y1 <= y0:
        return None
    return render.Padding(
        pad = (x0, y0, 0, 0),
        child = render.Box(width = x1 - x0, height = y1 - y0, color = color),
    )

# Small seeded pseudo-random generator for the decorative particle
# layouts (rain, snow, star twinkles), so the output is a pure function
# of the seed and needs no randomness module. A classic 31-bit linear
# congruential generator; its state is a one-element list so helpers can
# advance it. render_dashboard() seeds it from the clock (a new layout
# each minute); test renders pass a fixed seed so their output is stable.
RNG_MULT = 1103515245
RNG_INC = 12345
RNG_MOD = 2147483648  # 2^31

def _rng(seed):
    rng = [seed % RNG_MOD]
    for _ in range(4):  # warm up so nearby seeds diverge
        _rand(rng, 0, 1)
    return rng

# An integer in [lo, hi], from the state's high bits (the low bits of an
# LCG cycle quickly).
def _rand(rng, lo, hi):
    rng[0] = (rng[0] * RNG_MULT + RNG_INC) % RNG_MOD
    return lo + (rng[0] // 65536) % (hi - lo + 1)

def _frame(bg, parts):
    children = [render.Box(width = HEADER_WIDTH, height = HEADER_HEIGHT, color = bg)]
    for p in parts:
        if p != None:
            children.append(p)
    return render.Stack(children = children)

# Sun in the gap between the time and the temperature:
# a 3x3 disc whose four rays alternate between straight and diagonal once a second
SUN_X, SUN_Y = 47, 3  # disc center
SUN_RAYS_STRAIGHT = [(0, -3), (0, 3), (-3, 0), (3, 0)]
SUN_RAYS_DIAGONAL = [(-2, -2), (2, -2), (-2, 2), (2, 2)]

def _sun_frames(s):
    frames = []
    for f in range(20):
        rays = SUN_RAYS_STRAIGHT if f < 10 else SUN_RAYS_DIAGONAL
        parts = [_rect(SUN_X - 1, SUN_Y - 1, 3, 3, s.a)]
        for dx, dy in rays:
            parts.append(_rect(SUN_X + dx, SUN_Y + dy, 1, 1, s.b))
        frames.append(_frame(s.bg, parts))
    return frames

# Clouds (x, y, width) drifting right 1px every 2 frames
# 128 frames move them exactly once around the 64px band
CLOUDS = [(2, 1, 12), (24, 3, 9), (40, 0, 14), (56, 3, 8)]

def _cloud_frames(s):
    frames = []
    for f in range(128):
        parts = []
        for x0, y, w in CLOUDS:
            x = (x0 + f // 2) % HEADER_WIDTH
            for xx in (x, x - HEADER_WIDTH):  # second copy wraps the edge
                parts.append(_rect(xx, y + 1, w, 2, s.a))
                parts.append(_rect(xx + 2, y, w - 4, 1, s.a))
        frames.append(_frame(s.bg, parts))
    return frames

# Rain lines: 1x3 streaks falling one row per frame.
# On a 10-frame cycle each line's bottom end runs from row 0 to row 9,
# so it slides in from the top, crosses the band and slides out below.
#
# Placement is random but even ("jittered slots"): band is split into 4 px slots,
# each holding one line at a random 0-2 px offset with a random phase.
# Rolled once per render, so every refresh shows a new pattern.
RAIN_LINE = 3
RAIN_CYCLE = 10
RAIN_SLOT = 4
RAIN_JITTER = 2

def _rain_layout(rng):
    return [
        (slot * RAIN_SLOT + _rand(rng, 0, RAIN_JITTER), _rand(rng, 0, RAIN_CYCLE - 1))
        for slot in range(HEADER_WIDTH // RAIN_SLOT)
    ]

def _rain_frames(s, rng):
    layout = _rain_layout(rng)
    frames = []
    for f in range(RAIN_CYCLE):
        parts = []
        for x, ph in layout:
            bottom = (f + ph) % RAIN_CYCLE
            parts.append(_rect(x, bottom - RAIN_LINE + 1, 1, RAIN_LINE, s.a))
        frames.append(_frame(s.bg, parts))
    return frames

# Snowflakes: each falls one row every 4 frames and sways 1px side to side,
# both cycles repeat every 32 frames.
#
# Placement is random but even, like the rain: 13 slots of 5 px,
# each holding one flake at a random 0-2 px offset with a random phase,
# rolled once per render.
SNOW_CYCLE = 32
SNOW_SLOT = 5
SNOW_SLOTS = 13
SNOW_JITTER = 2
SNOW_SWAY = [0, 1, 0, -1]

def _snow_layout(rng):
    return [
        (slot * SNOW_SLOT + _rand(rng, 0, SNOW_JITTER), _rand(rng, 0, SNOW_CYCLE - 1))
        for slot in range(SNOW_SLOTS)
    ]

def _snow_frames(s, rng):
    layout = _snow_layout(rng)
    frames = []
    for f in range(SNOW_CYCLE):
        parts = []
        for x0, ph in layout:
            g = f + ph
            y = (g // 4) % 8 - 1
            parts.append(_rect(x0 + SNOW_SWAY[(g // 8) % 4], y, 1, 1, s.a))
        frames.append(_frame(s.bg, parts))
    return frames

# Moon centered on SUN_X, SUN_Y: a small pale disc within the sun's 3x3 square.
# When full, the corners are a dimmer shade so the edge reads as round.
# Like the sun's rays, a faint glow of four dots around it alternates
# between the straight and diagonal positions once a second.
#
# The disc follows today's moon phase.
# Open-Meteo's daily `moon_phase`: 0 new, 0.25 first quarter, 0.5 full, 0.75 last quarter
# rounded to the nearest of eight steps. Each step is a 3x3 grid, top row first:
# "L" lit, "s" the dimmer edge shade, "." empty.
#
# Waxing phases are lit on the right, as seen from the (US) northern hemisphere;
# waning ones mirror them. At a new moon nothing is drawn, glow included.
MOON_SHADE = "#776"
MOON_WAXING = [
    None,  # new
    [".sL", "..L", ".sL"],  # waxing crescent: lit edge, dim horns
    [".Ls", ".LL", ".Ls"],  # first quarter
    ["sLs", "sLL", "sLs"],  # waxing gibbous
    ["sLs", "LLL", "sLs"],  # full
]
MOON_FULL = 0.5  # used when the forecast has no moon_phase

def moon_shape(phase):
    step = int(math.round(phase * 8)) % 8
    if step <= 4:
        return MOON_WAXING[step]
    return [row[::-1] for row in MOON_WAXING[8 - step]]

# Star twinkling:
# each twinkle fades in to a bright yellow and back out at a random spot.
# A 12-second (120-frame) loop holds STAR_TWINKLES of them, spread evenly
# in time with a little jitter, so about three are lit at once.
# Spots are rolled once per render and keep clear of the moon and its glow
# (columns SUN_X - 3 .. SUN_X + 3).
STAR_LOOP = 120
STAR_TWINKLES = 45
STAR_FADE = ["#442", "#663", "#aa4", "#ee6", "#ee6", "#aa4", "#663", "#442"]
MOON_CLEAR_X = SUN_X - 3
MOON_CLEAR_W = 7

def _star_layout(rng):
    twinkles = []
    for i in range(STAR_TWINKLES):
        start = i * STAR_LOOP // STAR_TWINKLES + _rand(rng, 0, 1)
        x = _rand(rng, 0, HEADER_WIDTH - MOON_CLEAR_W - 1)
        if x >= MOON_CLEAR_X:
            x += MOON_CLEAR_W
        twinkles.append((start, x, _rand(rng, 0, HEADER_HEIGHT - 1)))
    return twinkles

def _moon_parts(s, shape):
    parts = []
    for row, line in enumerate(shape):
        for col, c in enumerate(line.elems()):
            if c != ".":
                color = s.a if c == "L" else MOON_SHADE
                parts.append(_rect(SUN_X + col - 1, SUN_Y + row - 1, 1, 1, color))
    return parts

def _star_frames(s, moon_phase, rng):
    shape = moon_shape(moon_phase)
    moon = _moon_parts(s, shape) if shape else []
    twinkles = _star_layout(rng)
    frames = []
    for f in range(STAR_LOOP):
        parts = []
        for start, x, y in twinkles:
            i = (f - start) % STAR_LOOP  # wraps twinkles that cross the loop end
            if i < len(STAR_FADE):
                parts.append(_rect(x, y, 1, 1, STAR_FADE[i]))
        if moon:
            glow = SUN_RAYS_STRAIGHT if f % 20 < 10 else SUN_RAYS_DIAGONAL
            for dx, dy in glow:
                parts.append(_rect(SUN_X + dx, SUN_Y + dy, 1, 1, s.b))
            parts.extend(moon)
        frames.append(_frame(s.bg, parts))
    return frames

# `moon_phase` (0-1) only affects the night_clear scene
# `seed` picks the particle layout for rain, snow and stars
def sky_animation(scene, moon_phase = MOON_FULL, seed = 0):
    s = SKY[scene]
    rng = _rng(seed)
    if scene == "day_clear":
        frames = _sun_frames(s)
    elif scene.endswith("_clouds"):
        frames = _cloud_frames(s)
    elif scene.endswith("_rain"):
        frames = _rain_frames(s, rng)
    elif scene.endswith("_snow"):
        frames = _snow_frames(s, rng)
    else:
        frames = _star_frames(s, moon_phase, rng)
    return render.Animation(children = frames)

# 1px vertical spacer between the rows of each forecast column
ROW_GAP = render.Box(width = 1, height = 1)

# Display contract: every temperature is rounded and shown as at most
# two characters. Only the header's current temperature carries a degree sign.
# Readings that would need a third character are shown as TEMP_OUT_OF_RANGE instead.
TEMP_LOW_F = -9
TEMP_HIGH_F = 99
TEMP_OUT_OF_RANGE = "!!"

# "72°" / "72" (degree = False) / "-9°" / "!!"
# A missing (null) reading leaves the cell blank
def temp_str(f, degree = True):
    if f == None:
        return ""
    t = int(math.round(f))
    if t < TEMP_LOW_F or t > TEMP_HIGH_F:
        return TEMP_OUT_OF_RANGE
    return "{}°".format(t) if degree else str(t)

# Format daily precipitation in inches as at most two characters.
# Starlark's str.format() does not support Python's "{:.1f}" spec...
#   0.0-0.04   -> ""  (no precipitation: the cell is left blank)
#   0.05-0.94  -> ".1" .. ".9"  (tenths, leading zero stripped)
#   0.95-9.94  -> '1"' .. '9"'  (whole inches; clamps to 9")
#   >= 9.95    -> PRECIP_OUT_OF_RANGE (out of range)
PRECIP_MAX_TENTHS = 99  # 9.9 in
PRECIP_MAX_INCHES = 9  # largest single-digit whole-inch value
PRECIP_OUT_OF_RANGE = "!!"

def precip_str(pr):
    if pr == None:
        return ""
    tenths = int(math.round(pr * 10))
    if tenths <= 0:
        return ""
    if tenths > PRECIP_MAX_TENTHS:
        return PRECIP_OUT_OF_RANGE
    if tenths < 10:
        return ".{}".format(tenths)
    inches = min(PRECIP_MAX_INCHES, int(math.round(pr)))
    return '{}"'.format(inches)

def geocode(zip_code):
    resp = http.get(ZIPPOPOTAM + zip_code, ttl_seconds = TTL_GEOCODE)
    if resp.status_code != 200:
        return None
    body = resp.json()
    places = body.get("places")
    if not places:
        return None
    p = places[0]
    return struct(
        lat = float(p["latitude"]),
        lon = float(p["longitude"]),
        city = p["place name"],
        state = p["state abbreviation"],
    )

def fetch_weather(lat, lon):
    url = "{}?latitude={}&longitude={}".format(OPEN_METEO, lat, lon)
    url += "&models=ecmwf_ifs025"
    url += "&current=temperature_2m,weather_code,is_day"
    url += "&daily=temperature_2m_max,temperature_2m_min,precipitation_sum,weather_code,moon_phase"
    url += "&temperature_unit=fahrenheit&precipitation_unit=inch"
    url += "&timezone=auto&forecast_days={}".format(FORECAST_DAYS)
    resp = http.get(url, ttl_seconds = TTL_WEATHER)
    if resp.status_code != 200:
        return None
    return resp.json()

# Defensive shape check on the Open-Meteo response.
# Starlark has no try/except, validate the keys/lengths
# and return a clean fallback if anything is missing.
def valid_weather(w):
    if not w:
        return False
    if "current" not in w or "daily" not in w or "timezone" not in w:
        return False
    if "temperature_2m" not in w["current"]:
        return False
    d = w["daily"]
    for k in DAILY_KEYS:
        if k not in d or not d[k]:
            return False
    return None not in d["time"]

def fallback(msg):
    return render.Root(
        child = render.Box(
            child = render.Text(msg, font = FONT_SMALL),
        ),
    )

def main(config):
    zip_code = config.str("zip", DEFAULT_ZIP).strip()
    if len(zip_code) != 5 or not zip_code.isdigit():
        return fallback("Bad zip")
    loc = geocode(zip_code)
    if loc == None:
        return fallback("Bad zip")
    weather = fetch_weather(loc.lat, loc.lon)
    if not valid_weather(weather):
        return fallback("No weather")
    return render_dashboard(weather)

# Takes a fully-formed weather dict and returns the screen.
# `now` overrides the clock, defaults to the current time
# `scene` overrides the header sky, defaults to current weather_code and is_day
# `moon` overrides today's moon phase (0-1); defaults to forecast's first daily moon_phase
# `seed` fixes the sky's particle layout; defaults to the current minute
def render_dashboard(weather, now = None, scene = None, moon = None, seed = None):
    tz = weather["timezone"]
    local = (now or time.now()).in_location(tz)
    if seed == None:
        seed = local.unix // 60
    current = weather["current"]
    temp = temp_str(current["temperature_2m"])
    if scene == None:
        scene = sky_scene(current.get("weather_code") or 0, current.get("is_day", 1))
    if moon == None:
        phases = weather["daily"].get("moon_phase") or []
        moon = phases[0] if phases and phases[0] != None else MOON_FULL

    # Vertical layout (31 of 32 rows):
    #   rows 0-6   header band: animated sky with the date, time, and temp.
    #              1px buffer row, 5px glyphs, then tom-thumb's 1px descent as bottom buffer.
    #              Horizontally, the date's 1px left pad and the temp's trailing glyph col give the side buffers.
    #   row  7     black separator
    #   rows 8-30  forecast strip
    return render.Root(
        delay = ANIM_DELAY_MS,
        child = render.Column(
            children = [
                render.Stack(
                    children = [
                        sky_animation(scene, moon, seed),
                        render.Padding(pad = (0, 1, 0, 0), child = top_row(local, temp, SKY[scene].fg)),
                    ],
                ),
                render.Box(height = 1),
                forecast_strip(weather["daily"], tz),
            ],
        ),
    )

def top_row(local, temp, fg):
    # Date and temp hug the edges, time is overlaid on a separate full-width row so it stays centered
    return render.Stack(
        children = [
            render.Row(
                expanded = True,
                main_align = "space_between",
                children = [
                    render.Padding(
                        pad = (1, 0, 0, 0),
                        child = render.Text(local.format("1/2"), font = FONT_SMALL, color = fg),
                    ),
                    render.Text(temp, font = FONT_SMALL, color = fg),
                ],
            ),
            render.Row(
                expanded = True,
                main_align = "center",
                children = [
                    # 4px left pad on a centered child nudges the
                    # text 2px right of true center.
                    render.Padding(
                        pad = (4, 0, 0, 0),
                        child = render.Text(local.format("15:04"), font = FONT_SMALL, color = fg),
                    ),
                ],
            ),
        ],
    )

DAILY_KEYS = ("time", "temperature_2m_max", "temperature_2m_min", "precipitation_sum")

def forecast_strip(daily, tz):
    # Only as many columns as every daily list can fill
    n = min([len(daily[k]) for k in DAILY_KEYS])
    cols = []
    for i in range(min(FORECAST_DAYS, n)):
        cols.append(forecast_column(daily, i, tz))
    return render.Row(
        expanded = True,
        main_align = "space_evenly",
        children = cols,
    )

def forecast_column(daily, idx, tz):
    day = time.parse_time(daily["time"][idx], format = "2006-01-02", location = tz)
    label = day.format("Mon")[:2].upper()  # 2-letter, unambiguous
    hi = render.Text(temp_str(daily["temperature_2m_max"][idx], degree = False), font = FONT_TINY, color = COLOR_HI)
    lo = render.Text(temp_str(daily["temperature_2m_min"][idx], degree = False), font = FONT_TINY, color = COLOR_LO)
    pr = precip_str(daily["precipitation_sum"][idx])
    return render.Column(
        cross_align = "center",
        children = [
            render.Text(label, font = FONT_TINY),
            ROW_GAP,
            hi,
            ROW_GAP,
            lo,
            ROW_GAP,
            render.Text(pr, font = FONT_TINY, color = COLOR_PR),
        ],
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "zip",
                name = "Zip code",
                desc = "US zip code for weather lookup",
                icon = "locationDot",
                default = DEFAULT_ZIP,
            ),
        ],
    )
