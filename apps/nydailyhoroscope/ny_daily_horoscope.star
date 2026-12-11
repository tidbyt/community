"""
Applet: Daily Horoscope
Summary: Your daily horoscope on your Tidbyt
Description: Shows the daily horoscope for the zodiac sign you pick, with
    the sign in white on a background color you choose. Horoscope text is
    fetched live each day from the New York Daily News horoscope column
    (WordPress API, Horoscopes category) -- see README.md for why this
    source is used and how to swap it.
Author: gomipanda + Arya
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")

# ---------------------------------------------------------------------------
# Source
#
# The New York Times does not publish a daily horoscope (no horoscope
# section exists on nytimes.com). The New York paper that does -- and the
# one with a clean, fetchable feed -- is the New York Daily News.
# Its WordPress API gives us today's post as structured JSON, no scraping
# of HTML pages and no API key needed:
#
#   categories=251 is the "Horoscopes" category
#   per_page=1 + default date-desc order = today's horoscope post
#
# To use a different source later, this URL is the only line you have to
# change (as long as the new source keeps the <h3>Sign</h3> layout), or
# rewrite get_horoscope() below.
# ---------------------------------------------------------------------------
HOROSCOPE_URL = "https://www.nydailynews.com/wp-json/wp/v2/posts?categories=251&per_page=1&_fields=title,content"
CACHE_TTL = 21600  # 6 hours, in seconds -- horoscopes only change once a day

SIGNS = {
    "aries": {"name": "Aries", "code": "ARI", "dates": "Mar 21 - Apr 19", "line1": "3/21", "line2": "4/19"},
    "taurus": {"name": "Taurus", "code": "TAU", "dates": "Apr 20 - May 20", "line1": "4/20", "line2": "5/20"},
    "gemini": {"name": "Gemini", "code": "GEM", "dates": "May 21 - Jun 20", "line1": "5/21", "line2": "6/20"},
    "cancer": {"name": "Cancer", "code": "CAN", "dates": "Jun 21 - Jul 22", "line1": "6/21", "line2": "7/22"},
    "leo": {"name": "Leo", "code": "LEO", "dates": "Jul 23 - Aug 22", "line1": "7/23", "line2": "8/22"},
    "virgo": {"name": "Virgo", "code": "VIR", "dates": "Aug 23 - Sep 22", "line1": "8/23", "line2": "9/22"},
    "libra": {"name": "Libra", "code": "LIB", "dates": "Sep 23 - Oct 22", "line1": "9/23", "line2": "10/22"},
    "scorpio": {"name": "Scorpio", "code": "SCO", "dates": "Oct 23 - Nov 21", "line1": "10/23", "line2": "11/21"},
    "sagittarius": {"name": "Sagittarius", "code": "SAG", "dates": "Nov 22 - Dec 21", "line1": "11/22", "line2": "12/21"},
    "capricorn": {"name": "Capricorn", "code": "CAP", "dates": "Dec 22 - Jan 19", "line1": "12/22", "line2": "1/19"},
    "aquarius": {"name": "Aquarius", "code": "AQU", "dates": "Jan 20 - Feb 18", "line1": "1/20", "line2": "2/18"},
    "pisces": {"name": "Pisces", "code": "PIS", "dates": "Feb 19 - Mar 20", "line1": "2/19", "line2": "3/20"},
}

# Zodiac glyphs, one 16x16 white-on-transparent PNG per sign, base64-encoded.
# Tidbyt's built-in fonts can't render the unicode zodiac symbols (tested:
# they come out garbled), so the glyphs are embedded as tiny images instead.
# They were rasterized from the DejaVu Sans Bold zodiac characters and
# thresholded to 1-bit -- see glyphs_preview.png for all 12 at a glance.
GLYPHS = {
    "aries": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAPElEQVR4nGNgIBf8////P9FyMAF0if9oAKsJhNhM+JzByMjISIx3GDCcgARw2oALkKwBK8AXxAPkJHwAAH9bP88/PR1TAAAAAElFTkSuQmCC",
    "taurus": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAPUlEQVR4nGNgoBv4////f1ziuOSwakIXYySkgZGREUUNEz5JgoAYJzGhKyAEKNeA7ASsgYBPAwMDGQGBDgD2OyvrB/0FMQAAAABJRU5ErkJggg==",
    "gemini": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAANElEQVR4nGNgoDVghDH+////H69CRkZGDEF0TdgMYSLVScNBA0pQ4Qpa5CBlxKcQlyaSAAAVixQGfIEBSwAAAABJRU5ErkJggg==",
    "cancer": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAASUlEQVR4nK2QSQoAIAwDHf//53hRkTa4gLm1TEjaUh7FOkiShYC0HLC6tjEROBoitDPgIIBosnfcJNZj16BpcL3dx1Kv5+7f1QCOKD/Y3bjxQQAAAABJRU5ErkJggg==",
    "leo": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAQ0lEQVR4nK2RwQoAIAhDW/T/v/w61UEGarSbsMd0jvFLAE/mFIyGOM9yrAMqe18AQJKqoD3UgctBJ6ktl5C21Hqg0wYruTfd7tugkAAAAABJRU5ErkJggg==",
    "virgo": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAR0lEQVR4nKWPwQ4AMARDdf//z91lEjMTtp6IPkWkKWhBkqEBgO1HZgAAv+gAIpBLKXCDS0DppJbso/b+LcEPnpPKS9T4nToBVz4z7i0zsd8AAAAASUVORK5CYII=",
    "libra": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAPUlEQVR4nGNgoDVgRBf4////fxQFjIwYanAqRuczMDAwMBFyAromghrQncSIzRSYIpL8g9NGbCYR47RBBACY4RwAiQBw9gAAAABJRU5ErkJggg==",
    "scorpio": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAPElEQVR4nGNgIAf8////P4zGxkYGTMiaGBkZGdHZODUQC+AakE3EZTplNgwRDYyMjIzI8UK0qbgikSgAAI9cK/mVdZCGAAAAAElFTkSuQmCC",
    "sagittarius": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAQ0lEQVR4nJ1PMRIAIAiC/v9nWmow9dTYBEQEhmAmSJIxkgSA1U2+AekCD7qBrtZb0RHVbMhQzCpU5vDp1oVW51HiLza+wTvYwdNW2AAAAABJRU5ErkJggg==",
    "capricorn": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAMElEQVR4nGNgoBv4////fxgNY2MDTFSxBR/AaQMuzXidhOwvQjYPoA1YFRKtmBgAALt5M9VzEjmYAAAAAElFTkSuQmCC",
    "aquarius": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAJUlEQVR4nGNgGDrg/////7GJMxJSAFfIyAhXi6IYF3soOmngAAC0Hifj3xHKhAAAAABJRU5ErkJggg==",
    "pisces": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAAPUlEQVR4nL2QMQ4AIAwCD///Z9xNq+ggI1xTAnyVbSdeG27hCqoOxk09ACXvJanL3itFqlZavdHBcOieagI2tjfYWHY7KgAAAABJRU5ErkJggg==",
}

# Rough metrics per font: (chars per 62px line, line height in px
# including the 1px line spacing). Used to estimate the wrapped height of
# the horoscope so the scroller below can be sized to fit it all in.
FONT_INFO = {
    "tom-thumb": (15, 6),
    "5x8": (12, 9),
    "6x10": (10, 11),
    "6x13": (10, 14),
}

# HTML entities that actually show up in the Daily News text, decoded to
# plain ASCII so Tidbyt's bitmap fonts can render every character.
ENTITIES = [
    ("&#8217;", "'"),
    ("&#8216;", "'"),
    ("&#8220;", '"'),
    ("&#8221;", '"'),
    ("&#8211;", "-"),
    ("&#8212;", "-"),
    ("&#8230;", "..."),
    ("&#038;", "&"),
    ("&amp;", "&"),
    ("&quot;", '"'),
    ("&nbsp;", " "),
    ("&rsquo;", "'"),
    ("&lsquo;", "'"),
    ("&ldquo;", '"'),
    ("&rdquo;", '"'),
    ("&ndash;", "-"),
    ("&mdash;", "-"),
    ("&hellip;", "..."),
]

def clean_text(raw):
    text = raw
    for old, new in ENTITIES:
        text = text.replace(old, new)
    text = text.replace("<p>", " ")
    text = text.replace("</p>", " ")
    text = text.replace("<br>", " ")
    text = text.replace("<br/>", " ")
    text = text.replace("<br />", " ")

    # Collapse the runs of spaces/newlines the tag removal leaves behind.
    words = text.split()
    return " ".join(words)

def get_horoscope(sign_name):
    """Fetch today's post and pull out one sign's paragraph.

    The post body is laid out as repeating blocks:
        <div><h3>Aries</h3><p>March 21 - April 19</p><p>TEXT</p></div>
    Returns the horoscope text, or None if anything goes wrong.
    """
    resp = http.get(HOROSCOPE_URL, ttl_seconds = CACHE_TTL)
    if resp.status_code != 200:
        return None

    data = resp.json()
    if len(data) == 0:
        return None

    content = data[0]["content"]["rendered"]

    marker = "<h3>%s</h3>" % sign_name
    parts = content.split(marker)
    if len(parts) < 2:
        return None

    # Just this sign's <div> block, up to its closing tag.
    section = parts[1].split("</div>")[0]

    # Paragraphs inside the block: [0] = date range, [1] = the horoscope.
    paras = section.split("</p>")
    if len(paras) < 2:
        return None

    text = clean_text(paras[1])
    if text == "":
        return None
    return text

# Pixel advance per character for each font. Tidbyt's bitmap fonts are
# fixed-width, so a line of N characters is N * advance - 1 px wide.
FONT_ADVANCE = {
    "tom-thumb": 4,
    "5x8": 5,
    "6x10": 6,
    "6x13": 6,
}

def wrap_lines(text, font):
    """Wrap the text into lines myself instead of trusting WrappedText.

    Greedy word wrap at the panel's character capacity. Because the app
    wraps the text, it knows the EXACT number of lines -- the scroller
    below sizes itself from that count, so the end of the horoscope can
    never be cut off by a bad height estimate (the old estimator
    undercounted lines whenever a text had many long words, and that
    sign's ending silently never scrolled into view).
    """
    cpl = FONT_INFO.get(font, (8, 9))[0]
    lines = []
    cur = ""
    for word in text.split(" "):
        if cur == "":
            cur = word
        elif len(cur) + 1 + len(word) <= cpl:
            cur = cur + " " + word
        else:
            lines.append(cur)
            cur = word
    if cur != "":
        lines.append(cur)
    return lines

def build_scroller(text, font, target_ms):
    """Scroll the whole horoscope through the 23px-high panel.

    Tidbyt animations are capped at 15 seconds, and a built-in Marquee
    moves 1px per frame -- a full daily horoscope (~550 chars) is far
    too tall for that, so the end was silently cut off. This builds a
    custom Animation instead: the text is pre-wrapped into lines (see
    wrap_lines), so its height is known exactly, and the scroll is
    spread evenly over the full target duration (at most the 15s cap)
    -- a long horoscope scrolls faster, a short one slower, and the
    last line lands at the bottom of the panel right as the window
    runs out. Frame delay is a fixed 30ms; offsets are interpolated
    so the motion stays smooth at any text length.
    """
    _, line_h = FONT_INFO.get(font, (8, 9))
    lines = wrap_lines(text, font)
    text_h = len(lines) * line_h

    delay = 30
    total_frames = target_ms // delay
    if total_frames > 500:
        total_frames = 500
    start_pause = 12
    end_pause = 30
    scroll_frames = total_frames - start_pause - end_pause
    if scroll_frames < 10:
        scroll_frames = 10

    # Scroll just far enough that the last line sits at the bottom of
    # the 23px panel -- no further, no shorter.
    distance = text_h - 23
    if distance < 0:
        distance = 0

    text_col = render.Column(
        children = [
            render.Box(
                width = 62,
                height = line_h,
                child = render.Text(
                    content = line,
                    font = font,
                    color = "#FFFFFF",
                ),
            )
            for line in lines
        ],
    )

    def frame_for(offset):
        return render.Box(
            width = 64,
            height = 23,
            color = "#000000",
            child = render.Padding(
                pad = (1, offset, 0, 0),
                child = text_col,
            ),
        )

    frames = []

    # Brief pause on the first lines before the scroll starts.
    for _ in range(start_pause):
        frames.append(frame_for(0))

    # Evenly interpolated offsets: frame i sits at distance * i /
    # (scroll_frames - 1), so the scroll always ends exactly on the
    # last lines as the window runs out, whatever the text length.
    for i in range(scroll_frames):
        offset = -(distance * i // (scroll_frames - 1))
        frames.append(frame_for(offset))

    # ...and a longer pause once the last lines are on screen.
    for _ in range(end_pause):
        frames.append(frame_for(-distance))

    return render.Animation(children = frames)

def break_long_words(text, maxchars):
    """Hyphen-break any word longer than maxchars.

    WrappedText wraps on spaces but never breaks a word, so a word wider
    than the text panel (e.g. "disappointing", "consideration") is clipped
    at the panel edge. Splitting long words into hyphenated chunks no
    wider than a line keeps every letter on screen.
    """
    out = []
    for word in text.split(" "):
        if len(word) <= maxchars:
            out.append(word)
            continue
        rest = word
        pieces = []

        # Break off chunks of maxchars-1 letters plus a hyphen. Trailing
        # punctuation rides with the final chunk.
        for _ in range(20):
            if len(rest) <= maxchars:
                pieces.append(rest)
                break
            pieces.append(rest[:maxchars - 1] + "-")
            rest = rest[maxchars - 1:]
        out.append(" ".join(pieces))
    return " ".join(out)

def main(config):
    sign_key = config.str("sign", "leo")
    bg_color = config.str("bg_color", "#15803D")
    target_ms = int(config.str("scroll_delay", "11000"))
    text_font = config.str("font", "tom-thumb")

    sign = SIGNS.get(sign_key)
    if sign == None:
        sign = SIGNS["leo"]
        sign_key = "leo"

    text = get_horoscope(sign["name"])
    if text == None:
        text = "Could not load today's horoscope for %s. Check back later." % sign["name"]
    text = break_long_words(text, FONT_INFO.get(text_font, (8, 9))[0])

    # Header band: glyph + sign name + dates on the chosen color,
    # with the horoscope full-width below it. Longer lines mean far
    # fewer of them, so the scroll through the 15s window is slower
    # and easier to read than the old side-panel layout.
    header_text = sign["name"].upper() + " " + sign["line1"] + "-" + sign["line2"]
    if len(header_text) > 15:
        # Long names (Aquarius, Sagittarius) drop the dates so the
        # header never clips at the panel edge.
        header_text = sign["name"].upper()
    header = render.Box(
        width = 64,
        height = 9,
        color = bg_color,
        child = render.Row(
            cross_align = "center",
            children = [
                render.Padding(
                    pad = (1, 0, 0, 0),
                    child = render.Image(
                        src = base64.decode(GLYPHS[sign_key]),
                        width = 8,
                        height = 8,
                    ),
                ),
                render.Padding(
                    pad = (2, 0, 0, 0),
                    child = render.Text(
                        content = header_text,
                        font = "tom-thumb",
                        color = "#FFFFFF",
                    ),
                ),
            ],
        ),
    )
    text_panel = build_scroller(text, text_font, target_ms)
    return render.Root(
        delay = 30,
        child = render.Column(
            children = [header, text_panel],
        ),
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "sign",
                name = "Zodiac Sign",
                desc = "Which sign's daily horoscope to show.",
                icon = "star",
                default = "leo",
                options = [
                    schema.Option(display = "Aries (Mar 21 - Apr 19)", value = "aries"),
                    schema.Option(display = "Taurus (Apr 20 - May 20)", value = "taurus"),
                    schema.Option(display = "Gemini (May 21 - Jun 20)", value = "gemini"),
                    schema.Option(display = "Cancer (Jun 21 - Jul 22)", value = "cancer"),
                    schema.Option(display = "Leo (Jul 23 - Aug 22)", value = "leo"),
                    schema.Option(display = "Virgo (Aug 23 - Sep 22)", value = "virgo"),
                    schema.Option(display = "Libra (Sep 23 - Oct 22)", value = "libra"),
                    schema.Option(display = "Scorpio (Oct 23 - Nov 21)", value = "scorpio"),
                    schema.Option(display = "Sagittarius (Nov 22 - Dec 21)", value = "sagittarius"),
                    schema.Option(display = "Capricorn (Dec 22 - Jan 19)", value = "capricorn"),
                    schema.Option(display = "Aquarius (Jan 20 - Feb 18)", value = "aquarius"),
                    schema.Option(display = "Pisces (Feb 19 - Mar 20)", value = "pisces"),
                ],
            ),
            schema.Color(
                id = "bg_color",
                name = "Sign Background Color",
                desc = "Background color behind your sign. The sign itself is always white.",
                icon = "brush",
                default = "#15803D",
                palette = [
                    "#15803D",  # green (default)
                    "#7B2CBF",  # purple
                    "#1D4ED8",  # blue
                    "#0F766E",  # teal
                    "#B45309",  # amber / gold-brown
                    "#BE123C",  # crimson
                    "#334155",  # slate
                    "#000000",  # black
                ],
            ),
            schema.Dropdown(
                id = "font",
                name = "Font",
                desc = "Font for the horoscope text.",
                icon = "font",
                default = "tom-thumb",
                options = [
                    schema.Option(display = "Classic (5x8)", value = "5x8"),
                    schema.Option(display = "Tiny (tom-thumb)", value = "tom-thumb"),
                    schema.Option(display = "Medium (6x10)", value = "6x10"),
                    schema.Option(display = "Large (6x13)", value = "6x13"),
                ],
            ),
            schema.Dropdown(
                id = "scroll_delay",
                name = "Scroll Speed",
                desc = "How long the full horoscope takes to scroll through.",
                icon = "gauge",
                default = "11000",
                options = [
                    schema.Option(display = "Slow", value = "14000"),
                    schema.Option(display = "Normal", value = "11000"),
                    schema.Option(display = "Fast", value = "8000"),
                ],
            ),
        ],
    )
