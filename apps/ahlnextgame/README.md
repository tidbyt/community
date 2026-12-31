# AHL Next Game

Your team's next game, in the style of the NHL Live app: both crests
big on a black background, abbreviations underneath, and the date,
start time and venue scrolling across the bottom in gold.

## What it shows

- **Before the game:** the matchup with a VS between the crests, and
  the weekday, date, start time and venue in the scrolling line.
- **During the game:** the live score and period replaces the VS.
- **After the game:** the final score, until the next matchup takes over.

## Settings

- **Team** — pick from all 32 AHL teams (default: Providence Bruins).

## Data

Schedules and scores come from the league's HockeyTech feed — the same data theahl.com runs on. The selected team's full-season schedule is cached for an hour and the current season is resolved from the feed's season list (cached a day), so the next game is found even during long breaks and the app rolls over to the new season on its own. All 32 team crests are embedded in the app.

## Author

gomipanda666
