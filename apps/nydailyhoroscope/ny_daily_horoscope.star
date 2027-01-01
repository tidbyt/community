"""
Applet: Daily Horoscope
Summary: Your daily horoscope on your Tidbyt
Description: Shows the daily horoscope for the zodiac sign you pick, with
    the sign's gold glyph in a black box outlined in a color you choose.
    Horoscope text is fetched live each day from the New York Post's
    daily horoscope column (Sally Brompton) -- short enough to scroll
    comfortably inside Tidbyt's 15-second animation cap.
Author: gomipanda + Arya
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")

# ---------------------------------------------------------------------------
# Source
#
# The New York Times does not publish a daily horoscope. Of the big New
# York papers that do, the New York Post's column (Sally Brompton) is by
# far the shortest -- roughly 40 words a sign, about half the Daily
# News -- which is what makes it readable inside Tidbyt's 15-second
# animation cap. Each sign has its own page:
#
#   https://nypost.com/horoscopes/<sign>/
#
# and today's text is the first paragraph after the
# horoscope__description marker (yesterday's follows in a second block).
# No API key needed.
# ---------------------------------------------------------------------------
HOROSCOPE_URL = "https://nypost.com/horoscopes/%s/"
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

# Zodiac glyphs, one 12x12 gold-on-transparent PNG per sign, base64-encoded.
# Tidbyt's built-in fonts can't render the unicode zodiac symbols (tested:
# they come out garbled), so the glyphs are embedded as tiny images instead.
# They were rasterized from the DejaVu Sans Bold zodiac characters with
# extra stroke weight so the shapes stay distinct at 12px.
GLYPHS = {
    "aries": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAA8klEQVR4nH3Qvy6EURAF8N/9bKGQ+JNoVSJR8QIqie09AR5A4j00GsVuq9XQkQidQrFZxVcoEIlESMgmJFh7FTvLl404yc1M5sycM3dSLs2ggTra2MKJPpawg0WcYSPl0j5W8YIJPGMBH7jEdIU7LLCMbsQGJsNlM5r3wukTKymXrjCL+VC/wTu+MIY5ZNzirkAzHNbwgFOMYwrn0bgeArs1bOMIj0iR1+PTx1Fr4gDtGnpo+UUrmuAi1rmPpwiiwEjk17HiYG/BFVCLQq+i2sFrcJ2o5ej5GaiiGydUiXlADg8k/ZM+YRRvw2opl394/INv38lEhHb9bhkAAAAASUVORK5CYII=",
    "taurus": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAABBklEQVR4nE3QPy+DYRQF8N/ztsUiEquFMIiFVcQHQDpJrMJgEBObWDUSk8XAaJBYRMz1CZCIPx37BQyoRNLyvobeJr3Jk9w/55x7n5OKhiYGcIkDtFHoRkIJNazjpYxfjGMPo9gMAUE+xm7UnQyzOI/GBpYD2MZKH/gU1VQ0wAjuMYV3nKGCrZi9YB7fqWjonbWAu75zevGDRTyglCGPwVqowjNeIx/EauRFjzCB7XClhrl4J8iwgzHkWTBnwr5PHEUvxyH+MIxpwYZWqA9hMsB5gFL8sQXlaDyiGaddxJYK9kP0DU9IqWgoxdoqbkKgPzpYQh1ZFuCE27D2Gl/4wJWu//XA5P/v50Ln97UCMQAAAABJRU5ErkJggg==",
    "gemini": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAA10lEQVR4nJXSvUqDQRCF4Wc3X7RQ/Gk0jSBqZS2IaCfegN6Gt+E9pPQmrLQRrERsLFL7V2glEiz0C2vhLCSdObAMDGd3zstsKgPPeMM9XvCOIRLmsIo17CCnMlD8X58NjrCPE2yjxQcyFtHBHS5w3eAqzg/O8IBdLOMGW+jjHBrMYoTu2Ojv4KiaCW/OYW6ZYElhqCrhGeUpgNVIeazW10owVVVPaiIvfEXtYAkLEU3wtHXCAQ5xHM1N3MbFXjCeYgOX0y5u2OAVT/6W82jya8xjBevYQ/cXJok1vqkFaakAAAAASUVORK5CYII=",
    "cancer": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAABAklEQVR4nIXRvyuFYRjG8c/LK1J0GEROFgNlsBDlRykWE8VfYDNbLGxSBuUPoGQnJZNSdmXQy+JHWUkcOR3yGs6tbOeuq+e5n+fqqu99J3kGCljBLPrRgApKeMY9bnCU5JkiDjGkdn2k2AzzO64wjEYcYBt9GMAYmlNM4AfrYdjAKrpwGfqrphRf0XSiI5TH2zhG8YBjlJM8sxXA8IRi3N/Q+i/9AnNJnmnBLhbi4zvM7dHfoTu4duoCdhHTWMZkpOXYD+C14JxPVXdQwllIcCX4RDlOqE/DlOJcdTmPEZBjCSPoRR1Okjzzgja16xozKaZifIPoUR1vISAruMUp9vD6C6DdQ6iKv2NlAAAAAElFTkSuQmCC",
    "leo": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAA+0lEQVR4nE3QvyvEYRwH8Nf3ECUZRFhMBroskmJjVgZJVkoyKv+AyezHZBSTMtisZzQhSlkYdEJyXTmds3ye8/3U0/PU83n/zBp30mRooAc7WEAbzrGJZ8gCkMVpwSnmUEYdA7jEDGqFYE93MZavMYoRlDCNyfxiAb+ohK0bvOETF/HXD60B+ME4lgIwgS58YSwIy/kM8zhBh/+Zwj2e8I0hVJKlbbTHXQqVYayjE/tht5mhH1XsRSNZADbwgYNosJnhDKt4DMZ31DAYJC/JZ1LYwlGoPGA53vWoeBGz+dBp+sJrFSs4xCt6cYtiUshy1VXD7zF20Y0rrMEfnNFDheifWTIAAAAASUVORK5CYII=",
    "virgo": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAA60lEQVR4nG3RvS6EYRAF4OddS0KEYhs3IDoXIBKugQKJlgvgGijoFCJad6FQ+Cu28NfobL8RRDYEWZ/inS95IzvJZCZncnJm5qTqEdziAZfYxT4msIllXGAI/RSEE6wbHIfYwhc0AjxAhSecBnaHHpbQxmpJ+EDCGW4CO8YnpjCLbWjGMEV9xUj0HYzjJfDpUkFBrIp+FOe4xuQgQhkVfiNn8FyuVKEfw1plOG5bQAtHJaEp/3ksVBPe5Fe28I69cqWu/M62bF4XG7J5PdmjDtTG/Y8rzOEbP5jHPapaIUU2InewiLW4ayXu8gcyzzz/MVyXYwAAAABJRU5ErkJggg==",
    "libra": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAA20lEQVR4nJXSwSqFURQF4O8cvzsyYypuURQSAzL3BspcZh7BExh7CCMvYOANlNlJiiIjyeCWAbf/mOxft3/k7jrt9mq111rnnFSLqSpHT9H3cIMvfOIKi5OcVIuMFpu4xUJv6T0O8dEpdOc8yI84wlmobOM0FJoG49i0iooLXAe2gxNshIs2YwlbQYZ9DDCP9cAGWMMw1WKEuZ7vXRzgsoePGzyF9zay/OAdL3ibwDNGqRbHWIksM/jGc9hYjs1tzA+plj/iv6rBHYahkCN8dwHdw7aYxWua9mv8At3GNUwVR+OkAAAAAElFTkSuQmCC",
    "scorpio": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAA6ElEQVR4nH3QvytGcRQG8M/3ul4lA4NBdjaLv8GmrCKllNXm3Wz8AbL5A97dpIwWi/mOKIMohfLrde813HORXp46dXrOeXrOeVJdOMMrdtHFDNawjkWs4AQZqlQXeljGOzoaPGM0+iMsYQhlhp1Y6OAUj7F8iQrTIayEzRNe0MdecG/YR4r6QhbEMO5xgzFc4Dxm9W9BS/wcVOFokMMgpAih7VO7+5+gH67tWSWyVlBGtYNK83jCB6YwjyoPcgIjyDV5T+IO15jDMWaxmeMBh3HzFXq41aS2jYMQwVaqiz+++MY4NrCA1U+V3z2WMh//VQAAAABJRU5ErkJggg==",
    "sagittarius": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAABAUlEQVR4nF3RPy9EURAF8N99uxshQSXxpyLoFD4AhSg0GiJ0GqUo7EeQbSS+hGx0SGi1OkEIL6GQrdRK2bVPMy95THKTmXvunXPmTCpy1cjQxyl28I1a3A3grh4Pk78xhQbq/7DpLJIiTgk2sY4T9IIBuuWHhGH8ROdHfGAjWMpIGYZwhnvMoYtl3GIGr2hFs16G8aCfxSV2cYFRdLCGhxh+JIVLq8EyVqF/wxaesIgjvKQi1wgZTRyHlY3Qfx15t+ySRbGEw6gHY9AW5gOvBZZlWME5JvGOfXxhAVfhXj9s79fRDu0dbOI59LdxExJTuYtU5LZxgD3kFc0T+KzsqYBfPCBBU2X2b1UAAAAASUVORK5CYII=",
    "capricorn": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAABCUlEQVR4nG3RvyuFYRQH8M/7eod7S4nk12Iw3BCLyZ9gsBtlMVkNNspksrGwmW5GmfwohUkp3RTlx6AkLsXCva/l3LyDU089z/d7zvec832SvKaKOlbwgDXMYR5VtKEhIslrmkhwjB1sBneGyeDyYsE4djEURBLcK0bxHF1+kKe4xHZB5RMf6EAPmvgOPk2R4jSUExzgPFS7MIEZDKCZhcIt3tGOQ4xFtw1U4v6E6TQebyiF6gvuAq9E4gn6sZ4V5l7GYLj1FXgDq9jHNYaTvOa/mMVW7PQSTo3gKCskpeiMRRci+RG96MYNFjN/H1PCXixcDmwqTOnDBeqtDq2icpx7LOEq+NbgyS/y2UZV5bWDhwAAAABJRU5ErkJggg==",
    "aquarius": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAA0ElEQVR4nLXRLU6DURCF4efeoqobHAsAVzAYZDeAIKRVCFIcC+AnLACJa8AhSIAm6CoENSDbT6DAkBBCgoMQejFjUKSiY2bEec9kzqRSmarydPK/QAs32MU6XnCFNfSxA6lUajjEHmr4QQqzCT5RD9PVjIsACp4DyniMXsdbAPsZC3iP1Ue4xyZO8YFjdPGF+VQqDSxiA20M8YotPOESndi2nEplBT00/wlogm6OZJoYhBuMcBbzd2gyDuZwgiVsh8s5buOuIca4wzUe0sw//QsZojOwTcIshgAAAABJRU5ErkJggg==",
    "pisces": "iVBORw0KGgoAAAANSUhEUgAAAAwAAAAMCAYAAABWdVznAAAA90lEQVR4nF3RsSvEARQH8M/vzqDUFQnrTZYbmeUMRoNBshhtdxl0JMVqkF0yGEyKyT8g6jIQTlaDwaCkFM4Zfu+n83vLe72+732/7/uSTgvco4xtbKCABG00sI4XlAvS2EcvVjGNnwBPYBN9gZEEAxxiAbcYxzcuMIZjzOYHhtDCACbxjibeUMET9AR4BMO4CRnz+EQHdxgMxueM4Qhz0cyWZNFGEaeYyY5Ocrk7/vWygRVUcR4yDrAXdRNTqOePLuExbqniI1x6xaj0D38MsBPgB1ziCtfox25e0hIWo27E9q+oSV1b7h6oRd7CidSVIs6wJnWvDr+Pzj/l2tsMbAAAAABJRU5ErkJggg==",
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

# HTML entities that actually show up in the NY Post text, decoded to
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

def strip_tags(text):
    # Remove every HTML tag, not just the ones the page used to use:
    # in late December 2026 the Post started wrapping the horoscope in
    # <span style="font-weight: 400">...</span>, and that raw markup
    # scrolled across the board ahead of the text until it was stripped
    # generically here.
    out = ""
    rest = text
    for _ in range(20):
        lt = rest.find("<")
        if lt < 0:
            out += rest
            break
        out += rest[:lt]
        gt = rest.find(">", lt)
        if gt < 0:
            out += rest
            break
        rest = rest[gt + 1:]
    return out

def clean_text(raw):
    text = strip_tags(raw)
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

def get_horoscope(sign_key):
    """Fetch the sign's NY Post page and pull out today's paragraph.

    The page holds a promo blurb, then today's block, then yesterday's,
    each shaped like:
        <div class="horoscope__description"><p>TEXT</p></div>
    (TEXT may itself be wrapped in inline tags such as a styled span;
    clean_text strips all of them.)
    Today's is the first description after the "Today's Horoscope"
    heading. Returns the horoscope text, or None if anything goes wrong.
    """
    resp = http.get(HOROSCOPE_URL % sign_key, ttl_seconds = CACHE_TTL)
    if resp.status_code != 200:
        return None

    today = resp.body().split("Today&#039;s Horoscope")
    if len(today) < 2:
        return None

    parts = today[1].split('horoscope__description">')
    if len(parts) < 2:
        return None

    text = clean_text(parts[1].split("</p>")[0])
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
            width = 48,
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

    text = get_horoscope(sign_key)
    if text == None:
        text = "Could not load today's horoscope for %s. Check back later." % sign["name"]
    text = break_long_words(text, FONT_INFO.get(text_font, (8, 9))[0])

    # The sign glyph, gold and rounded, in the upper-left corner:
    # a black box outlined in the chosen color. The
    # horoscope scrolls
    # beside it at full height -- no horizontal border cutting the
    # text off when it reaches the sign.
    side = render.Row(
        children = [
            render.Column(
                children = [
                    render.Box(
                        width = 16,
                        height = 16,
                        color = bg_color,
                        child = render.Box(
                            width = 14,
                            height = 14,
                            color = "#000000",
                            child = render.Box(
                                width = 12,
                                height = 12,
                                color = "#000000",
                                child = render.Image(
                                    src = base64.decode(GLYPHS[sign_key]),
                                    width = 12,
                                    height = 12,
                                ),
                            ),
                        ),
                    ),
                ],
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
