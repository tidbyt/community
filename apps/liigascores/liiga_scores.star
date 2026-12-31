"""
Applet: Liiga Scores
Summary: Liiga final scores and game previews
Description: Finnish Liiga scores in the style of the NHL/ECHL/SHL
    scores boards: the league mark in gold in the header, one
    team-color band per team with its crest and abbreviation, the
    winner in yellow. The most recent finals stay up until 3.5 hours
    before the next game day's first game (15:00 in Finland / 8:00am
    Eastern for the usual 18:30 start), when previews with start
    times and team records take over, flipping to finals as games end. Data from
    liiga.fi's public API (schedule and standings); crests are the
    league's own, embedded at 16x16.
Author: gomipanda666
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

API = "https://liiga.fi/api/v2"
WINNER_YELLOW = "#FFD700"
GOLD = "#D4A428"

LEAGUE_LOGO = "iVBORw0KGgoAAAANSUhEUgAAABcAAAAJCAYAAADZ9rdLAAABbklEQVR4nIXSz4vNcRTG8df3e28M8mtWaiQ/imKhKatrM5sp00xIpGZHslDKH6CwlprS1BRLYyOahpqaNIuxkGSD1ZRSqCuNQY0fY+5ci+8zuWXhbD6n06fnvM95TtGcbECJFRzBEGpo4R5mcR4LeI6jeIQ3/hN1FBHegh70Yy+m8RRdOIMpLOEcJrARvYFYxjNsxz4sor0qDjvyaRzX8Bi/MYyvuI0RPMAazOEbtqXpHVzASxzC29V1SHEOx/AzpG1cxv6InEQTV7A+lPN4j0sYxeFAjpUd5JuwM0LjeI1B7An1WfzCJ5wIzFXsSm0ZL3Armq+KGHocB3EAp/AFP7AW3fieabrxAVtDvoTPuI4bgWxmyvv1JLAuI95UmbiAuyqD5/29lKk02Y3TaTQS+o8qYwcwUzQnG724iEZIatn1CjaHuEzDRWxQXUhLdQTDqpP9J+rowzvMRLCd/RV5ax31MgCSP8ST5GUHVA2tP4unagy2CdbhAAAAAElFTkSuQmCC"
LOGO_W = 23
LOGO_H = 8
LOGO_TOP = 0

TEAM_LOGOS = {
    "hifk": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADTElEQVR4nG2SX0ybZRTGn/f9vn4fa9f2Kx3tWnDAgNUhWxxORsecZCzqjBFndP6ZZNwsgwtjorvQRL0xRq8kJkYlS5YZcTHRzM2Z6TAqCxDEydzADCuGfxuj0G8tdGtpy/u9x4thlcTn6uQ8Ob+cPOcAAJjN0NmaoAerpCsbtz99tHLHgVcBXVntFRpM8+gAwADAV9X01P27H/vixnSkK5WI9jLV5vYFq1ozVFANAA41++fE2OhxWNlE5eZNO3c17Dr08YedL8xFuj9jALBt75GTKel9LrGwBK/XCcsimIkkkou3BFcUMFLUN195FC+2PASXQwcAPPDEy6f7znTsVwFAc3h2zs9lUBJw5AoNm7Qk8UCRV3U7i9WfL82gvMSQhx6vFXZdkZZlcca4VlFRHu4DoAKAqun+pUwKwfVuLehzQBJhMZnF75E5bNroRefbz3JFUTVhSRToGixLwLfO8OMfACMSCuf4bWQGQwBup3MQOYHnm7fhraNPImbexNDIVeiahuKADzabDVfHros8QCwvjeeE3BqbTEg4dX7flmK0tzSgKRyCqiioCYWwmLwFu30NDJdTtr3exaeuzY/nAQtmtPvh3XU1fq9T7glX8sbwPTBcLpz7sReVZRtguA001G2HGZ9H22sn5eCVWZS4kufzV7W5qmv7hv4gIUTWjJvUO/grERGNTUxS94U+IiKaiUap+fB7BO/BbMOBd6movL4eADgALCcjl0983j3FOVfX2l0ynU7DjC+gsqwUNaEyfHfhIva2dODMN8PSW+pXFXl7NjY9fDH/SADgDNbt6+85dW5zuT9jxs0CSwpEY2l81NWDT7/6BUIykEWZcF2oYHrkfPP10R++zgM4Z5ASbN/BNwY+eKdtx8BQJHf2+xFtcHgSsXgKliAsCyFK7/KrAY91uf90Ry1jgohoZQPGACIw3edueual+UtXrvH4XzfR2t6o6rqCzuP9Yn2JB1uri/lPX76/bjl1I5GfySe50rAXVm1o3N8+NRqJYi6WzBEs7jVcak11AL1nj1WkzMg4YxxEEqsyuMO4Y+iuUn/9I6098STdTUQo8ihjA99+8mBmcWL2v8P/K8b4SrVW27Ln8LF7m46cAHPqq71/9TfyUGbcOFKaZwAAAABJRU5ErkJggg==",
    "hpk": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADaUlEQVR4nF2TTUwcZQCG3/nm25lZdmD/LMvPQluQUIXyI6AVGlsOaqLVmGo1VLQbTEw0xmAPejDxoCfjoY2JUaMli1I3mqrRaEyaNKQNBWsr8mPYYsXCgqW77LDD7OwyMzv7jYdWJTznN8/peTlsgwO8oiD0BSvCEdkXaAUAXc1MKzeXo6ZlxRxgY9v+FjzPg/Kk7662ruiBnm6hIQD4eBOAA8WWsJDhMDZ20ZqbuhyxiizGWPF/ASEEJZJ04rGnnxs80rGD7Vk/ZwfNBPVRi7goD4vxLOGU278HH6VfT66R77/6/GTOMF5jjN0SiAJ99vDRgZGX2zm9fvmMLIoSinIVLuWrsJrWIAguPFidh5CaxVzNM/onk4585otov1EonCYcUHp3230jfZ3llkdfkKmvGrIA2LyE49+lcFVzY3SR4YVzMkrCTQhocfnwvlqrqa1zhANKiSBKx3q7O1GZn8PgWQuJkj34wWjFqiuMAG+gLkgR9tjYSK0iQcJ4fUxEVfY39PZ0QRSlY8Qbqhq4p1rAzFKaqqoOhZXhlS+XcE2T4KbA+EIWaakWH7x4P7x2Gn8pJnzWGm28gyAYCg8QrzewNygWkM4VyOqaiuPRKxCsLCRig3O58d4hP3aQND4cvY43LzD0d3ixE38TmRTg9fv3EoAD4QDbttFSX4FvX22HyUvIFxxomwWkdQuT8UVMX1/H1aSNapkDxzbh3C6AahvKbGqTtjeUu9npGZ14iInnD9QhXAo8fm8tyqiO3rZ6tJTz2C1v4pHPFOw/spPlipRsZDKzRE3dGLqyYqFlV4Ut8Q7eH13Duz0amrMTeGP3PLzqAl6q/BMP+Zbw07UC3E4OhrvSjqcZlOTKELEMY/jCxCSWXQ145+EAPr6oYHg+CI8LULU87KIDHjY+WtyFt89m8NZBD5JyE0bHf4VpGsPEAbLxqUv9Q+NJIVTXrH/6lA+1HgPMccC7XOB4CjCGOz15nHpCRl1zh35q/IYQn/ql3wGy/6XskaQTh548OhjpDrEG9bzt1hJU5IqEA2A4PDNKa+x5/0EanbhJfvwmdjKX35LyvxKR8n2NLV3RB/bvExqDBAFqgHMApSjhD4Xh/NjP1vzM5Yhls1hx65m2Qm7fORCqiZT5/K0AoKnr0+vJlahpWTG27c7/AM7idkifLF+2AAAAAElFTkSuQmCC",
    "ilves": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADwUlEQVR4nF2T3U9bZRyAf+/vvOe0hX7IaZFCS/kqMFsmDMGxGXFsbtlQzObHjIofFzMmRqM3xiVemJh4sWhIjPFOgldTFzLd4gxsOKeYbQKDiRuUj/HVAbalpd2h7eH07ft64258/oQnz0Nq/H5La0tL38hY6ISu6yweW9S3t7fh/ziLS7BIrfBIyNIEqbWh3tk+emP6O1pVE3wroF5+sfuD4iNaVobQcuvlM5dy70WjsXUhBJhMJklVXYH9j2z37m+ONM2vKCBBBohYBoM9biPV1f6C1ubKQ01lU99qWlxprEVcjD0IRLYZsiS4vs3NenoTXuhIwvdDUiaX42ZXWdPZdIbmlhKuLAEAkGUZ3u5uXCpSpssXVmXj5BsG+kpzSjRGwG5HLoRsfH3OjBOhDDvxvKfgzVPWouU740kAAEoQgRMCHre0UauyipcPS7SqXNDrkzZWqhqYZxwctpz53eOEbyQ4PT9alNjS1rT7blBwDrX+oFrpzrlbAsCy3Ax9Q/vY7xMymp0Ees644fSvAR5PAXjdwLr2zKudHf5nAAAIIYAAAE+1W/vb/H95zg/b2PCIgY2+MVRkARkNcM9OBkfaFvDPWxKfWaYUIclq3NrZjgNdlUIIwKe7jnYq7M4TkYSZmU2ELqxSdnNKcI+ahbMXstzrTMHQdcW4EUL+TxxB55R7nBrPpBMcAABtVptrK5PDPCPMV5LHQJXA2UWD2x8o5c8dfZJvajaeTBpQ4iR0ZhF5JkX5vWQEfeXeY7IsA175bfj0+lbNz55Splz9m7BL17LordtHL9xswFP9Qey/5kewtdK5hSzfWYdoLQQIVBMu5WMrjDGg0UiY1ZUXp0rdBppkBWbCFKbO6bAZX8N49CIv9wXw6qQVTLrB33+VgqVIwL1pjgkN/UIIoLsfbanqaJFf+qS3LPP6gY2Cd15x8m8G03w9onC1sBhki8JdDh0fq5eowwH8lz90GtV3LIfmwl8AAKCeTac+6nXWWa2+8coync3MJfhrB0d5d8dtDM1F8NjucWjfMYbeMokl4zl9KeaiI4vNX64szRiEECD3g/j8w+Dt6pJkwEzZliwlrZJEwGIyGRUlGWV+lTJFNlO7ZQt6fmq/OHhltvPu3XAegAAlhIDdbifzG3VDUxFH37Nttz77cXTXV4nE2uH64tmaDX5oIpca2yU7Hj7pduJBLYufhsPhPCIC5xz+e4ECAIG9e9u8FkthcGBgYLDaHyxoeMj3scmi/mAY+vHVtfWe0NTkakFhoRSLRpkQAAAC/gUECLRKlqiO2wAAAABJRU5ErkJggg==",
    "jokerit": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADLElEQVR4nKVTbWxTZRR+3ve+t/f23tvedp39WGvZ3BxhG9lkRkkUjIrhaw4WzfjIwpz8EKPGH2pmNhIMCmEJiTEaQgaa/RAJM8QGhcAgZHURBPlYHCAjGDsbsUVZJ93snWvv8YdDG8I/n9/Pec45z3kOw11gAAgAY8y3jOnv1zN5oVWg3DDyRwfx5y7AHvuXy+6unhUAg6OTl1y/wsqnhxG9cUlEU6NzQ7nj8/y01HRuBcDv8Hmxmiz90z0kxEOrmV45CXvMCud5+GTKrIin1clNE+drF6AxaIqdO7dIg9UPSI/dcxQNon5QChdOY871RJc7QwR6sUMaAFANQBduVA7FHPRwPe8QjAFEgOLg0XUtfHMwSN7Lo7DGv7F/r5oSqqfOVvGHQDjmCvdBPUGC9M+y2U8XrZ6KAPgFAGAYfM7QV4KIQHQbRARKHpCy/fAlknuR/W4bMiM8nLpSVZa+wKKJq6igJqHvAJv17O1XpGPbPywsufqSOz15zLBv1WXs/miN6ZpewDX1Zt6iqDBufml170oYE6dVO/WC/7eRbD7QwX6NcIBpK5vtxbf7NCu5x2tpP9v2qTNV+pKV2w2z7D5j6dpOT3RuheF5qtsdH4AaWGWpoe5bTs1mUBnzccYgC2KOqV5XNsT5/cPSX97D+vjXrU1P8oDfbyd/uma3NDejtrwis6kLr16MKzzwes5vNFiYtjEOANixQR06WBIoNMHYYyqiHIC0t/fj0VjsC9rY3p47d/4irVnT2gkAipAjbetEz7L5ShyADK+HRypD0j7OWVlRnFiw1Hjr3S1bc339sWx763M5BtQUXZq/t1mkXtsoHWK7e2SqqwEefzbPNR1yy9PSO/VOx/InAjySVckeHTbRUDJRuJER/NuE/f3AtZmPLvHpI9veFPEfk/YYomW8obaaP8MYpOcXKhc+X+6hkS5X+vIjwZnxUzKlV5jpc20+mvnENXN4gzu1f71JEV1uu5P6YnAFvBTAg72LvLQYRs/Lb/CDibU+CklKZ98H8g9t851n4YRLc7CSom0Bzv9TkQWTNUiNYICu8tJHI/LuWabi9bLGe/zf/8PfyE0eKgT3UskAAAAASUVORK5CYII=",
    "jukurit": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADdklEQVR4nFWSUUxbdRjFz/3f2/b2sgJth2W3axwGaEcmUFlgbgga1IkxM4tbHG6LgcWXmb2YhSxxErIH44vDSZppptNIFuZQt2pQp4G5VSldZaSz3coGK10Lgw5KpbT0trf3+mBKw3n78p388n0nhwKACz9dvRKKLfIht/uY7dMeFwA0NjYWWl88/HaRIh678IWtPxAIiDRN42R3977KOuM5rcYy/epzO60MANz6c6Qnu5n8Klq2j7a0tOi1vMW4a0/9qDJ5kTt94yUc7Dp7/LezXTs38XyhrooMDN+eX1AE3YeQE0VROD/QM75xf0f285/vhs9cPCUHnZAjLk7AyydW0dIlv2sbnHM4B0efP/ZK5q0P7eM0TQMACAAYjUaaoQUtp6DIx9/1Gw88dUoyGSAtJDVKBatmiQqS7bLX8IfX3jDzr44RJVHP8zy9BpBlGRqVwNTwEdzzlIiD/mpCMf/vaJKBlCwkbfV/S9XFw2JguhxqZYrkrmcAYHl5WQpFi0O9bwwZdUoNmYsXIp2hwSlEpAQVNqiT4Ng0+dL9LMQMA52aXoxGo9k1QDwel5Mr6pvdQ3t3PFkyIb5WNaW89k8ZllY34PVtfsg0MBI04e5DLm2p28yqHvvfTyQS+QwMBgOprYy8mUo8wl+Rd5jxhSaYdEswcGG4whvxo8eE6AqHw3VelGqiiESFRO4FAgB797fVXJuUDY9islhp2kKuz7+HvslzcC4dRzpdih3mCmx5QoMS3Sqjzt7BrpbmEyzL5gH1z1RbWU2TdH2sCg0WPXqPbAen1qH26UPQFrHgCiiMBWicHnxBrC5LID7j+UUQhDygo6PjvGZ2rL3NXMZ80udIuR9E8MGBZlSUKjE1Ecaw4z4okoWWJIgoNMHl9NhlWc4DACC4tIo9rVfFTHZa8j2MYcgziW9veHH0YDPKyw3IJDLSJlZitimL/fbLVwLrMgCAxOPZ26niOsY/s8xEoitp10QIo74gClgV9jVuhV7DpO9QReQ+UcYymUy+xbkqsyyLrjP9tgLedHTYG8B0aB5Hdlule7OLUu/ACPPVyTYQWRbtn3209YdL/ZOEpiFls3mALMtQqVQwm83s7tbWWram1el9MIekKMLC69PCLbvV4XBM+Xw+IedfJ4qi1s2dnZ0Nfb/fDPd88/3X7e3tFWs+Qtb5/gPuGnU13IM5xAAAAABJRU5ErkJggg==",
    "jyp": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACxklEQVR4nIWSa0hTYRzGn/c950w375fm5ihNXOLIQCUoS9MMu5iZUdgsgkKooEDKDAlKtCxRiz5ENwhKiSL60EUqTCSxGjpBMSkLy8zMoU7cdtx055y3D14+ROoPno+/B/4XglmMRqOQnZS8Js1XnRXP+W7UA4kBXlnvkbwY06h/DYcFd1g5PL79rvlV14ePE3Me0Wq1tMx80LxnxF4V5hQNEwF+GALDKKWQVSrHctckH9Pbp/EMDEBjMMCVn4fclqaalsbGUgZI1Hr9RvfxJw31gT1f9U3mPMe2cVvrMXnykG1z6u9hgVoqQtR7HxzYXSaYTJKtf2Ay4NZ96VzGlmImCLUAQKpPF+fusDtLDA4xRVgWBslHBarW2PwdzggQ4LxXRF17m6V3Q+ZqZ90jf7WPr/LtsFlae++m4h0ZVfNnamuelfn7P4+OjdXqB31NYWpNHGWItk155D7ROfyzu7s9MWX90LRr8jNjUHhBwDiFSnKJdgDgOUohulysp7PT1gPYADTjH1bq9JF+9jGNU5Y8vDac73CLYG73GwCgsqKAEAJKKTjKgeNmQimFwHEAgNy4+H1K3w8wMMgJ8UpD7xcK4C4AUABgjEFRFMiKDFmeCQBIsgydTke3TitnJwb/KMGBwXxXXAzf+r7VTghpnS/4H5QQMAAn883bIyxWvVsUJVVWhlT1qYt6HY5TjDHvQi4opfPPNVZUMjakCvVKSWlT9RcrZfBCP0cpt6BMCAE/W/C6/NI1lz6WeaJM7rbL1VNBBgOjgG5BGcD84kqLitK8yanME50wYamoZBFGIwNgWlzmeQDAztxdkSyvgLnTs8cfXihnAYbIEQBRi8pzc2dsSg8Rr1wd+X70BDtSWMggCHcAqJeUKaXIzMwMtb54+bZkfwELilrxFMCqBc80ByEEhBAEBgaRnJyciJDw8HUAjEt5c/wFW2AdeEU6SKgAAAAASUVORK5CYII=",
    "k-espoo": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC8klEQVR4nJVTW2iUZxA9M9+X3fx7cZOsGM26a5IlFY1oFUmNiAEva5LWQktjiYVSimgXBSki4gWfxIIgouTBS6u1AUUQH9R4a72kVIgNthaVmljXSyJoVUTZ+/7/Nz6sSgx58cA8DHM4MwznEIaByBugD2JfUm3jUvgr60ECvHx8UxI9h6T/3BGR1It3+EMbrmn5muat3INRkVJJGyCTgwAgywXyMvDyQVYu7V5h/uvqBCBFAWJADPHM+F6Kfb9M7v8PuZMAPbl+Q1IDfwAAPOE5GDN1CqK14LEByPHtP5rbB5aDWIqbo4vjalOfcOupHEc3JKi0ZtKw64jcNZOobmOCv72c49hp4fKmlcVJSXmF+u6scPvvBa7d2K+U2xr+lzdQym2pJT/1cfyvAk/rEFLlQUZdc1y8Y4wk7msZPNTuOLkMADArWtQYXB6bWrGCSREAOE4uY7q2tsOyNUJRg7LZceZow1IkhenZjauUH+xra63qjIzzRdzuwPjDOzN79n+T2e1SgXCozBf+9MPxnZS6108PentRGWTyTfyKxV9Ri6wNlX/Ub1BILp6fnblvG/0ZDOiaTM7OZnN2ttyrq3ctoSstk9MNhpykej54G6UuwFVWrWHsNJhKhawQAPx8jH44/2vq4MD8TDfYBm4BdzY/7bb8gqbtwfUQwJT4QmIEJIWsxuO7PVI/o9n462YDWl29nj/TsS3Q7bHyKTtnedM3AW0kmbFLfNcG8mcAVlI1pZFeJA1SD3tAlbNivPaa8MKTQoEFa4r/1gDUkNKvC6CJn6/hdf8Kzz0q5J3eAgDEsS2/8aq/RX10UDjQ8InWAA1xARGgGeDw3I959WXhtotCkVUXACYGaaZ0Ogu/zpuKcaDRTZ22rbQM8ZGA4Bilqf6zX2RUJeTJ8zwhnwYxM0AMlzL0tOCiW129JtFRBTh20elvFSBwbHN2fYj/OXGFqsMuOI4BmN/mSE1o20GwPCNk7J3cEXk8KvLFDgA8Aun98QpMuiD58JAIsAAAAABJRU5ErkJggg==",
    "kalpa": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADNklEQVR4nG1TfUiTexg97+99m20zP+ZaW2VX0+nCOVmlzWhSEEZWplldsg8xSJPIiCItQi5lZPZfiUYEGZSu2yd1r9b6FMouWZpa+dE0rSybbi2cc75b7+/+YY7Kzp/Pc87heR7OAwBYm5r6R0lB4XJ8B8eyIISAYZjxEhiGAceyYFkWE3Dq0OHcj4/q6ZnS41lKpZJMZPyMH40JAMzXatdl/VUk9H3qrzSfrXxVfODgUr1eLxaLxT6iLEjGZKT/OWv16jXTKaW+SRgAaK2pHcgqLJRbenr4qNkRos2pqYiLjgZLyH/uEWe30wmRJkYdp1Gb1aOiYZduyS1ZZ1vbKABwAAAKmcs1AsO8eaKpimlCucnEDzuHJsuD5Aapv9KQvU2DMNk/6C21uhTGfklVxYozC5O7NvM8P7YCFQR+ir8/ZobOgjHJSOL1sZM9LgJO6uctyAnxZvCd3uHHfYJgk0v4VhWvCxvcdPTo8a2+G1AwFpZlYbF0CnfMt/G8uQdrM3X4t0TDrVp8i/vyhHKCnSXh+9+iWRsmSsuzeZN1sRU+A+sX2/05EWHC04YW4U1XH47s0qEs2w7Jh0Z8rI5CeHYvpMYQlN4MRVpevZfw4IYGB674bvCwufHveG1ivt3t8J4uDYSiowHt+9VQrmuHIlqCRlskis69w7P69yCCQ1i6MBGP2l5f8E1gunrj6Zp0if3idj+Olo8IDjigWGAHF6pBRZ8YGXte4MUTC0KCCQICZVyiLtZ9/vq1ez6Drrddntq6un1+qgbytfsbHzASi4FVYmw750LJkQ5IRTymTgtB/6DDvWFlCvlg/VzU0tLi9uWAYQDVjJnsy7tJvZyzUVX9IF44drKJW2SMR/KyJAwNuTFgtQpVVSZvTXmZN2XnjuCO9naejqeMZcfSm562fPqnJjNVR+hH5YEyz1xtHDUaFtG4GN23KE3McP3Fy3R37va5Y5pffmK8kJOZNaf77j26xLiYBgXIPEFTgj0R4Wr68Hw1LSsuXv9b8Ti47420lBWqjtvmV3tz8mjuxi20tabWVpCfbwAAlhAwv5f/bBIZGTmprqr6xGPTpVMJCQlSACBk4qP+D4WmPy/jK8E2AAAAAElFTkSuQmCC",
    "kookoo": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADRElEQVR4nK2PS28bVQBGvzv3esYe2xnHsePaaeIkduo0depACw0KIFQhJFSpIFZGQkK8WbCBFWLNBrFjSzdFoiuqrorooogKightKlcBXJs83NiuPX5oHHv8mtdl0QjxAzj77xx9BEc88fT6CU3TGj2935NEiUZCwePLEf/n2tC8vat2rnQ6hz2BUnJsempW1/ut3UK+CwBEUQJkbfVkNuGoVzih4EyqETgeZ6QHamoTHklCOByGw0SVcE6J0Q/1xclqrm2f3Sk8qGP9+fNnPnx2kS/6MPRR8Bk3eEgEdxOYgGACxKQAlwVwBnACDLMJF8++tLETCAQIu7+1uXX8XPpSxF95d083jKFNmQ0A4AwA/AJH1EuQDMvOy0kvnolw4YeqZH038LwtSW6BAEAms7aUcanFb+7WRgDcAMWTUTdenHNhcjqC1OIC6tyPWGMLsZCC6+2AtbhyulrqUy8jhMCyrMGIMkyKEC6kAngv48O5oImrRhrrpxOoj0X8kqvhZHoDfkXGJwpDtanFL//ceJ1xziFSLKR9Q7xyMe68NmtjfyjiejcMMzqLmFXHYXuMV1NRnJ1TcKtiwRjrwv2ejL3SwxssGAoL4ejsW8n0spPvi+xSYw+rp1JYm5Qx4XHhTktGyexgVXTw/e8FsN4j41qLi9dawefKu0WNffzBm7+9H+88tdlkjjJosXcurKOiA7YxwI3iEKNWBXL7b2zlgWani6ZuOC6v4ow0q2zbNli5PSgMPeVMmkpC4lRM2K4PcPevfUwYTTRqVRTVPnJNG/mWia4JAI6QPTMlUEotAGCF/J9ftlPLb9zcLiMZOHC0UlHQ1Aa+3RvijmrDdDgAwEUEANw54SeYUKb0WkWtAwAzjfHgalm8dW/74bzPW4p/lRsPHnQcEQAj4KBEgM3hmBxWSHSMjaVpX8GQs5r6yCaEgAiUwsUY5hNLykrE9yupF1eq7R72D000xrAEEMR9YImgGwszx1CW5z796fbmF+PRCCAEBP8hEovR5YX4CzMe+yOvcXixrdYEyS1DDk2X24738o42/vqP3L0DAAAhAOePBYQ89nB+9NflwlwypazNxz5rdPWbhYPaj43yvvVv6Wj8v/APolB2QzaLbw8AAAAASUVORK5CYII=",
    "kärpät": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACYklEQVR4nNWSTUjTcRyHP7/fNvbi0jmHKYZhJAqVqR2ETdvBS+JmhazILLWklF4goahQM8JSoiIKgk4dioVKiLNDXcKcMrJ8y9B0Llwluik4p2vbf///t0Mvh+4FPbfP5bk8H+C/h/2xuXmnKsOcqyzOSGHGeDXSAYZvUXjHZllf93CSXqVSn4lKsvHA8tdjiwu+pd+C8iK1qbZMczcQFHa9m4xgdh4IrDOIEiFeHUG8RomS2keY+zSF4dd2TC3oKibG39jlANjNEwmtph2KS2fvrcCzvDGmUKZJi/NzHAhxQI6MrXmSHnopaLejeM9efv5oVuzli97MiXEG1FnjjgzdTyYAwbx8kzg2OkyuQScdr66hQqOJnvc66AciOXp6qL7uFJmMZmHgjpbqyzbYMPYwKVCcrxYA0H6rhYiIXC4XNTU2k9vtJr/fT+1t7UREFIvFaJ/VSgBES4FWGHmgX5DLOVOFwiI4Z5j6OI2Gcw2wWCy40tKMmZkZVFfVYHBgAF6vF7YDNvh8PshknK+HJYkzrpR39odbGivirpc2rq4RU2gnP7yHEI3A43Gj7UY7NGoNsrOz4HG7MfJ2CG7PZ4iitHb5sEb79FX4KjhnvKNJ1/3smp42p6ip1FoZOVhxUgAgAiCDIY3kigSxsuq0sC2nMJKerCBHq4GeXEzoYGD8V0Z24ZC2pqRAcWt0OqLrH43A61dgJUiICgIMOhm2pBKKclXIyVQuOZzRhtudwccAiDEA9NOSqJWpy82qIuN2pS01EbtVMmxinEnhGH2ZX6I+54TQ1dUXcq6GpPBfvfe/5TtzKhZIi9N7QQAAAABJRU5ErkJggg==",
    "lukko": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADiElEQVR4nHVTbUxbZRQ+73vf3nvb25Z+bIWOdlALpbBaApWtmwqCYyYoOGX4w8SZLc6oyWacRqPLpovJFsNCYrK5P5vRaYiL+yEkxo3IIjA3NisTFUWQAoM2rsV+2Za29+P1B9VFoyd5ck7Ox5NzkucAFA2hO+jbW7Yz/IFrKnrOFVw665p4qcvsAwBgMPy/YbSGz9+wvz1y3HGqZZPG4CxlVT3b9Pb5M9Xj7zxleQQAAP8XCWEQIASwv8NUHzztHP93fb2ewbEPa8I+Jy8g9M9NMAAApRQoBXjiXt2B3s9i+wAAWIIAFX00JSsD36SOdvv1zZQCIITuEOBiXG5WMVRBoihTCQBAUdbytNgoK0iiFMBmVjGoeC4AAAIA2NNmcN3n1twfmFu90ff8htHIb4X5dE65LcpKnlIkG7VMRYWN9d3z4pz2wMOm3aNT2ctnhxO/AACQWhvHtXqE9oKk5MIxaSWUkG72f5U4NvxDJtBer9184VpqrGervrm5UdtFGIQkGcSWTcL267Oriz/eyufQ1eOOczdmsoNDk5nRSFLKOCysmWeRKi9S8d1nyi719C77q61sqdVALAtRMXQ7KSU7fdq2bW7145tfW3gSa1ikq7JyDZYSYhB4rPI5eW9Xk25XQaLSd8HVwVRWzjfXqVu3utUPsQSRDUZirLGxTRghAgCAD/VHnmtwcDsbnXzjT0uF1PLv0tJEMHclkpTTBoEpbapSVw5NZi91Hls6PDKVmd9SrW7ybOQ63jwf3Q8AgF/uMh1ajIrXA7+uBtbpGVWrR9Px2BbdC+VmYjAJpPLuCs4jsIivLee4BgdfOvZz9mpoRb756qPmtwAAyMcjqZN72gyvVFpYm9+l8X+/mB8fmswMdvt1PUfOR54265iSFq+w3ahlArU2zrsQEWfyEs2cGU6cAAAg719OzPAsOnmw03xqPiIG3rsYu7CSkguxtJyaDhWiRgEnCYOufD2dnX3Qq+l+wKPee2Igtu+jkeQcAAAhGMFsuBAiDHD2daTeu5Ev29Eo7Dj9RbxfxSIsyaC4yrkagcOCzcTWUQrydKgQIhiBpNCikgCgRIPR7laDc+B1+5E/+t3xid67Pq2ysqqLh+292U/cmS+PVvQ9226s0/JrGvxrDtPiMyWzCh2bytxKizQWiovfanm8/mCneZfVQKrDcXliOS5NX5vJBtM5hTIY/S3xPwGNc2ZJmP3oagAAAABJRU5ErkJggg==",
    "pelicans": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACYElEQVR4nNWSzUsUcRjHn99vZmdm35zdFXfaZtd0UXxvLS0FpcTS8BJh9IJUZBSCdggrEALp0iUkD9XBY6de8FIgWUQtlaFQamWRL0lvq6mrTa6748zs/H4dbO0f6FCf08P3y3N4Hj4A/z0oNXBOD+8KFhU5gyUNSx9Gn7gKthzGrCC75E2h6PhoLyHJd4uvXzymJKlq0YhCTIMAALBiTigzY3PVAcGXfVxfmntLMOMGht5SFyL3xdzStve3r9e680K7pG1V+wBRkpaV12TGYnw88rFnaWywH3tKdxyzZucfIhYLZ3E40uKRz4O8y1vIMLzMp7nLbZK/xFde3UI0wybYxe1uyV+j/lTCYm7odKCuqQcBtqCtHVeHvvb3dnhDlWcwpSJnd3ri8zMTenx50uH1ybpu2hirXWYwcvKS7I+E+zo5l9v15cHNSywQg0ZfPr+hxZT5iUd3Wwkwmrkwo8BqzABQUy/CjN3NmwQL4AmUFzQ0tqsz0/eIkUgiQAgYzs46RNFWkZOes6cs82ggw7pzVY2Tqe+JkSje8K1678mm8fGpH6KDm1xeXHjVFx6aGx54eIfqCZPFQMHUVpKdu+XL7XW0hSpvABENwIEANvJloI/BrFAM+89fAA6g4pOiHxkYPtForq6YmMGAMEJAgUJQcnrCbRmzkmAkYwbLCiyBhGnhup+qXWZ6UMw6eDFQ6PPWNp9qrZwefTaCMAZKyO8D0ZoOVfneYqUrlyav+DV6LUiba4JnAYR1VxirKAAAILQe/YHBa2F1gVTad65orqU+vzu1nOoAADDGf83if4RfLdLmzOika4EAAAAASUVORK5CYII=",
    "saipa": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC2klEQVR4nK1TWUiUURg9d/mXWZyZf3Icc4mIIC2VarJo0TENE6Qg0xYoKAjqJdogIoh660GIqIeo3opoL6OXliFaMJ3AhIjCFsvSxhY1Y5zRmf/e20NoErQ8dJ4+Ps75OAfOB/wP5EzU5nq9VP8Th5CfcyCTWRlulgcAFAAYU507t/tezJppzh53NFhSYoYKC4xin5d7lPqxLytzVm/bmvFQSNULAJxS4H23/eXWreH9hxp9bU3Xk2d1HRPWreXVuTkSANDTQ3H5qn0ybRNrgl+rP39hcF4iIW3GADJqTSlgxzbv3Y3rtXBxKAUhZOrdK8jnzyTiSaWn0wb98hm435w+f6VpaM2oUz5qzbK4X9rwSohU8wOG9sdEj9yx8bFXYigBKJUcNnRCKyq0yZWLXZted9qRrq6Rt8TnpebqBueZcLlWF4sR3IzY6OgYASChlILfx5CZRREMUuzbo+FSk8KmDQwvXwKnTotrPDTbWF22UKurqlKJnm6YlCv69o3At0GCKVM1dL0RyM3j2L2LoK1dIREn8ulzGe/7ROjnfvsJz8/X9w58ZThyNO1cXCHk5i0cvR9MzC3V4LMobkcEcicK6IxgcBAIhWjqxEnh6e9PrY3cSZzjV5viM+Nxx86apdqBjhfgZ87ZGBhQkCoNyyIoLGQwdaB62RAKpzFZNMMwlZSHW6LJi5SOK4rLxcxwmfuRJ4ONTC/QRmqqHWp5rVMtWmAqh4MpAEOGQcWqla4j4wvGCQEoAYaTMlW/QstwmEK/cTsJQ9dTpaWmzJ9EAJKkrdGE0+2isG2AsR9iIQBCKSAlsKTSvaW+znEsGk0cT9nI6+uTtR9iAoQAebkMgQC91/1eBD1eXhCL2fNbosOtYxGyspi78aCve16pMQcAOAdKivWccLmxKFxuLCyaoWVrHPD7KauqdDY0HrR6AwHmGsuRmcmLLB91/fo0v0Mwi3myg1ro78x/wHc9vBGttiJrwQAAAABJRU5ErkJggg==",
    "sport": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACe0lEQVR4nMWSXUhTcRjGn/d/zna2qft0Wn4uSbEy1FltzlITNbqorhJK1wcZdJFIQRCKgTdBl4lZF6EQQUiRhUGiVJCxi1DUaboMgzI3v5iuxWk7rHO6UQmSuvR39fLy8LzwPC+w1dDGQAQigtlsZjq9XhX8HooZBA3C4TC5XK6qQCCwIknStEqlkkOhkCKK4s+lpSWJNnM9WVJiy0y0PhqVpORztafVVqs1NRaLoaPjLqamJmAvLERpadlqe/sdG79+ned5ZOfkaDlByAmr1c7i6urcyuxs45GqSjQ1NaOh4bLU+7yHn/k6D38gyHw+n47xfIQAgBFB0GiQb7OZatMyGxbSUltffvoIz6s38vjEBEaG37PBdx5cariGkYE2OSHaL38Nxon9XushIiIoirKRgyNvr1MtqJ+dqr9oseqizPviJmvtDmDM68NinxsWyYvCgm0ysUXWMVQCXlEUMMaQt68oY0/urnaX03nsrNuNhPh4dLW1QBSD6OvphCHUjeVZLx54NfL5qIhypzYmRmmM7Ha77rjr4HWDorTIBj1CjGBNSkZ9/QVpePyD3H7jBOQ5v3q/ZGbN06uQyIDOqwXi4fwZXd39rCIyGY2UAdIKHE8JZpPgOOAomYxGHqalpOh1EQli5Af8QQ9kTyBiEnmN5Cp+kmf7tbzEYnG3uwbPbFpjW+OVW8bPXwyz/rmniVpduj0/v/XeynDq6OtJuWzH7gqvxaAaHxp9uzD/TQIRgRGBIwLHGBjHsF0tsD8NswFVb8XRx411NYoja6dJq9VuhP5PeMag4jgAQDrADdS4+5P0em69+v//9xrc2qZc0JktHM+I6C/N1vEb3yTf60O/2s8AAAAASUVORK5CYII=",
    "tappara": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADIklEQVR4nH2TXWxTZRjH/+ft23N6zulatjkosJQlgqbosnkDWaxzZUgWOjAZwZl4rdELozHeExNvDF4oXhhvNOqdBtjQxGyOr5XFSZjbimFjMPkYbJS0pTvtac/H2+f1QvloYvzfPRfP73n+/zyPgiek6zoSiefCkY2JTs3YdtivR9I8sD7m1VZ+sO4vzi8u/FmuVqtPtkABgJf3HNgRMDv6XbQO5ct6v2KX2c2CBAkXjKvoaGGA2URPme55leWPS+f26bMTI4sAwAEg0n5waXxyGa6v4MNtPyOoCe8TOcA2GQ7LuRoNhX4hz+fqp3OvpLSgkervPQhgRAEABgClYj7n+8JJRNfE0RcvwYl1qmTX+LqvMapWubu5Wz2anMUzG1aFL4TzoFCoPLTAACDIpUXSDL2/9Twrbh9EaechdD7N8fkbTXg2HoT1/GEUtw/ivS0ZTtIMaVxWGwBSektB1cdg7BayhXYMvdaPnr4X8BK/hK6ebgwN9+FKIYZ07BYFuAAUf+khgAOAEJWpmKGkwwFH9Fij6uRJQrpuY3OzitfL4wj8mMGuyggqiktthseI6lMNAK+2Ohk14iDJoFl/YbdzArppIriu4oDmw87bUL3bkFAponOI2uqZBguVwrXLzAyT7xGfi7+J4wMX8IH8GDdaUnjH+Qij+zOY63gbnlfnzGxCpXhtpgFwfTFrkR48nS23goVDwvUJxXtrkKU7yK+twasTApGQmLdaoRh8evnqfKEB4Lougu7Cke+tfWxn8Vvx61dfYHwmh/iWZly4/ABjx44hcf9r8Z21l+ny+hHbttEAABTcmB2ZvtKyO3v2oql2VTKCh5tBwkfAjKK7NiXOTet8oTm5cjc7OvHvAT8OkTEFpVJJ1nOn9n3W9u691TszXnSrw/w6WJS7dOpuu3dmx6uGVhlL5XI5YoyBSD7egIjAGMMfv03kCAu7ChuTIVmtQW/bIMix6WY0aRjmysDv50aXFcZARI3P9KhQGKQk7B8c7qppvdPtTRRaLkpq5bN9P534JgOFAZLw/1L+iSXZu2fT8FtfnkztTcf/Y9Yj/Q0c8m7ZpYFuaAAAAABJRU5ErkJggg==",
    "tps": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADYElEQVR4nF1TPU8iCQB9M3xIGAYMMDiCrk4CopI71zBIcwELtLM4sl52bW7dWBkttrq/sCTGu9hgTE5js1tpZ6OxQyMiikJijIUhikExKgxfOzPMXLNrdu91L3nvFS/vEfgfrFYr3dfX985ut087HI7XNzc30Gg0p4IgrF9cXHwulUrlH/XEjyQQCLxhGGb9/Pzc6HQ6UalUkM1mYTKZYLVawfVyYr1Rf59Kpb68mEiSBABEIpFPwWBQBdAC8HV0dLQFQCUIQgXQstvtX91udysUCqmTk5N/f/cSAMDz/O+BQGAzHo9XAZiGh4fh9/vR1dWFzs5O5HI5TExMwGw2Y3Nzs3pycmIqlUpTmUzmC2GxWIx+v7/c29urUBSl9Xq9pMfjgc1mQzKZhEajQTAYhCzL2Nrags1mw/z8vBiJRPTpdNqs5TjubaPR0I6Pj4vhcJjM5/NIpVJwOV1wuVxoNptYXl5GNBrF2NgYHh4e0N7ejlwuh4GBgT9JiqKmFUVBvV7XHh8fY2lpCbFYDKIkwmw2IxaLIZFIYGFhAZVKBTzPw+VyaYvFIiwWyweSpulfk8kkWq0W+fT0hEKhAIZh0N3djdXVVRgMBoRCIVSrVWSzWZTLZYiiSJIkCUVRftFKkgQA0Ol08Hg8mJubgyzLYFkWMzMzUFUVkiRhdnYWNpsNa2truLy8BADIsgwtTdNnFEX9Fo/HlcXFRVKWZZRKJezt7UGn06HZbCKRSOD29hayLGN/fx8syyper5fs6OjIEuFw+IPP5/t3Z2dHjEaj+qurKxQKBRwdHUGSJBgMBuh0OlgsFjAMA5ZlUavVRFVV9bIszxMURRlHRkbKjUZDmZqa0rZaLXJjYwNtbW0wmUyQJAmKoqBSqeDu7g7X19cQRVEMhUL6s7MzM1mr1eqCIPzhdrv1Kysr9UwmA5IgkU6nYbVa0d/fD5ZlMTg4CJ/PB1EUq4FAQN9oNKaen58F4lub4Hn+U09Pz1+np6dKs9mUeZ7XCoJAqqoKhmGU+/t72Wg0avP5POl0Ov/Z3t7++DLl7wiHw284jlvf3d01CoIAjuPgcDig0WhQLBbhcDjEx8fH94eHhy9n+ikAAGiapoeGht5RFDVdq9Vem0wmvOp6dZq/zq8fHBx8LpfLP935P+PiesLL/Xe0AAAAAElFTkSuQmCC",
    "ässät": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACX0lEQVR4nH1TvUpjQRg9800Rk2gi6k1ELLQUfARRK+1ERddSYWVhSa1X32CXXfQR7MROyCP4l2YLIUHShBghhTZ6c3ORYe/M2WJjUOPuBweG4ZzzfTNnBuitDIAvAC7T6XSUSqUiAJcAtgEMfMD/W1prANgYHR199n2fpVKJ1WqV1WqVV1dX9H2f+Xz+GcB6h9sj/rm6uspms2njODZPT092ZmaGs7OzDILAxnFsms2mXVlZIYDv7002lpeXaYwJSfLs7IxjY2MEQAAcHx/nxcUFSdIYEy4tLRHAOgBAKdWfy+Xsw8ODIcnj42Mmk0kCoNaaWmsCYDKZ5MnJCZ1z9v7+3nie91splQaAr3t7e4zj2BwcHHS7isiH68PDQ8ZxbHZ3d9m5bPwql8s8PT21L12VUl3BC5RS3WmKxaK9vr4mgBJSqdRzrVbj1NTUG9JHeDGfnp5mrVZjX19fJIlEAo1GA3d3dyAJ59w/o3bOgSRub2/RaDSQSCScBEFQjqII2WzWaa0hIlBK4XVMWmsopSAi0FpjcHDQRVGEVqtVEefc0c3NDQqFQmythbUWJGGthVIKAN7sWWtRKBTiSqUCkkdQSvXn83kbBIHxfd8ODQ3R8zxubW1xZGSEnudxc3OTnudxeHiY+/v79vHx0eRyuW6MAPBpcXGRYRiG7Xab9XqdOzs7FBGKCH3fZ71eZ7vdZqvVChcWFghgrXtGEQGAH9lslvPz83ZiYsIAsK8SsJOTk2Zubs5mMhkC+NbR4L3JOoDoPw8pArDWI35dWusBEdkGcA4g7OBcRD5rrXu+8x+JB2eFri3NIwAAAABJRU5ErkJggg==",
}

TEAM_COLORS = {
    "hifk": "#14316B",
    "hpk": "#A84E00",
    "ilves": "#00693C",
    "jokerit": "#4B2E83",
    "jukurit": "#0C436B",
    "jyp": "#7A1E2B",
    "k-espoo": "#01286B",
    "kalpa": "#1A1A1A",
    "kookoo": "#333333",
    "kärpät": "#6B4E0F",
    "lukko": "#00427A",
    "pelicans": "#0E5A63",
    "saipa": "#7A5C00",
    "sport": "#9E1B32",
    "tappara": "#0F236B",
    "tps": "#000000",
    "ässät": "#A6192E",
}

# Feed team slugs vs. what fits a Tidbyt (the bitmap fonts have no
# accented letters, and some names are too long for the band).
DISPLAY_CODE = {
    "hifk": "HIFK",
    "hpk": "HPK",
    "ilves": "ILV",
    "jokerit": "JOK",
    "jukurit": "JUK",
    "jyp": "JYP",
    "k-espoo": "KES",
    "kalpa": "KAL",
    "kookoo": "KOO",
    "kärpät": "KAR",
    "lukko": "LUK",
    "pelicans": "PEL",
    "saipa": "SAI",
    "sport": "SPO",
    "tappara": "TAP",
    "tps": "TPS",
    "ässät": "ASS",
}

def season_end_year(now):
    # Liiga seasons run September to spring and are keyed by their END
    # year (2027 = 2026/27). The new season's data appears in summer.
    if now.month >= 7:
        return now.year + 1
    return now.year

def fetch(path, season, ttl):
    resp = http.get("%s/%s?season=%d&tournament=runkosarja" % (API, path, season), ttl_seconds = ttl)
    if resp.status_code != 200:
        return None
    return resp.json()

def team_slug(team_id):
    parts = team_id.split(":")
    return parts[len(parts) - 1]

def game_date_hki(g):
    return time.parse_time(g["start"]).in_location("Europe/Helsinki").format("2006-01-02")

def start_time_hki(g):
    # Start times are shown in US Eastern time (converted from the feed's
    # Helsinki-local timestamp), in the same 12-hour style as the other
    # scoreboards.
    s = time.parse_time(g["start"]).in_location("America/New_York").format("3:04PM")
    return s[:len(s) - 1]

def header_status(g, show_date = False):
    if show_date and not g["ended"] and not g["started"]:
        return time.parse_time(g["start"]).in_location("Europe/Helsinki").format("Jan 2").upper()
    if g["ended"]:
        if g["finishedType"] == "ENDED_DURING_WINNING_SHOT_COMPETITION":
            return "F/SO"
        if g["finishedType"] == "ENDED_DURING_EXTENDED_GAME_TIME":
            return "F/OT"
        return "FINAL"
    if g["started"]:
        return "LIVE"
    return start_time_hki(g)

def tight_text(content, color):
    # Records are drawn one character at a time with the last pixel
    # column of each glyph overlapping the next character (negative
    # padding), squeezing the string so it fits beside the code.
    chars = []
    for i in range(len(content)):
        pad = (0, 0, 0, 0) if i == len(content) - 1 else (0, 0, -1, 0)
        chars.append(render.Padding(
            pad = pad,
            child = render.Text(content = content[i], font = "CG-pixel-3x5-mono", color = color),
        ))
    return render.Row(children = chars)

def code_fits_dina(code, record):
    # Smart mix: preview codes are set in Dina wherever they fit beside
    # the CG record, and fall back to CG on rows that would collide.
    # Measured ink: a 3-char Dina code ends at x=33 and an 8-char record
    # starts at x=37; a 4-char Dina code (HIFK) ends at x=39 and a
    # 6-char record starts at x=43. One character longer on either side
    # and the two touch, so those rows use CG codes instead.
    if len(code) <= 3:
        return len(record) <= 8
    return len(record) <= 6

CREST_SIZE = {"kärpät": 20, "pelicans": 20, "sport": 20}

def crest_slot(slug):
    src = TEAM_LOGOS.get(slug)
    size = CREST_SIZE.get(slug, 16)
    if src == None:
        return render.Box(width = size, height = size)
    return render.Image(src = base64.decode(src), width = size, height = size)

def team_panel(g, side, records, flip, align_end = False):
    slug = team_slug(g[side + "TeamId"])
    display = DISPLAY_CODE.get(slug, slug.upper())
    ended = g["ended"]
    winner = ended and ((side == "home") == g["homeTeamWinner"])
    ink = WINNER_YELLOW if winner else "#FFFFFF"
    record = records.get(slug, "")
    show_record = not ended and not g["started"] and flip and bool(record)
    bottom = record if show_record else display

    # Fixed geometry, same as the SHL side-by-side board: the crest
    # sits at a pinned position and the bottom line lives in its own
    # full-width strip, so flipping between the code and the (wider)
    # record never moves the crest.
    return render.Stack(
        children = [
            render.Box(width = 32, height = 24, color = TEAM_COLORS.get(slug, "#222222")),
            render.Padding(
                pad = (22 - CREST_SIZE.get(slug, 16) // 2, 9 - CREST_SIZE.get(slug, 16) // 2, 0, 0) if align_end else (10 - CREST_SIZE.get(slug, 16) // 2, 9 - CREST_SIZE.get(slug, 16) // 2, 0, 0),
                child = crest_slot(slug),
            ),
            render.Padding(
                pad = (0, 17, 0, 0),
                child = render.Box(
                    width = 32,
                    height = 7,
                    child = render.Row(
                        main_align = "center",
                        cross_align = "center",
                        expanded = True,
                        children = [tight_text(bottom, "#FFFFFF") if show_record else render.Text(content = bottom, font = "CG-pixel-3x5-mono", color = ink)],
                    ),
                ),
            ),
        ],
    )

def league_mark():
    return render.Padding(
        pad = (1, LOGO_TOP, 0, 0),
        child = render.Image(src = base64.decode(LEAGUE_LOGO), width = LOGO_W, height = LOGO_H),
    )

def game_screen(g, records, show_date = False, flip = False):
    # Side-by-side layout (his call, 2026-12-29, matching the SHL
    # board): away panel left, home panel right, score (or VS) split
    # across the seam between the two team colors, no center box.
    show_score = g["ended"] or g["started"]
    if show_score:
        away_ink = WINNER_YELLOW if (g["ended"] and not g["homeTeamWinner"]) else "#FFFFFF"
        home_ink = WINNER_YELLOW if (g["ended"] and g["homeTeamWinner"]) else "#FFFFFF"
        center_child = render.Row(
            main_align = "center",
            cross_align = "center",
            children = [
                render.Text(content = str(int(g["awayTeamGoals"])), font = "Dina_r400-6", color = away_ink),
                render.Box(width = 3, height = 1),
                render.Text(content = str(int(g["homeTeamGoals"])), font = "Dina_r400-6", color = home_ink),
            ],
        )
    else:
        center_child = render.Text(content = "VS", font = "Dina_r400-6", color = "#FFFFFF")
    body = render.Stack(
        children = [
            render.Row(children = [
                team_panel(g, "away", records, flip),
                team_panel(g, "home", records, flip, True),
            ]),
            render.Row(
                main_align = "center",
                expanded = True,
                children = [render.Column(
                    main_align = "center",
                    expanded = True,
                    children = [center_child],
                )],
            ),
        ],
    )
    return render.Column(
        children = [
            render.Box(
                width = 64,
                height = 8,
                color = "#000000",
                child = render.Row(
                    main_align = "space_between",
                    cross_align = "center",
                    expanded = True,
                    children = [
                        league_mark(),
                        render.Padding(
                            pad = (0, 0, 1, 0),
                            child = render.Text(content = header_status(g, show_date), font = "CG-pixel-3x5-mono", color = "#FFFFFF"),
                        ),
                    ],
                ),
            ),
            body,
        ],
    )

def main(config):
    focus = config.str("focus", "all")
    rotation = int(config.str("rotation", "5"))
    now = time.now().in_location("Europe/Helsinki")
    today = now.format("2006-01-02")
    season = season_end_year(now)

    data = fetch("schedule", season, 600)
    if data == None:
        return render.Root(child = render.Text(content = "NO DATA", font = "6x10", color = "#FFFFFF"))
    games = [g for g in data if not g.get("homeTeamPlaceholder") and not g.get("awayTeamPlaceholder")]

    records = {}
    standings = fetch("standings", season, 3600)
    if standings:
        for row in standings.get("season", []):
            records[team_slug(row["teamId"])] = "%d-%d-%d" % (
                int(row["wins"]) + int(row["overtimeWins"]),
                int(row["losses"]),
                int(row["overtimeLosses"]),
            )

    by_date = {}
    for g in games:
        by_date.setdefault(game_date_hki(g), []).append(g)
    dates = sorted(by_date.keys())

    # Game-anchored switch-over, like the SHL app: previews open
    # 3.5 hours before the next game day's first game, and games flip
    # to finals as they end. Until the window opens, the most recent
    # game day's finals stay up.
    next_date = None
    for d in dates:
        if d >= today and any([not g["ended"] for g in by_date[d]]):
            next_date = d
            break

    slate = []
    if next_date != None:
        first_start = min([time.parse_time(g["start"]).unix for g in by_date[next_date]])
        if now.unix >= first_start - 12600:
            slate = by_date[next_date]
    if not slate:
        # Finals stay up while they are fresh (yesterday or today).
        # During a break, once they go stale the board flips to
        # previews of the next games instead of sitting on old scores.
        yesterday = time.from_timestamp(now.unix - 86400).in_location("Europe/Helsinki").format("2006-01-02")
        past = [d for d in dates if d <= today and d != next_date]
        if past and past[len(past) - 1] >= yesterday:
            slate = by_date[past[len(past) - 1]]
        elif next_date != None:
            slate = by_date[next_date]
        elif past:
            slate = by_date[past[len(past) - 1]]
    slate = sorted(slate, key = lambda g: g["start"])

    if focus != "all":
        focused = [g for g in slate if team_slug(g["homeTeamId"]) == focus or team_slug(g["awayTeamId"]) == focus]
        if focused:
            slate = focused

    if not slate:
        return render.Root(
            child = render.Column(
                children = [
                    league_mark(),
                    render.Text(content = "NO GAMES", font = "6x10", color = "#FFFFFF"),
                ],
            ),
        )

    # Every game in the slate is shown inside the ~15s window: each
    # game gets the rotation-speed time, but on big slates the screens
    # speed up so the whole slate still fits.
    per_screen = rotation * 1000 // 30
    fit = 500 // len(slate)
    if fit < per_screen:
        per_screen = fit

    # Preview headers for future games flip between the game date
    # ("DEC 17") and the start time about once a second, so a slate
    # days away still says when it is. Same-day previews, finals and
    # live games keep a single status text.
    frames = []
    for g in slate:
        # Same-day previews just show the start time; the date flip is
        # only for games on a future day.
        screen_date = game_screen(g, records, game_date_hki(g) != today, False)
        screen_time = game_screen(g, records, False, True)
        for i in range(per_screen):
            frames.append(screen_date if (i // 33) % 2 == 0 else screen_time)
    return render.Root(
        delay = 30,
        child = render.Animation(children = frames),
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "focus",
                name = "Team Focus",
                desc = "Only show scores for the selected team.",
                icon = "hockeyPuck",
                default = "all",
                options = [
                    schema.Option(display = "All Teams", value = "all"),
                    schema.Option(display = "Ässät", value = "ässät"),
                    schema.Option(display = "HIFK", value = "hifk"),
                    schema.Option(display = "HPK", value = "hpk"),
                    schema.Option(display = "Ilves", value = "ilves"),
                    schema.Option(display = "Jokerit", value = "jokerit"),
                    schema.Option(display = "Jukurit", value = "jukurit"),
                    schema.Option(display = "JYP", value = "jyp"),
                    schema.Option(display = "KalPa", value = "kalpa"),
                    schema.Option(display = "Kärpät", value = "kärpät"),
                    schema.Option(display = "Kiekko-Espoo", value = "k-espoo"),
                    schema.Option(display = "KooKoo", value = "kookoo"),
                    schema.Option(display = "Lukko", value = "lukko"),
                    schema.Option(display = "Pelicans", value = "pelicans"),
                    schema.Option(display = "SaiPa", value = "saipa"),
                    schema.Option(display = "Sport", value = "sport"),
                    schema.Option(display = "Tappara", value = "tappara"),
                    schema.Option(display = "TPS", value = "tps"),
                ],
            ),
            schema.Dropdown(
                id = "rotation",
                name = "Rotation Speed",
                desc = "Amount of seconds each score is displayed.",
                icon = "clock",
                default = "5",
                options = [
                    schema.Option(display = "3 seconds", value = "3"),
                    schema.Option(display = "4 seconds", value = "4"),
                    schema.Option(display = "5 seconds", value = "5"),
                    schema.Option(display = "6 seconds", value = "6"),
                ],
            ),
        ],
    )
