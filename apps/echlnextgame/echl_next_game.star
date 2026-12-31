"""
Applet: ECHL Next Game
Summary: Your team's next ECHL game
Description: Your ECHL team's next game in the style of the NHL Live
    app: both crests, the matchup, and the date, start time and venue
    scrolling across the bottom. During the game it shows the live
    score and period instead. Pick your team in the settings; it
    defaults to the Maine Mariners. Data from the league's HockeyTech
    scorebar feed; crests are the league's own, embedded at 16x16.
Author: gomipanda666
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

FEED = "https://lscluster.hockeytech.com/feed/?feed=modulekit&key=2c2b89ea7345cae8&client_code=echl&site_id=0&league_id=1"
GOLD = "#FFC72C"
GREY = "#8A93A6"

TEAM_LOGOS = {
    "ADK": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAABLSkupqKknJiaFhIZVVld3dXbIx8gXFhbW1tcqJieZmJlqZ2gmJSW2tbU3NjY2NDU6ODlpaWl5eHhNTE1qKi9hXl/l5eb29vYWFRY+OzxBNzlGRUZHQ0VXVVcsKioxMDBLGBtYHCBBPT1AQEBAQEBHR0dWVVVfX19TU1NhEBZlHyRzP0NpX2Bwb3B1dHV9foKBGyKMLTWXOD+KbW+anqGiHijgHy4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD6v4UkAAAAQHRSTlMA+/ot/f3+/Af8/v78Dv4w/Vawzo399vv5/7D2SbDVYRz//5cYK3RJYZX/+f/5XKX//////////wAAAAAAAAAAfIYh5QAAAM9JREFUeNp1kOlywjAMhCNFVuI4h3MSIKG00ELvcr//m1X0BwmkrGbkGX2zs7Icp6cm953/FcFPcge1Y/slz3JIErLNd+JHeTRE5tXJtCIzDPQpS6aflrIBec6Ag8c9muLWkhPHXvhGGKa3ZKRrjeFTuSvt/AoVB0S2oDan4/t40f/ragYQiD62pfRpb8VCSwyocykQRR1Lw5gNkeGY0RBTXHVLyKBGz0ON4ifttZ1Lo0xHZyiNa/NwQTNJqoChUopBQpV7QS+TSer2tP478C+MgwuuSFt1mQAAAABJRU5ErkJggg==",
    "ALN": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUlJikoMDepr7VFMzRUKD5qZGx7k6O1vsW9xMfY2dkrMjolCiQxOEQXJ0E9R0s7R1dhO0BpLUFLTE9CR09cbYCDDyOTe38AAAAWFhctOVA1RFkoKClLV2lqaXZ2hJEpKixMSlwJGTcdICIWIT0uMjJneYyQlZoaMUs6S2JNNktERENaZ3NnWmqJFSiCipGZoqrExcgzHDc0Jj44LkYrOEs9Q0Y7QUpHLkNVTWJXWVpNU1tjHjRxM0ZkZ2eKAxinrrMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACmfrxJAAAAQHRSTlMjXP8x/Pz1///8hf+U/U7Pifl5hfv//wAL/fkV/v/+Kv3/Gvwb//z+/f0r9/37///9////zWmP/f9kjv//dvv/m767NwAAANlJREFUeNptjudywkAMhM+mp5Iu3emKMe6V3uH93ypkAkxsZ39oRvpmV8u+LhotGZzF3sT1wm6I/4rGDQTUVZ7ndd//ceHLHnHfNk3XKMo+UsqyqIkEuk4vd1xeCQTNBFjT49o+zY6rJzEWTFzRwgSkZHryy1xKRSg3cAuEB170lZ2oshgk4VZUfun5o/Lv232Dz3G9hsaSXLfnY9xoeOf5OJ3Zg3BbR4A8cHY7h0ISNWQF2FlNJlGH46aKgJatoTTp59okOVSQ1uexkMXBmkMrrtX40evh7/YNAfwuQVfY2mMAAAAASUVORK5CYII=",
    "ATL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUBAAAwJSZMOTpNRkYzGhpOGRobGBhJIiNuZ2eKh4cVCQk5NTVaV1eZlpbn5+iDenqrqKi2tbUqGBhkWlooFBQtFxc0JiY3KCn39/cQDQ0pDg4xJCQwIiIyJSVCMjJjTU15d3fU19cOAQEdDw8YEREdEBApHBwqFhYyHyBDMjJNQEJhICFgVVVlWlpnX2BzaGmGe3vOzMwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADUxtFRAAAAQHRSTlMB/Pr7/P37/P78LP3++vz+/f2H+HDXdrX++P9Vg8WT////R4kUR1mv/9zc/53O/8HZ+wAAAAAAAAAAAAAAAAAAorESMAAAAM9JREFUeNptkOdyw0AIhAUc16tlS3IviZ3e3v/l4iSTieXc/oNvgGWb5kIbDF1T1VuCtKmS28QsZlXUoVCsZtNxdwKsgBdC6YfJCLzkstfMKSMjXKIuDyUMe37aDkl83Vo+G4PfaynGUrJWrUIAbN9DMJp+Zu2rMTEacrTdmZ2m9c3B/m60qzV9xNi6FmExp37k4w5dDggsBAH4sflewNncvcDi5/509e9RKRAuGCn98joLC0ICgJTa/svJOifP8o+VDKdeE2mq5mt7wtVf+QnoawqLvoFNkgAAAABJRU5ErkJggg==",
    "BLM": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUoUWKip64yJzAlIiUpHCJUV18dOUVpkKOTHy2dclOuy9kRJjAdNkVVJiFvVTZLRUgaNEIxSFc4iZ5uDxlwP0R0cXZGeJJYvOOQkJTmeX7M1d0AAAAEBgmorLMZJC0rKzExOUM4Qk9wc3uUlZwMExkRGyQydI5wVDRnZ26DfoSFiI8lVmpKOTBWRDRyIypxeIYOExcPFBoMFh4QKjRHJjBFRU1YYGpwqb2PZTmenaSzucDDyM8AAAMGDxYEDRUZFRsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASQ0bOAAAAQHRSTlPz7OwvVfFo+O39/5Df//9fm575tf+D//+q//sBLv399/36/v2N/vz++/v8+fz7+/QbTvBi//7//v78+vtAm8A7uEyQywAAANtJREFUeNplkIdOw0AMhn2XnQ5aRgu9y63s3T0o0Pd/KyIh0TRnyUuf/Ms2kLuZbBv1Wviv5jZm8VaaOrotHSEYOy00FNExr+uqsnYaiskMvHSa4hd3gGhEnNM59Sr3wxtObUY+mpynTfNsD5GRJG2dNi4kO21DW77u8WSfwFq/iximxCYdnmy8o7cujTZE+8ZTLoI2ByihLGH8KBjwIrRUGxeKFc76Ycq/ZnmGUF4EnfEeMpBU4eUzRKsuZldF78jyw0AerONRKH7gGf7uCUYi/iGUfFFCaed/gr8Agi/rXteeDAAAAABJRU5ErkJggg==",
    "CIN": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAD5+fk6Nzi4uLlIRUY3NDXxFzcWFhaoqarLysvW1tcmJicoJyhqaWpXV1iKi4zn5+cuLC1DOz2POERvdHSvFiv4JEQsKyw5KCucpKXWFTHrIT4aHh41MzQ9QkJCDhVKJyxZMDZEPkBqJi+YN0aOkZIpDhIvLC0vLS0wMDAwMDA0MzMtQD9dEBtSKzBKKzBCQkJIRUdXYWB6ChpmER13N0CJDh+JDiCOECKgCB2+DijPLUXf3+Dg3t8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA7+c02AAAAQHRSTlMA+/T+/dX9A/7+/A4w//38+qz3dP/7/0b5//z//67///8v/PmA//+bwzxLl///KrKbzv/9/1X//////bf7/wAAvY30BgAAAOxJREFUeNpdkNeSwyAMRS0JMGAwuLf0ZHvv/f9/a53MzpjsebqjMxqVKPojNhmyfN4k8UgUYriVStFJisjwITQNI9BjPXVWAvGwh2kv8+XMkgYAFaiYKy+x6ttNuXehMtbT46sQQ/+E8ht0oDJybtUPxbqoP5jUEieF2l5vRTGml6+7bJ7dTyr39rSqb/cxORB2dTdC7MZU1FtkjAWzpF+8iXq3Lgax6oDOww2BFs+fYuQ9VVA24V0EqmR5W1WtBIXhD5ONhh+ysyV24Jk5+u4Fli5F5jQQu4yOSXjqSClpuYn+E5srnvMzM835BdqkD1Tot+BtAAAAAElFTkSuQmCC",
    "FLA": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAFsiq8LZVUHS3EOV2x1lLOEm7iOpsUQdkkUSIQ0Z44AWk8FJTITZmhReKQADCYINFISSEsJR2YAaDwuQlhNZoJJcpuXsc4GEhoPHCoWIzIAJUIBKlEBPVkKdzslXIZGXXWLor0KHDICIz4MJkEPPDkfMUcANk0POWYEOHMPOnoARFwUU1QeUHEeYIAjNEcnPFg5TWQ3WoIqan8jclMlglRPbI9fe5tMjn5ShJhrhqeswNgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC5yFI1AAAAQHRSTlMA+/38/f36//7++v42/f0Vd4zS/EeP/f8LFRtPcKn+9W36JkQ5VzSOlcP3xbzM/zBHV6/59f+rxf//2v8AAAAAe2hcfgAAANdJREFUeNptkMdywzAMRAkQLCIlxaruLd1OcUm18///FXAmtjKW9sDDPmIXAyH+NIgfnvJVT7Q0nkpyJCPZRle5pUA6UIxeMsHnNponFPEMdnRNOC0ixPcsiy+qJHGaneH3h03opZfdnT9MEt4CWa9JeAtr6YTyGaK1Bfo5pE465cYncmML7z05V9cKNGizPVdN/dvBgTFaKw0B3v5bQ7PFgjAD637ZoEUKKtVqCWD6xsCiIXvOqYOrv6rdZjhoyEilyphjVY4uL3G9/IGqHIoOPX7ed9niF939DBYjmE0qAAAAAElFTkSuQmCC",
    "FW": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWlWibWaBqSdF5kZmeaeGDtq3jQr5ZnSzlwYldwZFm/g1edjoD/yI0AAABISEhVVlf4dhgHBwc5OTlkZGQoKSkYGBh0dXaLiYgoKCcEBARwWUjwfCnyhDUSFhk8QkaPalDsuZN4Zli2eEzLiFX/kTgaGxwYGBg5PUFGSEpSU1RkU0aQkJCllYjUlWbsl1j/o1oKCgkMDAwTHCMbIickHxsgICAnJyckJCQ/Pz8xMTEuO0Q/QEBDQkJJSUlXV1dWXGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACzD2bWAAAAQHRSTlP//Knszf///3yr4M7/APv+/fz7/f7+/PwyJ/36+RP///+F9PL/K0j/k61s///4//9Orz1WNUt5jGvHlF5ee8z9H28nIwAAAQFJREFUeNp1kedWwzAMhd3JjBTJM2lWm3Qv9h7v/1Y4lECB0/vH1v3sY+laBAcl9ouns0UajP+h8bB7Oiq25YN1f9HVqheGg0G4KcrgpROl7rZBaTvxvlerHElGi1LuUOp6VW2LPM8BLSGQmXnkXt/ArtYil5BpmTEZQqtoLgJgBGXepyYjUho02CUZRHAikvUGlWZQjEpq6Egl4XESiAg081JJVMz+jl/jGKNd80xERhvlj0wRj4QYnA+/5gKyZFgrk8WxaPk+q3awh9AwxKPaD5P1SZPGPZOVcBHdFP0qTJJk2583iCXcfb76fH28KbrDhfuO93Lyk7xrzw59ym99ALlEIOMkcAKrAAAAAElFTkSuQmCC",
    "GSO": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUBAAAWFhU3NzgHBQlISEhlZmhWVldLOxQvHEsYEwQsKCpWQxkbECwlGDEjGwgtIw8rJhhHRDowJg8mHgQiGRUxKBstJRVBOitDPSsUDCkbEwIcFwUeGA8mHQgmGxIlGw4uKB4yJSE4IV4+P0JfYGIfFgIoHwgnGyIpIAs6Kyg2JiY9MA49OCg/OCk/QEJIPCBFPi9DO09VQxlMQCZVTjxeX2EAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACRQ3uPAAAAQHRSTlMA+vv8/Pv89/wJ9/j69hZa+vVrOcaXtNb5+zWpzl6y9c/F//79QmzHM1Gj8aba+2+r/89zvv0AAAAAAAAAAAAAmsET/gAAAPNJREFUeNpdjwdyxSAMRFFBBj64/d5rem/3v1pkO8nE3hlGzD5WQsb8yBfH2tTHwpuhiuQm3vuJC/WATJ2L9cv84zo6d9/PuOQISlzsSW/Ff+TXLgFAFYCSW/fH7U5REaBQPN30iA9OERErcqGfylMkVRUopnzwxc0SSigZKG7MX8pv59PcjCktoKz2SxjfyaxxVFu2TI+vQIBYlQSfb6TOVRtjpIB4BoZnDAH1ieCka8qMViWCVrSSCMhTN6wSdb6sXMQK20uwrLmWrLQzNmLggAEZz2J51aDxAWcP2SjLmtOUbHdYzG5/F3gftX4jLXm32Tcoqg1y9RSiiwAAAABJRU5ErkJggg==",
    "GVL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWXblrf4udqYl3Xjh1kXGCgZyucoascITVhNTGhhlcEGkM9Qko4SGpNQi9KU2RhbYO8wcrUeSXHm07syYkAAACKVkdvS0duVlIVFhdaRk5paXOSUTlKOkd0RDZ9g5E3OTwuNE1TU1pdYW9zeIcZK08zNDhVNjtERkpGTWRXV1tSV2poanJuZmdycneLTC6VioeQkJempq4dISQoKy0wKDkhKUY2O0JKTVRPTVJPUFVXVl1VWmNTV2xuW1dnWl5nXWEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABPSuugAAAAQHRSTlP8++f8p/f6/vz6/0b9/07//f3//wD7+/oD/fX7+/v6Jfxxsvz8Gfk7/vn9ps39/fr//QwP/PwsUW5Th3nMmciqg+cAgwAAAPpJREFUeNpl0EWSw0AMBdBuQ2AYWmowMwXsMOf+t5osxo5T0UZSvYV+ibC2hHe4aKek2xlph0DLndHMnDzT/tNfjyx9/CHYMvAeKPRTjIeFMotw2gy2fbqa82Zu6j+/lCo1UD1KePQ10Hg5LV1K89ro6HWrvUf5MOa6PosjV4WipWBcFxF13zT920pltRD3hDtCXUXmdJrayMEQTNwTblzirEpiWwRg9XK6Kq+jBFACOnBr9hoR+LGjALhFECX6CIi2QzYdhQ5wlNIHAAttyc9dQpYRYwIWIMyA80O27P9wwc63Q8gvO088vdeQvKmPrF//JKr9pMrEA/0BCegpykpVfoAAAAAASUVORK5CYII=",
    "IDH": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAACJiYnp6OgVFhZ1d3eVmJg3OTlIRkbY2Nj4+Pi2t7fFyclYV1dqamqlpaYnKSkkJSUsKys0NjY6OjpKTExTVVVvcnKEhIScpaU6OztKSkpKSkpZWlpWWlqBf38cHR0mJiY1NTU2NTZFSEhDRkZXVldgYmJwdnd8gIEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACIWBj8AAAAQHRSTlMA+v0I/vpJ+v38/v3//PstE/g1x6q1o9b4hoXSeZD+I1x++1Bn2czR/wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAuyuIwgAAAM9JREFUeNp1kAduwzAMRc2lvbyd2T3uf8KqTVwkbfIJESCf9Cmwaa5E5SAfpbkhteMF3g//AY0RkhHOf8HLoD/14h10l91OKUUD8zP72Kta0a9RQjwmiQwuwrenkZVlsABonEML1mMyCddxJFYn55N3CKaeemF7Rg/etsbUtiCg1AA7nx9tEFsG1jFw4HjUKN6dhilvbWyDDmH3pmtunUFUP2icp70qRINsJ+6JKO+neTwZrh8NXvS6P7paR9YLPDY31ZXMm+aenvq7qLxeFF/0lwl07SX7CAAAAABJRU5ErkJggg==",
    "IND": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWPlJuxSjScT0XkKDBwY1R+g4rCxMgAAAAoKSgyMy/TKS8ZJChNOCvmJjBwNSwLGSGQNy4LFhywNi8mJijONDI0NzoYGho3PUJxQzA6QUdISUdSRzRARUtUU0+VVEWwLi8xNTY+QkhyLSRpWkxjWUqPRjWlpqraHSoSHyEzP0Q6QkRFRUZSUExhWU5sfIIAChQcPD0xKR4tNTw9QDw8REY/REg/REhdLyRCREhESExeUT1XVVFYV09TUExYXWJXZWwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACjEDZRAAAAQHRSTlP8/+3////9AP78/v7//v79/vz+Cf8oA/H/9E///JH4/xiL/tL3/v75BMhFOfys///7/9n/IqXB/3Oi/3eizoL/VSCR2QAAASZJREFUeNpVkeduwzAMhJ2mbUiKsoblPbL36N7r/d+qspGg6f0QDveBonAKBkdFRT2dzab7YnRKgiOod4xgAIDLfXyOtjM0JrheLBaBMPD+cURRstqURhlxuAoOP7sbpQzXSYe+L5t52Gpyx5MXaB1kF19xe2HcLEnKHjmRSZ1Jkv2MCDu0apZzRC210pKHlDGHMlx3zyjc0rlyKAFoyESuh0PiuENTsjpkskLL0M+GwFLfPkYejS4kC8OSrLRIpDXrvtVN7tGntQYYLJEt586Ry7ylCXpUYwoKGBGUAiEAle/kAYt2V5JsAXzk1R7einEcnYp6E5gLhT4UqCqRRn8dJk8AmFeiQkxTlY/Omx9s7n3xlUJU6Wv071P8YDx+TvP1uIhOyS9CcRwDLcplAQAAAABJRU5ErkJggg==",
    "JAX": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUbb54nJCXN194fUG0sTmRUWl+1zt4qOEMlTGIphrxdkK9OnMixq6q1vMHCuLMGJzsEKkEmPU09aoZXaXVCco4AAAABGipQZXT2+fkuV3B1lqtKdZBOiapyhJERN08iJisvaIlwdHmLi42MnKiQpbISSWkJW4lpeIOOk5gFJDcNNEsKNk8KR2sKR20SU3gxQk8rWHE4d5tNW2VIbYZpaGppqs+wtrvp6OgAEBcMJzceLTkALk0ENlMCOFgRM0cPa50AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABlLpxNAAAAQHRSTlPv9/rgp+3+8mr8/fv+/v9rO3y8qrIAEPv8+/v19/v5/vf9+vv7jfn7/Cg1TqX9/f2V9vv5+/v49gJI/Ulvi7L64WLqvQAAAPpJREFUeNpl0cWCgzAQBuDgUFuFCO7uVu/7v9X2wC7Qncsk+S4zf4A8l6gzyuIK5iPLD9Tbsx+VV/qgR4crsztDGdltTVzk4JKDOT7sbKda0QkHVmdDI6TpEelLOqlNGHadSZm5jXhrQZcQaZFHUebZCLATxRMl8jGzRx46tn4QDA6A4D6NkWjX9wgh9YwQ2kG1xg/gT6RZ5vWLHpq80TULSFvAwGqiClKCwuKgNApp22+I7tLfv3ulpgA0tSjavie160Gdr/9WjrEEbsxDc1uP3ruE8eM5DUWRRZW0AySu6iev8bJ7Ynkb9qL8T170yGe6/JOZUn/1/qwfJxIrmDAi5ecAAAAASUVORK5CYII=",
    "KAL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVjIzhrHSdYM1hUISVoL0icIyKXNkmdu9ZAUGV3QWNAXoNdWoOTHCaNM0UAAAD5+vstV4tVeaM7Y5RHa5hphawXSoMxCwgCNnYPQn5ZKEZcNVpaO2NPcZ2qzOLG2+nR4u1ZFiJVQWqxyN280eMPExgSGiQgToY2WIVcgallZo6LpcQxEA4nNEQqOG4uRmRRFhtWGyFZGzNRNFluOV1rf6l5krUeKzsAIUEAJmkeUIYzJFU5Q3czWYE+Y41IDRFREg8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB+lbciAAAAQHRSTlOXW+wpuG3j/lX7rf+YvAD8+/79/P/9Cv3+t+z3/v37/lD3/f4EDvvR/v3+Cin9bSw3lNv2//8iM/////+y1SIaFLrOWAAAAQBJREFUeNptkNd2wjAMhpNAoTOWdyB7kIS9u1ve/60qm5bmgt/nWDr6JNmS41/RafKCt3OFrAfW/CHVH6GeFLrZx051UXYo41I4KnNCEd/ddJFXEkKmjztRpCRZbjroe4qkfH+I0ZBi2eug7QxDERCrJOw0nOcphoQFKWm9XnVGVdNw3jIWCWZOAAxkvbJoIiF4AwgYaCq5pNAGEXxZ9Cy11vxIBTUCLOI1W1i00oF8NX0YhwiwVIOUlUX3Dadc8Ago5TOAz1uoYfH7w40Zqui71Jh8jq9fdrgdYuzg+iMz3PGycHRUHidJnCtfjYdpmkD2j9z9GGWS1/sw9MKBOqMfvA4jHJvEWYcAAAAASUVORK5CYII=",
    "KC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVoa22Qj4/osptvbm6lhHaXmJj40sE0RExkY2RTWFt8hoqCgH/0WRj/mGrAv8D5xa4AAABpZ2enp6e2tbV4d3eVlJVXVlb8/f3JyMmIh4dKSUlWVlb0hFFJSEhkY2OIe3Xk4+QpKCkwNDX8djpTUlNqamp3dnbU1NT0eUXyjWIzPUFzcnLtqIwcGxwiIiI7OztERERJTE1QUlNSWFpaXmFlX1xyZF9naWl3dnaIh4iIh4eSkpKkjIKyl47WlXr9bCoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADtBuICAAAAQHRSTlPgZfw3/+b7/1ur+6j/////APv6/fz8/P3+/ftQ+zNv//3+/f0vipT//P//b///BA0ZT2aR///+rKOP2FT+9f/8r4RWAgAAASJJREFUeNpF0FduwzAQBFC5pifc5bKqS7Ykt7j3dv9bRY5leUCQHw8DDOgwdjRAANAYlZeEe8yRMYcxFsSY51JIrmPKo0hrHgfsTiyTSsGEK0iUIKGU7LMHTWWkElLCgtLxBLmd1TRbKyWUThpQNkha6NXkQ7f7M27aBjSbqxar8k8uFZ9jLwXzXhTOx2LuPluLMB28nK6X4crzwFqwzxnL9vWSyEFKyVdK8dk7L2t6O3ltojAdD8NiMCibTk2OBLltlT9hh7TebGA7reh3hCgQ+1xzzpF3UOwDt2plHIXW9C0Mv6V8tF/RKIpKQi4IdW4pktw8aMfRICIRcIMStJT4WtGBTFkQobgdxNAYzKoZh30WBK7b6/m+P3fdoL/r3Gb8AY1pKWgEEAL2AAAAAElFTkSuQmCC",
    "MNE": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWaqrJqcHPG0tdhdH93fYR0f4Zie4dygIJ8kJmChYWLkpUAAAD39vVXZmwVFRYnJyfO1dhGRUV0ho2XqLAxZm5GTVBTVlhZYmZEZ3huhpBtiJOImqQISVAEZkxOanloZ2dpd3oOU1g2NTUxdHJUXmVTcnJSfoZjc3tqfoR6l6WBk5qou8W7w8gNPlgdYWMFdEkYiWQvOTwiSl8nTmQ3WGA8Y2lJVlxMWl9FWmNWa3VGbYBWdXpaeX5HdntfjoRcgYcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACjmDKNAAAAQHRSTlPrV/6mdJrBgP9ciwD8cgIH/Rav8/wwLlD7z/Xv/f7RLnb/Df9Tlf+Cpf/x//v/////Jvn/pc9UYX6S/7fH/9f5lGW8mAAAALlJREFUeNq10MUOAkEQBNBZHKZ7fF1xd/f//ysSlsAFjtT1paqTJvRnyH+IM8YoZYxTWfGOXH6IqVArijr002SaeMbv8ndrWQBtaRD7UvNMeWezVfJJtiNRgOgJKJQH8YDLaj19Dd4WbQNkIiYaTHNueu0onvl5K+tiALUhjIYQ3OOL7SZF/NwiMFJjRUCHkaIsdbHTetFuLAIncH0REm9lHYx3dXlOLEPsO7bTR8wa6+hkW60//vBrHp6vG/CNU6afAAAAAElFTkSuQmCC",
    "NM": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVeKSQoYHE5XV9tZlYgEhRPQzJ/j4CUNzeooKDTuI/37cAAAAABLDsAIi8SCAkIN0YCRFkDKDMCOEg1R0VsBw9wFRhoZlYBN0kAFBcAHiwBPlEyKCo3OTFdWUtzHCCVioSnpZADRFgEQlYGQFEDTmQEVW4NUmQsHCktaHk8Y29ZZlxZc3dEeYpkbnNwdWWRQzqQVEmLcl6JemGQg3GheWW3uLDl1qodEhUBKjcJLkEAMT4ANUQAPVAAM0ICOUstDA4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACzpS9mAAAAQHRSTlP/tPv8///9///x/wAnFP34+Phx/v79+q8CFUn8//v///8wj6j/hbP/1////+////f///38///0/9riFRs8gsD99DmC4QAAAMxJREFUeNp10NdywkAMBdAFEgLR7nq9zcYdsOm9hc7//1WYITNBMNbL1dV5E4HHBJMBvQcdTIK/C5BH0PE6HTJgwzQdU0xdzmuNil/JYs67mBzXibbTw3Qb3TdMuSsU0UYTJdwck3AU1+ZmNFeOwOSKKlkmJFl+VsUe01Weo3ihFzYMLh4mKenIkq/EWiolJlbQcL753sxDWjBM0D72TRZnpn9qv3wDwO/8rGbrj44PbwTg1XbW+6/P1KrvFCuhWXNUQuCtelBCrNd6pl8ohR0UkW8fVAAAAABJRU5ErkJggg==",
    "NOR": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUBAgQRFTD8yTcNESYUGTsLDiIVG0Putjmph0WtiDoZIElYRyZeUk6MbjCEbkyTeEf+0zW3kEHInD0FDTYUEhUaIEZANSJURjBiTyx4ZkzDmUDbqT3grkTwuEEYH0YfIC8dI1EvMUxGQ1NiVk+Jc0SegEOegEbjrz4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD2AnJHAAAAQHRSTlMDS/0wcCWP+/3IsEz8jP3+/fzwWhCZN29j//3///+gTNrH///X3P//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAaFi1jgAAAK9JREFUeNqdj8cOwjAQRLd57fQCpEHo5f//EBNQDk5OjFZzeZrRLMCsJKqjBNYUkU1fFK2R0trc2nLJmkNN+2JP9aEJUZanVF0rSvNsgchaKj62QB2Rc6lzRF2ItuOQP2+uGMbtYkfi+pLK3oWfoTGmvVeFe7RhRERRdXc5bTYxSBxQMzlPN+soiAgoaBjZdzOwyhedVQVj8aUS+1ZVYFH4lbBP+SHMYNhH0aDAv3oDG48HADqsOWgAAAAASUVORK5CYII=",
    "ORL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWUZV+YodhvViZyVnNmWJPckiGbby/T0ulnYU6GbFlVSQFqjMuyjVWdga+w1fTRhQo8lLiDdZPUiEk4OAA2eblXPxp3P3N4aThxesFsh5KHXQiyhA64hy/FdRTRfisAAABQibRPlLf0+v0YGAAtJQFud7ZGk8SNaAXzhRRIOAVWWKJSd62tptBTZ6tvgreNlcytdgT2lxEgGgBcSApnTBBuWAJyWBtvaat4eZ2PdmqLg4yol6uzueL2fhX9eyXviysAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADN35I/AAAAQHRSTlPw/lv0/eeg/qKrHf////6u/v7/DPkx/5H9/0uS16D9AP37/gIJ//9P8Rj5/v77//x1+AQoNjFP///u/fn+8f//4dh+8AAAARRJREFUeNpd0ddywyAQBdBFXZblll5ZQKh3yU0u+v+/ihNbjpP7AANndthZgA7xqBidlt/Aeasj+lqWYaALEf0jqn8c+sVC76f68vsoxIXqIAiPlZbuiy48GkFDPRWGqqA/lk8kS/n+PQwrQS3t4UyjcnoIlzbhZkHsN9jZVqxc3orGY9jtVI04ZCLVlKwtZWhjtQUg5FkWnHPTnU+2d0OHXlAdPmVOJtxMT2ZyVb9W0bYCR65dgMc9d9Mi23gD1VNdkxJUDTGWSZL4qhhoOb7HDBETRIaMxb51nYaCccIkQ23GEP0879obYqf463jm4GZrNJ64kpH5ft6BsXkBJRK3k/fmCPYqoqPV7Zf8UGO0f+8u+QJCEzSBpqsz7QAAAABJRU5ErkJggg==",
    "RC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUBAAACAwIwCQ41CQ51RkoWFxcyKSpQExmGRUxOCxNLChFINzg2CA1ODBRGBw9zNTuSUllWGyKIPUUyFBdEDBJMDhVKChJoHCRvKTCvUlyoW2LIaHI+Bgw9OjpXIie4h4s6BgxIDhRREBdVEBhYERlfQ0VvFB5lEx5kFh94FCF8FyJiP0J0c3KGFySOHSqRKTWUW2GbbnGMeXquR1KmZmupdXq5oaLPTVzdf4j7U2cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABYBkSmAAAAQHRSTlMA/g76/P79/fzyrv0ncIn++f3//xku2fz//fj/zf///UZWT4ai913D+2/P+/m++fX///v////9+///AAAAAAAA0wN3LAAAAOdJREFUeNpdkeeOxCAMhGNMJwmkty3Xe+/3/i92oER7Yf0HaT7ZMzZJEhU5ybVSSpMjOc3brrellLJvI5CpvpTUcMYAaJEeQKpF6S45LHV/QPVF97F/YLMcHqoWswzF8/fP1xv9NADDxIDJzUxuBQpQT+9WlF6dKGzH6nQJQMjjNaLSSOeRXIL+z1df1Qm58Yg7n2UYijxKnwuPXn69H91KtUZCjL6B70NCbtddBGVYi70GNyfSFWpQBtFMjBm30+t5mXequHEdlRbb6Ly6GCm1uwoQMYsPr4K20VlDjj4kIXfnZ00s/gEWrAx159uJUwAAAABJRU5ErkJggg==",
    "REA": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAABFKW0kJieFd6mVibRKRUYuJTQ6J1MyNDOpl8ksHDxVM4xWSm17Z6Q4NzZQOHdCQ0NGSEh1V6a2qdDDuNcXGBotMDA2ODk7PTtAMSZFNF1BQkpBQkZTSWVaWVttV5F1aZOalbUfJCIuGkcwLy8+JGI9PD0/PUU7NEE+Qj1AKV5ARD1NTlBeRIVMUE9XUWNoS599caCagsGfoLihkL6rrr/BzMne1uvj3O/p5fL9//sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABzC17TAAAAQHRSTlMA/A/9/ff7/Sv+/P3z/v37S2L8//8EG0Oi/fc6g9j9//z/CPsg/8rM/5v/mq39q+j3//v//////////wAAAAAAqErMRgAAAKtJREFUeNpt0EcOgzAQBVAGN2wwvZcA6b33+x8syiZSjP/2SVO+Yfwy9YPAtwxdzBEhI1NLY1IUREuWQxmjB83EqgSYAUBZDRaR1rui7uQ5g5l7gXn8umHUia1CDeyeOMLy4kGjkCPkg0cI9a1wFKqpHcVxj7FNa4WSzeTMbVtKtkrUE30a8jBERxYM/krnwN93BItU04YLGMFS22/msrWbGfrq81xf/Nf+5AOmMApcvrH0uAAAAABJRU5ErkJggg==",
    "SAV": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAABoZmaKiIlXV1V4dneXlpcyNS5JR0eop6g6OTpWVVVFRUUkJCRUZU8rKCg3QzFUVFSvtq/ExcYWFhYcGBghKxtIR0dqaGn4+PkbIxVPTU1ZV1hXVVVta2zW1dhlY2RpaWdgd1t2enSIhoi9v8IDAAAhHB4lHiJCP0FASDxQT05OTU5aWVlbWltEYz1fal1gXV1iX2BgZV1wbnBjZmF/f39ve21+gn+AfH+Bfn+Ah3yEhISCgYEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACLIuabAAAAQHRSTlMA/Pz9+v3++P0RVBoG/vz+Of/7Avz7LJH//kaRzaz/a9f/xnD9/f////9woGO0/dqI5O05W2Oo/7L//0TeAAAAtm4DjwAAAP5JREFUeNpVkVViw0AMRFewZGY7hnCZGe9/rm7bOIn1OU84EkKIIBB5ssb6ygsSMQlPYlUDKSIN8DRBdykmTBQVSkf60z9GdNK/EMHpWVHM4tAeo0flJToiNYtvw+cJEa/pwn+Pw3AVpth6tfW9PbLrFRt4mxtupDRANNjrcWJ+KTPSTTN3elkqxR/IY53PHF6Qm1YqDSglcj+iLyyUKuOYWaILydjtSLDhiACRDKauBABht0nw7bKlZHAInSsadB38owohMy6bJDg7DGx8e/Dwr4sizdtzkxJX+7sGA7ofkJss4/u285YHtIAHX1jI5lvu8ulThP0VkiXctBP5B1NWD0Lt2va7AAAAAElFTkSuQmCC",
    "SC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWhNU5gW3J1dIh/kqyOIz+OeZCWsMjGCBvo7/YAAABRZ4mtuMeXpLYWFxhnd5VXKE5uJ0nDyM1dcY+IlqoTOGdzgph4iaIqNmK6xM8lJiawIzgySXBTYHGyGS8vOEI3UXhATWNETl1SVnlvOVpuRGR1U3GVFzOQKETV5+8nNjowRExOM1pDSExVWXCKR2KWrcPIGizYIzLN2eQdHiApLloqMTg0MV0/XII8YoZBV11JU15EUGBebH9ZaIJ9Fzd5QV4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC2e+R5AAAAQHRSTlP/ytf///n///8A/P//Bf7+/v76/v/x/v7+Cv/+kPwy/49j/fz9//7/+RYt/zKv//7///0J9yf///87W2Sqwf/9+/kWkAAAAQtJREFUeNp10NdOA0EMBdClY4+nl+0lPSGk0Tv//1fsEoISJPxgyT66kuUIgBdN47VONNNd175pCg4AEcCtYYRCBAzojTcCiYkf4kELxljC2MkN6SRhiTU7QmtDICJmyTIKhLRLpSYna/Axx7rGOq8pt2FLvDBePMVSKSkHYhX6ubGiuyOCHqLpT7KJHA5klC3ZlAlE7HXkX9OXNhG7eayibD1enq2KtOc7SgGq4Z1zsYpVprLNxeC8gm7bntHW0Th2sXxQZbYuhzeefy+3NBuV0jmnNqdSTOke9giuRmWL8w8xvbQVHBDMFtFkPGo/8p7CH2qDi88+vVW/8x4BPOP13nRA/Jj/R3AQgi+gUx5EHxViLwAAAABJRU5ErkJggg==",
    "TAH": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEU2LRsvLSNFOSBfXVRziI1lh50yLB5USzVVanGkpKSTudEXLkI/QTo/eaxANB1HPSlBQDNKSDlhUTJPU0tYZGRFdZ52gXh4uPKHckQAAABqVzAyRlZTSTIZEwgpIxZPZnY2NCkGCAo0VXBJWGQTJDUxJhNIORsUGBsdOVIhGQouJxgqLSs8OSwmOktLRjVZUjxLU1FWirgLGCU9MRoqS2c1YYhLPiRORzRDRkFOWllWaGtJbItKfqxXl9Brmr53qMwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUCRA8AAAAQHRSTlNc3CfgqvQbWZ7//P+8/0XHL4bPP2z/pv3/APn3+AUQ+vv9+vr4+vj9+RMv/SL5UPL5+/sc/fz7qvmJ1fv6+/P6oCBvYAAAANhJREFUeNpt0cVyw0AMANA1hcpcS8vmmMOc//+rpoe2Wzs6SfNmBCPiGzGwuVERI68aZz2/SpUnEKPpFWK7AyKqDevT05umjhUG0z7xW8J8ovvEyXpY8Az3IusQp+NxImu806IzK7NyJygDTI8iGBUmsQd1Wa7Z1FFZJjndDn6JuUJJChRWUkYAsfc+/yHb1fAtQFdxnEtqGw1fWusCAFIt0lbH3KDXjzSSTahns+N5D5/EID5pQ7VcYijOpxqe/y3/ODkk6mYhKvc0vO+ePPLEblv4jP194gs0iDBks/FfEgAAAABJRU5ErkJggg==",
    "TOL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVdamCdlmfY4uwuTGhSZWaboZsoTHJpg5QePFovR1oxWYErV4NNhcKCdzfltikgMT8lNUQROWtIZodMbZV8gV2Kf0SZhT2Bn8DeukLAvKT/1BsAAAAMGCamuc9nhah4lLFEZ44wWoo1ZpiyljdUc5eUpLeOqMUTIC0VK0MYNlMpTHNOZ3BMd6J3d06CmrWcscaljTcNFBodM0shNUYoRF0nSWxveGp4gmmXiEO4olOzxNfLoinK2OUWR3snSW0+dKwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACVkGLSAAAAQHRSTlPh/fzssP2Y/2JYoOD8/P4lHf+VyvH//f////8ACvz+/fv4/f78/f0SL1b69vj6/v78BDErZ4v2/f3++/z79mz/Rg6OcAAAAPhJREFUeNpt0NeOwkAMBdCZSYOlbK9T03shvQH//1cbrQSbIO6DH3wkyzbAUx7hW10d8E3AXxn28eku5YkiE4zvEYAvGB8mJC65JbPAhR7K1VaLomJBBICTAcwsbPj2bKwXa/iGAT7MYQe1sGmFN6fcsHTTzDoIh5991pAZ4YdzDNPWDrovM4NyviYzMloFfe8kRQO6Lix99U/he8ciZteSJIRlMSrcK5Wxwo4biyXcZn2KqHRdXn2dmpwllCKnR2yMjk8XYnTKSFOHI0GpVPneZaDXjyh1EHccbtufuju7a0M5F8+BqGMQBD5ZPEr1PVKqpQzk1ey/v6b9MieiPj2KAAAAAElFTkSuQmCC",
    "TR": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAD6+/vPycqNmLazus54iKwSEhPn5OQiJjDj3NgwOEpYZ4iVpMXL0uJWYHybo7rc1NJOaJ1ne6ehrsrp4t4aIDAwOE01VJRMWXlIWoNJW4Rba49lcZCBlcCjpre0s74RFiIoLToqMD8/Tm41TX4/UXU7UoNCSFlCTWhKUWVRX4FEW45TbaBpeJ1wf6OGjabEvb/AvMHb4OsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAwT2UyAAAAQHRSTlMA/f3+/PUD/Rj7O67//Iz5/v/+/f0cQf+aucHU0v/+/xAhKIzRoNdJbGGd///93PX9//8AAAAAAAAAAAAAAAAAMpHzvgAAAMhJREFUeNp1kMd2wjAQRTVFkiVL7jbNmBRIoSSQ//+4iAWGxPZbzGLuOTPvXCEe8qHEROL15ziIYob16yjaOQN+9v5/3dRCSTTApRSibu5AJY73NkUNHpyds0v6OnM02ucUEADNfJjxDZ0QzxmXugrLksMAeUMLxpBjgfBT5GCySi/72rRpySB14AkqWm0o6nvYVbJIL9n1mf5eJvHLY3ul3gqUOQFtxcDWV4Z8QIB2KONZpl3KLKMRUU+hCbhxv1aitGLK/Z9rv4PSCTI1EebIAAAAAElFTkSuQmCC",
    "TRE": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVxJylnYmNhX2BmdoJkiJuYHyBrGx1LTlCDXmC8wcQAAACHh4iTlZdzd3poaGtMSUtTZG4RFBVuFxjEyMkXFRc3OTtNWWFzhY6do6Wpqqu2uLk1NjZQGRpSNTVGQ0NPUlbQ1dYiIyQuKiwnNT8wQ09JKShJSEhVZG5pS0t2laWFHB2ONDUMDQ4KDQ0YEBAdGhwSGB0VGyAYHyMVHSMfMT02DQ4xHR0jHyApKCg0JCQ0NDUnPEkzQkw1S1dFEBFWIB8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD2K9Y9AAAAQHRSTlPg3qf//f20dP//Af38+/z4+y33/0iL9vz+/P12//uG/f8vz/bv87vS+v///yxBd4KyR2mC93HiQ16YUf+l1Ti3laqPyQAAAONJREFUeNpt0EWSAzEMBVB3YMCSjM2Q7jANM+f+txpXxal40d548ep/S2a8/9xzznphkj33U4JW8T6aoC3Vw5GSyzABeQFCzY+kEb9OCSiwJSxGsS9M8yKaursCREwJQSzuPC2AMljNZogAKiWC7Jd7eiQU2TW1QKQEAAxf+In40zq92o5EK6UQROuf+Eycm4vb+bd7xGVU4mfyFN9MpRKSXCUN5duZDtptQFtR78f7nTFjFqSWf69L2cja7EzdNJvPsJCxTeRGgBzzErsqJG270na2dEvLaKBDeqfVoPqIdfjP/6CJGt4OKWB5AAAAAElFTkSuQmCC",
    "TUL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVqW2eUY2xjZWweESqSl5zY3eEnKyxOSk66vcTFpqg8PkIsNkIzPkw7SVk9T2JyDx1lNkFaXGJ/e4JzeIKGfIikoaKxsLIAAACNiJESJDwXFxhxeIQOFzAmJidtKDWlpq0xGC56gowyPFBNVWY6SFtMFihOIzRcZXZ2FyV0OEOYm6IBByQcLUYoLTRIRVdwMz52RVFpaneIVF2yhYzJrbHU1NP+/v4zNjolNUdQNkhCTmFXVlqFJC+UlZ2qkZmztbkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABEHtUqAAAAQHRSTlPj/pf+qf8LN/r9LGGlm///m1ig0/9/0wD9/gT9/hD9+/z9+v36//3//f/8/fwt/f//+/7+//3+KsX//FD4/f/xm0CesQAAAORJREFUeNplztWOw0AMBdAJFZZ5hyHMnJTb//+rrbRSkyb3yfaRZYPfWzbmZWU+DD24VYfOskW/ep/TJrjEhttVhM1oS9ckcTsneZoS2+eish0R2Ht8T0xXp1gpRYgiOr4jzGCeG5JSKtPl9JbVaJpEyJDuYkL489yfE4QQtdl0Cwur8a4U7hYzKtu1hzwvlM/jN/DhjWHg+5TunIAE2YhMLeTfPwoKeI2I9eVAL/4xbGve9lEU8VLj2kBbeXxt6qKGvCijAnAwUJb6XJwg/IKQxLCCH6MPs0emOwi6NkkdgMj/8A9+qS7c/O6NAwAAAABJRU5ErkJggg==",
    "WHL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAC2trYFBQVHR0j8/PsnKCtoaGiHhoYVFRaYmJjHx8gKCgqtq6lVVVR3dnaZezoDAwM6OTmUiHDT09X+xTMnJydJSUnytjD+yUzn5ub/99UTExMWFhYYHChOOhR3aU2HZRnDva/a0Lze3uEODg4ODg8WFhYiIiIzMjI3NjZAOzFFRUVZXmqMayGAc1uenqGsikK0nGagn6CioJ+7sJ7anRPDr4TyrhX/wx/xyXD/2W/q2rnx698AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA9XlkuAAAAQHRSTlMA/S75//z+/fr+/vn+/f3/Qv/++/+l0f///f+m2f/////9//eq2TzMqs7/pv////v///v/+///////////AAAAZchcgQAAAORJREFUeNptkUVyA1EMREcjfaZhMtuxw8xw/3MlXqT8x0lvXz2V1EqS36QTRFanyZ+kpxZXSjjWHMOM81IIoZzymI0dt9H8EbRW3m74yGtcwYCG+5Iss34bS6IPc1xXyxng/A7s7oDOfgYN4fktSLMY1IOoD0hKA9S1XcAcySIzEcqlpvb94/rKM9LGyAhBbql7rQKTe0tF1oQZTkVbhdlFQVy6k2hDyfjN+qtasv6zyI2JD5vCU6GJXnrSi9XtdNRGXgrnQYMQINS4xcxp4JYpDyXPjps/Fwo4ADb/vaVGjpeR8g0QBw5kCeHtCAAAAABJRU5ErkJggg==",
    "WIC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWcm5ucscHBv73f4OEAAACGiI2RlJk2NjWkpqqxtbnGx8mVpLHR1dkZGRlxeoKChYhHSEhnaGh2d3h4hpOKmaZKS0t3d3e3w80BWaUkIyM1ZIxwc3h1fIMNQ24KUo5XWFpNUllpa2z6+voNY6c3VW5YWFlUbIJPdJWOjYyTlJWUlpmyvMTm5+gAIkgvQ1QqX4xDSU9VVVVcX2NDVWVcaXNebXxNeaBrbnNqcHZ7foF+gYRzjqR+lamDgH2AgIKGiYsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADXQNE9AAAAQHRSTlON//3/APr5D/f8/fz6Av/MGUuM+v4odf37Bv/9rP79RPxj+f75MPz+k7vT///99///HIX/q8///8ibq///T3ur7OvLnwAAAPhJREFUeNpt0NduwzAMBVC3NalpybK8t509uvfM//9VG7hNAKd6knQIkriO+3dI+YLrV3J4u87hFlc173nzD3XXaZr0/dspfX6kkzQPt5SMyQec1NXltIz9MekC59X0PXbdccMI2mdqljzwyLhhACicplRzmz8SEpl4NpDfBRSZ81A/5flicU8ZpZwNpDcXHFpsr/BGnTMuC5BsNdBSS1ZAAkxKSS1nhZWi+Z212nLOE5WwZCOECMNQwddAHpXM7r+sQtR3MTUk8wbKxJlVgHQXkeynMCiPy0fYkVtUSI1HTADaO9Jsn42vNSACgDlNPvOiAGB9jND9BgU4FeMCyLozAAAAAElFTkSuQmCC",
    "WOR": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAB5hZiMlqUxSGhseItHWXVSY3ukqbIWFheCjJzP09olO1lZa4QZNFixucQ9UW6cp7UnLjgnPl5ecIrFy9QuMjq8xdIaHSIRLVIoMT4lNk0lN1JHUmJXYW6CjqCNkp4ADTkcISgmLzwzPEonP2E8Qk0zRFssQl5JT1hMVWJZZHVgaXRgboV9i6HW3OTw8vUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA0eR0wAAAAQHRSTlMA/f3//P79/Ab9/tL8/vz9/jL1//0u/RL/RpSjiYj///8fR13/TqrPXH60jP////8AAAAAAAAAAAAAAAAAAAAArq6uoAAAAOxJREFUeNptz0duAzEMBVCxiarTPe4lvSf3v11kwIOxg/zF3zyQoow5522/Y4DDoVQJ7/YLc8ndOAz2qwfoeyydqm+Y6GmEhitSpVRhUwVfv0708TNQwARwapACQFB3kWVVKQREbGRgDCgNTkPvY1IGBERfSjDow0TtPdUEUDaiPH6Kz3k5kXHk1cMRUcQGj5bcTB2oWoZ6JQQWfTeTiaDIzLKqKYtCnMVsLAszkc0dCcvmilrqsgiDEAmltLgi85wt+HJGba0luSH3YlWP5XPlnOjMTdyWuFzimbZ/5PxepLIstuafuHWM66uRX7aHCupyTFrmAAAAAElFTkSuQmCC",
}

TEAM_IDS = {
    "ADK": "74",
    "ALN": "66",
    "ATL": "10",
    "BLM": "107",
    "CIN": "5",
    "FLA": "8",
    "FW": "60",
    "GSO": "108",
    "GVL": "52",
    "IDH": "11",
    "IND": "65",
    "JAX": "79",
    "KAL": "50",
    "KC": "68",
    "MNE": "82",
    "NM": "114",
    "NOR": "76",
    "ORL": "61",
    "RC": "70",
    "REA": "17",
    "SAV": "102",
    "SC": "18",
    "TAH": "106",
    "TOL": "21",
    "TR": "99",
    "TRE": "113",
    "TUL": "71",
    "WHL": "25",
    "WIC": "72",
    "WOR": "77",
}

def current_season_id(today):
    resp = http.get(FEED + "&view=seasons", ttl_seconds = 86400)
    if resp.status_code != 200:
        return None
    best = None
    for s in resp.json()["SiteKit"]["Seasons"]:
        if s.get("playoff") == "1":
            continue
        if s["start_date"] <= today and today <= s["end_date"]:
            if best == None or s["start_date"] > best["start_date"]:
                best = s
    return best["season_id"] if best else None

def fetch_schedule(season_id, team):
    url = FEED + "&view=schedule&season_id=" + season_id + "&team_id=" + TEAM_IDS.get(team, "82") + "&lang=en&fmt=json"
    resp = http.get(url, ttl_seconds = 3600)
    if resp.status_code != 200:
        return []
    games = []
    for g in resp.json()["SiteKit"]["Schedule"]:
        games.append({
            "Date": g["date_played"],
            "GameStatus": g["status"],
            "VisitorCode": g["visiting_team_code"],
            "HomeCode": g["home_team_code"],
            "VisitorGoals": g["visiting_goal_count"],
            "HomeGoals": g["home_goal_count"],
            "Period": g["period"],
            "GameClock": g["game_clock"],
            "ScheduledFormattedTime": g["scheduled_time"],
            "ScheduledTime": g["schedule_time"],
            "GameDateISO8601": g.get("GameDateISO8601", ""),
            "venue_name": g["venue_name"],
        })
    return games

# Diacritics found in North American venue names (French Canada
# especially, e.g. Trois-Rivières' Colisée Vidéotron) mapped straight
# to their uppercase base letters: the marquee font is ASCII-only, and
# just dropping these letters left holes in the name (COLISE).
VENUE_PAIRS = [
    ("é", "E"),
    ("è", "E"),
    ("ê", "E"),
    ("ë", "E"),
    ("à", "A"),
    ("â", "A"),
    ("ä", "A"),
    ("å", "A"),
    ("î", "I"),
    ("ï", "I"),
    ("ô", "O"),
    ("ö", "O"),
    ("ù", "U"),
    ("û", "U"),
    ("ü", "U"),
    ("ç", "C"),
    ("ñ", "N"),
    ("æ", "AE"),
    ("œ", "OE"),
    ("ß", "SS"),
]

def ascii_upper(text):
    for pair in VENUE_PAIRS:
        text = text.replace(pair[0], pair[1])
        text = text.replace(pair[0].upper(), pair[1])
    out = ""
    for ch in text.elems():
        o = ord(ch)
        if o >= 97 and o <= 122:
            out += chr(o - 32)
        elif o >= 32 and o <= 126:
            out += ch
    return out

def date_label(g):
    # The game's date in US Eastern time -> "FRI DEC 18"
    iso = g.get("GameDateISO8601", "")
    if len(iso) > 20 and "T" in iso:
        return time.parse_time(iso).in_location("America/New_York").format("Mon Jan 2").upper()
    t = time.parse_time(g["Date"], "2006-01-02", "America/New_York")
    return t.format("Mon Jan 2").upper()

def marquee_text(g):
    venue = ascii_upper(g.get("venue_name") or "")
    if g["GameStatus"] == "1":
        # Start times are shown in US Eastern time, converted from the
        # feed's ISO timestamp (its formatted time is venue-local).
        iso = g.get("GameDateISO8601", "")
        if len(iso) > 20 and "T" in iso:
            start = time.parse_time(iso).in_location("America/New_York").format("3:04 PM")
        else:
            start = ascii_upper(g["ScheduledFormattedTime"])
        text = date_label(g) + " @ " + start
    elif g["GameStatus"] == "4":
        text = "FINAL - " + date_label(g)
    else:
        period = {"2": "2ND", "3": "3RD"}.get(g["Period"], "1ST")
        text = period + " PERIOD"
        if g.get("GameClock"):
            text += " - " + g["GameClock"]
    if venue:
        text += " - " + venue
    return text + "  -  "

def crest(code, x):
    src = TEAM_LOGOS.get(code)
    if src == None:
        return render.Padding(pad = (x, 0, 0, 0), child = render.Box(width = 26, height = 17))
    return render.Padding(
        pad = (x, 0, 0, 0),
        child = render.Image(src = base64.decode(src), width = 26, height = 17),
    )

def abbrev(code, center):
    return render.Padding(
        pad = (center - len(code) * 2, 17, 0, 0),
        child = render.Text(content = code, font = "CG-pixel-3x5-mono", color = "#FFFFFF"),
    )

def main(config):
    team = config.str("team", "MNE")
    today = time.now().in_location("America/New_York").format("2006-01-02")
    season_id = current_season_id(today)
    games = fetch_schedule(season_id, team) if season_id else []
    mine = [g for g in games if g["HomeCode"] == team or g["VisitorCode"] == team]

    live = [g for g in mine if g["GameStatus"] != "1" and g["GameStatus"] != "4" and g["Date"] == today]
    upcoming = [g for g in mine if g["GameStatus"] == "1" and g["Date"] >= today]
    finals = [g for g in mine if g["GameStatus"] == "4"]
    game = None
    if live:
        game = live[0]
    elif upcoming:
        game = sorted(upcoming, key = lambda g: g["Date"] + g["ScheduledTime"])[0]
    elif finals:
        game = sorted(finals, key = lambda g: g["Date"])[-1]

    children = [render.Box(width = 64, height = 32, color = "#000000")]
    if game == None:
        children.append(crest(team, 19))
        children.append(abbrev(team, 32))
        scroll = "NO UPCOMING GAME IN THE FEED WINDOW  -  "
    else:
        children.append(crest(game["VisitorCode"], 0))
        children.append(crest(game["HomeCode"], 38))
        children.append(abbrev(game["VisitorCode"], 13))
        children.append(abbrev(game["HomeCode"], 51))
        if game["GameStatus"] == "1":
            center = "VS"
            center_font = "5x8"
            center_x = 27
        else:
            center = game["VisitorGoals"] + "-" + game["HomeGoals"]
            center_font = "6x10"
            center_x = 32 - len(center) * 3
        children.append(render.Padding(
            pad = (center_x, 5, 0, 0),
            child = render.Text(content = center, font = center_font, color = GREY),
        ))
        scroll = marquee_text(game)

    children.append(render.Padding(
        pad = (0, 23, 0, 0),
        child = render.Marquee(
            width = 64,
            height = 9,
            offset_start = 0,
            offset_end = 0,
            child = render.Text(content = scroll, font = "5x8", color = GOLD),
        ),
    ))

    # Fit one full marquee pass inside the 15-second rotation slot,
    # however long the venue name is.
    delay = 14500 // (len(scroll) * 6 + 64)
    if delay < 30:
        delay = 30
    if delay > 60:
        delay = 60
    return render.Root(
        delay = delay,
        show_full_animation = True,
        child = render.Stack(children = children),
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "team",
                name = "Team",
                desc = "The team you wish to follow.",
                icon = "user",
                default = "MNE",
                options = [
                    schema.Option(display = "Adirondack Thunder", value = "ADK"),
                    schema.Option(display = "Allen Americans", value = "ALN"),
                    schema.Option(display = "Atlanta Gladiators", value = "ATL"),
                    schema.Option(display = "Bloomington Bison", value = "BLM"),
                    schema.Option(display = "Cincinnati Cyclones", value = "CIN"),
                    schema.Option(display = "Florida Everblades", value = "FLA"),
                    schema.Option(display = "Fort Wayne Komets", value = "FW"),
                    schema.Option(display = "Greensboro Gargoyles", value = "GSO"),
                    schema.Option(display = "Greenville Swamp Rabbits", value = "GVL"),
                    schema.Option(display = "Idaho Steelheads", value = "IDH"),
                    schema.Option(display = "Indy Fuel", value = "IND"),
                    schema.Option(display = "Jacksonville Icemen", value = "JAX"),
                    schema.Option(display = "Kalamazoo Wings", value = "KAL"),
                    schema.Option(display = "Kansas City Mavericks", value = "KC"),
                    schema.Option(display = "Maine Mariners", value = "MNE"),
                    schema.Option(display = "New Mexico Goatheads", value = "NM"),
                    schema.Option(display = "Norfolk Admirals", value = "NOR"),
                    schema.Option(display = "Orlando Solar Bears", value = "ORL"),
                    schema.Option(display = "Rapid City Rush", value = "RC"),
                    schema.Option(display = "Reading Royals", value = "REA"),
                    schema.Option(display = "Savannah Ghost Pirates", value = "SAV"),
                    schema.Option(display = "South Carolina Stingrays", value = "SC"),
                    schema.Option(display = "Tahoe Knight Monsters", value = "TAH"),
                    schema.Option(display = "Toledo Walleye", value = "TOL"),
                    schema.Option(display = "Trois-Rivières Lions", value = "TR"),
                    schema.Option(display = "Trenton Ironhawks", value = "TRE"),
                    schema.Option(display = "Tulsa Oilers", value = "TUL"),
                    schema.Option(display = "Wheeling Nailers", value = "WHL"),
                    schema.Option(display = "Wichita Thunder", value = "WIC"),
                    schema.Option(display = "Worcester Railers", value = "WOR"),
                ],
            ),
        ],
    )
