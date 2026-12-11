# SHL Scores

Swedish Hockey League scores in the style of the NHL Scores app: the
league's own wordmark in silver in the header, one team-color band per
team with its crest and abbreviation, and the winner of each final in
yellow.

## What it shows

- **Until four hours before the next game day's first game:** the
  most recent game day's finals.
- **From four hours before the first game on:** the next game day as
  previews — start time (Swedish local time) in the header, plus each
  team's record. As games end, they flip to finals with the winner
  highlighted in yellow, marked F/OT or F/SO when a game goes past
  regulation. Because the switch is anchored to the games, it lands
  at a sensible local time wherever the board's owner is: 9am Eastern
  for a 19:00 Swedish start, mid-afternoon in Sweden, and earlier on
  matinee days.

Every game in the day's slate is shown inside the app's ~15 second
window: each game gets the configured rotation time, and on big slates
the screens speed up so the whole slate still fits.

## Settings

- **Team Focus** — show only one team's games (default: all teams).
- **Rotation Speed** — seconds per game, 3-6 (default 5); also the cap
  used when a slate is too large to show every game at full speed.

## Data

Scores, schedules and start times come from shl.se's public API (the
last/next game day endpoints the league site itself uses), cached for
10 minutes. Team records come from the league's statistics standings
table (the module behind the Table page on shl.se), cached for an
hour. All 14 team crests and the SHL wordmark are embedded in the app.
Note the app follows the regular season; the season identifier in the
source is a single constant updated each season.

## Author

gomipanda666
