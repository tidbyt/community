"""
Applet: SHL Scores
Summary: SHL final scores and game previews
Description: Swedish Hockey League scores in the style of the NHL/ECHL
    scores boards: the SHL wordmark in the header, one team-color band
    per team with its crest and abbreviation, the winner in yellow.
    The most recent finals show until four hours before the next game
    day's first game; from then on, that game day appears as previews
    with start times and team records (and each game flips to its
    final as it ends). Anchoring the switch to the games themselves
    means it lands at a sensible local time wherever the board's
    owner is — 9am Eastern for a 19:00 Swedish start, mid-afternoon
    in Sweden, and earlier on matinee days. Data from
    shl.se's public API (last/next game day, plus the statistics
    standings table for the records); crests are the league's own,
    embedded at 16x16, and the header wordmark is the league's logo.
Author: gomipanda666
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

# 2026/27 SHL regular season (Grundserie) season-series-game-type id on
# shl.se. The last/next game day endpoints need it; it changes each
# season (and for the playoffs), so it lives in this one constant.
SSGT = "qa98unlbd6"
API = "https://www.shl.se/api/sports-v2"
STATS_API = "https://www.shl.se/api/statistics-v2"
WINNER_YELLOW = "#FFD700"

SHL_WORDMARK = "iVBORw0KGgoAAAANSUhEUgAAABkAAAAICAYAAAAMY1RdAAACzElEQVR4nFWRTWsbVxSGz7nzJWlGM44tG5vEZFEsSCNsEDaxKAS7i3rbeJFNVl0UCoXuAwHJOBCbBrrwL+gmi2TjQEsQtAytG3+oRk5L/CFiarfEaSXLcizNaGbu6N6TVUP7rh944HmRiBgiyl+2fr+TMq0HClNGhRAgpADLsuC81XqRcbTp0y5zLF099j3/fvn7x0ulUok2tve/dBxnpd2+EMjU8el8dq+yUzsWQlQKkx/edl1XnZ2d7TFElJvV2kQqZX3LOR/2fO+3MAxfxZwfR2H0FzC6m81mIwi7JdO0kkxh5YWFBYmIhEgFVdOAgE6m89m955WXnw2PXL5KRGX4z1QAABK9W3Ymw5qN+h9JXS9GyDYL4x/U/4U2q7UJXdO+qDfqLYzp4vDw76FWq2kIwDxDJERcc92jhKbxr8+ap5IItwAAZmZm5HsJEFWjKMK+S/1jRLTK22+bW9WDdVXXf+iG3ackxaKmmxhFQR/obP/c64Bg6ookOYSMIQD+mLS7Xw0OXh548+b1ER80D4kIS6USEBHi+082d2YTyfS8EGJGUVjONC3wfR/COJhjwB7rmmHzmNdN0+x4HW9dQSynHeeR53tdjGU+ZvLJUGYo1zxtrBamrs//LxciynL5hfnRjYmfEdHdPjjIxG0+FSrB05AH93RFO08kU44QPaBQfD5x7ep3AAAbld2V/v4BuHh7vuyT30yjfa3X66Ek+Ml1XXVsLO/s77/qGQO2rm7t7F4HUJ9VqrX0+vYu8o7gRjIRhUHQSGD0DZdK0TAMOmt22kzSrwAAxWKREcInJyevW3YKlrCbnrfSadXzPI6KUkvYw2v/nDXG+ocvKVEYrjLZg4eWaY0CQp+mao6iKIOWaV0hoMXJyckYCW4iIiJje4XCeB0AcG7u0xHDSGSDIFjM5XKckD42dAM4j/4EKe/YtjNNBANxHOuEyvI7mEdneMNUCUMAAAAASUVORK5CYII="

TEAM_LOGOS = {
    "BIF": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADAUlEQVR4nG2TXWyTdRTGf//zvi1t6URgbKnMtbQsm1TZhg1ubhEE10VBGMkMixoXP0IiV4uI2eBGoplKYowRE4wRE/FCs2BI1LjMRK4g48MAE4jI8IuNQEbdJh2j7d7/8cJq5uIvOTfnPM9zrh6YgzEEgSeAw8BIcQ4Xd8G5+n8RA0ArMDbPh666R3TTWkeb6xy9d7moz0WBDNBa1P7tK37FKj2BefS/vYPSmrjJ11RaGy/3iEc8qiutrYqa/Ls7WRQO0W+VHmNmBaiSjkbo/XgP2UdWY0tL1F92V0yqVrbQtGY98XhMFofV/9Aq7IFXySYq6FUlDYAjBIxh6s0ukzvXh7frBb8e3LtCVX9X1VOqeklVR/RAb1K7nvbp0Od47+wkJ8KUIwTEs7Q11xF6rMlw5qIjz3Y+STh8B/lsDm/0EN71L8lPFVi0sIRtzz/FiXOOtDQYHk4R8iybBeiM321sIW/lziVxzvxwhS3bB+ndtREp7UAWbuD17kdpe3GQCz+OsmBJnNvTKvEKY4FnBKh9sBYZv2ncoydv0NRYTX/fK8QrlzJx7TwTV78nEYvS39dN4wPVHDt1g8ykcRtrVYB6F+B6Rqhd7tGQqiRS9z6RusvAW+THj4H46dzxEcwMg7uGVP1RwsHTjP3hAB4ucDaft+XBgLHjV665tyaHkenj+MrKONK/D3FCrNu8lcLkTTz/MBOZq8yPmJnbeSvAaYCO6hg61OfmPuhBD33Ypqqq6l3S+xLoyipU7XlVVT343hbd9zJ64Qs3l0ygwFYjQsBaMvt3465OGvfyiCN/Optovt/PN9/9hhglvXYZR45PM7/wFcmEZ89e1Jnn9jAjwmIDIEJLSYiB/bvJppKEPvsaEddHebQBz4PRnwdxTYGODdihn7i17TXCE1larWXgnwIBdEdK0Te60BOfOLlfBvC6OtDt7eiv3+Kd/NTJ7X0JrShHge7ZfZgdkgbG6mvQx9ejsaWi0YjoxnVoagUKjAFpM9c8G8chCLT/T53bi7f/8BcG7DgzuEC5LQAAAABJRU5ErkJggg==",
    "DIF": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADD0lEQVR4nH2SW2hUVxiF1/73nnNmjpOMuTgTTY3R1IkhmqQk2BYhFNsHAwotvrUFtSAaI6HQUn1V8EFakFKoCi0U2tDaWii9C7UJeAM7rZdoJCTqJDqTmXSS6Vxyzplz5uzdh2B0inQ9/vz/4lt7L+ApCgXrxM6+js6vTr5yaue2zq6aquXiaXsAwADgvf0vvNnRzrvyBS9bX8daNm2QW6Ot2TVkzEGVqjE6Fn1wfYiNZM3i+HJdC9+27dj7Q5c/X3I5/3XviFI1Slk1SpWqlCrqypsNuF5Gc825lW7i3S0q09yusmuiynq2Xf0wsO33R7cCAIh5Pu8fx/FsJomYYDJA3G8LU67GzKEmmMEVUu/mkt3Llf12mXwFS39kQItBGLhgGudM44wJbli0YDciNdgI7ZtpaAGXrB1tQiwTGnWEtUzLKllBUMizJBiBeZDMKFEx34SZYy0Qo2mQXob+3QSop4hlwpOHW18jlO+lKggm4+UYPD9UwJL53DrM9keg/zoF80AnrK5GyLUhVCfmMdC7R36x0AY9PRWrMLj6pzkC7kch3YzZgxHw8Sx40YR/aAxqfQ0Cpo3+rXtx9mEUmwLzmE/GhysiXLqeuDFxYbPp+zRvlNrDcLasgvgjBT23ABr/G3te7se56QYw5mrNWsq8c2viZgXBg0TG/u1L53To2rxUvOy4wQA0oaA4YddLB3BueiX8sByjyifD2b9Oj8aLduUvAPhs4u5xtyNMxic3UD2aQIlxvL55H4bjKxAUFmxXQ29kjsYvnD/+ZBNpsQcMV6/cT5+J+D5oCGnawv2C/UZ0N64k62H4bFgO7LpaTWvN/HRiOPYwTcQqq0yMQSmFcEPId/bt7XcHCtsbb84EpaE7ouyh7CBAg+uvzfx84tjayaTlEgOkUo8JpFJgxJBO5dx3vr3Y81xtjiC4sErKdpQh3mqboltnPu6ZTJou0ePjJYKlPESQUqLvxdXPNL06GPsxvTHSFxnLJL7/qPuXS/FpTgRPSvyvOF981+4N9aGjR3Z9+PzGSO2T8//qX7pLTfqIiGlqAAAAAElFTkSuQmCC",
    "FBK": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADUklEQVR4nKWTXUxTZxzG/+/bcw79opSWZpSl0LOCSnMUAR2MLWCWzTijEncjKibLXDTGmJhwYfy4mJrsK1vmtmQXZlt2sS1mypCNbJryYWtnFAXRQFcpRaCFQuG0awv0nNPT992F4WK72YXPzXPzPM/V7wF4XiH0zE0GBjcJxWX/l6+tMlk2VhZa17oIIYAiI6s51V559ubQ0pWhrD6zZVvTNsG98VWTrbhKy3KaJVGMxqYiQ/7b/j4lEJw6s8/54fe/z154PJEWAQCg42Dl8dNtfBsUFWj9YohmKaVn7l+hX478SgfFSUoppWE5Qd1dHRQcZsueLVbnpQ7hW3Mhy+ANFUaz8JJhZ6cv3o0yspyKxWPJ5aT045BHmkzE1XpzhXr1rz+VzV8fkQJjY3+jtJLufZSYNhbgwjdfttXi5jrra6HI6o3wfDZLCdAeX/8vMku5BnsVPlqzgzl35yfmxMA3ILEaDi/JHkitqlIe6OyifM9ZqqvGzlKdoKp0OU8IAAD0dHZdTqkSbnU1ko/uXYWByBgcFl4nBOcxjES/oABAKADLILbIwNoxgxFXYmbLNRgBRggi3uHRH2799vTykz4mp6qkla8n48txBhLSAjyYvosQAMciVGJmXRgjgqOL0jBv121184XFhFIAFcinn3zwnnchwOx2NSjdoUHlWtjLoFuhdrKs5CkFaK6x8E673h2Yynjxde+8R87RhZNt/Hm+TK8HAADfTD8zs+I5/7BTezcV1qKplWtq75NeQADNtVbHu7vKLwanV/q6ffMPEABAa3Op+/Bux2eLSSU6GEx1BcPpYf9CLpM/2TIHOZjnLg3U7Kg2lgsu0yuNgvmAmie5C99NHBoZTyURQgCUArS22KvfaCx5x2Lk1rkchqY/PLPtn4/KkyinKh9vt7y1qcZ6cXFJeTQnZse++vnp+4HJTAohAPRfVAU7o2+pK6nKKmpBPLYa1es0OrvdWJ7JqrO+YXF6QiTyGsaUrg1oEOAKi43YTKUvVq93I5aUbXJYGkYjSb+W4RibVbN1Zk66nVdy4tx4KIhjmSiJJpNAAfCzNyEgjfwxvL/Or3vBsJdTSHo0lOjGCskSOZceDyd7dJgijjcfRW9v7qe8tf5fT3we/QPBY4bYRVFomgAAAABJRU5ErkJggg==",
    "FHC": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADg0lEQVR4nG2TX2xTZQDFz/3u18Hau65de9utXWWDNYx163S0c7GQzUAURcQXukA2kQeUiMSB8OCLQqJPawwkxMQHF2pEGSMTeSgIkWXJHANNMdu6iYmh7f61Gx3dbtfttrf388GoYDxvJzk5OQ+/w+G/oijZ9nxLu8/j7awot3oYA6ZnZ8Mj98PBn+6N9CIP6ck496RxN7r2ffjusQvGzTXahi31mJyfwfTiAmwlBvCrMhJjE9lPzp89NDn+4PI/BYTjoDKG13bt7D7z0ZmTg1JSBaBU6o10aUUii5llmPRGlWg0iq3MTF1sHTl8/Fjgxq3bpwjH/bWgZkuN/9rXl3ojnJzJpNPCVGoeE9NRiHoDKOGRXH6MarECe7a+AKrTZfipOaHzncPt46ORy4QvosKpI0e/DT2K5bAmC18OhCCWGiHqjai22uEQLTAJpXCYLej66jx+++N3IVdhzp3uOnGR0/AC8XqaOhxuFzFoBSiFAgw6ARqeoqAWsCavYU2WUVALoDwPUW8A4TjcHP0ZRRvstMXr6SDbtzYfrHe5YVy3nqZWlrHZUQVVw4PXFYMXdOAFHaiuGKqGwlm5AenVFVh1etpY34hWT/NB6nDY3Q7RituR+yQyFQUv5xGJD+NRMgmiLQEALGQlTETnUNDrMJbNYlttA3nGUg6b3eamHDioTEWxoMP1vl48l18PW6Ud6aUUfl1cAABUmUSYUhJmp2cQ1sho+9QLlangAJCHsdgo4QiaHBvVmTItvjMpoLvb0BUIYLLKiMkqI97vDoDf3YZ+k4LZsmI0OTaqhCN4GI+P0h/vDgfl1OOWanO5ste7vejKzau4eP0qyGoOe1xeAMAPw4P4ZiAESBJef+kNVJvLFTm1WHTrzlAQoETo7+nJK4oix+fn2Kb32hl2uRlefZadC/Wxc6E+hlcaGV5uYJuO+lksOccURZH7e3ryoEQAADjrnP50NM5kWZZiCwl24LOPmaG9ldUd72SuE51MPLCDdZw9zWLzCSbLspSOxpmzzul/CuUXW33d3wcvncyKpeqVkUGFKQrNZDMkX1BgMZhUheOU/b4dVJNIkb2H9gcGBob+Rflv1dXX7vvg7SMXRFet1lJhg6TkkFxaBFEZDIxHciyS7f7i87cmxh/0/e8bAQAarsTnbfb7PN43LVaLhwOHRCIZvhP+JTh0724v8uypO/8Ja2t4Ur64MmcAAAAASUVORK5CYII=",
    "HV71": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACOUlEQVR4nOXS3UtTcRjA8eec89tZzQml21L34oqB09FcFMpszSLQRVF4USENVBS0bqqLoNuiQQhJhd50YSaTCJqVbb1hoReWLgnCUtzMhnJcmm1T29zLOb+nPyDqPvrcf+++AP88xtV0ycfL+aJaM/duYDhRfdi+fT3gvXdyejaSkskIVLvc7SnO0MIxG2me52TueoMYWsqRLxPPmoeevg6TuZW0g+Ka5uFVY82V+yy06XMQGLS9rNy/cZBDiZ5z2zoKi6ZtgVEdCCsxqK8Mgv/9LvB2kfGjq7stJF/OJcNChjbdIKLLWUq8z5dFIVHueDuk9Z3t5mK3H8zr7l6ziAvfN+FW8wSbTWUhndtDtynGCvo6bZNsIpmlSgXLnj+WJBHhBxvfpLynM0T7g8YTwZl4i0pNVH1+Qqz6KDGUjrOxpJxKUhYwSyiBOLBlRk1hmbFYNGvXYXE5DY1HKmhVrYntvD4iKrYS8eKZaojGMuLl4y9AWkWqVu8kJoOKUIqAQADudHd48JsdxamCTHrGKuGCHsdeNUqgb895bl6Qsos2CSMmFKcggwsabG09dWj4UZsPo4DhEescyHgl87jX0YOCDjMhO/78XIUomNH7pB83PpkQZwHfDDb4UShHX29dDwCATqeVRyZrQksf6iQGAIDw+Ux5hU6ZSlEqSQzmbRE5fYkmb6ArMzMdzht1nv7YYDEXK+e/RpPp1BqlFEClLiE7NEoFMAzzx0kOOO36vfus6t/m+UvzP/oFheED7yzTQw4AAAAASUVORK5CYII=",
    "IFB": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC8ElEQVR4nH2SW0hUQRzGv5kzu3v2etxctV211sIoK4TMWKMiC0mKJKIbvVRvQQQZFUQUGNFLF6mH6qHHiqiXHoKILnSnKMhwFbPylruatRd3Vzl79sxMD7WLGvR7mRmG78c3wx+YAiGYxop1xRs3tHhb8B8KEUIAKf9s7D6XNxiQ3sYdgc6xnMthfhk+9Ox59k4ymhmF4BIEgJwiIJRACgm7pqobdpZdWb0c+/oTKq5/KIeeUsxl1Wl2pmkAj54ZF9rbk0coFRBiRgOnk9LjbbM7h8Wsmp6I1RSSUNXCEUmr9HvSZoYqEoa/VHFEnvQ2PHk88Vb+bUABQHHZbaFNs4+6im0126qHJ5sXxFgqy6hFkbRpfhyhOSm2dt44i8QVM7hYO5gPFxoca/Wc9i8tOXntVbF+oGFEJZAocxogAKIZGzw2ExUeXXwc1RBLyMG7NxPNfV2pXgBgAFDqtzVeeB4wy5269dOIC0mdYfXcJO71lKBjxA2FSvjdWepkXOytH6vav1e9e+xoqrYgGBq35lwqZyfW9onHfcWo1HS8HCoCADTNj0MCyHIKAom2p0Gx2d+fyD+BAUDiF++uK880Puj1ifqKNLUoApVaFmVOA6YAdK7AMClSOjXLPJxFw7lH0wQeW86wOAzRE1XFu4iGoXEVdYEUusdc8HuyqPOncPVlEKpDx6UtA/TGGxHNCygA3HuYu+yxc7q7dtRcVZkUS0ozeDHghQSgKgIBt4HWNX1G0JdjGk//CL9N3JoxiQTb9/iOL1rpOzue5DgcGjQ6f7qt8UkmOkZcZqWmi0lpVTU7R/u5WPBbV2ZwmoAQQEJBqLlk18IV3quBWbxoLEmFz83pHF8O4R9OZGP6+1f3R7d9Dk8MUYp/JzFPkZdZahqKttavL709GdO7wx36+V+Ridf9XZkvpskloYAUM1P5D1H+rhZGD5ytTp+6WJWgDrtauKf/ZtjUg+AApQTS5OLrh3hrP0GGyZzBFQIuZKH2VH4DG7dFPDiuVuIAAAAASUVORK5CYII=",
    "LHC": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADnklEQVR4nF3TS1AbdQDH8d/+s9lsHpsHBEpDhNCaltIWhFJAOrYoTOtU21GrKR46rb3UelT00PHoQdSbox4cZ1pQZwCdaXWmU6UPBxAqZXiEkgnPBEhCXg0ku0nIsg8PHtR+z9/rh8JT2csqOEd183nW7Ljgclc1sgyDBd/8RC4d6Q35xvpS8RD/358CKAAqCCGoPf7aW8byuutHDu8zlJj1SGzxsBdxKLVwCEQ3MT4znwv5Ry8FHt0ZkGQZAAWKoggIIWh69fLnz1Q3d3leOqQsxrakvKLS0WCEWGwceFlVWEBCPk9nVYZMjPz+xcxgz4eqqoJWVQWuhlMehdvTVWamhHuPgybJ62fqI+tos+oh8wJ8WYmMOyuZ8heb0eayC8FIQ9fB1tSj2eFb/RRXtNt0+vK1dCyWkkpdTsYdWMHVCivKz52EWmTDzkYcjJBFdHAE3dNrMHjOKEyhIE3Pr5N7P3RbqYaOznfXxNJv2lsPiJVZgbkixOD6+hOMriVQaTZA0RCEk2m0lHAIf9mDb3MEgwlenPGFmIOW9FVCc46LFBT0/TZBVy0soOLtMwgl04gGwoinMkjGNxGLJBHOidhV64ZzcRGT/nXaatKBmMou0ttgajkW0BlZUq2mkMsIMNEEgighEE6AEApbfB46lgG/GsG+QhY2i40wsoxtSldLWEaLDJ+DhWVAzEaoaR4iReHPmSWktgQknmQw6l0G8gXoa9yQZQV1bicMrA46LQ2ipwreTz/oRHt7ozK5lgADwL6rGOdPPIeHQ5MYG5rCOy83oaRyNzSSjOWsiDfOvqB0v98JIy156WR45cbD2WBLpatUmqnayyS9fpQtr6KjuQZaox40y+BYjQvbcwtIPBjDXF0dxEm/dHM1ySQjS9dJYHa4N5fPSwZVhb6xFl/F8gi+9zHyt+/jhE2HY/kMcr0/I3DlGr5bT8Or0SlVdivMRq20Mj38PQUA9W2ve+razvW5S/TCWDBuKt9M4WhgCU6NCvHJFoIKQaijDX4NiypOK2zwqmnqwU+exb9uD9AUIZj642a/3lxyZOdw60ecKinHO09JP94tpvfbLUQmBEO+oPKsRiuZZZFeiksmPjT72eL4nQGKIv9i0mg0cDedfvP5jrM30sKOYa/DhlQmi8LODhIpAd7HQbzSUZ8bu//LpbmRXwcA9R9MT3M2Fzs454EWz579hy6otOFoIiXAQIsTm9FAz/L0SL+wufE/zn8DkwuivoBWtXEAAAAASUVORK5CYII=",
    "LHF": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC1UlEQVR4nF2S32vVdRjHX8/z/Z4fO0fn2dnKuVVnS2gZWMuRyElyUBlEhiZBk4iCQOoqulLoD0iii0D7gTdSKdJdlBVrF11URq0mtSambFbItG264846v76f5+mijINveN+9X7xu3sJNUSUF7AD2CQybY+5MASeAr4HWzcz/GRqgDFwEvL139OJDJXzTIBd6e3gAQORfJr4BR8r+vQ/z7vVV+GGa5u5RdPIsGkWw/ymsM48dPMLGSpXvgefc+aBdXv7PtvL4dsLcKXz8bfzNV/EvDuMHXsB9Fh8dIQCrUYQDwwAqQkqETyIhAXKTv6JLFXjjGPT3wL13wbk5eOc9GNiAEpHFSET4FIhid3YCxQDN7nXEfRvgsVeguwCLdchl4UoNXjsG+Qzc0yM6c8UToB8oS3EtJ9MdPL1pIW2NQoiXY4cFIR0JhYKz2h+Q6Zi8CF19zmglw1sr9aRSDFq9ztF45G42Jzl022KK8WVjq6QY60hTdbhacV5eqjLRsYbx0CQ3L+yI05yPTM9vqenMFJtVIrh1HUxbwmgmRStyfjfj89DkWmy8lMlyKjQBqKpzxGqctUBPHgqdoAtL/BLAVnArecSgRDSA20XpcqGEcosIgxqx6k5ZU9TMLduB1Zv8rHPzvH/fAJoZSiwJ0KXCqjtrRfnDjVkz7teYSxZoitMwZ6kr2OQZ9MIljutylS9P/8hio9v09aRmaRdUIOAsunHOEgzIqVCSiEPNuu19xnToNv4057QCrc++YdeWO4l3PhH+PtSoWbGlFFEejFPsS2WZD0bcED5utGzkyaReSBN/NMEuIIgIuEPnGl48+DxHL16Dya+0aZdVR0JK/yKwkDOrrw/2yKOe7s3BgcM820o4LgLS/mcRtu15iA/LW9l4eRnmr0I+C6X1kI/guyl+OznBGPDTDbG0wbgDkMpl2D7Yx1g+x3AIWCvhzMwsJxLjWyBp2/IP6NE8X6XtSr4AAAAASUVORK5CYII=",
    "MIF": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADdklEQVR4nF2TbUxbdRTGn////nvb21doLTDpOnGuZVBWxKBA3DRzLm4Ek6HiNHwxmhjdnDPZ4lc/mBijiW+YmOgSo2TJXLIwks0MwoD5xthwOIYdBUoBodD319v29vbWL3TJ9nw8yck55znPDwBACAEhBFvSAGgAUAXgYQD7AFAAoJTiQRFCCEqlEgBgj6vJTSjZteRbmsuImSBHKdPp9dVOp/PRwHrg9+XVlY3ywHIPAQCjwaB/oavrc4Xg7Xw2C6PJtCwXCmug4CjII8lUutpkrkQ4EDg+cmX4u2KxWLy3gXOX49mDXZ2jhfGb8E1NSznIVEvVjGkFaJkKwXQSkpyValQGat3fweCwb/7yc78rFo+HAYCFw+EbwVjklujxNjaoTWy9mKMOl0vJrW8iElxFCzMiodXziWxKWvB6cyazbjAjitHyGTQSi2ZS0djQNpuND+VTsldOYcHM07qeTrrW0UzH7To6r2TBSgWlZadDs+Rb7JckSSmbztSChrPYt3dPTf6DVRNY95vvoPeVHjTs3o2jAGbuzOLMTz/Cc36QJqOb2NFc33vr+uS1eyY6au0HPus4NLwoQG5663XW7m6GWhBACEApB1EUIWYyGBwfRf7SNVkbS7N3r16oyGYyCQCgT8j8Cd3Ab0p925PoaGuDoNMhL+XBMRUIpaAcB4vVioP7ngEqDXLtyDQeE4x7y1+g5lzRVjjQSqN1Vjo0eBmU46DV6XH37wGsLExCEAREYzHMz8yCtDZirMWGKl5jxlbuqF/J/iWqOSWXziun33sZ46OXsexfQsH3ESKeL7ARiuJ8/5f49JPTqNVUYEKdR6Da5EdpKwdVpgr7B7am5cP934pXhs/xnqlRZhQkHOl+CaGAFyN/rIIQCZ09J+X/ommFXRzjE6HIwKmJX7tLealEAMBlqXnt5KEjZ5//8Bj+XZuTQ/Gg8nhjO7+27lPEQl4yMYGvVFXSP/vOYJuoyPWJAnsjNO2aXJybJQRACYC9wtL6tLnmmzqD+ilRK6D366/gvz2Dqb4+KJkCZhi9dMK487mclqcWyviJ+Oa5UzeHjrLSFhAr8ciNs2Ky/SHBYK7Ny4frr4794L99x3fBM398Q02vJ9LJNNtRePF9q/Pix+m7r+4xWdvvx/IBTJvcbnfNdpv5viLjcKx57/c6jaCCigMA/A/V13Pm1EzIFgAAAABJRU5ErkJggg==",
    "OHK": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC4UlEQVR4nH2RTWhTWRiG3/OTm5v/SJMU03ahSYe6GNSNKDKC+AcV7SAoLqbC0C4G7FKZoohLfyk4jDALV9VZSAcVwVpQNwqiU8GfcutU48KSNkqnNiY3yU3Ouee4aKq9Cr6Lw4HvPc/3fe8hANB/6NCfP61s73ZqNcEoZcx1IaMR99yNa78f/XnfGV4qM5cxuEq5ZiDge1DIj14aHh4AAA4AqyOxVOLvG6uqhTmEQ2GYjkBg7y4kOzPRH6dmfqjdvIO6yWFXbARWJrG6Z1sKTXEA8AUCHe1r12GuZUYaQlNM/gftCCmIVFqIBms0eCizinKDyGR7G58MBDqWABQAhm/f6j+iFvaL4wNOW7odUWgaBKeaAEHCaRSKptNtShwbcI6ohQPDo7f6PYAJy7IyiUQmM3QlaN+9r+KIwC81FAC/BOKIoHzvgcoMXQ52JhKZiUnL8gAO/9p37uT/7HTt0biKhlq4HwAFaRoI/ABioRZeezyuTszRU4f7+s57ANlgZE1p/IU0WBhcKHilF8MSCgaLoPRkQmbNSJcH4EhZ9ZsmZ64GaXb+ItI8CZirYZgmd6SsegAU37z6rpb7+SJdoy6EUpRAN0f+WhoaLiXQUiiyzLO4gunzmckVtKpsJfhiWTenX7oLTlBVtjITK6hj+nwewIWRq70P9256lspmDadRlSAEPs7AKHN9jEITAqdRlals1njUs/nZhZGrvR7A/Gyh/MvFoW1j3Rtfv4ubsHRJ5cofUC4WQzn7A17qsnoXNzG2e8Obg3+c3T4/Wyh7IiaU/rV1y5YNMP1pUSy11kofVTAaw/viQikVi0crH4sIxuN0en7ufRBs9tWb3L9Kqd8+h+g3jI7uPXvWO5UKOru6kJ+ZoeFwCLlXr+M7du7E0+fP0ZZOIzc11ZpIJlsHBwcLtm1/+YV6vT79z8jIWwCyfv06Z4whFouphWIRlmUhn89TwzDAOZeUUl6pVKaXVvgEgw4yklY+0HwAAAAASUVORK5CYII=",
    "RBK": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADiUlEQVR4nGWTa0xbdRjGn/PvoT29QC90py2s0Ja6yigWEuMcTpxzhAzJsiG6GJXMLDNkTpItxGRxJMTMD2bBRBMvjKkxxl2ikgxdlKFsa5aFxAy5CLUIMkYHttAbvdCenv6PH2YTjc+n9837/p68H94H+EcMwxRK2Cptck+tR9n/7eULDTue1LqcLkVhRgjBv8UUYEmSAABtB9rKTp7pvjX516hWwYwbNpnqiMu8l37Td7Hx/OfnfZRSEEJAKX1gUGh4nievvnWsZ7k80/t8XRv++Ok0Sla8dD2iJOGaIwhXalEWIAOD735xfG5hTihwRIIEnU7HHD3bfTlYhd61eC4T8vdRF3ObJq+5iP1LLTWlGZpOZzJ/GhJHX36va8xus7OFC4hEJbQf7zgSLWfa05FE8lDtbu5h+wEyXPwQ2aLKgmMp0aZz5MVHW7ncRia9wqXqD554pU8mkz0wcLvdaucez8dVnEXISnlNHgJCEQ1U/TIk/EnE2Rx+v/o9rs/cAqdUqkykRHA01HQ9safRCgDstqfqm+1lFex+R6NQqtQinImDkQQ0vXkSFY5qJGJhWPNZTOTXUctX4dD2vZiIzNPx3XWveUeu9xCdnW+y68oRTseITqHEc9VPYzkbg/HxHVhRUcicNljdHnQ3dsCs1GIluc5ai3lirLLsBwCWKFjeqNLCt7qAnmsfoX5rDRgAvUPvw6jRw6Q2QKAiTux6CW+PnsPpZzrJzspacGrODAAEWTEUz6RgKeFh0vJQFinQUPEIlAoOjtKtMGuNcJudMKr1cBhtaNnWQGPZJMS0EAIANr64NhJIBDvlAqF6rhjrqRhu3h2HkM/hl8AsNHIOVJJwPx5EOpvCkM8rlur0bGQxOAQAxO+dGJ4P3BX90WXcvjcNGSG4MPkjEtlNDPluILIZx6WJH+BdvIOrU8MYuzeFpegqmb85eQ4AyNT0VGru519fh1omP1zXmgwmI2AYAkIIFEUKyBgCRsYinkmixd2ctpVXyhfGfvvkxsjoEgAQhjC4+MFnAxszq4O8hdd01LUKlSW8mM/naVbMQciLsKj14gu1zcLBx5pU0trm7KWzn3aJovj/LBw+dexUxa7tZ/ISBaHAWiIKU7EBEgHkRXKEppcGvnqn/w2f35ctcEwhooXf3vdsi9XTvLNzS5WlXWc0OJPRjfuRQOi7mdE7H175enA2l8v9Z/9v7c+DVgtbSi0AAAAASUVORK5CYII=",
    "SAIK": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC5UlEQVR4nKVTXWhUVxD+Zs65Z7MblaibqDdJQTasBqtWiD4oGlTwD0wVjEqLP9giKGqNpSIYcbVQH6RFIwoiioJKpNVWUIQEYkSb1pqHVrSFEC0KLSSiMTF3s/fuuXd88C+E+tSBYX4+Zphh5gOGCNE7vyxJxk2S+S/sbW4oKAKUFpNTXoLCzFp1ILTI7ToZ1nf3iN/VA0sEQAAZ3IX5lTUaKBlJ+uBG9an8ZiRqfqXSZmTvGlVTGAcZ5z3TxBwQM9C4R2fkphH/mhkIW00+vGHyttn4/nXjn9ut6gFA8aAVHA1UuBSvW6E2FMZkxPGrcqqpQXd4vUicbQr1sxfAphoVjEwiWlRnx9fO5pq+nPQduRRdfPJc8gCAHzP6oNwxIi1G7p3WLT/s1T07apUohrijSS5/raX1W+fpz4edRmk1IreNnKvXGQDgCeUU/6gC8/O9CPo95CZV8tw/HkjRxDLCslmMVXMZdx8KPF9GzZxCqwY85PL9sDPSWJhyKcZP+yRwNI3QgFEME/mwxUXA5gaLKSnC4hmEnhfA7b8EEWAJMFqgEzEe0+vB8qLpPKl0LKVEACIwa+gBH6itZlSlCQ//BRqvR+j1AI5By+tTuyUYP28apbmpXe5/eTSc7UfIMsNaD6hKEyZ+QOj8R9DeEcGGQDYnkAAgRpQnBPvOhEt//VM6ufu5hN99H97qfBy1mwJoiWCLhhMmlBF+ahPbdl/s1BTBTRIkhC0ogO54EP2SOR1eedwteSYC1i7gqZMreU7WQz8TdIVLqEpTUJ6ELi6C3r6cg69WKkgInfWQnVzJ1Z/M50omgBUDv3fK3w0XovUJF8OCPHLxGGzqQzYbFvOZ/ev0+SUfK+NoBIFFkBiHxMkr0bZHXdKlFAB+/ZKlSXKO1fFnYbORsMXIoa16nWIgHgOd2Km/kBtGwmYjp3bp7e5ocjCo9i0XAOCbz9XqhdN53FDW1VZz6vAWvfFNPPid/5e8BHEWLWJkqoRfAAAAAElFTkSuQmCC",
    "TIK": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADDklEQVR4nE2TTWicVRSGn+/OzDeTzqRpbNKamJLahKQpI61aQUGDoMUsqlQLLnTlVgzuqnShC0E3ggt1pShqFSSgUUSCiWMbi2BpS9NOp52an05TbSYznZnMN3/f3z0ukvn0hbs4nPu8571wjwGQuZ5dGBwcTGrD8FQ4hAAGoG0HACNqYrAp7fkokXAul0sf2D96EID8eqEgIqLLJSm98bqsv3RM7N9PS1veYlaKr74ipROToosFERHJr6/nARRAdWOjCODZtjbu7UfMKNrYmimCb9sQTxAaGcMX0ZtMtRQYtJrNCkBt6hsaP0zhXL1M7evP0VYVgNpXn2FfOEd9eopG6hf+z4QBWnbLAoiMjsFTE3i3b2E+eBgVj4NhYCYP4uXvEBkexTyQZIupBgl0KORgt8CxtdRroH1UPIH392281RzuYhZv8Qa6UsbJpDXNJjpsuv8ZaMPFtim9/SatP/9AHJfyu2/hpBdwrl6mMTtDeO8+xLJo/PwjGKB91w2eYFVKFtsPMXDmPG4mjbNwkZ6PPkVFY4CwbeJZrC8+IfbYE4SGR0AprMqGFRjU67UyAB3bUF07CN8/hEp0gta0peIJjGg0qNuMAqg3miVfC57r4a7dwatU8H2N6M3jNRo4N1c2e66Hr4V6o1kKEuSWV64pA01Ya29mGv/mMqFHD8N9QyAe4cxFZO4n/FtLmP29Wg0M69zy0rXAIPXb3Hx38qgqlC11/MVJYi2LU2fv8mXqHJ0dJi8fGWH85Ad4ZoxvZ/Nqd4+tfk2lzrD15YmaEXY+efL7f2q9x46OD7Q6uzpjmRtrdCdMlGGQy1scSg6Q/mutlV2qxvrj+eni6feedxw32BH2DI1tNx85UXhgqM985uFdzvCe7nCl5qpq3eHspVX93ON7vXdOXTErVs1xz7/fu7qUqQYJDEMhounbl9w5+vRr38V2DI5XrDodEYhGQhQtl76eLqrFlfns7McvrK1cudtmggQYCkSTSCTUPfuPjId3PzTpx3ZNiAgRpzjjrF34sJydm69Zlm7fBfgXAj+n5Yr28skAAAAASUVORK5CYII=",
    "VLH": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADg0lEQVR4nFXTS0xcVQCH8f859zF3gHs7UtJehA7SWlQiFcujJRS1Yq3EJq1t1TQOtV1oYlwY3ViJOy22C2Nc+oohpGlipVPUhjaENkRTZAzl4VgiQoEZYHhMcR537szcxzkuqgnuvs23/BEAIISAcw4AaKjZVvjc/j1H1c3lASJ7d3MAsMzb6fjChYHBUE9oIprZ+JD/QpYEvPtG2xGl7Mmu0dmsZmeT4K4FReKwuAeSsgnV27yGE7t98vNv+oKWzUAIASUE8MgCzna0d0blhuAXP81pm1jE0gvTzHUdpEwXPslgkYUFq/fn2aJ7WsPlsx2BTo8sgBCAAMB7bx46rvjrLn13fdIoeUAumlwTkEyIgEIBDsBxAc4QaLKwkrAMveLxoi3p4Zc//bLve9JYU1544NXTieDgLGvawcTghEKPV3O0bM3hQSkH7tpYYhqG1otwJWzjqYfz7M9l6hxurqBXL37rEw+07m0fmcmK20tsq2fcS9+ud/BxE5CJ58EcG+rhDtg3vka7eBOb65/GZ79I9JVaE6NzObH12T0BsVgvez0XS8InUTGRpqjy2UiIpcjXHYSzMgXPQ41IPbEC1bXxqJVCJqvB5YKYM1PQ/OWnqEW0XaWFORBCKGECNJ6DGPsLkk9H6aH3QePzsKdvAWVV8IoAIcD0mkhdJw8iqbVUoMDQrIBbd0VwMMRyIiTmwBm7hkTvJ3ApRcHOfeCzI4iZFJxxhGMUU6sUAgUoyxsTXq+M7SUug+Xi16QKGHG4IFDb3oH5xwCkqibIHi+G4iJgMVSXukwtkGHn02M0fS/ataNURWSZO5AoesfzGNfrsaX5GIyhHhi//Qh5fhjjoo4f7gCQCKLL3KnUVWTii120f2C4u6aiwLEh4GhjnqVSAt7qzWI+eA4Ffeehr88g0v8VTl/6GxlDxKmWHFMUAdV+xRm4MdxNQxPRjL00diLQVikvrFrmS402phddPH+1BJe1FlyktXihfyvWkhyv7bMxGbXNg82VMlsaPREKL2YIpQSSJOCjMyc7w4b/g7m7U6gps62ZVUG8E/dQVeHwcIftf8R2wjFJLtZ3Yrdv/vyH57rP2Pc9bMT04hHVv6vr93lTW46nMRVzsLfSgcU9KNI0PFbmNTLR8X8xuSCE3Lfwf84Vha3PNBwr1v0BKil1tgtQ1xxZX1m4cHMw1BOaiBgbn38A0Y2qaXTVcfsAAAAASUVORK5CYII=",
}

TEAM_COLORS = {
    "BIF": "#A6192E",
    "DIF": "#04406B",
    "FBK": "#006341",
    "FHC": "#1A6B54",
    "HV71": "#173E6B",
    "IFB": "#00693C",
    "LHC": "#20436B",
    "LHF": "#7A1226",
    "MIF": "#6B1426",
    "OHK": "#9E1B32",
    "RBK": "#00693C",
    "SAIK": "#1A1A1A",
    "TIK": "#8C2B1D",
    "VLH": "#07366B",
}

# The feed's team codes vs. what fits a Tidbyt: Skelleftea shows as SKE
# and Orebro as ORE (the O with dots is not in the bitmap fonts).
DISPLAY_CODE = {
    "SAIK": "SKE",
    "OHK": "ORE",
}

# Team uuids on shl.se, keyed by feed code. next-game-day skips
# today's slate on a game day, so today's games are reassembled from
# the per-team upcoming-games lists instead.
TEAM_UUID = {
    "BIF": "1ab8-1ab8bfj7N",
    "DIF": "2459-2459QTs1f",
    "FBK": "752c-752c12zB7Z",
    "FHC": "087a-087aTQv9u",
    "HV71": "3db0-3db09jXTE",
    "IFB": "4519-4519Rdei6",
    "LHC": "41c4-41c4BiYZU",
    "LHF": "1a71-1a71gTHKh",
    "MIF": "8e6f-8e6fUXJvi",
    "OHK": "82eb-82ebmgaJ8",
    "RBK": "ee93-ee93uy4oW",
    "SAIK": "50e6-50e6DYeWM",
    "TIK": "31d1-31d1NbSlR",
    "VLH": "fe02-fe02mf1FN",
}

def fetch_today_games(today_str):
    seen = {}
    for code in TEAM_UUID:
        resp = http.get("%s/upcoming-games/%s" % (API, TEAM_UUID[code]), ttl_seconds = 600)
        if resp.status_code != 200:
            continue
        games = resp.json().get("upcomingGames", [])
        if not games:
            continue
        g = games[0]
        day = time.parse_time(g["startDateTime"]).in_location("Europe/Stockholm").format("2006-01-02")
        if day == today_str:
            seen[g["uuid"]] = g
    out = []
    for uuid in seen:
        out.append(seen[uuid])
    out = sorted(out, key = lambda g: g["startDateTime"])
    return out

def fetch_day(which):
    resp = http.get("%s/%s?seasonSeriesGameType=%s" % (API, which, SSGT), ttl_seconds = 600)
    if resp.status_code != 200:
        return None
    return resp.json()

def fetch_records():
    # The standings table lives on shl.se's statistics API (the module
    # behind the site's Table page). Its W is regulation wins and OTW
    # lumps overtime and shootout wins together, so the record shown is
    # total wins - regulation losses - OT/SO losses, the same shape as
    # the league's own table.
    resp = http.get("%s/stats-info/standings_standings?ssgtUuid=%s" % (STATS_API, SSGT), ttl_seconds = 3600)
    if resp.status_code != 200:
        return {}
    data = resp.json()
    if not data:
        return {}
    records = {}
    for row in data[0].get("stats", []):
        info = row.get("info") or {}
        code = info.get("id")
        if code:
            records[code] = "%d-%d-%d" % (int(row["W"]) + int(row["OTW"]), int(row["L"]), int(row["OTL"]))
    return records

def start_time_local(g):
    # Start times are shown in US Eastern time (converted from the feed's
    # Stockholm-local timestamp), in the same 12-hour style as the other
    # scoreboards.
    t = time.parse_time(g["startDateTime"])
    s = t.in_location("America/New_York").format("3:04PM")
    return s[:len(s) - 1]

def header_status(g, show_date = False):
    if show_date and g["state"] == "pre-game":
        return time.parse_time(g["startDateTime"]).in_location("Europe/Stockholm").format("Jan 2").upper()
    if g["state"] == "post-game":
        if g["shootout"]:
            return "F/SO"
        if g["overtime"]:
            return "F/OT"
        return "FINAL"
    if g["state"] == "pre-game":
        return start_time_local(g)
    return "LIVE"

def tight_text(text):
    # tom-thumb with 1px squeezed out between characters, so a record
    # fits beside the abbreviation without crowding — and, unlike a
    # fixed-size Box, it never rescales (and clips) the glyphs.
    parts = []
    for i, ch in enumerate(text.elems()):
        pad = (0, 0, -1, 0) if i < len(text) - 1 else (0, 0, 0, 0)
        parts.append(render.Padding(pad = pad, child = render.Text(content = ch, font = "CG-pixel-3x5-mono", color = "#FFFFFF")))
    return render.Row(children = parts)

def code_fits_dina(code, record):
    # Smart mix: preview codes are set in Dina wherever they fit beside
    # the CG record, and fall back to CG on rows that would collide.
    # Measured ink: a 3-char Dina code ends at x=33 and an 8-char record
    # starts at x=37; a 4-char Dina code (HV71) ends at x=39 and a
    # 6-char record starts at x=43. One character longer on either side
    # and the two touch, so those rows use CG codes instead.
    if len(code) <= 3:
        return len(record) <= 8
    return len(record) <= 6

def team_row(info, is_final, record = ""):
    code = info["code"]
    display = DISPLAY_CODE.get(code, code)
    winner = is_final and info.get("status") == "WIN"
    ink = WINNER_YELLOW if winner else "#FFFFFF"
    code_font = "Dina_r400-6"
    code_pad = (17, 1, 0, 0)
    if not is_final and record and not code_fits_dina(display, record):
        code_font = "CG-pixel-3x5-mono"
        code_pad = (17, 3, 0, 0)
    children = [
        render.Box(width = 64, height = 12, color = TEAM_COLORS.get(code, "#222222")),
        render.Padding(
            pad = code_pad,
            child = render.Text(content = display, font = code_font, color = ink),
        ),
    ]
    if is_final:
        children.append(render.Row(
            main_align = "end",
            expanded = True,
            children = [render.Padding(
                pad = (0, 1, 2, 0),
                child = render.Text(content = str(int(info["score"])), font = "Dina_r400-6", color = ink),
            )],
        ))
    elif record:
        children.append(render.Row(
            main_align = "end",
            expanded = True,
            children = [render.Padding(
                pad = (0, 3, 2, 0),
                child = tight_text(record),
            )],
        ))
    return render.Stack(children = children)

def logo_slot(code):
    src = TEAM_LOGOS.get(code)
    if src == None:
        return render.Box(width = 16, height = 12)
    return render.Box(
        width = 16,
        height = 12,
        child = render.Image(src = base64.decode(src), width = 16, height = 16),
    )

CREST_SIZE = {"HV71": 20}

def crest_slot(code):
    src = TEAM_LOGOS.get(code)
    size = CREST_SIZE.get(code, 16)
    if src == None:
        return render.Box(width = size, height = size)
    return render.Image(src = base64.decode(src), width = size, height = size)

def team_panel(info, is_final, record, flip, align_end = False):
    code = info["code"]
    display = DISPLAY_CODE.get(code, code)
    winner = is_final and info.get("status") == "WIN"
    ink = WINNER_YELLOW if winner else "#FFFFFF"
    bottom = display
    show_record = not is_final and flip and record
    if show_record:
        bottom = record

    # Fixed geometry: the crest sits at a pinned position and the
    # bottom line lives in its own full-width strip, so flipping
    # between the code and the (wider) record never moves the crest.
    return render.Stack(
        children = [
            render.Box(width = 32, height = 24, color = TEAM_COLORS.get(code, "#222222")),
            render.Padding(
                pad = (22 - CREST_SIZE.get(code, 16) // 2, 9 - CREST_SIZE.get(code, 16) // 2, 0, 0) if align_end else (10 - CREST_SIZE.get(code, 16) // 2, 9 - CREST_SIZE.get(code, 16) // 2, 0, 0),
                child = crest_slot(code),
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
                        children = [tight_text(bottom) if show_record else render.Text(content = bottom, font = "CG-pixel-3x5-mono", color = ink)],
                    ),
                ),
            ),
        ],
    )

def game_screen(g, records, show_date = False, flip = False):
    # Side-by-side layout (his call, 2026-12-29, from a TV highlights
    # bug): away panel left, home panel right, score (or VS) split
    # across the seam between the two team colors, no center box.
    is_final = g["state"] == "post-game" or g["state"] == "live" or g["state"] == "live-game"
    away = g["awayTeamInfo"]
    home = g["homeTeamInfo"]
    if is_final:
        away_ink = WINNER_YELLOW if away.get("status") == "WIN" else "#FFFFFF"
        home_ink = WINNER_YELLOW if home.get("status") == "WIN" else "#FFFFFF"
        center_child = render.Row(
            main_align = "center",
            cross_align = "center",
            children = [
                render.Text(content = str(int(away["score"])), font = "Dina_r400-6", color = away_ink),
                render.Box(width = 3, height = 1),
                render.Text(content = str(int(home["score"])), font = "Dina_r400-6", color = home_ink),
            ],
        )
    else:
        center_child = render.Text(content = "VS", font = "Dina_r400-6", color = "#FFFFFF")
    body = render.Stack(
        children = [
            render.Row(children = [
                team_panel(away, is_final, records.get(away["code"], ""), flip),
                team_panel(home, is_final, records.get(home["code"], ""), flip, True),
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
                        render.Padding(
                            pad = (1, 0, 0, 0),
                            child = render.Image(src = base64.decode(SHL_WORDMARK), width = 25, height = 8),
                        ),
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
    now = time.now().in_location("Europe/Stockholm")

    last_day = fetch_day("last-game-day")
    next_day = fetch_day("next-game-day")
    records = fetch_records()

    slate = fetch_today_games(now.format("2006-01-02"))
    if not slate and next_day and next_day["games"]:
        first_start = None
        for g in next_day["games"]:
            u = time.parse_time(g["startDateTime"]).unix
            if first_start == None or u < first_start:
                first_start = u

        # Previews open four hours before the day's first game. The
        # switch follows the games rather than a fixed clock time, so
        # it lands at a sensible local time wherever the board's owner
        # is (and matinee days get their previews earlier too).
        if first_start != None and now.unix >= first_start - 4 * 3600:
            slate = next_day["games"]
    if not slate:
        # Finals stay up while they are fresh (yesterday or today).
        # During a break, once they go stale the board flips to
        # previews of the next games instead of sitting on old scores.
        yesterday = time.from_timestamp(now.unix - 86400).in_location("Europe/Stockholm").format("2006-01-02")
        last_date = ""
        if last_day and last_day["games"]:
            last_date = time.parse_time(last_day["games"][0]["startDateTime"]).in_location("Europe/Stockholm").format("2006-01-02")
        if last_day and last_date >= yesterday:
            slate = last_day["games"]
        elif next_day and next_day["games"]:
            slate = next_day["games"]
        elif last_day:
            slate = last_day["games"]

    if focus != "all":
        focused = [g for g in slate if g["homeTeamInfo"]["code"] == focus or g["awayTeamInfo"]["code"] == focus]
        if focused:
            slate = focused

    if not slate:
        return render.Root(
            child = render.Column(
                children = [
                    render.Image(src = base64.decode(SHL_WORDMARK), width = 25, height = 8),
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
    today = now.format("2006-01-02")
    frames = []
    for g in slate:
        # Same-day previews just show the start time; the date flip is
        # only for games on a future day.
        game_date = time.parse_time(g["startDateTime"]).in_location("Europe/Stockholm").format("2006-01-02")
        screen_date = game_screen(g, records, game_date != today, False)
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
                    schema.Option(display = "Brynäs", value = "BIF"),
                    schema.Option(display = "Djurgården", value = "DIF"),
                    schema.Option(display = "Färjestad", value = "FBK"),
                    schema.Option(display = "Frölunda", value = "FHC"),
                    schema.Option(display = "HV71", value = "HV71"),
                    schema.Option(display = "Björklöven", value = "IFB"),
                    schema.Option(display = "Linköping", value = "LHC"),
                    schema.Option(display = "Luleå", value = "LHF"),
                    schema.Option(display = "Malmö", value = "MIF"),
                    schema.Option(display = "Örebro", value = "OHK"),
                    schema.Option(display = "Rögle", value = "RBK"),
                    schema.Option(display = "Skellefteå", value = "SAIK"),
                    schema.Option(display = "Timrå", value = "TIK"),
                    schema.Option(display = "Växjö", value = "VLH"),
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
