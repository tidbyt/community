# PWHL Scores

PWHL scores in the style of the NHL Scores app: the league wordmark in
purple, one team-color band per team with its crest and abbreviation,
and the winner of each final in yellow.

## What it shows

- **Before noon (Eastern):** the most recent day's final scores.
- **From noon on:** today's games as previews — start time in the header,
  each team's full record (W-L-OTL-SOL) on its band. As games end, they
  flip to finals with the winner highlighted in yellow.

Every game in the day's slate is shown inside the app's ~15 second
window: each game gets the configured rotation time, and on big slates
the screens speed up so the whole slate still fits.

## Settings

- **Team Focus** — show only one team's games (default: all teams).
- **Rotation Speed** — seconds per game, 3-6 (default 5); also the cap
  used when a slate is too large to show every game at full speed.

## Data

Scores, schedules, records and start times come from the league's
HockeyTech scorebar feed (the same data thepwhl.com runs on), cached for
10 minutes; the current season is resolved from the feed's season list,
cached for a day. All 12 team crests are embedded in the app at 16x16,
so rendering only waits on the scorebar call.

## Author

gomipanda666
