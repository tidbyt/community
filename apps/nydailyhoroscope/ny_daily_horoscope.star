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
    "aries": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAArUlEQVR4nHXPPU6CURCF4edev4JYW5rINoihtKOggd6aHVi4ANdgQ2ICSyDRWLABys+SFRAaJATkWjgFf77NnEzOzJxJpTbAIwqe8O6PDp5xhZdUal94wA2GuEcDn+hji3GFb/xghim6uMYENe6wyXjDLTJGaKMVOqGJ11Rqh1T4wBI97CK7HGFT6B1WUbfRS8hV5BMDe8yxObhSUCrnLGLrEfmCcX3JePrMv/wCnMUr8bHLA7MAAAAASUVORK5CYII=",
    "taurus": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAzElEQVR4nE3QIUtDcRQF8N///8IcWE12YSIsyMLQbFAQxCWDwc/gV/AraJyYl0XUYtBgW3pFVy2zOFHBbc/gfbCbDveec+65N1WlO/ziCBPM/VeBKfpYzzjECi4xQ14gnWEbuxkf6GEHJ0Ge4gCnYfSeqlIRwy6eMAziJvZwjSIvZOrhGee4wGO4JsxTVYJOKFsYh3AZLzjGbY5mNxzGWEITn7jHlrgQRtgI/IPvwG281sSMG7xhEOvXcBX/HSDVjvU7GniIGKvYxxfSH9mPNMYw1bROAAAAAElFTkSuQmCC",
    "gemini": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAsklEQVR4nIXQMUpDQRgE4O9PVkE9QLocQQMRsfYogsdIkTZXyC30GCKkEBavICo2Kugza/H+B69zYGAHZnZ2J1r1iDfs8IIfPQ4wwxkiWnWZYo1nPOEXywxs8BCtGnCLO2xTrzDHDRQcYo8jnGCSxuNkQZQ0dWjJfRoH3WE6pP9FyaqCSE5G5xhXf2foCx+j6s/U3XDjEguc5y+vcp6LfOM17qNVFe/6wV/1gwem+sFP4Q/Kmi2Lv59YpgAAAABJRU5ErkJggg==",
    "cancer": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAz0lEQVR4nF3QsSvEcRzG8df3d1+L4VIG/gCR5Qb+g9uk/AM3SPwDKBvz/QuXzXgGHYPh6rqblUX6iRSymGRBoZ/loy5PfYannj7vpydVJVjHDuZxgTdkFPjEMGMXmzjCCh6xgSlMYxELqSrdYxU3mMQILdwaU4GE1/Dv+AnsuHKBE5zFl1M84Rkd9KPad6pKCdvR7woHOMYLethHN1WlWuD+tIRDLIefQ7f4F4IP1OJgBl8ZbVziOnAPuMMQA2xhL0fxJtYwEUvUMYtGBM9/AfvXMpyP5cqhAAAAAElFTkSuQmCC",
    "leo": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAzUlEQVR4nD3QvyuFARTG8c97vTFcmSVlkbrDvX+AzWQzW01K2az+Al2zSYq6y71/gMWiDAqDchMpgxJ1MfvxGjyvM53O+Xae5zxFNQQFKixjDa+YxQBHUKKBnyy2sI4HTGMfN7hsBCywgMdAE3jGMZYE+orsXfpxfPqrGTzVYBs97MRjJ1Ym0cJJDXZxiE3cYjHXNnCGl/qZqQzecY8RmvG2ijF8l9iL9CjDPlZwhY9cV+IAp4njPI/M4S1MG9dFNfzPsQ4e5rEbhQts/wIdPDGSwpzwowAAAABJRU5ErkJggg==",
    "virgo": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAw0lEQVR4nE3PrUoFURTF8d+MMyB6QblRMBkEX0DrLRax+gRyH8OmxSp2i2AREcEkmsViusFkFfFjTH7gWNYBD2zWYZ//WXvtqp84wAU2sIAdHOEE+3JqXOEYp/jEHg6xjCHmC/iIB1xjJh9vsITLTFBjOnCNH9zmvoZdNAXso7//4sxmwjna0hS4aI8pPGGQ0qAq9tEm7h/Yxn15+MJLwNc4dVjHHcZQ9RNttu0wh1VsYgsreC4Zv/GebG9YzBJnGCWaP3ThLn7eDunZAAAAAElFTkSuQmCC",
    "libra": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAqklEQVR4nI3QMWpCURQE0PP0VWIIkjTWqV2JYJ02tZ29O0iTFQSsBBeQ3i1YfASFpLIVRQt/yLO5wieVU11m5g7DpFK5Cy2kuB8xxxZrTINPkBvGT7QxQg8zHPCBdiqVjBd8YYBTPA7xHlxq4Rff2OM56sATfkKvU6nMUOMNC7xG3w2OWKLOWKFgHMkFZ0zwgA4u6d88GV38RVppCruGsYRJLHDDKaPvDlwBwuAqf/+nEA4AAAAASUVORK5CYII=",
    "scorpio": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAqklEQVR4nH3OIW5CURCF4e89CE2o6BZYAaaiGofGs4s6llKBQYLCNCEpC8BgCAkSCQoBgTa8W9F5yRWkJxkxc/4zOUXa+sAEbxiijxG66OEHSiwxxREzLPCFCh1/KkusccUYZ9wjeMGzmkQbm9hfMEeBBlIO5qrCTLhF4CGY6zv3y0hXsacMvGVM0Ywu7Ti2YmrgqX7SxAmrMHcZ+Il37HEu0vaflrxigMMvXIknIY6IfWsAAAAASUVORK5CYII=",
    "sagittarius": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAxUlEQVR4nE3QsUqCcRSG8Z9/LXJqDRfnIBBpFoL2QIeGghbJO/ACRIeGBq/AyaFNjLYW6SZ0CLfmoJrCvq/lfOqZzoEH3uc9pXypmIQMdbzhEF+o4SftQXnsH7hEA2McoVyAmd3keEcTA/TwmSLiPIAK/nCFZ9xiiuOEahwjbNDGEzp4xQm+S1HmFLMocYE+5pGQo15EL/GAeyz2oE2orBN+w+kRXbQwjILbryTchVMXk3C8idYFnFXC7xovOMAKZxG7fd0/WMwwSGGz66gAAAAASUVORK5CYII=",
    "capricorn": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAyElEQVR4nE3QoU4DQRDG8d/2zpHUt4QaSKpRFQgMDlM0b1DFK4DCkTRNUIAEgekboJqaVjU5VYMhCBRJRYE7BMO1n5lvd2b/szOpKjxhiAnOcIMe3tFAKcwjLrGHAd5w4k8pogbGWAR1hiscRi6LmPIwM1zgKAA70XK9TSyxjPMSn3G/jzs8oJNHwQfmWOEV3Si4RRPXqSrqT2dBLzGNx6cBevknVvi20QptjNDCPN9KZviJFa1xjD6+8Jyqoh7oAPfYxXm0r/ULU4IwI8Abvv8AAAAASUVORK5CYII=",
    "aquarius": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAn0lEQVR4nK3Qv6qBcQDG8c+PtwzkEqwuxKREWVwAOYszG5xVKYPd4AIsjJLBpAxMOjqdOjbJfAYDsbxlNXiWZ/nW8yfc915S4jXsCeYxQxVFnFBBGRNkw32viRJ2aGOFJb6wwT9+I+TQwBlTbHHFGgtc0A7xmBQ6GOGGIT6QRA29CAW0EOL4bxxj/0MG6Qh19ONun5jjB12MccAgvP3HB1jiJ/x0OTU+AAAAAElFTkSuQmCC",
    "pisces": "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAvElEQVR4nF3PsUqCARTF8d+ngqJCa4iv4KRbL2CD+ArO5eAkJA1Bi5qT4BAt7W29gINLzQ3ROwQ6OFlqQ/eDD+9yL+f87+We5PgJZijjCjkk2GMaej/nv+7QwiUOAV2gjVuxDVs84AaF0EdYYJMF4QVFnMXVczymZiH6NRqo4xk71PCED8xTsIgK8jGLQBWUIInUab2hgzXe0UyN7I9d/AR0wDd6p2AJw0j+G+AYA1Sz4D2+8BpaHkusMIE/8IUlZ0gpimcAAAAASUVORK5CYII=",
}

