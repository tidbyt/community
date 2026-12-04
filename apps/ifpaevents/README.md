# IFPA Events

Display a list of upcoming International Flipper Pinball Association events based on location.

![IFPA Events](ifpaevents.gif)

Each event shows its date (yellow), city (blue) and tournament name (white), then scrolls.

## Settings

- **Location**: where to look for events.
- **Max Distance**: how far away to look, in miles. Defaults to 50.
- **IFPA API Key (optional)**: your own IFPA API key, if you have one. The app works without it, using a shared key.

## Testing changes

The shared key only works on Tidbyt's servers, so to run the app locally, request a key from the [IFPA](https://www.ifpapinball.com/) and pass it in: `pixlet render ifpaevents.star ifpa_api_key=<your key>`.

Before submitting a change, render the app in these cases and check each one:

- No API key: shows a message asking for the key.
- An invalid API key: shows that IFPA did not accept the key.
- A location with no events nearby: shows "No events within N miles".
- A location with fewer than 3 events (e.g. Max Distance `9` from the default location): shows just those events.
- The default location: 3 events, date first, scrolling after a 2-second pause.
- Max Distance set to something that isn't a number: falls back to 50 miles.
