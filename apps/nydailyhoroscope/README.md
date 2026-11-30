# NY Horoscope for Tidbyt

Displays the daily horoscope for your zodiac sign from the
[New York Daily News](https://www.nydailynews.com/things-to-do/horoscopes/)
horoscope column.

![NY Horoscope for Tidbyt](ny_daily_horoscope.gif)

## Features

- **Choose your sign** — all 12 zodiac signs (default: Leo).
- **The real zodiac glyph** in white, on a **background color you choose**
  (default: green). Tidbyt's built-in fonts can't render the Unicode
  zodiac symbols, so each glyph is an embedded 16x16 white-on-transparent
  PNG, with the sign's date range in white underneath it.
- **Choose your font** — Classic 5x8 (default), Tiny (tom-thumb),
  Medium (6x10), or Large (6x13).
- **The whole horoscope, every day** — Tidbyt animations are capped at
  15 seconds and a stock Marquee moves 1px per frame, which silently
  cuts off the end of a full daily horoscope. This app uses a custom
  scroller that estimates the wrapped text height for the chosen font
  and steps through it so the entire text — including the last
  sentence — fits the cap, with a pause on the first and last lines.
- No API key needed. Text is fetched from the Daily News' public
  WordPress API (Horoscopes category, newest post) and cached for
  6 hours.

## Settings

| Setting | Default |
|---|---|
| Zodiac Sign | Leo |
| Sign Background Color | Green `#15803D` |
| Font | Classic (5x8) |
| Scroll Speed | Normal (~11s for the full text) |