# Rough metrics per font: (chars per 62px line, line height in px
# including the 1px line spacing). Used to estimate the wrapped height of
# the horoscope so the scroller below can be sized to fit it all in.
FONT_INFO = {
    "tom-thumb": (11, 6),
    "5x8": (9, 9),
    "6x10": (7, 11),
    "6x13": (7, 14),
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
    """Scroll the whole horoscope through the 32px-high panel.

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
    # the 32px panel -- no further, no shorter.
    distance = text_h - 32
    if distance < 0:
        distance = 0

    text_col = render.Column(
        children = [
            render.Box(
                width = 45,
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
            width = 47,
            height = 32,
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

    # The sign glyph, gold and rounded, in the upper-left corner:
    # a box in the chosen color, outlined in black and white, with a
    # thin vertical border down the left side. The horoscope scrolls
    # beside it at full height -- no horizontal border cutting the
    # text off when it reaches the sign.
    side = render.Row(
        children = [
            render.Column(
                children = [
                    render.Box(
                        width = 14,
                        height = 14,
                        color = "#FFFFFF",
                        child = render.Box(
                            width = 12,
                            height = 12,
                            color = "#000000",
                            child = render.Box(
                                width = 10,
                                height = 10,
                                color = bg_color,
                                child = render.Image(
                                    src = base64.decode(GLYPHS[sign_key]),
                                    width = 10,
                                    height = 10,
                                ),
                            ),
                        ),
                    ),
                ],
            ),
            render.Padding(
                pad = (1, 0, 0, 0),
                child = render.Box(width = 1, height = 32, color = "#FFFFFF"),
            ),
        ],
    )
    text_panel = build_scroller(text, text_font, target_ms)
    return render.Root(
        delay = 30,
        child = render.Row(
            children = [side, text_panel],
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
