# NHL Leaders

Shows the NHL's top 10 statistical leaders, five players at a time, with
team logos and team colors, in the style of a standings board.

## What it shows

Pick one stat in the app settings:

- Goals
- Assists
- Points
- Goalie wins
- Goals against average
- Save percentage
- Rookie points

The app displays that stat's top 10: a title card, then players 1-5, then
players 6-10, each page held for several seconds. Add the app again with a
different stat selected to follow another board.

Each row shows the player's team logo on a band of the team's color, the
player's name, and their total for the stat. Tampa Bay's crest is shown in
white so it stays visible on the team's blue.

## Data

Leader data comes from the NHL's public API (api-web.nhle.com, plus the
NHL stats API for rookie points) and is cached for an hour. Team logos are
embedded in the app (crests sourced from ESPN's logo CDN), so rendering
only waits on the stats call.

## Author

gomipanda666
