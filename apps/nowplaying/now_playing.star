load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")

# NOW PLAYING - type any band + album, get the cover art on the left under a
# "Now Playing" header with a rule line beneath it. The header and line cycle
# through a rainbow palette on their own (no color pickers - that's how the
# original app behaved). Band and album names scroll on the right in 5x8,
# natural case. Art comes from the iTunes Search API (keyless); the URL is
# upgraded from the 100px thumbnail to the 600px master before fetching.

PALETTE = ["#FF3B30", "#FF9500", "#FFD60A", "#34C759", "#00C7BE", "#0A84FF", "#BF5AF2", "#FF375F"]
HOLD = 10  # frames per color; pixlet frames run 50ms, so 10 = 0.5s per color

def norm(s):
    # lowercase, keep only a-z0-9, for fuzzy name matching
    out = ""
    for ch in s.lower().elems():
        if ("a" <= ch and ch <= "z") or ("0" <= ch and ch <= "9"):
            out += ch
    return out

def itunes_art(artist, album):
    q = (artist + " " + album).replace(" ", "+")
    resp = http.get("https://itunes.apple.com/search?entity=album&limit=50&term=" + q, ttl_seconds = 86400)
    if resp.status_code != 200:
        return None
    na, nb = norm(artist), norm(album)
    for r in resp.json().get("results", []):
        if norm(r.get("artistName", "")) == na and norm(r.get("collectionName", "")).startswith(nb):
            art_url = r.get("artworkUrl100", "")
            if art_url:
                img = http.get(art_url.replace("100x100bb.jpg", "600x600bb.jpg"), ttl_seconds = 86400)
                if img.status_code == 200:
                    return img.body()
    return None

def musicbrainz_art(artist, album):
    # Fallback for albums iTunes search misses (common with metal):
    # MusicBrainz finds the release group, Cover Art Archive serves the cover.
    # MusicBrainz rate-limits bursts, so a failed first query retries with a
    # plain (unfielded) query before giving up.
    queries = [
        ('releasegroup:"' + album + '" AND artistname:"' + artist + '"').replace(" ", "+").replace('"', "%22"),
        (artist + " " + album).replace(" ", "+"),
    ]
    for q in queries:
        resp = http.get("https://musicbrainz.org/ws/2/release-group/?fmt=json&query=" + q, headers = {"User-Agent": "TidbytNowPlaying/1.0"}, ttl_seconds = 86400)
        if resp.status_code != 200:
            continue
        groups = resp.json().get("release-groups", [])
        if not groups:
            continue
        img = http.get("https://coverartarchive.org/release-group/" + groups[0]["id"] + "/front-500", ttl_seconds = 86400)
        if img.status_code == 200:
            return img.body()
    return None

def fetch_art(artist, album):
    art = itunes_art(artist, album)
    if art:
        return art
    return musicbrainz_art(artist, album)

def header_frames():
    frames = []
    for c in PALETTE:
        strip = render.Column(
            children = [
                render.Box(
                    width = 64,
                    height = 6,
                    child = render.Text("Now Playing", font = "CG-pixel-3x5-mono", color = c),
                ),
                render.Box(width = 64, height = 1, color = "#3C3C3C"),
            ],
        )
        for _ in range(HOLD):
            frames.append(strip)
    return frames

def main(config):
    pick = config.str("album_pick", "August Burns Red|Constellations")
    parts = pick.split("|")
    artist = parts[0] if len(parts) == 2 else "August Burns Red"
    album = parts[1] if len(parts) == 2 else "Constellations"
    band_color = "#FFFFFF"
    album_color = "#9DB2CE"

    art = fetch_art(artist, album)
    if art:
        art_img = render.Image(src = art, width = 25, height = 25)
    else:
        art_img = render.Box(width = 25, height = 25, color = "#222222", child = render.Text("?", font = "6x10", color = "#666666"))

    return render.Root(
        child = render.Column(
            children = [
                render.Animation(children = header_frames()),
                render.Row(
                    children = [
                        render.Padding(pad = (0, 0, 2, 0), child = art_img),
                        render.Column(
                            children = [
                                render.Box(height = 3),
                                render.Marquee(
                                    width = 35,
                                    child = render.Text(artist, font = "5x8", color = band_color),
                                ),
                                render.Box(height = 5),
                                render.Marquee(
                                    width = 35,
                                    child = render.Text(album, font = "5x8", color = album_color),
                                ),
                            ],
                        ),
                    ],
                ),
            ],
        ),
    )

def album_search(search):
    # Type a band name and their albums pop up; type an album title and it
    # finds that too - MusicBrainz release-group search matches both.
    if not search:
        return []
    q = search.replace(" ", "+")
    resp = http.get("https://musicbrainz.org/ws/2/release-group/?fmt=json&limit=25&query=" + q, headers = {"User-Agent": "TidbytNowPlaying/1.0"})
    if resp.status_code != 200:
        return []
    options = []
    for rg in resp.json().get("release-groups", []):
        title = rg.get("title", "")
        credit = rg.get("artist-credit", [])
        if not title or not credit:
            continue
        artist = credit[0].get("name", "")
        year = rg.get("first-release-date", "")[:4]
        display = title + " - " + artist
        if year:
            display += " (" + year + ")"
        options.append(schema.Option(display = display, value = artist + "|" + title))
    return options

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Typeahead(
                id = "album_pick",
                name = "Album",
                desc = "Search by band or album name and pick the record.",
                icon = "compactDisc",
                handler = album_search,
            ),
        ],
    )
