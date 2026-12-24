# Liiga Scores

Finnish Liiga scores in the style of the NHL Scores app: the league's
wordmark in gold in the header, one team-color band per team with its
crest and abbreviation, and the winner of each final in yellow.

## What it shows

- **Until 3.5 hours before the next game day's first game:** the most
  recent game day's finals.
- **From 3.5 hours before the first game on:** the next game day as
  previews — start time (Finnish local time) in the header, plus each
  team's record. As games end, they flip to finals with the winner
  highlighted in yellow, marked F/OT or F/SO when a game goes past
  regulation. Because the switch is anchored to the games, it lands at
  a sensible local time wherever the board's owner is: 8am Eastern for
  an 18:30 Finnish start, mid-afternoon in Finland, and earlier on
  matinee days.

Every game in the day's slate is shown inside the app's ~15 second
window: each game gets the configured rotation time, and on big slates
the screens speed up so the whole slate still fits.

## Settings

- **Team Focus** — show only one team's games (default: all teams).
- **Rotation Speed** — seconds per game, 3-6 (default 5); also the cap
  used when a slate is too large to show every game at full speed.

## Data

Scores, schedules, start times and team records come from liiga.fi's
public API (the schedule and standings endpoints the league site
itself uses), cached for 10 minutes and an hour respectively. The
standings table's wins/losses are regulation results and its ties are
games decided beyond regulation, so records read as total wins -
regulation losses - OT/SO losses. All 17 team crests and the league
wordmark are embedded in the app. The app follows the regular season
and works out the current season from the date.

## Author

gomipanda666
