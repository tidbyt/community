"""
Applet: PWHL Scores
Summary: PWHL final scores and game previews
Description: PWHL scores with the two teams side by side on their
    team colors, crests above their abbreviations, the score split
    across the middle and the winner in yellow. Mornings show the
    most recent finals; from noon on, today's games appear as
    previews with start times and full records (and each flips to
    its final as it ends). Scores come from the league's HockeyTech
    scorebar feed; crests are the league's own, embedded at 16x16.
Author: gomipanda666
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

FEED = "https://lscluster.hockeytech.com/feed/?feed=modulekit&key=446521baf8c38984&client_code=pwhl&site_id=0&league_id=1"
PWHL_PURPLE = "#8B3DFF"
PWHL_WORDMARK = "iVBORw0KGgoAAAANSUhEUgAAABkAAAAGCAYAAAA2aTUtAAAAYUlEQVR4nI2QwQ3AMAgDoepajNUpGCuDOa9Irgtp/EGKj2DwDMBEz3DPALguT3n1qp6LYTa4qQpRscp9hmQADFbp2ee33YDXkE7dNhxm55uZ3ZpaP9AtTljmf8WnODlLpwnOiFnq9/CjoQAAAABJRU5ErkJggg=="
WINNER_YELLOW = "#FFD700"

TEAM_LOGOS = {
    "BOS": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADA0lEQVR4nJ1TTWyUVRQ9973X+evPMLbFgVik1YQ6tYRJiWgggbAQCSGNyESDERJM/CFKTEwEJJl2NnThwhBiWElwJbEu3LigG1qCCbZgGEuKKRpoaaUyQ5l+33Rm3ve9910WUiSEjZzdzT335iTnHOApkclkJJiJnrRk5giAuj+KRXS2tDzKYQAEoEJEBg+GhyAiZLNZcWZ49GJXT/caK/17jrsgq4s1IYWAUJI5sIjGGt22trafvj10pP9xBQJAgETHHhUJH27vbO9uT62GjAIEAfYZLICSM49orAHp7rWfP3yQyWTk4OCgPXrq1NbZudvvsTWx70+euWQ8u+eldGpd8rkkfhkaqTTG4/6G7RtiRacguta8fFotqR9MpZiZ1Y6Dn35dEXqtdMjXsxPvRMLhryavqndvXr/5cbqn+8tkx6o3Cs4/h5sTLRi/kF8kANjc16dGcjnz2YkT+8byY6d9oz1lQrVINDwupPBD4ZDraR0PAl6hrX6haVmT+PvaHPJnh7cqZibqp4CZY9sPfpL1jA7i8TgCYxpJiY0AoNkDQoDrOKgLh4OqwyZ/fjRL9u45taW/XyIHs18e+3Dene9oXvYMT0/cDpWdMgJrAGZIVQcpJTrXv2gKTlGtbGu6QOVbAwxIMZLL2Suuu7y0OP9Fa7IFd2+V3Imhsx9Nj43vlFAHlJInpy7+2guLQ1r7tr6hnvVC1WNAZH7IQKGvj3Zv2/V6IGXS+taYxfIx5srP+wcG9gmFt2auz4bf3Lv7/J83Jnc4lXuioS5BY0OjVwEEd765ox7YuCqx+rXO95ufTexc2Z6sL5UX1vlspDUerGfREG9CNBoBVwm/DV+eK17LvwLUZgAQ9fS+vSX9avqAu1De5JRLK7TxAGYQACIBBuBVNOamC5ievJHXheJeMoXfmVkACCj2fNdxEuoD4/sOgYwUMmAwLcWcmXWtWvuLa/pHNIvvaGqqxkuJ/ZeUCgGFEFpbAeuJ/4ohGWwJsZpPMzPVpSbhkeP/AwFsVo+XDwDuA1t1ZlK6596BAAAAAElFTkSuQmCC",
    "MIN": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACNUlEQVR4nK2STWgTURDHZ3bf7takNjGhRIkSUzEJBAxKLtZDUz36gQfTehPix8VDhEJLKfK6JqT1ooceAtqCVgo1xaNHXasQEATRQ6mUoBhsNebLJLU02d3nISSmJYcW/R/fzO8/M28G4B+F2x/6+oYPejxOYrBCLZP5hdWqynIbv5txURTQLIEuaWYx/elrjTQClFJOlmXdZJR8/mOH5zYL1Q6f5wgIAsEOQQAGDBARVFXXq7pKNshmaf5z+vKWDiilRJZldWzs8RUrZ3pEyowBj/h2aRl4jgO1prGuzk50eG3lklo+PzFxdZG0Gni94wxAhkPdlpN23sYqYkV7t7LC2x0WfZ/NxKPEYyFXyq2ur12YuhdOUkpJ0yAYTPCDg5x289bUCYtovlH8XmLvUyk+mytqLreTGAzCy3yltGgwiG/uRsJJShUiy/1qiwHAwgKD4z09EaO6Bz+mU+yHVkDb0W7yk+WS374UL8Xjo4W//9WvNreQCCb4gYUBjdLZ0x6L40UmldfTehaMVils7eryfVhKjczMDOUVRSGBQEBDRLZljYwxDhHhfuzZ6/XVWq/BImFWL1yPRUPTjUTGGLaCDXGJRIJHRH106OFFu/3AKf8ZNxbV0nAsGpqmikI4DgGgPdxw5gCC4vzcq+XJyNOUTGej9TkV0u7Q2urO+NzIg/jzJwD7HQDAM8Z2BgIAuFzXnOfO3p4EAAGxPuuOYQAAd0/ID9C7t95skN8VvE27q/y/4D96yeBOjAaFcAAAAABJRU5ErkJggg==",
    "MTL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADI0lEQVR4nH2SW2zTZRiHn+/7/9cTWmBjG2zTzcLQwDLZ2MDgsEgWDl4sGWlLgjrjKYiaeKU3mjRRYxZuJC4xi8ZgdJjRSg2LiY6DumkIiuhkU6BxUtbVwgbdurm19PB9XnRy4/RJ3ps3v9+T9+IVsMrhatoUqL+3ukprlRdaSyQopZDSADQgUEpjGAIphMrmMS5cHhuPnP/BZ0JcbtmwumFf24MVkfFJVq5wErs+RS6vsVlNBAKlFWXFTkajkwCsW1NJqP9c6eHzx6UJgBSpkXBU/RqOqqt/3pQvP7WLJQ4bXUdOs3trHZms5oPgAH+lbnGnw6bKS5zSbrekAEyAIsOQU9NzculyJ57GtXLkyjWqypbh2bmR6zdmmEtn2OGuJzEzT3wySclShwTkbQFKq6xpsm2FjbJ0krEr46ytbsasWsk9d5djvXGTsbNDNJSXMFNbytStHOlURrFgEcJqsT3RVKPjfaf5+fNBilQeZbdx9Itz9H01RMZqJT0zx8iXZxgL9VO/xNC6yLABwnRD6kI4Ojy5obpSaK0sDhuJ6DXs3//C0+2tCAEXQ6eYjk1QZLeSn83pqcSsHP49NgykhBSgNNX7Xnz1pwO1y5cNvNtL5X01MmbaiNe4AFgV+YPKXJrYpYja9vxeukeTyZ533myUgohUHq9hCK5+8t6xZ79JGbK5fbtKxiYYnBcMDo0WZl4wHZuguX27+jZjkT3vh/YbkojyeA1JMJhvechtysylUNeRE10pl8tMuFy5gXCcx9dX0FFXwUA4TsLlymVr15iHek50i9RvwZatbpNgMC8oIALegPQFfWbrnmfOtO3Y3Ph1/9l8m0oaAjgunap19xbZd/LH4f5g9+ZAIJDx+Xxq4U3/wS8NKQDLuudeeX32YvDDfGdDi+psaFGXPz2ce+m1t+bBcX8h45csitttGhIobnqy842D+uhjHdneRzuyhw6+rSnd9IIhC5nFy7cdblMAd21s++hU78f6u8969eoH9hwTgL9QFv8rAIT2+yVwR6tn/+iuvQfiQPHC7j9O/xdeQwgBxvqHsdQ9IoQAvMZiyb8BgjdGes17JpUAAAAASUVORK5CYII=",
    "NY": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADC0lEQVR4nI2TXWiTdxjFz////t80i4nt+pXE1FrFsY1i9+FkG7uomyKliLuxtuxiw8HKZFJ3pVVhMFjHBBlSh2xtZTWV1XojerFdqOAGAz9a6jd1rV1i07xLk2rbLEnb95/37CKdFyLigefmPOd5rs4PeEKnm2AAAiaAzubQgc7m0AETACCWds9QfX29AgTYBv+xLzYOnOgNM9wb5rHdGwfYBj8gljLPUHcjGvbt3BaJTliMJ2f1ZHJWP4hZbN+5LdLdiIYn8wqAXL++1Rj86FfVPVp+0PPmpweL7SCqqwJ6ZDSiCOLVl1br4g0fr/KoTb91Vf3c8dnLqY63fmnUQ1uDeUhR+MQ6VJ47/j1J8uKly5okJ6wpWlay4P1R8M72HCZfRwUASACq5MV3Qjmf9+2gnqvY9a9hrxi+o6bmMsbwyDimrSQe5TWqk9NIPUwbQ8N3eCNj2q2L7+5YVuNLeXOzV4S5q/08Kko36yIDdJmQoxNwXAqoCcATSyFb5gNiSWD5Moh0FqwOQhSZMBxATP7zu2Kpz++srnSk4zjGtRGFEi+E2wWnxAc9l4NbKch5GwsfvgFxfQzI2xDRlKbHLcRcxqvU0F+DuB2pza8sBwKlcKyH0IYA4klgcQHIayCbA7LzMNJZGLYGDQkjmhCcX7il9Lo17/OVVVLMpKWdzcHrcWONlvDTBRaZUCv9MIMrELk6hvsSyLpMGGurVP49L8TNsQ+UkZg+x5nMdttrojYU9Pd/slWGApWi1F+G+AMLCSuJohfcCAbKEbUSbLpwMT9+9XZc5fIQ9kI/JIAywNcG1J3pOkKSvPTnoNaOw1v3xtn+7Y8cvHmPJDVJnur8jnuB2iDgkYUCUAgpQDYZ4T0bOrqOHGLPwAWStO+O3Od4dJIk7cwiefr4D+z5/LWvyXolpABI8X8jxdKgewsavtndHIlbU5ycmtWxxIyeiFn86avWv3sbsGWpdo/zT4Up3QJ/z5ebT50M97HvRB+79mzqv16HyueCqYCshAJwtCW0/2hLaH/hQj4V5/8AWJl50IJBiToAAAAASUVORK5CYII=",
    "OTT": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADDElEQVR4nI2TX2hbZRjGn/f7vnNykrSNWRJrmzVZ0yy16drNdUXxX0dR2XQoghG8qzioA+2YwsDt4jCnF8pA8EIcKmJjnTtF58bcP8VsN1U2InghBbvlorTDImv2L+16Ts73eqOySQQfeG/el+fhd/E+QAPZgHBQkDaGlAPIAiAZIGYQsyNLtq0YoEbexiIAJO7cCQIDdHsK2QD1JvIhNyA7BYke7SOnIuGOlnQ0E1nd1LJqbdyLdGXmZ8/jzAPvvj4OwGuIMdE2EPelvsuXuilU57EmIV9ckYxw0EBiQxj9Y0/h0q9tZ4/u/+iFvwOomM02Cze4lliuIhIBT9Aflus+XrOskZlYy/dXguZU39yVVmu+9kbXw9dDmw/agRO7p/f8Q8CA+DK9PoU69fiS+wyfR65aZts3vendJ7c/MYGnR5cA4PM1Ax8kDbWDctcOXKw++CY5+bzp3ZRhQ5m6WsHSKMrep+m0pXT0/He55JHx0kmbtMbhfN5MJBJ6drq606+5rZVa5ZMY3AVVvRUMWnV9L/v+YKSD+ou8Ph7wmBfCZsuFZMwhrfFcoSALgE+Tk/5kb1dgc3HXQ1fnoi/POEc/U6OV8jUAP/41mEj1RTXjJ0+Jy9M97ZftoSHVXqkQlcveweZNW2Mx7+1w7RTiT+7BzPF7ptWJbDZQdYNJkygi6kK7RK6GjkeXPWv450uhfefOVQHgUKp/m1Q0Plu+7ud+j/LKDzNzHx55v6gAQENada1zJPCIrzkEwIswUtsvXPz6pTX3TQmBdVQ3Hrsxv4iNo0m3bXjE/GpHce8xohsN/+BQZuC4sVLfulTzhCkkPM+DCNe8gbENRvfzr+L03jPvbTl84DXHKUjFABVb+0MqgPs1aBMYYZKiuvrRTiEDGtp3Ee+OITU8aCwup2rHXnH2P3Pq43eYWRCRvoPgi851rVqrjf6y193ccXc28+xgbzTTHoIRu7nwy+LUt2/tLO4DfmNmIiL+n026vS2A4zjyP+8MkIOCLGFIOYWCZGbBzMTMomSXlA2If3v+BF/rMJV0mFSgAAAAAElFTkSuQmCC",
    "TOR": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAChElEQVR4nHVTW0hTcRz+/ucc3dw0nYqNaUtCNIwp7pSFZlFMoQghZEJBaFAk+NCDQb3E1KB88WWUSRfEiB52tDBCIossVMR1k9Au3hCLytmFrXY5O//z72EitrO+x4+Pj+/7XYAEcLnAAYDNbq+y7RLtqzSXSJsQjIEDGLnWvnni6tnCAYCAecAn0mpcnU7wAFhhyZ58a264JNsc3Gmx7M+CE2oivYa42w9KCFhtua+qpkDQOYqwsVL8ZicEjCNQ4/VCPEFVRzoQJd1DYe/2PHUqGIFfemScAXabVKYqwFhgvZ6s600IAbvZselB1dZoTSgC+dMP4k/iQczp6ga9jhOGxo09zR2zTcwDntSDJqpA1JCQGVgxDE+MZF2ybGDpGaqOekezOsLfDeOgQlpsUGCaGRACOJ1O7mRb0bEb4+R2XtlK2R8FPNXJadYdK7b+D8rAecnoBmJJNQbMA06SJCq5J49fPBLqNcr6Al7lFV4WVGNQV3rmADpd9X4HAPbUtZfXGMRiEeSYaB1CHG3rsl7gkpVfEUrmKk6VVja2Zx/1vk9ZAoCu6RxtAkkCARh5PmVo9TE5Mnh5vo+nQm5GpiLOP/T6WpqWGgKEvSYEKC6W1gzWtgAAoigmpZqiJyYX6djpulBu9bbgHSGgW178knK/1uFvGV1Qhh2Nvn2MMY6s3sTaHcTW+Cra57acs+XL/sE3hk6eYwpVEZz9qpuJhDlEKYnG303cGhnm5oxd8k+DudZGe5gsmJJTlZLDB5e7vZ/pk1uPM5sJYWhtjbfRoEFfXVFeM33PzCauW39vEUVbXNv/JQA8HvA81xseWqAjz97qr7z4qHfPvzz0jjHGrT7aP/gLOQoDaoo+V4cAAAAASUVORK5CYII=",
    "SEA": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADoElEQVR4nE3T3U9bdRwG8Od33ugp7TnQduX9tRuOIQQMU4iKcWRZw2TuBjRxRLOEZDfTxAuTXcy2f4DGaHQXQxOjRpPpGLsYWxwsKi+OGQ1bYcPyJisyKKcv9A3ac87XC13cc/+5efI8DP+HEREYYwQA6Oo6cOhg62FVlhtsHO9ImaYeTib+eri+fh03ri4AYABIeIwZQIwxNJx682R7U9sZp6I+b7XINqVQhgGGaHYXHUQIr68lrhXwZ9JXh79DXx/PQMQYxxEVFanes+cudrYd7istUiHBRA4MmWwGe7kMrByRWqju5iS7/PXo8MJPon6I/H4SyO9njEjsHnz7h94j3m7DoLyRS4t3lhYouBa+HI9Gbi4/Wt1saXjm48Geo5V5UwfPSTcQOG/2NzXxDAAa3xo8PXD85OeOYvce0/fEqdnbsS+vfH8C09NTAIDierV54PVPa0tLlZn7wV82781c8bS3S0tDQ/MCADRU155w2BXTZDxnEuNSnJLEqhZFT1+pwPLVr7Ye9MgFQiiVXPMMtDf0Nr929PzInbtDS8C7AgCQbuxqsW1u14wS5bLwKFztO+8N3q8qVjWXYnPabIXQ0ll425owPDMLU9cjl38c8zEAAgAIfDbd6OTMlfW/jRq3E+XOKgJXJwii6NzL5bEVT+jb2xGaDM7R6pYmCGSsYGoqaRIxAQDKnI6JSF4/bXe5JNkiYzmRQSwWx5oW34ml0qLDrsiq4sbMFm+6yp7mgquhRjQ/W8kxFhYAIJrIFI8HQ39sbkfmquxKcnppeTKa1ZeioeUNGHyB+pTH3lFf9cGxzq6XXPvcxm5m244St4fuISzA5+O+vTh6AbWWyc6OTt9X13/+DFNj008sFIm7Ey71wy8sYU2jfcVF0OKaifDiBgdAIL+f2KVLal/vG9eOvXjEIUvWZKS5sVZLJkwLx5XUV1Q/V1dz4BWno0Sx5xM53qpKWzHtFh48CBlEnMAxRrLX+4KtyO3IZPX88Zd7+tPpVH86vQNREMF4EenkDmQ9kyvf3yLdvP1rbHxy/CxjjJjf/2+JDp4PWfNJwMiJHCFnESVGVgWGYRCIuMryCkEUBOnGxFhoZHTkVHb81hx8Pg6BgCm87/NxgUBg9re6xnO8VOgrq6ixFIgSVFGArueRiGmYn19cnPsz+M30hU8+AhB/jPHfJQEiBsYIXd1tLc2t3jK7fX8BM81HifjKysbD3yPDwxMAUgwAPYEB4B/zXqcgoHQcKQAAAABJRU5ErkJggg==",
    "VAN": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADzUlEQVR4nDWT609bZQCHf+/pOW2BUuRSKAyhhQ4wFEHu6CC4kTHmvIFptolOowmJMVFjJrKBtYlb4sZiNMI0S+Z0LkNYMkbcTa4zOAhTkDHa0lKgHaVboZQWGND29PWLPH/A83x6CABc+2Sv6vY3fzxqBdYAYKXzWL7w6ZyydZ4qGAI+lOGnVh/81Rd7pMUEAJRqGUJ0QQAgADDQ2nA4NiWj1jU9flKWVVw/6WIr781ucGbnJkScABlxQpSkhHpzYvkr3WfPNB0+f3eBarUM0emCBAD0bSfUnsSSCVmEEGe7F/D9DRNKshL4zKRIUBAYH2/APLck0BTK8WGZ1Lo8eP2VvI+/u0+1WoYAgLu3pbpnPaXj9NUpWluuQJ4ihIlZmyFeuw2cRApBqBS2CDX97JI5kBbNcM3Vcpu956f83mPtLuZbFUR2cfIXMTsSGIPFgVMdBsHN0SXiWvbC53bCOjwAy907CB08Ty69m8A9WKT+C/c2ktL2vPGljpAgWb3x9Z4uPrdHb/VSg3GavJQ8gjODSqxyqdDkilEe7UTM5jw89jmIRGJYs9+mjW3T+K0u1ZNo7MxkEa/c/c/QFpYeuYKsRC5IinJj8rgVP96ZQcuwAhcD8ShWZWH/MwVQb03gWb+RiEMkwVG776nncp8vY9Z50U6Hx49wMYPCtGi0jSViyydAXelDnNg3i0XnBsb0JnzeNoOjo0o8kauhjmfp7JKPMtLoFBYEhOVYrK36sFcVxM+3VBidcaGxOwv6RSGoT4T3ilyoyphERUsO3mxZR8OhHEQIeOJwu8AI+Y3p9B1STD32IcI7g3J1InQ9CryWsYC4cD80RXZ8VGpCYfpDHMxdgXXSic7heVJZrIBtymxhVvRjN3eliql1jWUGDF68HzcBmbIUHUY5ajKsqEyx4VS/Ei80H8C/np2orFRhzLKCvnGHP13othEAjO3v33tbTTHlVzv/DJyrWGcjeTf6fGoMzjPY8gURJaZ4NScMXIwcQ2ZPcFdBGhMXKYHEcKuWEEIw1PxOtmz/B8P1113i8ZGJwKcFAbYwfBHSMCEoEcDPSdDvCKMN15yB6qoCTlchnuLXPDbngsNCKKUMISQ48kP9y7Ev1lz+1cCGXegaQxh9wieE+BHgg7AsE8KLQpn6Q/moUW3OjV48d6Dqq18mu46+nksAoL29XaDRaPjexoOZ6pq3TtqIbJ9+kQhtyz4IEERyFIfsOOqRbS5c6Ww63lR32+jYDhP8z7YEAO43H8lLKNpdSkQhSgA8tlaNpq7L/SWne8wAsH2iVqtl/gPIA7G6lzO4RgAAAABJRU5ErkJggg==",
    "DET": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC9UlEQVR4nH1TW0hUURRd59w7eid1bELL8TXTAx0npYcPrOyBlL0g7eNMfUREDhERZRJWGpwmo+hDjMDop+ijKOfai+q3MTCRULEko6+imh5mjM3TqTv39FH28NH63GttWHuvvQmmBmGM0X0OB+kEMDQ0JFRVjU+j/ReccwpKJ9WFEIRzPomQJza73W4dAL3E2PLUrFwHpUIbfvHiGSGkF4D4S/PTKgBwgC7kXHa63d+aipasMleuaokkJZXMSE5GKBSCOSUFeaaZD+8dbzxwwe9/7mFMYqqqE0AQAASECAiBpoqKtfnbtz94NDiY4Hv7RgegJyUnk0AgQMqXLacllswRb/PJNed8vufQ9T8ODqenz19RW7szbrPtuXj3TkZkdFTLy8uX/aN+SFRCOBxGMBj8XlxeblhkNHYPnD69Y+m2bdru9vZ3pAgwt1y+0v1G1+xps+egw9MuPg0Pk8ddXVAUBRaLBVVVVWhtbQUAceJYoyiyWmN91642Gyorz8oNdfX1Pgi7y+Uas1mtiQ1Hj5JQKIT0tDR8DQRQU10NKklwuVzIzs4h4UhYX7p5szH46nX1Lrf7DA3OMtd19vSgoLBQybcXIK7pkCQDtlTXoLS0DIaERPT29mL9ho3QtO+wWa2kf2AA1JZbvK+krJHsX7ehI6IkzMlIn50WSTXZ+/v6BKGUCCEgSxKEAEypJnyLxQBAzJ87lxi+fOmz5GTHPj8dfELG8zwEZJW2tb08f+OGMTgyIlLNMyUhfmVNCD5+eK/NsxfIW4tLXneeanaoQBQAKOecrvZ65VbA5+/uaah1MpphtUogRDMqStyoKJqu61pZxUp5r9OJSP/T/SqlUe71yhCCjDsgjDGqqmrcvWnTgRmLlzRHDZJpNBzG2FgMC3Jz4cjM/DB0+3Zd/c2bHsaYNP4bv0f4+5SPADbHwYM1KTZb4Vg0qomPw/3Xz5+7dR8Y8TAmOf/3WB7GpCkJQqbnJoL/3I3sEULiXq/MOZfFBLfj+AFxWjPXIPnuwwAAAABJRU5ErkJggg==",
    "HAM": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACn0lEQVR4nK2TS0iUURTH//ebh83oTI02Tn5pk+aIo0GIKUqmY1BQ9HLxBREtoie0SQiqjZ9RRqsWrUINWkTBB0VOSKZQIhqOWmYNPhvzkc6rqVHn8c3ztlBketjKH9zFufecw+Hwu8B6QyklCSFZOatvNCFeE47jJH/e8TzP/CuXAAAhAKXAgJlXLjHb1dWHzzhqyzIV3qkNKQCwLVUevDk87LNYOtIC89ZYdU2td6WWMgBQV7fcXamrUIRGWl7du3DiyHwvNcG3dJQueksmJ9w1N46d2uvtut8mC7pzAUAQBAYApCuTMDzPYwkZsqjfWZBKPeZDvOms2nT7mX3kgzw12FnoG+lsYfxyTVRWoaCUMqivp5RS5veFMDK03ql87bH2HXBG2B/BwObvYV8oZRMbD20MjWbrCgum2fp+w25CIqs76GlpfmAbtqm1rDbg/uZkM7LStGqpt7ive5LMWD4jLvqgKy1BcRlLVTqDayHIPFXIpduUSoWeSiTvpayeFW0fxy46ZxyI+kV4PSIsg7P09LVzeB5/Qu2Tczh5/TLMTS/IYv+Abv9x05VoPI6HDY3IytPnMh7XT2Ioyg/nGHNE15wrrEpTR3ftKSB9bV0xDZtKDaVGWNq76YLbGZsan4w4px0iBRzQJN+1O93jZLzf3Nj+uPU8ZQhSlAowSTKEItFgLBBUJGvUyMzJwpuXb7HvYCU8Lg+iYhiZeXqkaFSWMetEutTS8c45/XW6R71F6xYDAdXigk+Rnr11IBwOGeNiMNf2ZcofS5I2D/YOcemsdnbo06jdOjRabizKdxSW77yUoNPftDQ16B7durrjv9oKAicBQPhlFxgAhOd5JlFdjuMkFCACx0mqqqqkAIggCBK6ht6rUErJWn9g3fgFSVco/OlPc60AAAAASUVORK5CYII=",
    "VGS": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACwUlEQVR4nKWSS0hUcRTGv///3uud0XHGfFxtxsiyqLSgbFFEMERFFEQE3VpI2yCijQQVkZPLqEVRA4bRi4hyLFy0iImighJalJkTRU91fOWoozNz5z7mP6dF0UMMgs7ynN/5+DjnA/6zWCgU4jObVzofeZN5wXzwISvSDgDYklACYiKj63oOaEF9vc5isTpis8oqaxvgK6iELXIgNo0CyQ0GDxLqMyA68YeDY81Hop5ClzyVmpAT46ZUu9DHxxOGYeXMotKSclAePDk9TqbN8r7iPCRebMlK1plOUdzrkebJAsnlvpLKuZIigTEXII2iZoGGvgEVLlVCJmtjTpkXjk1QlHEUuWVI0hxU+4H3n6a6eXGh8jJtZKycMJyKchkTCRnDIxlRVaHAsi0hywS3KsHjzsGxXPg8mILjQHz4knaypjMsj03ao4Eqn2qagixDPK32L/UPjaTjj7t6Q0WqanKFlybTPLd5Xf0xYnyhYQ7Fc2KqQZaLlMoKbOWTSTwZHE6fir1hq1tOnF1v2+LC4lpnje3a0n/jYG/F9X09XskTfO31pVZWlRdcO3PqzNqu5/n6VCrbYhj5u398gYjYyZMXN5VUfYwWZETciL3aADiOe9mqB6zUXft1MNB49PCBG0T0c0cmAotE2nk4HGOcs1yJtmGoaf/q6aa9DdVd5vPThmkaG7etqm3teGedDbf3AYRgMChrmkbt7XUkMwYCdgtd1yUACMz316z3D3oLx144G1fEd4AcYOyiHfQH1NvztZqRfjzVNI0ikYhgM1NERBwAzoVbWz90P6TE/T3WZHS79bH7AbW1td1i7Bfz12hTKMSBRWr4Qsf5kXuNlIzuokuXO66ibEnx9xlmT+/vIvwH8qLzUE9PZ9MAIIH9OPJMeDY7dLw5xInA7ryta7zZW7eTMYFdui4xxmgW/p/qr7a/ATevPcPDUXb/AAAAAElFTkSuQmCC",
    "SJ": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADwElEQVR4nE3Tb0zUdQDH8c/3+7s/HHCH3J2H3HEHd3Ac/9IzRQUXDWtrCWatWg+QWa0WElGsWcy52pSam5Zb6hRtpRuN0gfIzPwzNaGTgZCmG+oBx8FxHhwn3D+4/7/ftwfV8tn7yfvhiwAAY4wQQpiIEvzSc3GTZ8733iPHTM0Dx4zBkJeDzDSpy2zS92nkiu8bd7w6xAv/P+S/YIyldRzuPOjzPvlgTYVFrFAo0PBJBw7uaYJMKoU/GMa063GiqEB7oq35nc8IIXHGGKGEEMoYk3X+2H3hhu1OS+ObdWJOKuMfjk2wlzdaMO1wYMnvY6p0ym+trZTcfTTd2nW2t5cxlkYIoUQs4tDc/vXReV/ww4/e3p64OXhPoorNIB7yYy4lRzTOcC+mhmfOi9erTWjYVpPo+K5LkqdVH/l23+5WkXN8ouq1XV/sGh78i18ML4vry1QYnphHH60Cn56D7MQTzEaiiEf9yA5PYvcBu/hiz1V+w3Prm2fcU130aNf55rEpD0V6JooUKSI4+vGzWw1RVi7SuCTmPHbM2s6hSf0HPi27hYL0BIEiC+NTHu7IDz3NdNQ+WRMOLUGTu4ruLIngVtII3bo6LDtvwzd0Dp6HI9hp5bB/kxupeRdaN/DIVufQUCiE0TFnDQ1G4lohmUKBUkI6XRYMqBtB/Q4s3L+CsNcJvWUt9lZ6QTgCgSfI49zQrcwkfCKJQDiipRQABAHzgWWMy6xIRUJwjlxFJOQHURpRqpFiBQtgMSZDJCVGKEawHIkBAMBARBkyqSdDnmGorVrLdtTryIwviGFlOW70BzCbArxQ4o5lP9JXqJCIxZClVKEkv5tNudwkSy57TE35uTbrM2YY9TrB1v87jPIkttWuxxt1W6BI+eDwhtE7LkCu0TJ9+bNsciGOonyt8GK1FSVGvY143e7qLQ1ttlH7lPB501t0YXGRcCIJ1lUUYfDuKK6NOEByKvDuS6tRsUqEy31D7FT3ZaHSaiGXzhzaTMQiDi3tXx3P1+ubSky6hMfrk1y6PoB8XQ6MBXkQkglQSuALRqHJlsNSaEj8+cApcbndx04e+rKFAKCMsbS2vQd+LS0uqqWMZ5qVKuH8lX4671sgZpMB5gIdk0qlwpoyMz199jeizMq4tm/Px68QQuKU/aMpcrijvT4QDB4ftTt4mUzG9d2+T57faIW1rBByhYIshqPcNyd+4kvNhmP/zlHGGCNPc6YEuNk3sPnC9YH37ROuGuvqYv3yUgSB0JKr3FLYX2zKO7V96wsDT3P+GwwsvTTxROpLAAAAAElFTkSuQmCC",
}

TEAM_COLORS = {
    "BOS": "#0E4D3C",
    "MIN": "#3B2A6B",
    "MTL": "#0A2A5E",
    "NY": "#004F5C",
    "OTT": "#A6192E",
    "TOR": "#0267B9",
    "SEA": "#004C4C",
    "VAN": "#0A3D5C",
    "DET": "#2E2E2E",
    "HAM": "#4A0E0E",
    "VGS": "#6A6B2C",
    "SJ": "#0B3D3A",
}

def current_season_id(today):
    """The regular season (not playoffs) whose dates contain today."""
    resp = http.get(FEED + "&view=seasons", ttl_seconds = 86400)
    if resp.status_code != 200:
        return None
    seasons = resp.json()["SiteKit"]["Seasons"]
    best = None
    for s in seasons:
        if s.get("playoff") == "1":
            continue

        # Skip short one-off entries (the pre-season is listed as its
        # own "season"); a regular season spans months.
        span = time.parse_time(s["end_date"] + "T00:00:00Z").unix - time.parse_time(s["start_date"] + "T00:00:00Z").unix
        if span < 90 * 86400:
            continue
        if s["start_date"] <= today and today <= s["end_date"]:
            if best == None or s["start_date"] > best["start_date"]:
                best = s
    return best["season_id"] if best else None

def fetch_scorebar(season_id):
    resp = http.get(FEED + "&view=scorebar&season_id=" + season_id, ttl_seconds = 600)
    if resp.status_code != 200:
        return []
    return resp.json()["SiteKit"]["Scorebar"]

def record_str(g, side):
    # Full PWHL record format: W-L-OTL-SOL, always all four numbers.
    # The scorebar carries Wins (regulation + OT + SO wins combined,
    # verified against the schedule), RegulationLosses, OTLosses and
    # ShootoutLosses for each team, exactly like the AHL/ECHL boards.
    return "%s-%s-%s-%s" % (
        g[side + "Wins"],
        g[side + "RegulationLosses"],
        g[side + "OTLosses"],
        g[side + "ShootoutLosses"],
    )

def tight_text(text):
    # tom-thumb with 1px squeezed out between characters, so a full
    # four-part record fits beside the abbreviation without crowding.
    parts = []
    for i, ch in enumerate(text.elems()):
        pad = (0, 0, -1, 0) if i < len(text) - 1 else (0, 0, 0, 0)
        parts.append(render.Padding(pad = pad, child = render.Text(content = ch, font = "CG-pixel-3x5-mono", color = "#FFFFFF")))
    return render.Row(children = parts)

def fmt_time(g):
    # Start times are shown in US Eastern time, converted from the feed's
    # ISO timestamp. (The feed's own formatted time is the home team's local
    # time on the ECHL/AHL feeds, and already Eastern on the PWHL feed.)
    iso = g.get("GameDateISO8601", "")
    if len(iso) > 20 and "T" in iso:
        s = time.parse_time(iso).in_location("America/New_York").format("3:04PM")
        return s[:len(s) - 1]  # "7:10PM" -> "7:10P"

    # Fall back to the feed's formatted time: "7:00 pm" -> "7:00P"
    t = g["ScheduledFormattedTime"]
    parts = t.split(" ")
    if len(parts) == 2:
        return parts[0] + ("P" if parts[1].lower().startswith("p") else "A")
    return t

MONTHS = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

def date_label(g):
    # "2026-12-17" -> "DEC 17"
    return MONTHS[int(g["Date"][5:7]) - 1] + " " + str(int(g["Date"][8:10]))

def header_status(g, show_date = False):
    if show_date and g["GameStatus"] == "1":
        return date_label(g)
    if g["GameStatus"] == "4":
        if g["Period"] == "5":
            return "F/SO"
        if g["Period"] == "4":
            return "F/OT"
        return "FINAL"
    if g["GameStatus"] == "1":
        return fmt_time(g)

    # in progress: show the period
    return {"2": "2ND", "3": "3RD"}.get(g["Period"], "1ST")

def code_fits_dina(code, record):
    # Smart mix: preview codes are set in Dina wherever they fit beside
    # the CG record, and fall back to CG on rows that would collide.
    # Measured ink: a 3-char Dina code ends at x=33 and an 8-char record
    # starts at x=37; a 4-char Dina code ends at x=39 and a 6-char
    # record starts at x=43. One character longer on either side and
    # the two touch, so those rows use CG codes instead.
    if len(code) <= 3:
        return len(record) <= 8
    return len(record) <= 6

CREST_SIZE = {"HAM": 20, "VGS": 20}

def crest_slot(code):
    src = TEAM_LOGOS.get(code)
    size = CREST_SIZE.get(code, 16)
    if src == None:
        return render.Box(width = size, height = size)
    return render.Image(src = base64.decode(src), width = size, height = size)

def team_panel(g, side, flip, align_end = False):
    code = g[side + "Code"]
    is_final = g["GameStatus"] == "4"
    scheduled = g["GameStatus"] == "1"
    other = "Home" if side == "Visitor" else "Visitor"
    winner = is_final and int(g[side + "Goals"]) > int(g[other + "Goals"])
    ink = WINNER_YELLOW if winner else "#FFFFFF"
    show_record = scheduled and flip

    # Fixed geometry, same as the other side-by-side boards: the crest
    # sits at a pinned position and the bottom line lives in its own
    # full-width strip, so flipping between the code and the (wider)
    # record never moves the crest.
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
                        children = [tight_text(record_str(g, side)) if show_record else render.Text(content = code, font = "CG-pixel-3x5-mono", color = ink)],
                    ),
                ),
            ),
        ],
    )

def game_screen(g, show_date = False, flip = False):
    # Side-by-side layout (his call, 2026-12-30, matching the SHL and
    # Liiga boards): away panel left, home panel right, score (or VS)
    # split across the seam between the two team colors, no center box.
    is_final = g["GameStatus"] == "4"
    show_score = not (g["GameStatus"] == "1")
    if show_score:
        away_ink = WINNER_YELLOW if (is_final and int(g["VisitorGoals"]) > int(g["HomeGoals"])) else "#FFFFFF"
        home_ink = WINNER_YELLOW if (is_final and int(g["HomeGoals"]) > int(g["VisitorGoals"])) else "#FFFFFF"
        center_child = render.Row(
            main_align = "center",
            cross_align = "center",
            children = [
                render.Text(content = str(int(g["VisitorGoals"])), font = "Dina_r400-6", color = away_ink),
                render.Box(width = 3, height = 1),
                render.Text(content = str(int(g["HomeGoals"])), font = "Dina_r400-6", color = home_ink),
            ],
        )
    else:
        center_child = render.Text(content = "VS", font = "Dina_r400-6", color = "#FFFFFF")
    body = render.Stack(
        children = [
            render.Row(children = [
                team_panel(g, "Visitor", flip),
                team_panel(g, "Home", flip, True),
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
                            child = render.Text(content = "PWHL", font = "tb-8", color = PWHL_PURPLE),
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

def pick_slate(games, today, yesterday, hour):
    by_date = {}
    for g in games:
        by_date.setdefault(g["Date"], []).append(g)
    dates = sorted(by_date.keys())
    if hour >= 12 and today in by_date:
        slate = by_date[today]
    else:
        with_finals = [d for d in dates if d <= today and any([g["GameStatus"] == "4" for g in by_date[d]])]
        upcoming = [d for d in dates if d >= today and any([g["GameStatus"] == "1" for g in by_date[d]])]

        # Finals stay up while they are fresh (yesterday or today).
        # During a break, once they go stale the board flips to
        # previews of the next games instead of sitting on old scores.
        if with_finals and with_finals[-1] >= yesterday:
            slate = [g for g in by_date[with_finals[-1]] if g["GameStatus"] == "4"]
        elif upcoming:
            slate = by_date[upcoming[0]]
        elif with_finals:
            slate = [g for g in by_date[with_finals[-1]] if g["GameStatus"] == "4"]
        elif dates:
            slate = by_date[dates[0]]
        else:
            slate = []
    return sorted(slate, key = lambda g: g["Ord"])

def main(config):
    focus = config.str("focus", "all")
    rotation = int(config.str("rotation", "5"))
    now = time.now().in_location("America/New_York")
    today = now.format("2006-01-02")

    season_id = current_season_id(today)
    games = fetch_scorebar(season_id) if season_id else []
    yesterday = time.from_timestamp(now.unix - 86400).in_location("America/New_York").format("2006-01-02")
    slate = pick_slate(games, today, yesterday, now.hour)

    if focus != "all":
        focused = [g for g in slate if g["HomeCode"] == focus or g["VisitorCode"] == focus]
        if focused:
            slate = focused

    if not slate:
        return render.Root(
            child = render.Column(
                children = [
                    render.Text(content = "PWHL", font = "tb-8", color = PWHL_PURPLE),
                    render.Text(content = "NO GAMES", font = "6x10", color = "#FFFFFF"),
                ],
            ),
        )

    # The Tidbyt shows one app for ~15s: EVERY game in the slate gets
    # shown inside that window. Each game gets the rotation-speed time,
    # but if the slate is too big for that, screens speed up so the
    # whole slate still fits in 15 seconds.
    per_screen = rotation * 1000 // 30
    fit = 500 // len(slate)
    if fit < per_screen:
        per_screen = fit
    shown = slate

    # Preview headers for future games flip between the game date
    # ("DEC 17") and the start time about once a second, so a slate
    # days away still says when it is. Same-day previews, finals and
    # live games keep a single status text.
    frames = []
    for g in shown:
        # Same-day previews just show the start time; the date flip is
        # only for games on a future day.
        screen_date = game_screen(g, g["Date"] != today, False)
        screen_time = game_screen(g, False, True)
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
                    schema.Option(display = "Boston Fleet", value = "BOS"),
                    schema.Option(display = "Detroit Clutch", value = "DET"),
                    schema.Option(display = "Hamilton Havoc", value = "HAM"),
                    schema.Option(display = "Minnesota Frost", value = "MIN"),
                    schema.Option(display = "Montréal Victoire", value = "MTL"),
                    schema.Option(display = "New York Sirens", value = "NY"),
                    schema.Option(display = "Ottawa Charge", value = "OTT"),
                    schema.Option(display = "San Jose Sea Lions", value = "SJ"),
                    schema.Option(display = "Seattle Torrent", value = "SEA"),
                    schema.Option(display = "Toronto Sceptres", value = "TOR"),
                    schema.Option(display = "Vancouver Goldeneyes", value = "VAN"),
                    schema.Option(display = "Vegas Vanguards", value = "VGS"),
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
