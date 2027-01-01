"""
Applet: NHL Leaders
Summary: NHL stats leaders
Description: Shows the NHL's top 10 statistical leaders for one chosen stat — goals, assists, points, goalie wins, goals against average, save percentage or rookie points — five at a time, with team logos and team colors, in the style of a standings board. Add the app again to show another stat. Data from the NHL's public API.
Author: gomipanda666
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

SKATER_URL = "https://api-web.nhle.com/v1/skater-stats-leaders/current?categories=goals,assists,points&limit=10"
GOALIE_URL = "https://api-web.nhle.com/v1/goalie-stats-leaders/current?categories=wins,goalsAgainstAverage,savePctg&limit=10"

# category key -> (header label, big title, is_goalie, api category name)
CATEGORIES = [
    ("goals", "GOALS", "GOALS", False, "goals"),
    ("assists", "ASSISTS", "ASSISTS", False, "assists"),
    ("points", "POINTS", "POINTS", False, "points"),
    ("wins", "G-WINS", "WINS", True, "wins"),
    ("gaa", "GAA", "GAA", True, "goalsAgainstAverage"),
    ("savepct", "SAVE %", "SAVE %", True, "savePctg"),
    ("rookie", "ROOKIE PTS", "ROOKIES", False, "rookiePoints"),
]

# Primary team colors, darkened where needed so white text stays readable.
TEAM_COLORS = {
    "ANA": "#D95F0E",
    "BOS": "#111111",
    "BUF": "#003087",
    "CAR": "#CC0000",
    "CBJ": "#002147",
    "CGY": "#C8102E",
    "CHI": "#CF0A2C",
    "COL": "#6F263D",
    "DAL": "#006847",
    "DET": "#CE1141",
    "EDM": "#E03C00",
    "FLA": "#041E42",
    "LAK": "#111111",
    "MIN": "#154734",
    "MTL": "#AF1E2D",
    "NJD": "#CE1148",
    "NSH": "#A67C00",
    "NYI": "#00539B",
    "NYR": "#0038A8",
    "OTT": "#C8102E",
    "PHI": "#D95F0E",
    "PIT": "#111111",
    "SEA": "#001628",
    "SJS": "#006D75",
    "STL": "#002F87",
    "TBL": "#002868",
    "TOR": "#00205B",
    "UTA": "#2E6DA4",
    "VAN": "#00205B",
    "VGK": "#333F42",
    "WPG": "#041E42",
    "WSH": "#C8102E",
}

def two_digits(n):
    if n < 10:
        return "0" + str(n)
    return str(n)

def three_digits(n):
    if n < 10:
        return "00" + str(n)
    if n < 100:
        return "0" + str(n)
    return str(n)

def format_value(key, v):
    if key == "gaa":
        r = int(v * 100 + 0.5)
        return str(r // 100) + "." + two_digits(r % 100)
    if key == "savepct":
        r = int(v * 1000 + 0.5)
        return "." + three_digits(r)
    return str(int(v))

# The bitmap fonts are ASCII-only, so player names with diacritics
# (Stützle, Pastrňák, Nečas...) would render with holes. Transliterate
# them to plain ASCII before display, e.g. Stützle -> STUTZLE.
ASCII_PAIRS = [
    ("ü", "u"),
    ("ä", "a"),
    ("ö", "o"),
    ("å", "a"),
    ("æ", "ae"),
    ("ø", "o"),
    ("ß", "ss"),
    ("é", "e"),
    ("è", "e"),
    ("ê", "e"),
    ("ë", "e"),
    ("á", "a"),
    ("à", "a"),
    ("â", "a"),
    ("í", "i"),
    ("ì", "i"),
    ("î", "i"),
    ("ï", "i"),
    ("ó", "o"),
    ("ò", "o"),
    ("ô", "o"),
    ("ú", "u"),
    ("ù", "u"),
    ("û", "u"),
    ("ý", "y"),
    ("ÿ", "y"),
    ("ñ", "n"),
    ("ç", "c"),
    ("š", "s"),
    ("ž", "z"),
    ("č", "c"),
    ("ň", "n"),
    ("ř", "r"),
    ("ď", "d"),
    ("ť", "t"),
    ("ľ", "l"),
    ("ĺ", "l"),
    ("ő", "o"),
    ("ű", "u"),
    ("ą", "a"),
    ("ć", "c"),
    ("ę", "e"),
    ("ł", "l"),
    ("ń", "n"),
    ("ś", "s"),
    ("ź", "z"),
    ("ż", "z"),
    ("ğ", "g"),
    ("ı", "i"),
    ("ş", "s"),
    ("ē", "e"),
    ("ā", "a"),
    ("ī", "i"),
    ("ō", "o"),
    ("ū", "u"),
    ("ė", "e"),
    ("į", "i"),
    ("ų", "u"),
]

def ascii_name(s):
    for pair in ASCII_PAIRS:
        s = s.replace(pair[0], pair[1])
        s = s.replace(pair[0].upper(), pair[1].upper())
    return s

def fit_name(first, last, valstr):
    first = ascii_name(first)
    last = ascii_name(last)

    # Name starts at x=12; the right-aligned value needs len*4+3 px.
    # CG-pixel is ~4px per char, so the name budget in chars is:
    budget = (64 - 12 - (len(valstr) * 4 + 3)) // 4
    last_up = last.upper()
    full = first[0].upper() + "." + last_up
    if len(full) <= budget:
        return full
    if len(last_up) <= budget:
        return last_up
    return last_up[:budget]

def current_season_id():
    now = time.now()
    if now.month >= 9:
        return now.year * 10000 + (now.year + 1)
    return (now.year - 1) * 10000 + now.year

# Verified rookie points leaders, refreshed by update_rookies.py
# (MoneyPuck candidate diff + api-web landing verification). Used
# only when the stats API query below returns nothing.
ROOKIE_FALLBACK = [{"firstName": {"default": "Cole"}, "lastName": {"default": "Hutson"}, "teamAbbrev": "WSH", "value": 36}, {"firstName": {"default": "Ivar"}, "lastName": {"default": "Stenberg"}, "teamAbbrev": "SJS", "value": 34}, {"firstName": {"default": "Trevor"}, "lastName": {"default": "Connelly"}, "teamAbbrev": "VGK", "value": 27}, {"firstName": {"default": "Roman"}, "lastName": {"default": "Kantserov"}, "teamAbbrev": "CHI", "value": 27}, {"firstName": {"default": "T.J."}, "lastName": {"default": "Hughes"}, "teamAbbrev": "COL", "value": 25}, {"firstName": {"default": "Gavin"}, "lastName": {"default": "McKenna"}, "teamAbbrev": "TOR", "value": 24}, {"firstName": {"default": "Ilya"}, "lastName": {"default": "Protas"}, "teamAbbrev": "WSH", "value": 23}, {"firstName": {"default": "James"}, "lastName": {"default": "Hagens"}, "teamAbbrev": "BOS", "value": 20}, {"firstName": {"default": "Judd"}, "lastName": {"default": "Caulfield"}, "teamAbbrev": "ANA", "value": 18}, {"firstName": {"default": "Victor"}, "lastName": {"default": "Eklund"}, "teamAbbrev": "NYI", "value": 18}]

def fetch_rookies():
    # The leaders endpoint has no rookie filter, so use the NHL stats API's
    # skater summary with its official isRookie flag, sorted by points.
    url = "https://api.nhle.com/stats/rest/en/skater/summary?isAggregate=false&isGame=false&sort=%5B%7B%22property%22%3A%22points%22%2C%22direction%22%3A%22DESC%22%7D%5D&start=0&limit=10&cayenneExp=seasonId%3D" + str(current_season_id()) + "%20and%20isRookie%3D1"
    resp = http.get(url, ttl_seconds = 3600)
    if resp.status_code != 200:
        return ROOKIE_FALLBACK
    out = []
    for r in resp.json().get("data", []):
        full = r["skaterFullName"]
        last = r["lastName"]
        first = full
        if full.endswith(last):
            first = full[:len(full) - len(last)].strip()
        out.append({
            "firstName": {"default": first},
            "lastName": {"default": last},
            "teamAbbrev": r["teamAbbrevs"].split(",")[0],
            "value": r["points"],
        })
    if not out:
        return ROOKIE_FALLBACK
    return out

def fetch_leaders(cat):
    # Only the selected board's data is fetched, to keep renders fast.
    group = cat[4]
    if group == "rookiePoints":
        return fetch_rookies()
    url = GOALIE_URL if cat[3] else SKATER_URL
    resp = http.get(url, ttl_seconds = 3600)
    if resp.status_code != 200:
        return []
    return resp.json().get(group, [])

# All 32 team crests, embedded as base64 16x16 PNGs so renders never wait
# on logo downloads. Tampa Bay's is the white version of the crest so it
# stays visible on the team's blue row.
TEAM_LOGOS = {
    "ANA": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACa0lEQVR4XqWRXUiTURjHd9FFXRVBFxFkGARBN9KVX3RhbmWzcJrDCDO0j00M5yLndFOm4IxB9D1KxXIsLdyH4WwisuUWbNMitndpa3N1NcJdDTfXPv6dM9horpvo4gfnfZ7f+b/nPIcFgPU/FBT+lbyPVCp1wLa83Bnw+7l/1PcS9mW/A/4AlzrULQgg7NHcHXDpFF1bdptNJhaJ3O0CYVreJ0vTtd1ml80MircmRwZWqJsXkEgkit5brVKtRsO8vHwKzVw2rre2wct4EQqFMDKsRPM5NmiPOF7i9tI9uQCrxTo4q1Vj7kELjhcfgZxTAnJUBDc2EA6HEY/HIb1QmenN3W/B7Cs1rBbLUN7xJ8bH3BIBH8WHi1DDOYNvPh++eD5hSfcMnx0WDMmlmV73zUYQ10P35M1gc3OzvLK0LEkl3nkuBm5fw50rZ3G1/ARisRgM0y8yARXEIW5F3gwIuxfMZuVFXv0WlXp7pHA6nHA5KS74yGnmdZOZgA5h+1p2Xy4gEomUqVX9cCy+AXkBGHR6fFxdJUNk8HV9Hel0GkbNo0zAlFb7tCCAsMs4Mz2hFDWk+LWnsbS4gGg0mvkzeXO4V2y4wa8Gu6oqsr29fTQXQJL3U8iUS0jhGOGk1+sdktSzIeTXYPReP56rJGirLUVPAwcMw3QT5xB1f5E9rGQyeZCi4HNipvEnMI0+xLsuPgyt1bHOjls/ZQIe+gR1oGs9qZlJjzrUVTSyY7krfDAZh+fHHv+gvBU3+dY87kvfg8G612MqUILBIG+N8TTRXtazmwzKvGf8Gwa9foowvbOepaCwk+wVd9az/AasvM1jNHxrvAAAAABJRU5ErkJggg==",
    "BOS": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACBElEQVR4XqVTTWsTURQdCKG/QLF+dGLqpujCpp0WBLGlGz9iUitU2j9QbdSFrowLhUIj0v6GZKMFo0sXRnFGMIW6kSwl0M0wgptAQMMQpjnec1+SGlrc9MGBNzPnnnn33POser1uEcViUVEqlay3b8rWu3I5LpgWLAmWu/s4v5FDbrvdtrT4SAK9Qq5YLGadOjE8NGonngh+To6nsHh9SuDAkT3fCfLkkNtsNvcF+OLM8MljQqhmbqThfnYRRRE6P14ICrr3XBfZdJpCVeEe933f0uMQ3T9X790aQbj7Gmh8U3RqDwUPzHPUQhhUsCoccudmZoe0X4LHpnoYfEDrfRK3Z+0BLM7ZqG1dw96nMeVk0zcpku+ZFWd/PCLX3q8KVrI2nAs2NlaT2MiNInPZxuT5BP7UninHcz31hAJ0d5omsU9dnQgv757F1Us2Ov4roOVja81hARrfC0oh10mlQAGOaYluG8OIdRGwMT6WwOM7I4orE6aV8Gumz2MNBTjjZSNQ6MIIXBSBR1JMDAoYXk/gCC1MqMAhJn7EyrwxcTOXxOb9c30Tf9eeK+eL1zXxnzHmORrOmWNcmPnfGCuYN2N8eiBIDEm4K8du7Cj2g7TTD1JuQYO0zZqBKJ+WeFKEJ2E7B6Ps9QK0zSizRm8UwYvBbDOebIf90VhzmaYOvUxBEFh/AcA7PAjShSjCAAAAAElFTkSuQmCC",
    "BUF": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACVElEQVR4XqVTXUhTYRgelIwyuxA0kcogm1CRFyPX1iaUUelMUEqclDgz0IR+IHJ50sMWTMvVNk8MqUVbWBchLfQifxjmakZ0UZBiFEREriK7KOwiqD1977fOyZ2664MH3r3P8z773vd7jwbfXmk45q6rkcFgYLD9BsWUS9Oliv/LQP4xqpGh/RxZfua8Y8dcQ4sD5loP1pWKKK89BpZLMK6DNLJebZAzJukerjY7EYo8RzIJfp7NfoQ39AR7m29j0x43xiVdnLRqAy0V62uuIMyK/3V+/ExClB5gd9MN2USrGMyza+cZRUw9fYfI+Et1rXLCd6eh3x9GvkkEtSMPK6OnfWeisnUQgj+G2Rcf8P7TAt4mvuDrwnfci71G9NEb3BqegeCdxJHOEZCWZkIGNF2DpaoN2SYJncyg1TmG4+4ob8VxaRIXgo+xtPgiNJt7saasH4IvhuztEkqrjoIM+DPlGbu4IMdyGa5AHCsNfqzY6kNxTQj1p4Zhsg1gY+U1nGMcaUibb+r624CQVeLjQp01iGV6Lwp29UNXEeS5rBK/opMNeAvmfW0KQViyxYMT3VFYWa/WlkGcZDHlFmvkFvgQu9kQF5O8X4sTA0PTuDk0w2JXGkfoaU8NMfWMdzI7creJCrnWcha9rsPYUH4VhQweFhewnMyvMvJnFNIWaaSvKE5Eo70e9qY62A4dVAoobmQ54mhfRvuKptIWSV7liUBhvLrOjooDzewWwp8bmQWeq7bZcT+wnopz1ausfEzUjvt0WYIGS/9GoJjmNB/JFEgj638ByYJYgz4Gsy8AAAAASUVORK5CYII=",
    "CAR": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACNElEQVR4XqWSXUhTYRzGDxKVCxaRjGSVrS3a8KKLYsmgoos+LgKD7aKoSZCUDNNquiGCNmxmeil9YJlFDYIzaSA5HW5NtEGhdqbQtpbNGnOfTVfB3IL36ZxzIdbqYnTx4+X9vzwPvM//oQBQ/0PBoFgKBsVSMCgWKpVe4mHe+/5F6awvUDX/OayNxOL6xXiilT2ve30BJfdO+edDPI+tL9ay1eYYq7/7oP+Vrv7KSnNTE+nVXSW283Vk7pKRJDp6ybuB5wz9cqT6T4PSweHRNr3BsCyTyaDVajE9OUlW/B9JdMaLXOYbfnTdI6m9xxDfUIlo5538qsGTQdu2R08tb6VSKUQiEVwuF+x2O9RqNSple1C1fRcUUhlmXW4ktuznDdKHz4ITl3BYaKtbKBSyqVBwOp3o6e5GTYUctp0HyOhmBS/o21gBmqaR3H2Uv3890wjq05fwEQ6NRsOLxWIxfubzeK08RdzrpVCVbELnunLM7TuJWw3XkHV6eHGiTIkZemiciiaSWg6VSsUbCAQCxMJhZC4YsFRdh+8tPUiPTYBhGOTG3yC54xBS8uPwPrNOsd8upz6EFuQcpo6bec5AIpHAbDaTbDaLSCSCYDCIjGcKmYstSClOIGTsyowMO9q5wLngV0NkV3L6fv8Ac6OtnZhqL5O+c7XEozOSZeNtstBoyk0/tLiHHM4GVlS2duW/FYktx0G2KPp4LNG6GIs3s9nUzPoDKvZN8JeC8RRUs1gKBsXyCyIKraD6oe7GAAAAAElFTkSuQmCC",
    "CBJ": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACeUlEQVR4XmP4//8/AyUYQ4BUzPD+4ycwvnr7Di7MB8QsWMTBmOH2g4dgvGDNeqy4ZdLssplLV4UD2ZJAzIQuj80AxmmLV3jWFDcvbAnIuO8eXvDPQt3rv4d+wD8ft6Q3WRUdy4FqArtnLMiet2qtG4oBs5evNqiNLTpVJWb931nY+r+BQ9z/uq7Z/5XMI/9zKbj/V7OK+ucfX/bP0Dnxa8vE2Tmzlq2OhhswbdEKuzaPpI9tfCb/ueRc/yuZhf/Xc4z/f+zMhf+T5636N2/55v+T5676l1Lcer9/9uIuv4Sy8+HpNSdAmrlAuN4n9eHbiPz/fOIO/809Uv/Vds34t+/oyX9Hz5z7d+Ha9f9F9ZP+xeY0/EsJz38jrun3X8Yg5H/f7EWxDJeu3/IB4cUG/v+/Tl74P1rI8r93TPF/19CCfzsPHPu/aPW2/1kplf9zVN3/JYla/7OziPonpuX/38I7/QnQ2xwM5y5fDwXhVSWd/z8mlv//Nmfl/3Neqf+XGQb+X+0Q+/9cRv3/VYmV/xwdE/8lOyX8e2wc8F9cO+B/bff0GlgsiINwSWD2xy8zlv7/GFfy/0NkAZAu/f/EN/1/pkHgPzFV73/cCh7/VYHOtgG6QMc+7itQswRKNE6cu8S31DH27b6o4v9fJi74/23m8v/f5q/+/33h2v9vpyz+fwRoWJOwxX8bRbd/RY39U3GlA/HIzNrXrs4JH6tCc87VeqfcqfFJvV0elnsmMqLgkrVv1r/cmu5loLSC1YBJ85e6AAPw2pwVazRgCpAwa1XHlJkuoXmPcRowffGKCCAtiEUzDDM2TZhVO2/VOnO4AURkJmxYCMYGAI15WuPCYXvRAAAAAElFTkSuQmCC",
    "CGY": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAB+klEQVR4XmP4//8/AyUYQ4BUzPD/xysIfnuCEOYAYksgdgRiUZg4w//nWyF4vxU6FgBiLSCW/LPYoutTqOGbN0q6/1/L6P7/4GLw8/cc89lAOV50A1h+zTSf8TnC6OGPDtND32tMv31wNPj5kkv7/0t2VPyKT+f/rylma5ENkP9eb3rgo6/h/6/5xv9fcmr/f6Os+/8lN0LTG0Xd/+8t9P+/5IDw3+np/Ycb8Ge5Rd+nIMMfHz0N/n9JM/7/wc0AxcZP4YbP/u+x8gFapPnR2/ArWBxoCUizMAj/XWNR8t5K/wsQ/38lrIOi+Z2+3r//e60cod5k/DnZ7MDXXOMzQJeeBhnABsL/tljGAA2Z8iXV+C/Ydk6EAcCwOIwlkMEYOQwYf80yX/Ql2ejRa1FUF/yeb96DrhGbAWzAcNgKdEnGn6UW+94Z6MEN+Nlvtgzm/F9TzVd/jjN6AMK/ZpjvQTZA/Pdii2OvBIC2o0Ub0LDfv2abT/85wWzNa1ldsNgrfp3/f1ZZVKCkg68FJo+/Fpr8f6ut9/+tDsIF2PC3UpOLQD1cKAb8mmY+DZTSPkcZ/X8tofMflPLQYwRk87dKk0tA9bLoYQDC7ECc+7XI5M23CpNTQLbrv52W8cAEtgvoZ5DrzgFjqg4ozoMIRMzMxAXEDkDMiSVDYWAAfnppmYEKdWYAAAAASUVORK5CYII=",
    "CHI": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACoElEQVR4XqXTS0xTURAG4GugyKNRKlV6S+8tLQULlEIqKRYEwT5uAZsClld8BSwvESHKwhQFWhcCmmDQRAy2JoqKmCjGhbIQFiJxQRSMBjYmEonGuFE3GtEZT4tipWyMi28zmfPnzJwcChGp/xFQ+FfU3Oysj8ft9hdO7CJKCTthI9au6PGhrg0O+shZqb9ubZoEC/No1KgY3LmDxjhW+pjU5USEf29AgDqe2X6QEy5wmWLUpkowRxuDaiWD5YUi3JrIYEkm84JNkllWDTCn0y0TDt5i37510FYswN3WaDRkiVFPGDIkwGUowVmRCTpVbF1AwGYZq3OVRsJJYvxYCA41hmFBLu0b40iVEFxZaqhplsGN1lxYaOc+6ZNYw18BuuQY+4UqProbdDDfvQbd9ggsMtJYwomwQa0Cj0kPHf00PByQw5ceK7xuTv2YrmBTvIc3eA3Wh7+dcQbhu+o8+HBzL3ZVrMf9JZvQnM7ilL4YTlRqwXZWDg88cTDXngF4ygi3KpImqNtDV41eI82hXy9W8+H5YT6OHw1FMg5WWqKxk1PCG/MeKLcng/VMHNz3yGGsVwKLzm3wzZkNyyM0cMI7Awf4+IzcYqojGB85eFhsEGGTjYb65BRIq0sAri8BrvfKYHokGrosiRM/2rV/AmqNwuG5SiW87AzG+dMUevcwaqXBli/CIhONCTVKyOlPhI5W5tWoR/KdLFBcqJLYlgMazVHD78/l43wPhTOuIHziCMGntZFYViDC3rZI0NfLwNqvgC1qxtLZRN8LeEaFVBpv0IgPGTXi85NtvKVbEI4yAZqyxajJlqKra+P0r4NhAQG/C0TU3ZbQz5PHeeAoEoypFAxHaloiL1YRm+bXtxSw2mcaunLJdNntVq78OKv5CUUw2jX6zBvcAAAAAElFTkSuQmCC",
    "COL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACWklEQVR4XqWS3WvSURjHR11tQRftDygG7aIujKBgEFFoFzESirIiKqYVSI01VjCMolbTZiBTw9ZSc+7F5jBnYyqbL9OlzuWWb8u3zOlwtnYjg0Wb83nyJ+zHXlosOvCBc55zvp/ncDgliFjyP2wq/CubCluw8w+17QkSc9nq8Wj6/sb6dgVlSoUuEg4nFlPzCy+I9cYzGwNrKTWOh0UWmQr0XDF0ayxwktePVU2ahbquUcPX71naVoIdY7EM+5rEONN4pQF6D5/Ajr0UFNIY6E3MYXZxCSWmAFbc61zxJufPrwvn8vk9fWNR/cvBT8DgSEFZebQYXkXyRAy5lTwSw+hP4k251UaGAbBMYQ+5NM4peNjnwtZTl4oh5YEqfHusujhXUI6j3u4tCn7lVpCtGLGSgh5nhOdLZJCndQP3mZTsKjzLwsfMRlA3CcH8fhjsngi6IrMgtU6hIzp7gxQUrjPti6eRPziJ3E4zSi7XgryhGQSiXlA7wtBuDkDLwAT0e+LgjGZQ5YiAKTjTSgpo/A9p/UQMb0lNaPQlcTiQwiF/EtTuGIqGfCi3fSE6YrsliFydB+2hNEiG/XlSoJv8xqHWipF/pgYv1ouAyWmDq5zXIBxwQ4/ND/QWDeyrk0F990c0B2fwUa8dD9JZQAqCqR81r6gX1r367Qdty3e7RkMCg/dN4doNR+qEUMlshkOMO1C+n4JUBjNeeH0oJxC8s6Rk3LZplUzj7NeNaA32z9LCNz692oBAa3E9P8eqXaZfZy89lXQMLPxcqiA2iO9JULr28F/YXWDX6vo3kMbf92GT0JAAAAAASUVORK5CYII=",
    "DAL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAABrklEQVR4XmP4//8/AyUYQ4BUzPDn318w/v77J1mYYf7FLWDM0GyGCzMyNpqFYRGHYEIGsJQbR/PG6q5GFyfWAGGDCIfnYkF6R7HI4TWADYjNuVL15y9auOi/WpjlIyBfFEMz1AA+EAY6tYIz06ABhHkS9Zal5Wb8mzFrxv+XL1/9nzBp4n+/zIgf3Mn6M2BqOLMMGhgbTDPgLmCqM7WSdNZ6VF5W/m/rlq3/b9++87+lufV/Y0PT/xUrVv2/eu36/xkzZv7Lzcn9J2en9Z4j17AW6AI+dC+ISXrqPLp58+b/BQuX/NdUVfuvJCf/f9GCBf+37dj1X9/V4gvQ9k6gOiFkL8ANYKo1dcipKPh79979/zt27Pw/f+7c/+vXrf9/8tSZ/xHxMf9ZS4xTsYUBzAA2YR/Ni2Ulpf/mzV/0b+q0Gf8LCor+b9my7X9GeuZ/rnSD6Ria0QwQB9ow2Tc04F98RvJ/4Qj93axlxml6kfYPa6pq/gMDrQ5DM5oB7IIBWlcEA7SPAwPUAUmRqECYzj7uJL0ZGJrRDPBlrjEJBtKMGIqA3gMmZ18s4pRnJgBTFMg10WjK0gAAAABJRU5ErkJggg==",
    "DET": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACEklEQVR4XmP4//8/AyUYQ4BUjCFAKmb4ffkWGH/tnkMy/jZjmS7D90UbwPgluzaxmPGVqJnGO5eYrg8ReQtwG8Ctx//OLb7rY3zJ1U8lbU8+FbY8+pTf9Phzdc+XbwvW/Ps6ffGnD4nFtzAN4NQVfiVhqf8hpmjft3mr/3+buez/t1kr/n+bv/rft+lL/n2bs/L/p+y6fx+i8/+9NQ+ahDCAS5f3Q2Te3O+rt/78dezM/597j/z7XD/h/+f6/n9Ap/57o+0O5Pf9+xBV8O+dY9S/TwVNb95ouLnADfiYVL7m56GT/79OnP/vU1btv891ff8+V3b9+xBT+O9jXPG/D0D8pWnSv3d2Ef/fB2b8e++XNgfkYoafOw4ZgfCf+4//f2mcALQt99+nouZ/H9Mr/31MLP33tXf2v/f+af8+hOX8e+cU8+9Tdu3vt5YhGTAvM/y59ygahEG2v3OO+felZxbQ9v7/31dt/vcpr+EfSOxr3xyQk/9+6Zrx/JW4hRlyYDP8OnbWGYTf2Ub8/5hS/u9jUsm/H+u2//uYVQ108kSgIfUggx6+c4yuwYgpkAHfF61nA+EPoTnX3poG/P8QlQd2LiiU3zlEgvx+AhQz6BqRDIAE4mtpG40P4bk33poF/n+j5f7/rUXIf2DoX3glaq6ArgnFALSkzPFz1+GAX2cuFf7Yut8HyGdDT77oGCNzkIoBh69sXydhUtAAAAAASUVORK5CYII=",
    "EDM": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACUElEQVR4Xq1S30uTYRTeRWN/QGTQRTfmTXddLeuqQgMbq1j+apOtTMRmW3NR7JuZg5UrmWy1zXVhudGQlMqbIskuNnVSLTASGVZLIQezeWF4JfE9nfP5OdxidNMLD9/5zvuc5z3PeV8FAEUZKAlqURSbGRzLuSJeadF/EVB9X151XHPFVg7VCHg9NIIJAsecyyznHMwpJ7AnOjY1bbQMYuZdGhesg9i4qsWGVSvF05TjvehoYoa5pQIqLnZ6RiHSz9upeQTdYayf2CshRPFkYh68uokji6gKAhlqm9W5mNfPtV/QXRxAPuBC/kEvzlG8ml+XdwGTNQyyI3AxD0bJ/tJfVgoEXrOpRallRvLDYtFe+msW9t5YlgV4umr95SA+fsrgQHUXzpi8OKZzQ28OovvuGCoP23Cc/itp745/HFVHupCay4BrFJubv5sZRksYrybnYLsZhdboxQ33CMzCMJ6/fI9OxzA6rg/hNOXrL/lxhfIpOoxt/CVw2/cC9W1+uH3jsDgjPCw0tt9H4NEE1HU9cHmfQWPox4/s2pbATgs85ZbOEE42eaQTaxr6UNvogcEcQm1TH3StPvp6JM6b+OctC5CHaHfFsvHkApT7jagir+xbsc/AMxHlbwG7iBOfXaAhPpGGKF9jTjBSSwZS/5eAnjri9r8t5ZxFDylCj8PseIw6/b2yApqWfjAn8jSR5JqdAowKFuFrbLU9xO6D7XRldkmo+lQPPecwzpoGtosruKZUQOoks5QT2F9Dm1+k+xePam6J5zsCkmdumznb/D8qr7qw0Gj5RwAAAABJRU5ErkJggg==",
    "FLA": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACsElEQVR4XqWRXUiTYRiGV6QWeWBnCUFhQZQIgWElam3zZ/9zP/6StelMm5FZTk1TEaWZWlnYXLnazGqsGoYHmuLKleaBVJRYWIaJRcrMTWqILL677x00pkYnHdzw8TzXfX3wPgwAjL8k0OP5FTE1PSN8MzZxmOTz9Dehx+OJIDt/dmXxvwTrJia/So2muw+vVBe7LsqFMHHY6OSwvCHfZNZM74zGO9aJyS9S0vEJHtuGa29l8jCVq4AjWoLZoHC4W25TLqkaPzT1lJOjpBYUGjj2iTGVnwNjBg89/cO1PoHZ2tf0gR2LBdVZ0DDmdrDhVFdQMzEizMSJKUeUCK6sM3DyVXBfvomPNGu29jYtE7yXMDEq40PHj0eekAseh4u4QxzEHuSAm8T1znT8BIymikDYZQJLp01bqhIheCsLjM1MbwS0oDhbBFW6AAdikiAT8sBN4FIbaYawls5+rU/wdOj1STkNkOLaUCZKckTQlR1BTUE2Za2XY0ifhsKjQkTuT/QyhH0y+KrQJ5j77mJmSAQUWebSf2w6LcG1UiVl0+ei9oQYL2iBvlyKIoUQIWFsENYx52T5n3H9hSrNPFlqmzuot2OfsCc2DUOtad4yiaVOjp5LKTBVy1BfWeykOxv8BQzz/a7ryXwestR10JseITImGZX5YthbUr2CGrUY5cdEsF1NhdnSdYN0lgnc7sVdmuOKpdBwAfYm5iFgSzzCojKwaTvb+4jk8bSFydCWZC/9dC/uXiUg6el71qBMEfguES0oQGPLPSopXYPgbSwYq2To7rU3/uFXCegEtrYaBjIlfKyhrxG6Mx7vxicx65jHKaUMOl2bnWaC/iVgUBQVYjC09+ZlivDgvBzT4y/R3dGINkN7H9n5s6vKfgmwD45UaMvy3Q1VRe6B5yPnyGwl9xsYKJAc/w/PXQAAAABJRU5ErkJggg==",
    "LAK": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACHklEQVR4XqXSz0/SYRwH8GfMiweRGOsCXDmxsewQcICA8Uui0pSWJppDGGoQ81eACIkIWFTOA65SoPhiuXkjG6t57Ab/QRfmqZMHLp7ePc9zqBUn1uG1PXs/n+fnPgQA+R9dQa+6gl51Bb0i9Xqd02q1xGAwELPZTFwul6NUqXx/e3DwF5bROSerMRqNHCmVSlx/fz9RKpW3NBpNRKfTCR8+HiOafIZEOoPHSytYiSdQOfoEvV4vsBpGrVZHSLlc5iQSSV90PXGezuaRL7xCjC5ejCxhORpDajuHxGYGq3STjc00tp+/QDyZwl5x/5JUq1VOJpPdLAtHcDiHMRecR3R9A7P+AExmMyamvBgZG8cqzeJ0YzutyRZewzs90yC1Wo2zWm27xXeHuDY0BO+sD/cnJhFPbeLOyCju3huD1W6HLxDkt7DZHcgVXkKlUgXY4j5mLRY/9wcXsBB+As+DCX7Kozk/wvT9Pnqj0XEPht23MemdwTQ9gNZfSqXSq2yD68z8wuKP5bWnHP2Lnyf1L3h/fILd/TccG7MsRudYjdVmEwYGBggRBIGjn/ibXC5/ePrtDPuHFXjoU5giHX/+egaFQjHFasRiMRGJRIR0Oh2u3W5zrVaLWCyWwRta7VYmt3OxR09nMvmdC9orW3ThIO0F0mw2eX1XZzGNRoM4nU7idruvhEKhZCgcTrIxy0wmE8lms3868d/FveoKevULhsBXV1dW7dQAAAAASUVORK5CYII=",
    "MIN": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAB3ElEQVR4XmP4//8/AyUYQ4BUjCFAKsYQIBUzfH/3CIxfX9uODXNt3DyzrXFa/b6Dexd2gfjoahi+vLwFxk9PLUbGjPePLTDumVKyZkqD8P/jU7n+28Ro/G+fVHRs0ozyFcuWNM09uXNKE1CdG7oBLEe3T4qrLI296Opg8s/JWOd/RZnav+x8mX/5cXL/alW1/82Q1/5fpq7938fb5v/G1e03UQw4v2d6uZiP2X+DaK9//qkR/wrdXP912Oj9354m/n+Nser/4yLa/9dKaf9vVdb+HxHt8efu0flxIM1cIDxvQd00cX+LvyJ2Ov/D9HT+9yhp/58uD9HQBWRHAMV6FbX/exvq/FcLt/93ef/MHJClDO+fXTcEYalAyz/WJjr/94tBbHA30vlvaK7zP0tL+38oULO2hc7/UH2d/4o+5v9P7JyyGBROYANgXti8prPYLsH9k4Sr4X/7dJ//gYWh/9lc9f4zO+r857HX+c/gpPOfEYi1o51+Xzs4OxIW4OiBKPzoxCLf5v78fxn1iWBNyFgl3O73uT3TY5BjDN0AcEwsX9LUEVcZc7GgJW13Uk38KckAy7/yITa/Tu2cGoWsGWwAgYQExnfPbrC+cGxlALo4OCGhJ01SMYYAqRgAU3Z+5pzr/8YAAAAASUVORK5CYII=",
    "MTL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACTklEQVR4XqWSW0yScRjG6XTRuui0dbjNtdZhkZttXtVcs6KWHWabXrhWowgTWAorsFSaQiEICibUahlhmuZATaO00j4w+OIQDFdSXuhaba5pGS5Tefq+z2INbOW6+N087/s8+7/v/2UBYP0PCcJcSRDmSoIQxzyKJRQLZ6n9MWCN2ztwUXP1IXFF3z6irHwQVejaJpS6trDx1tPmVrvf1P/uYx7Vl5QQ8Dr8QXBe3jB2O1eFQJYQL7ftx4t1O0Bu3o3AnmNw84rQlK+FgacC98y1aGR8Yl/MHHrz/qw0/3rUm54DYhkbxHI23Bt2wZOSAffGdBArkmf0n5h5ShCufjltXk1zTn7vK2OmjD0nCiET1iDQNwSt0Y5GGwlb43MYuEp4DvGYgC6JBqbaZy2s0c/jmTTF/Eqm4D+aB4HMAmpWdPb0wdLUi87uEEorWqOvQoOQljbhrvwGRDLLKDVCKmtkNJJJU5JbxQT4Mk5CVFgHa7uXCaitJ2B/EmQC6BfJy21QiU0ouFAXmZyc2kSPsJZGXFz/zZeWzYQ4cySQ8vXRQGgIFTV2NFjdaL7vhP60Gp4sERwrk/FIoED1zS4itsRe8m2ZvMAET+rh2KJc69Pg2X4Q5FYOHKtSYrqfcxxGcTVKVNbB379xgcMd1khk5qlmvgLBI3zKuBeupJ0g2RwED3DRc6oIaqEel9S2YdI3UEx5lsYfEWt6OrrlcXdIV27o8KkMHWOXq9pRpm39Tu0gbG503hn+9CWb6lv8qz8hII75mDnlRbPU/ingr/wA+1PQREbxWmQAAAAASUVORK5CYII=",
    "NJD": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACbklEQVR4XpWSX0hTYRjGt6y1LjSVDf/gjVAkEkFBd90oLBeS6JQudJtsNzpnyKBgl0LmxaCUwJJgJpLaaDSdpisG00baWIldLNpiG+JFszFHxDbZ2nl6v4Mbm0LUgd8535/3fd7nPd8nACD4RyrT6XQrfaWJROIGIaOx6GjQ3/g/AY7jznm9XqPZbH7+dGLCZpPJfs3OzHyivUvxePzuqFTKOcfHPxxLJE65XK4HCoUiPTIyAofDgScNDdgXCPC2rAzLdXWwV1Vhh+aLEsmx5BNWq3VOr9cjmUwi91ibmniBQqLEXEvLzyKBQCAwoFarQfbxanAQC7W1WJueRjQaxSONhvtxmGwTCnFHo/meSqUuF1WnysFQKISPGxv4chjsFYnwmeb29vZ89YXeXo5a/E2FzhcKXOzu7uYtL/f1Fdldor7XSIiNw4RnfR1GoxF+v1+XFzg4OJCrVCqQLaxUVPDBsQKRHIv19XyLk5OTcDqd9/MC2Wz2mlKphHN+Hrlelysr4SwvLxJYGR7mXZpMJng8HmNhC1XUQna2uZnzUOA2sz4wgJdDQ/nkzZISBINBXqCnpwfsMuUF6EfdG9LruZuNjXjc2oqHcjmekaP3paV5ARutsWdrawsGg+ErDU+y5DOMpY6O/U0K2iPeEL4C24zX1dX45vMhEomgra0tE4vFrrPCTOAqwy6V8oHvCDoidHV2Ykqng6O/H6tjYwiHw6BrzfYSu7u7t3LO2esKw15Tgw2xGPaurqjdYll1u91TdC8CdDIcu1xarXbPYrGYM5nMhVxyTuA048Xo6E4oELhNY3FhAHGWkBDCI+s8fwAyAKElfiTN8wAAAABJRU5ErkJggg==",
    "NSH": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAB7ElEQVR4XmP4//8/AyUYQ4BUjCFAKsYQIBUz/P/xCoLfncaL/707Lfn37RlJdHGGf49Xg/HfXQYwzPh7p4HS+QWWubsX56xaNSNr2+SJzc98kur+LVqx9tfBFXmr32w00YepB2lmA+FNE+zrJzZHba2uLXnmm1z/zyCw9v+Uxbv+rdp28l9E0bR/FX2r/4PAuasP/s+bN+3Ty0127mADvt9fowHCM1sDlsyeO+194+RV/7LLqv5nZEb9f7M/8f/EppB/tVVJ//Q9U/7/Ph71f++myf+b+hf+27ys8/KnLSZ6KF74s9NAqKfabW1Tqef/T4di/u9fU/vfxD/3f++87f+Wbz74/9ndE/82bV7/7/7Fjf/unF72b8akql/YwkA0MSfv3/2Hj/4v3nj0/85DF/4f2jLx2sEF4b1LOpxWWce0/d97/Or/w2du/j+2bcIXDAO+bDXSre5d/P/t+8//v37/+T+3IPXTi/Xmjj93GEpFpSQ9vv/k9f9b57c/PzLbofDbNkNNDAOerjW1m1jvu3jBnPYHW/ad+79oVuON5+tM/YqLE68cOXvr/+Uji2592mKqgxwL6F6AYfbPW43M7q80qy4pTvl0aFPPuVtr/YuA4jzI6ggmpD9vz+gAaT50cXhCQk+apGIMAVIxAMKysgUMKsiQAAAAAElFTkSuQmCC",
    "NYI": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACmklEQVR4Xq1TW0uUURSdFOofSDdfevRRiqg0I0xjHHWay+fcvEU5mjPGeMlMS8ciiDQtNWfGCDXySyXRdEwlwyE1fFBjKCIyxyDyQe1qpuPMWZ1zumgaPnVg8W32Xmtxzt77kwCQbIAAiqBfYPHaumRd4n8ZhGP27T2v687MZHMlGLyuxhmWo7WDGxlsxvyHKvRWkXHRhricRjwYmuCQWhqgV6bhub2EUE41564x2IRP03d7rVkE3u8ghKC6bQzsLPv86B6ZhCTyGors/WjJNwIfp5uYZsXA70/rLc1CsFDLRewsen38K/a/pIZAfFE7iuuHERhZhh6rGfD7jEwcyOAfc74JkZ7DNsHORS88s3+M9ptFLCwuY/bzAoI1Dn6TEGkhfKNdk8xgN8PTmlJe2Kqy4cv8EsxVjzHofsfjnVTk6HKj3jmO6Dgzdhy1cu4w01CxlkEsMKFIUEE0RMCujcKlBDkeJe9BpUaKArUaXa0dcFgyiEmlx3lBib2yXDgLT64YjF7Q4Vv6diAjaD0su/C6rw1mKi7XyhAWm037UI66fAs34E+Ysp9BmUZG2hLDyGmVDip5GqTxmZDFn4K95CKpuNFELje4sCW6HDE0HxqTj6Hqn0/gTWQNuaqJJR1JB4hMbkJ27QBq2p/h4YgHLQOvoFEYcUWvRKbKQG7pjxDdsRO0iZ2eVWP0GV2lGWg0HCY2XRSZ6m+Hp/k6em7XIc+YgwJBjQptDJxJ+0hxggJ9VhMbY/rfi0SXozMvmZOpCe4nhmMwJZQ8SQnFWUFNHDSnlBtJa+5xukjvRaoJWG3AwFa5xm0rIRbBgFRFKhTydD4d2n2SJSTCbSsm+Dp3k3P/8S/8RgRmplqWBhrmJsQKMLCY5Wjt0GruD1xI1ZKSDwiMAAAAAElFTkSuQmCC",
    "NYR": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACbElEQVR4XmP48v0XFwg/fvVZBoYfvPzE/fDlZyFkMRAGiYHkkMUYKDZg1aE7kiC87sjd95lTDv0H4dblZ2/WLz71EcaHYZAYSA7GB+lhmL/7BhhHdOyusixc918mdvF/6+L1/6WiF/3XyVj5nytgzn+NtBX/9bNXg/kGQForfeV/1eRl/yM7dlfDDQBKOk3bfOX/nO3X/lXMPf4vc9LBf2duvvzH4jvzf8uyM/+S+/b/X7bv1v+cqYf/r9x/+79r1eb/OpkrnVEMqFlw8n9oy87/ke27/3nWbPmfNfngP0avGf/NC9b+i2jb9T+pd98/8/y1YDUgAzEMSOjd99+hfBMYx3Xv/Rffs/dfZc6Mf73p/Ri4oW39PwwDwoG2MABtDGjcDnLuP12gn8Pyl/5bre71/7GUPgpemtaO6QKg3//71G4FOze+e+//6Zsu/7Mv3fjfo3zDvxaHnP/3pQ3xG7Dh6L3/l+69/Z8AdL5Lxab/VfNO/Ftz8A44AEFiCQlT/h1UtMdvAAh8/vbrf9OS0/9967b9C2ne+b99+dl/0R27wYEYULLm32z9MPwGwMD6I/f+hzTv+AeKjer5J/771G37X7fg5D/7kg3/Czq2YQYiugEgcO/5x//pEw78967Z+i9v2uH/6RMP/O9bcwEYzVtRXaCRusIemDTR9YPB7z9//0/ecAnsGmAa+e8IjGav2q3/NdNWOMANYPaZydO+4uyldUBnrz+KwLvOPPq/++wjMLsBGC41C0/+Twa6qG7hqcssQD1wA4DxD8KsfMFz1QTD5muCsFjkAr2U/v1TUyccmApiw8RBakBqQXoA4nuHuS1d8HAAAAAASUVORK5CYII=",
    "OTT": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACGklEQVR4XmP4//8/AyUYQ4BUjCFAKsYQQMe/f/+WOHNwZ+2+tuY9axurrwHFRIk24MmDO36b/ALf3ebV/v+SXfv/7sLim0BxQaIMePfmlfkOC4efII0w3Bdh/r8jz+PfkmlNh9++eWkBM0AahB89fBgKpNlhBuzq69z+jF0LrPECm9p/bya+/0oSfP81FQT/F0cY/K9Nd//26sUTJ7iNC6a27AsPcH03sat+27rlc2autXL4AdL8Aoj1mTj/V8eZ/D82I/j/hnav/5s7vf/bG0j9n96WewduwKePH3TC/RzeMjIyAN3F8H+ZpCrY9qNsqv/V5QTAmnf1+/3fBNS8YmLefzZW5v+1iWao/v78+ZN9SUbYP1d7k/8L1HTABlxiU/+vLMn3/+j04P/bZub9X9cb9f/Fixf/TU1N/7ekmmMG3ubV8xdqyAv+j1SUAjsfZEgcs9D/3BC9/0dW1P4/vmnS/7tXTvx3c3X5X4fuAijmWr5g2joPO4P/W5X1wAY8AgamITv3/3hPjf+JUf7/507v/R/sbvK/vzbpKbpmMP7z549wa0XqA3M1yf+7xDX+3+fQ+u+kLflfEegVVVmB/0GO6v8rk+z+PH5wKxhDMwz//PlT8sCuDW1LZ/dtWKJv8H9Smc//yljj/5Xxlv/n9pZcffH0oTtIHYZGdPz+3TubPZuWLvj375/cu3fvrIEGawHFGWHyGBpIxQBHHaK6Zh50HAAAAABJRU5ErkJggg==",
    "PHI": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAABqElEQVR4XqXSv0sCYRgH8MNJkSiKQ/BssNEfdfgDAxVRI4LDGkTxvxCcxCE0yKFBBKEhNRyEEIeGaHMKGhoFESwXKWgUO1K06Ol9XrzLPAil4XPcPc+93/flfV8GAJj/UBSWpSgsCx/rU9sL2pwPiCG/3w8mk+lPZrMZvF4v5HK5h9Fo5JUC6ArS6fQrQz4X5XK5JoPBQMCAPVStVtvRaBQcDofMYrHIA3DmYrEIqVQK1Go1rSUSiR4G7CKPx6OYRWK1WuG99wjDkxhMbi4gn8/Tuk6noxvBolarded2u0Gv11NarVYOqNVqML46gzc/A+LhBjSbzZ8JyOAIcjqdwHGcTAoIBAIQDAZh2OvA8DgMk+tzKBQKtMeyLA1YQ9ls9mV+6RqNBnBf8B1PqVKpANlsWsdaPB5/xoB9VC6XO5FIBGw2mxyQTCafSqXSvUql+hWM7Hb7R7/fP8IAJ/L5fF+zPxgMBiDHFCa91UajcRkKhcZGoxF4nodMJtMWRfEApveA6na7p4IgfEqXpl6v30q9qRWCJ7Zm67M/II7YmcILNt9XUBSW9Q1rYWB+4DOf4gAAAABJRU5ErkJggg==",
    "PIT": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACQklEQVR4Xq1RT2jScRT/lXmolkgLDCoWgRBBMANJpG6CKXTwEAhRZjILoQ4LGwTFNMO2DmOmiG1Wa6kYa6g/R4hYiGKkDsmDo2J6SH4uty5Boene66ukh59udOjBh+/7+3nf9x6FiNQW4Pfx9aDH8T8IeIFAwKdQKJrZbNZK7KPpdNoSCoVm6vX6aWJztyUgRRMSiQQoEhIIBCiVSpstvQW5XN70er2lSqVyEwAOdwiGWogGH1ejnpEfNE1vDg4OtgvEYjEqlUrkcrl4Skih5vJFMJvNMHpNDkHf5HdSd6Tb+fNKzkJPCcFvFcJ72w6UyWRIumBLcrkcnjwxhPQDDhqNRpi4NQxfPn00sUfgJV7pv2KEwvB9CtVqdbu4I5lMBg0jF2DlxX4MunW/iOs4m4BaW2OuFp7zcWOBzH9gD+bz+XYxWR7G43EYG7uNnrs8NJnGwWKx/CakMfYSOYnwwwyQX9y71B4DUqkUJpNJKJfLyDAMnpPLUKVSoVar3XhDhE1A1Wq1M2n3MVhf3IvX9VfAYDDA1LgKZp/Y0Ol0okgk2nS5XDGSe7BnhA4+xH2LP2kK3dM34JH1DqzOc1FEruB5+SyCf2fvoKs0Go3hWCwWdjgcS3a7fXnh6Si8nTsPRc8+fG0ewIHdVGsP0+xmXaVUKs3bbLaqRqNZJ9+uxt9FqhX/TqwtUegynYXZGde3QqEQ3ZKgD/gJv45pnZWct0xsXp+cbQmoClPWhyYPITmvjh37JwKCXcXi6hx5OX1ibfwBkIzHnxJ6AKEAAAAASUVORK5CYII=",
    "SEA": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACVklEQVR4Xq2TXUiTURjHt6ZjaXO6Zo105TabW2696tTRmitSplvS57JS1lgYlVb2YSwQ0in0JUVJzaDFcKu0L0wjiRpqic05MKsLL6O66SLoopCu+ve80SJk86qLH7znff7nxznPw+EA4MS43z/E8d96MJc8gpn7n82ye/5u/i+CnFVlHM4iOQuXsCdJdZPSahfEWvNnWqv/1H7DZhMJBFxRbp/ScQTMlV6U+h5hz/MRZOrLv1DtMJE2v0Co8BWcOgem/SqsN3uRll2I9cFBHJh+C8vFa5Bbd34XZDEhyjbFEzAZZvtPY2sn8tu7sckXwKEUFRSqMug6e1Ax8ALr/P3IKK6cpawpnsCZ7TiO8vNdyHacQO3YJIz2vahIzQWdbCZ5GRPmChX36Aolia6wQWKpw47QOKRGGxSNbdg2HEH1jR5IDVXfaGMLkTJfD3jc9JVhbcd11I6GUVB/FKISG3QdXthHIrBc8mKhrGCGnUgiATuFJQvEeeMyZzMqB0ax6+kwtI4GpBs2ovhyEDWPn7GST5RdnEjAkkwcFCgNH+WNHtiGxrD9bj9EaiN0rV1Y4/aAsg2JBBoimJqjf5OcqYnQ96yw0IK1gSfYGuwDX1YE0wUvKzgTT1Ao0pi+WgMP4Zh4jf1T0zCfPgtumhIr9rXA+SoKEkLtOsYK6uIJ3DyJJiLUV/2QudzQ+wZR8zKK0pNtKOq6g83+2+CJVUiSqKOU5ccTxHogIur5y/Uf1J5ubAlNYDc1k94Ee4IpImu+KfzLUnpQ7/JdTRBkrX5P62ZCwNZigl/LJ9yVkoWdYwAAAABJRU5ErkJggg==",
    "SJS": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACBElEQVR4XmP4//8/AyUYQ4BUjCGAhFmxiGFgDAEYvnv3bsyOHTtygWxGdDmiDABidicnpwfTpk2bgs8QZA7j79+/VYA0M0xsxYoV1YyMjP9XrlxZg6ZRAKhWCt0Ahjlz5kwwMDB4HxMTc7ShoWFhx+x5yxmASvj5+X8vWr5kxpwVi9fPWbHoelph+qd3795pYBjw588ffktLy4cMzMz/GVhYgZjlP8gAEPb28/v/89ev/1fu3/3f0999CAgK3j2/b4tiAAifPXs2hBmkkZMLghVU/zN4h/9n0DH+79TU88/dz+8fC1D+5MmTcWsnFZwGaeIH4aNHj6auW7euaPHixbUGJqbvGdg54LYzhKf+ZyjvguDQ5P+OLi53713YW3Th8OYyuM0vXrww6ujomAsMg3dwjSAMDEQGWaV/DG5B/xmKWsCGuHZPu7dn7YydQH2sGF4AYs4bN254trW1LbdxtP/v7+//n4OX778wP8d/MQfbfyADGEva/h87e6YepB5dMxw/efIkfGl36r8t0wv+Vae6/ptUHf+1qrLin7yzx3+GxML/bVt2z8JpwKNHj0IPHjz468D+/YsbZ0z+3TGp5+CPH9/Vnj55FAyUC9+3b1/ixes3fLEa8O3rV7lNU/I+nt6/cQuQz7hixeJJr1690kNXB8MYAkDMAcSyQMwJ5cNTJjYMADD6oQFGbp1CAAAAAElFTkSuQmCC",
    "STL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACD0lEQVR4XmP4//8/AyUYQ4BUjCFAKmbYeOWVDAhXLZhxMnnWslmmvYcD2xZPOFcwdx5eXDRvzrmahdOPMMw/8QiMDepm98R31/2XrVze59Xa/d+2afJ/x+YJGBgkB1Ln3tr7krtkkzXD/KUrwJghaSFPQHv7HbumSf9Zirb9B0r+16xZgITn/9erm/Pfubn/f0ZfxWv5qmWZDDZJDAzz588HYwYlCwaB0vXeri19/xkKd/5nBRqiWLX0v0LlMjBWqV78P7Sz5X/l5LxfjIU7fBhsUxhYWFiQDAABnxoG++ZJK4XK1oENkQNqBDkbZGjPjMT/kV1NbxgKd+i41S1mOH/hAsMFIEY1gFeUgSFrnUxge/snkGaQC/zbO/5PmBn/X6lqSRdD3lY5BqMghszMTEQsoBgAAvq+DErVSwrSeyv/Z/eXPdavm7MO6BoVhoS5bAz8EmAlDx8+xGEAIyMDg44HA0PBdhbfts7TIR2t74H+lWUwDmZgYGaF24HdAEYmBgaXfEaZyhXxLi19u73bul5GdzUAw2DiCsuGdQznz5+H458/f2IxwCKGARhVNdaNU8EBCMPAAPzLUrSL4/uvvxipENUAv3oGoM1r+Us3wDWr1Sz8b9c0eZtdzz4MjXADDh48CMZRWcUMNhOOyeXPnT+3cN7cM8Xz5uwOn7620Kn/AOf0OQswNMINQBcgFQMAYfY67kGi8WsAAAAASUVORK5CYII=",
    "TBL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAABvElEQVR4nH2TMUiWURSGn/P9v6ZgUOAmUoIkgoMtQuiUgUOuLQ1BNFRbOTQ2NDVEUA2NjYEhblFDW0s2GBWRi5SVOIQQUZS///c0/OeTj5/0wOXCfe977n3fc06wT6gB1Fc7IqzhvRGxE/8hFhFR7pP0MDALTABPImKt2U2MiFIdAE4Ax4Ee4BgwDZwBPgALwLoazeq7SewH5oAhYBvYAB4AJ/OdR8BzYCMiWmpRaUUdV6+pM2pfnt1W2+ofdVGdVy+p6+pkXduouqAeqZ3dsRM7uX9RryZ2U/2o9qMeUm+ogwk21fPqO/VXktfUqUquOpKJ5wvgFPAjIr6rPUAJPAVeAgWwCJyOiBW1N0vayH2oSIN+q42IaCVwF7iSjj8DWmoDiCzxWaAJrBZACxiPiLY6AiwBF9OKXeAb8BMoIuKvOgrcAl4Ar1GH05CprMT71P1QPdrVSNPqpvo1H9sDLidwX32jnqthA+qs+jgTr6pjVfOR2lDvpdsX1OW8+FbdTuJn9Xoa2SGnEWWWaItOj08AY6m9DXwCVoBXEbFbkffmRe1TJ6uOPCjURve9yDmwapIsY9HFLQHr41zFP7obizMd6h1XAAAAAElFTkSuQmCC",
    "TOR": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACaUlEQVR4nIVTO2wTURCcfffBwY4TJeRHZBQFED8BQoEKGipoKGgQwZT0kaBBIDoKCgqgo6BMEBWfKrRIoUhJARGiQElsx9hOnLN9Ptt3OxScg4USMdLTW61mZ2ffB9gFJC0ACMPwVhiG2d7cf0HSxOsMyRLJchwbkmavIuklkHRILvnNNsOQJPmZpNN1EnNlLzE3DMO7JFkqb0e5fCXiH9wl6f7L73ZMk5yu1TgqIm0ROQ9A/WagxogCUFW9ICLtWq02SnKaZHpHQBUPVHU5lcISydskP5AwnteE5/kgYYwx70lmU6nUkqouq+Jhr+3Fht/mr9J27JYvSXobxS3N5StK0otzLJU9Bq2QJD8CgMQCswAWvq2sdjKZUafut7HyfS0KWh0LEKRTiSgzOWKNDKewlit1jh6edABkRWRBAKBQKCTHx8efNYPozpu3n8LKVt3U6oEZGkwyiojNal3OnZ7SjWJVszcu2wP97isAcyLSsAFgYmKiQXLesZE9dSyT+PGziONHDqKvz5Xqto+pQyP48nUVLFYt15EmgHkRafSOYItISPIegMdPnr+zHduyHMeWwYH9GBxIstFs6ez1ix0Aj0TkabfGjs9RSSYAjEWRdq5dmXFX10uwbYtRRClvenAcWwB0VDFGsg9Aa+caAYiIBADylmWS64Ut9YOOerVAV9fL0czZaVWFAkgag7yINLvuuyMIgEkArwFcavgtBEEEJSEiAIl0/z64rg0ASwBuAsiJyN/3THIYwAiAq2EYzUXKsgg9MaYTNNtDfQn3gG1bLwAsAiiJSGXXvxCLnYz3GZL34/jEbtzfrTOmVmw3IfsAAAAASUVORK5CYII=",
    "UTA": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACiUlEQVR4XmP4//8/AyUYQ4BUjCFAKma4evUqGPf396PgSZMnM+y5+IjlyN2PrrvO3mWaOHEiivyKFSsgBsyfPx+MYYCNg4vBLa2BJ2fecSef/O5jQXFp/wPLJu/JmXvczsQngR2mztLSEtMAZRNHhrSpe9wd4soemDh6/Y+pnf7/0M23/zfu3P/fOyLpf3DFtP3WYTl8KAasWLsBjH0KeoViO1bPMfaO/dey6tT/M+cv/mfn4vrPIyTyv6Cu4//jF2/+z54773943fwtWbMOiTtFF7AYGxszMJx99EUUhENr5tzgE5X8D8Le8fn/g8PC/xs5+/8/cubS/9Kysv/l1XX/3759+z8+LfN/+dpbWQm9Gze7pTVKMACdB8ZRzUvlYtpXzpHTNf/Nws7+n4uX739VY9v/V6/f/L99585/t8CI/x7RWf/rGpv/Z0zfXxfVtGhCbO2MwyhhAHQFH9AbuwUkZP+DDBGQkPkfXtz5v7S5939aRsZ/EVml/+sOXfzvElf0qGzNzaDwuOT/KAYws7IxmPomMmbNOhxiH1t6l42LG2yQqpnz//033/+fMXPm/+Km3v/e0en/k/o2r6isrv7PcPnyZTDu6uoCYw0NDQZNa2+GwiXn0+2iiy4pGtr8E1PU+K/rGPh/0d4r/49fuP5/5pw5/7dt3/E/q7LlB0bK8vLyArtGUFKBARhQDFWbHroDcWZg+dRb8lqG/619o/8HZDf8Cy1ou5zYt9kPpwEGbhEMRcsuNamYOv0XkpT9r2lo+j8qo/h/SPmUfRGNi0StQrIYOHkFMPPCu3fvGJ4/f87w8PFThoM3XjMevfvJYM+Fhym7zt7LAiZrmwtPvjCC5GEYwwBSMQD5/zk+VmV4oQAAAABJRU5ErkJggg==",
    "VAN": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACfklEQVR4XmP4+esXAwh/+PgRF+YBYhEs4mAM1kyRAZeuXAXj9u5+rDg0oeSqukXw3+Kqtgp0ORAmaICVZ+IzbnmD//a+yfeAfEZ0eWwGCLR09qlD2UIalsF/bLwj/otpuf5v6+p3JsYARhvvorupuY2zHP3S7rFJG/1XNnX5zyKp819G3+tPUFzJnobWnjCgOhZsBnAWVrRNdwks/WvkEPNPydjzH4OYxn9kbOUd+d85KPNfSHzJCaB6CWQD2HKKW7aauOT/07ON+6dp4fFPw9znH8j/sgb2cAN4FI3+uwbH/1M0cvsHdOU+uAFlNR2Nhk55/8W1ov5pWQb9E1az/Z9aUPu/d9rif6KalmDNrNIm/xNzWv4tX33w3+QZ6/+5Bhf8Y7h0+aoMCAdEV32TN0r7r2bm/s/MNfmfY0DWf2mDIKBGzf/sMmb/7XxSHlQ1dOW0dfU5F1V2Lalunv87p6TzAMPFy1f9QFjPPve/qkXGfzWLzH/yxun/rb3yv7iHZJ/0jco/ANSYDQof5NBv6+63BdIiIOcLgnBwXPUnFtnY/0qmGf8l9FL/uwaV/q5r7o5H1oSEVVs7+zxQYqGkqr1dxy7nP4NUzH+Qa6QN0v5beRb+S8lpPJdR0DwNiPvS85sWp+Q2XgQa/jckrvo10AA+5FjgBCo6pGGV/Z9ZJvY/MDb+S+mn/udSSvivAHSVikUmkJ/2n0sx/j8j0BJdoGWV9Z2F6OmAP7e0dQUwIYHDgU81EewScZ2U/4LqSf95gIZJ6Kb+17bJ+ReeWPOmprE7Ft0AMAYmZRegaxYnZDY89I2s+OsWXPbPK6z8X1Ry7bvUvKY9oNgAqhMEqQUAO3f54RriCJgAAAAASUVORK5CYII=",
    "VGK": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAB+0lEQVR4XmP4//8/A17875/w379/hTHEoRhDAAOTYsDPr+8cXt080AvD7x6e6713eN7Ftp6uS8jiIAxSi2HAhyeXSpSk+P+xsjD993ax/Hdkfs7/YzPC/+vau/9PjPH8b2sgC5ZTlOT//+HxpRKsBsiK8f5XVVb4f2RuGljzgalh/zVt3cE4Mtzzv4IE338ZMR78BlRlBoA1g/D2CaFwA0A41F2fsAGzG+P+758S9n9zb+j/tV0h/0AabTw8/zcVBvzvznUgwoCm+H9Rrhr/pxQ7gw3JSvb7PxXITgiw/j+90v8fQQPay2P/JXhqAWUZ/q/rS/jfW+gOZmcCA7I62Z6wARNr4/5NLnH/B9LUWhj2vybeDGzAzNa0f1FAVxA0YF5Lwr91XaH/1eUE/3s6W/93MJT5r6ej+b+hJOp/JDEGzGqI+bdrYtj/rED9/2ysLP9BcV+c4vffw9/rf1wQHgO+vX8S7mun8V9ZWuD/mlaf/6ubff4zMTL+Z2Ji+j+nI+NfdJgLWM7HVv3/t3dPIjAMAOF3j68Uh7jo/eXnZvtfl2j+31BV9L+Fqf7/igSbf/zc7P+DnXX/AdWAbcdqANgl7x5H9FREvxXm5/jPzsr8n52N5T+I3VMe9fYrUA5ZLYZmGP7394/M7dNb5uZE2v/KBmIgex5IDF0dAMmVeKbS4cPiAAAAAElFTkSuQmCC",
    "WPG": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACUklEQVR4XqVTXUhTYRhehqxuohs1FaqL6sool+BNEClNWkELLSEjM1s/YJJSolPol0RsghDz9HNhiv1so1YZZIEGtVVkOKdzZ7Ip3UxqalRgG5M9fe+3naPndNmBB96953mf8/480/z4+UtDEEPTaqQzFDJUpEAx5RQ8XvxfAlLQ7XgqQXvngb3pRP31sE5fjYISEwr0JlBcxXLsnZk4El8tkHG5Q3BlbTVCs243R0vrPTRcFeTfmXlGXLIILsbNVAtoqXj1xhKk5RThZH07RsYm8T0SQTg8g2GPiMraVqzILgJxUiJaWYDapi9Tse3ZEOj5MzcPnxjAu/duLMzO81yPbYCLUCc0jrSsdJqZWjxz0cKJ9ATt/XhY24QWw2GM9z6R85XnbvBxququhUmAtltIS6LkuH8KQecrBCy38ammGZ01jTi+04DnpkZ426yYdLzE5xE/5+r2sBoxdabc/FKs3bwfiUQCo4+csGbr0HfgGG5Z76LMWI66vF2wZGyD+74N8fgiVq3XI3d7qUpgS1Lgq2cMXT19YEviOHjoiIzAsAfxRSawYUlAMYJPnEYsFsNUMATnvgoIXckOruzYC7/Pj2g0ii+jAcUIiiWebeiQl/Xazkbp7kVZ+VEI7Z1yvvp8m7TEmeVnNGex06zMKYbjxVtO9Pom4H0zhA/9A3C5P/LcY+cg0pbO2KwwEpkjaaRinGbn9E6EsBCZw+9vszw+deEm90nKSG6FkSQrkwipS9Zds8nAobIyFf9j5eV/JjOZhJZEmybks5hmpraJI/H/ArZid7rAvcQrAAAAAElFTkSuQmCC",
    "WSH": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADRklEQVR4nI2SXWxTdRjGn//5n35sdP0gcxuYGUaRwbqsMMoU52zC0jEYBZJ6ZrjQLE6dyQYMdMAuTMlwGJwIi9EMs14YkyW2TMUpUbM6TAw3+47pwJkFmLIP2FYa2q3t6TmvNzTghZHn9nl+T968efDB5/6dAOD1egU8odLZj7/8rgpu6fhINZEOgPAkJQ8zQjWRrsZzfBhtdg+9u7fpIjjwfyVpGBw4trux68y2Vwhf7G749Zt1u6ik7vR5IhIBQJIk/hAQvd4B8fGziYiX1J0+//UzLurxHB7G6y2do/4it1K6qZZs+1qudXf7C//rJ93d/kLbvpZrpZtqKVDkVupbOkfZey++NricVB0/haPJkNagteWaFmpcW6vOtr4x+s77vsMi1xjXr145eysibO77cSwYmo9k25LR5C6LQbtKz4dFrWlVcM/YhINp9XxJ1Mih+Ui25pfxrre9He69O7d3Wq1W9PT+wHv7+p1T4Xj2GjUhV6dWuOdOGEG7LSh0efb4xo3GWEd4jp+ILYkFSpwmF+7b1ajwasnmAnnx3nzk+o2bhjvRePm61LJ6IrYkdoTn+LjJGPvsQI2P+YkMlxwHJ2tnZtb8nGEgxhi7khJw4M39f621mPIfRFfi0/fCg799e7WiihIEAlwrUXZp7dNzB4d6NooSELuvE0I6CHnTokbp1xvE0vASJv/4O//K7UGkFFVfkJ9XkScn4DNZmCseTekh8EodQvuBqMAYo2DFjvansjJY2+IMNsoJGjVZMDxynWQ5Raqi0PjYDRrJMqNQTlDb4ixysjJYf/nz7YwxEiRJ4l99eOjqJ+VlrRrzarE+sqBaoKoRWYXRkDFrzsqcjakMZqhqfWRBFc0W8cKOslb/R0cGJEniDAAkSDwgBJTG+lNHpob+vDC0nJAT2kxN8YbcXkZEv0/dfVmXXJYdmTqN1fFs86e+U52SKvEAAsqjmcIpAkDVW2eajfY62vBSw7T/+4G8nsuXc60VDbdN9jpyNbQffTz7bxExJ5yiljMUu5omytxHz6UtR03zuWJX04SWMzjhFAFiae/RXBmjHKmRkgqxyheKTm4vWd8HIgYitm2Lta/yuaKTSYVYjtRIAKM09g9/OW/Thj4INQAAAABJRU5ErkJggg==",
}

def fetch_logo(abbrev):
    data = TEAM_LOGOS.get(abbrev)
    if data == None:
        return None
    return base64.decode(data)

def page_screen(players, key, logos):
    # Stack of three layers: team-color bands, logos (8x8 in 6px slots),
    # and text (name left, value right). 2px spacer + 5 rows x 6px = 32px.
    bands = [render.Box(width = 64, height = 2)]
    logo_col = [render.Box(width = 64, height = 2)]
    text_col = [render.Box(width = 64, height = 2)]
    for p in players:
        abbrev = p["teamAbbrev"]
        color = TEAM_COLORS.get(abbrev, "#222222")
        valstr = format_value(key, p["value"])
        name = fit_name(p["firstName"]["default"], p["lastName"]["default"], valstr)
        bands.append(render.Box(width = 64, height = 6, color = color))
        logo = logos.get(abbrev)
        if logo != None:
            logo_col.append(render.Box(width = 11, height = 6, child = render.Image(src = logo, width = 8, height = 8)))
        else:
            logo_col.append(render.Box(width = 11, height = 6))
        text_col.append(render.Box(
            width = 64,
            height = 6,
            child = render.Row(
                expanded = True,
                main_align = "space_between",
                children = [
                    render.Padding(pad = (12, 0, 0, 0), child = render.Text(name, font = "CG-pixel-3x5-mono", color = "#FFFFFF")),
                    render.Padding(pad = (0, 0, 1, 0), child = render.Text(valstr, font = "CG-pixel-3x5-mono", color = "#FFFFFF")),
                ],
            ),
        ))

    # Pad short pages with black rows so the layout never jumps.
    for _ in range(5 - len(players)):
        bands.append(render.Box(width = 64, height = 6, color = "#000000"))
        logo_col.append(render.Box(width = 11, height = 6))
        text_col.append(render.Box(width = 64, height = 6))
    return render.Stack(children = [
        render.Column(children = bands),
        render.Column(children = logo_col),
        render.Column(children = text_col),
    ])

# The NHL shield (from the league logo the user supplied 2027-01-01),
# drawn 14x16 in the title corner in place of the old gold "NHL" text.
NHL_SHIELD = "iVBORw0KGgoAAAANSUhEUgAAAA4AAAAQCAIAAACp9tltAAABCGlDQ1BJQ0MgUHJvZmlsZQAAeJxjYGA8wQAELAYMDLl5JUVB7k4KEZFRCuwPGBiBEAwSk4sLGHADoKpv1yBqL+viUYcLcKakFicD6Q9ArFIEtBxopAiQLZIOYWuA2EkQtg2IXV5SUAJkB4DYRSFBzkB2CpCtkY7ETkJiJxcUgdT3ANk2uTmlyQh3M/Ck5oUGA2kOIJZhKGYIYnBncAL5H6IkfxEDg8VXBgbmCQixpJkMDNtbGRgkbiHEVBYwMPC3MDBsO48QQ4RJQWJRIliIBYiZ0tIYGD4tZ2DgjWRgEL7AwMAVDQsIHG5TALvNnSEfCNMZchhSgSKeDHkMyQx6QJYRgwGDIYMZAKbWPz9HbOBQAAACU0lEQVR4nGNgYGBgYGAor2nQNrGAsE0d3fMLiyDs+Pj4rIISCJsFQtmYG125epudk5+BjdnOwsLOVFdcXOzxo8d83FxXnn6EqGGMiU+wMjXm5ObW19V78ea1iLDoyeOHX7/+wCsgYGVlaWVh3tjctnbnIV7m3yzfmTi//fj1988/IxMTBiQQGhKSmZnFyMhYWVGZHunPxMrGwMDAMGvhSm93D2R1ixYv2n/gkK2dPQMDg7aO1onTZ/l5eJgYGBjuPXxka2sPV3fx0tWXL1/nZGXV1jcxMDAYGJg8ePTo45cvLAwMDPz8/C/vXWNgYPD29pg3f0lOVub6jRsmTZ1uYKDf1NzCy8vP8OcfMyMDE4+IpDAvR//ECWkZGV3dE9XUVQKCgn7/+nX5zLniwnwTIyMnZ4dvX7+Ymlsx6RsYKcvJXLx4ycXRWVtLvaiwlJeb29LC8vb9O2lpafMWztfX1eUX4BeUVGQIDI/5/eMHAwNDcFDI////Fy1epqauGhYe+fLFS3kFBYjre7q7SyubWIQFhaZOncbAwCAhJXP+0pVjRw/FRMUGhYaJS4jDPSojJXX32UUmFqZ/JhbmLEzMGzasDgsJDg0O//+fQUdLA67O1tZSTlHpwoVLDGysLFu3bps7b2FRUcm7D18YUEFGWuqFs2eKa9sYGBgYGRgYDA2Nq6qrJKWk3r15d+bs6Y/vPwgK8Fhb2wqLS965/3jHgaObVy55/eIRI9yAsLBwPQMDLW3N3z9+nb5w9c3Xnw/v3X346O69S+cYcIHc7Hwze09McQAc1tfYn5XN+AAAAABJRU5ErkJggg=="

def title_screen(cat, page_note):
    title = cat[2]

    # Fixed stacking, NOT space_between: the shield row (17px) is taller
    # than a third of the screen, and space_between's equal shares let it
    # shove the page-note row off the bottom edge. Natural heights here
    # sum to 31 (16 + 10 + 5), so nothing can overflow and the
    # page note keeps a black row beneath it.
    return render.Column(
        children = [
            render.Row(
                expanded = True,
                main_align = "space_between",
                children = [
                    render.Padding(pad = (1, 0, 0, 0), child = render.Image(src = base64.decode(NHL_SHIELD), width = 14, height = 16)),
                    render.Padding(pad = (0, 1, 1, 0), child = render.Text("LEADERS", font = "CG-pixel-3x5-mono", color = "#FFFFFF")),
                ],
            ),
            render.Row(
                expanded = True,
                main_align = "center",
                children = [render.Text(title, font = "6x10", color = "#FFFFFF")],
            ),
            render.Row(
                expanded = True,
                main_align = "center",
                children = [render.Text(page_note, font = "CG-pixel-3x5-mono", color = "#AAAAAA")],
            ),
        ],
    )

def main(config):
    choice = config.str("category", "goals")
    cat = CATEGORIES[0]
    for c in CATEGORIES:
        if c[0] == choice:
            cat = c
            break
    leaders = fetch_leaders(cat)
    logos = {}
    for p in leaders:
        abbrev = p["teamAbbrev"]
        if abbrev not in logos:
            logos[abbrev] = fetch_logo(abbrev)
    title = title_screen(cat, "TOP 10")
    page1 = page_screen(leaders[:5], cat[0], logos)
    page2 = page_screen(leaders[5:10], cat[0], logos)

    # One board per install, so each page gets a long, readable hold:
    # title ~1s, then ~6.75s per page, inside the 15s animation cap.
    frames = []
    for _ in range(20):
        frames.append(title)
    for _ in range(135):
        frames.append(page1)
    for _ in range(135):
        frames.append(page2)
    return render.Root(
        max_age = 3600,
        child = render.Animation(children = frames),
    )

def get_schema():
    options = []
    for c in CATEGORIES:
        options.append(schema.Option(display = c[1], value = c[0]))
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "category",
                name = "Category",
                desc = "Which leader board to display. Shows that stat's full top 10, five players at a time. Add the app again to show another stat.",
                icon = "trophy",
                default = "goals",
                options = options,
            ),
        ],
    )
