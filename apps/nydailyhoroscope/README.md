# NY Horoscope for Tidbyt

Displays the daily horoscope for your zodiac sign from the
[New York Post](https://nypost.com/horoscopes/) horoscope column
(Sally Brompton) — about 40 words a sign, short enough to scroll
comfortably inside Tidbyt's 15-second animation cap.

![NY Horoscope for Tidbyt](ny_daily_horoscope.gif)

## Features

- **Choose your sign** — all 12 zodiac signs (default: Leo).
- **The real zodiac glyph** in gold, in a black box in the upper-left
  corner **outlined in a color you choose** (default: green). Tidbyt's
  built-in fonts can't render the Unicode zodiac symbols, so each glyph
  is an embedded 12x12 gold-on-transparent PNG with extra stroke weight
  so the shapes stay distinct. No name, no dates — just the sign, with
  the horoscope scrolling full-height beside it.
- **Choose your font** — Classic 5x8 (default), Tiny (tom-thumb),
  Medium (6x10), or Large (6x13).
- **The whole horoscope, every day** — Tidbyt animations are capped at
  15 seconds and a stock Marquee moves 1px per frame, which silently
  cuts off the end of a full daily horoscope. This app uses a custom
  scroller that estimates the wrapped text height for the chosen font
  and steps through it so the entire text — including the last
  sentence — fits the cap, with a pause on the first and last lines.
- No API key needed. Text is fetched from the sign's NY Post horoscope
  page and cached for 6 hours.

## Settings

| Setting | Default |
|---|---|
| Zodiac Sign | Leo |
| Glyph Box Outline Color | Green `#15803D` |
| Font | Tiny (tom-thumb) |
| Scroll Speed | Normal (~11s for the full text) |
