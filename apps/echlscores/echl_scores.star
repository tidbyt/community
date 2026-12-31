"""
Applet: ECHL Scores
Summary: ECHL final scores and game previews
Description: ECHL scores with the two teams side by side on their
    team colors, crests above their abbreviations, the score split
    across the middle and the winner in yellow. Mornings show the most recent
    finals; from noon on, today's games appear as previews with start
    times (and each flips to its final as it ends). Scores come from
    the league's HockeyTech scorebar feed; crests are the league's own,
    embedded at 16x16.
Author: gomipanda666
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

FEED = "https://lscluster.hockeytech.com/feed/?feed=modulekit&key=2c2b89ea7345cae8&client_code=echl&site_id=0&league_id=1"
ECHL_BLUE = "#2F80ED"
WINNER_YELLOW = "#FFD700"

TEAM_LOGOS = {
    "ADK": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADFklEQVR4nJVTTW8TVxQ973k8cSwjR44Tm5iojj8wToItUjskDCqiMm34qNogWFSQIuAHAApLpC5Smv6C7lhU6qrLLqgoAqpQUokFpMY1CdiGmGaCjbETcOzxm5n3WEAQXxvu8tx7ju65Ohf4QFFCAABjX47tnZw8e91msxFCCMgr/K3ZdwFCCLgQ8PX0tGuNxq8tpu/cEol41nvvirwnIISA3W6Houy8UMjlXfn5+duJRGJYCAHOOWKxmEdRlE0AQCl9W4ASCkII3G73BuWz3d9uSyay9wu5XcFg8PzpU6fPjY6MpiaOHL3e4/WOfXADAQEhBIrF4vNyqZT2+nw3NE3Tiw8e9vT6fFOdLvflLo83PL+wcHGdI73pXQgBp9NJtw9vH13IZmS3d+Nxv7vr2KM/LskOatF270khl7vPVVV9sm5XepMcj8Wi419/c6mpNXsDgQD6wpvBKmWIm7cwlPpcljins39dSxumabzeYP2qiU8T8enp6bn+wUEYhq41mi35zvwCtdrsvGma9N/vz9NIh4vVKsuxyMDAdzdnZ38BAAIAVquVHD0yweJDCYkSwYqLi/KVy39CtsoIb+pF6p9b8MvtuCha/He9Qds3elfK5XK3uqzqkrJjR/zQocNn/stkjMX8PXr1ylVZCAFKKawWCkflKTLhPlxgDVS4QaWmnbk6OjqqtapDCFGTulydk5vD4YlkMmHkcjlaflJBm60N3OTgnEM4nSis1LCt043VpxWYQkgAMT7x95158LAwQ8KhcPDkiePZVovRUCgkRaJbkEmnEQgGUcjnMTIygr9nZjCqKMhm70JAYFld5uMHx+kPU1Ocejzdgf0HvpIcDoeRHE4yTdPY1lictdlszN8XYPW1NeYPhpgpBOv2eljp8WOW+mKPtrK62pi7PfejtHVwcEqSJHonnbbVajWUSyVE+6NYWlJhsVDoug6n0wlKLXj+7Bmq1SpUVZXr9Tp0w5ghB/bt+8nUzaH62pperVV/NrlZ15kOi8XyKmGA4C8TSimFZJXAWi3R3z8QfbT0/2/vvefH1guzZGLegLOzUAAAAABJRU5ErkJggg==",
    "ALN": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACu0lEQVR4nKVSS09TURicczi9t6U8SmuBPoDyEHkYxGIkIMYY0UUTWbDAiGFDiDtXutJEl2iMMe5MXPgHjGFFgiSIBogIGALhIYKA15aXhUopvS2Hc1xoQetOZ/VlMvm++TID/CfIwUAIpJQoLausUs0233pg8SXfiwUBgBmMttz8omYmot1jI8MTlFIIIQAALHmjHt83ebynOstrz3VGw2EIIZBiNEJVjJgf6X2drKfJhACERXLuFnzHJCDMoKKAyB2THuVCSpGsZ4QQAATk1zNSUahpZIzlr2hMq/bSvT2O4qkJNpnnYfsWAyWUghAKSgEpJZiUEoCElD8XqIJHxtMt6AmGce/6NXyaX8CDeQ3uDCsMYi0ihcA+Do2wAk9hjs3uqN/cjuhqCtndVcy+8sBXNJS4mDk9FUdLC9GQoTLFr2HJW9JW16B2R+P7RleOLdWvLQ0Rk8lES45VnpVp7v4juXnoaL2MwPIibHYb4nEdTqcDAf8qjKoR2uoGuvvHkKYSIPzl/Pt3Q28PYrRZLSw7v+JGubf+fooU1HfpDHv28ClqTlbD21iLvjejfH0zJGKh1dsLU8NPNP8KP0iBEILgZojPjA89HurtaiGGVKbvRvQ5bQOj05/h8eTrY5NzLLa1fKX/Vdcjzb/CCaWHMUopQQgBpQR2h/tCZbFD9PQNUEdmGhQeRzgcoy1NjRBEbaSUglIK+atI5PcWOp3ODEtR3XdOCEKrG7w2ust0PYZFt5MXVpSK4No3RQ98yJyemd1OtPGPIhWWVt1VUiCqsP2i/bibRe2ZXMmz87bTZcwmYsxht6Kqpv5OwjUA0MT1rCyryhg2tmYHsgZHB1oHg/6rxQ0n2MX2ZjYTizyfW/CHwuvzbapBfnS5XKbE2wdQVSNBEny+ppvt7R23KKWwZucoCd5sNv+l/Wf8AN6UJr5EOdUtAAAAAElFTkSuQmCC",
    "ATL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACe0lEQVR4nM2S30tTcRjGn+/xnOPZOJvzx2yJUpqOXG65MiLDEMRIJeiiTC8KIojA3UgFUl0kKEIQBnnfRSRdhdCFDS1CdiNYZIrmj7XlJv5AnTvaznZ29v120YZKf0A98F6878vL+8DnAf4rkXRxhAAAzrndF6+0tER6urpWrbKcCwAkvcuIyww5jgMDwABQxpBrsYjNdXVecdEv+7zeQxwheQAAxg4+5TgOlNJMn53D8xYmiokiWW4vMpkGpHhCIyaZj6jx6fUd5dFSNDqsM8YyNzylFJbsbFtjQ8Ot407nk7WJz6J/6hsOu1xIMAY9EBQL7HasTk7GQltbXu2PyT0HTfX1nu7e3hdJxpBntWI5ENCeXb3GnW5ro5c9HeL9S02aqmniFqMeXRQH7ccqLjhcVe070aj9w/BwD19eVvbYlJ+PpWBQlwwGfszrFTV7Bea+z2KusxPSKbdYabNRi9F4jwjCgBqLIRwKTQf8/tfbqvqRyDyf4zrh7M+3FTbf6ejIOVldzb0ZHBTfDQ3BdeQoduMq5gNBnRkNvBIOv5wJh+8C0PaTAwegvLCw11JS8vB6ayt+razo70dGeBKJYDOeQPmZGvpzeRnFVuvGJ5+vSE0mU4QQMMZAMlwlQSAFZnMDr2k3nWbzjV3ZpG3uKOLZxka4amrwtK9Pr3I4+Inx8YJ1RdkkaeQ8S3NVNY2FNjZGhaysUSIZvuRqif5tSuNTMzPSmM9HU5RS2WjErqoqwB4K7gASQpBMpRBcX3ueEoS3VW63FFUUmiUIOF9bKy7Oz9+OJZPJ/Wk8mMv0gAGQCMdXOyq7i0tLPVTX1R9+/4OvCwuv/sr/P9dvA54M0wJsxMYAAAAASUVORK5CYII=",
    "BLM": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADbklEQVR4nHWSX0xbdRTHv7/fvb297WXQUuhfKLSUUtbBHNNAHBEB9ycQDGRkuCc1ZmNbdJnJnHt1RonZw16W+C8x+mAW5UFli7i4zGmYmQ5UZNBFLMImf1f6j9LbXu69Px+2yct2nk6+Od9zPifnAI8JA6VcaEfTHcnuXS90eIeNgrjtUXVkMyMAY3B4fPWVe/vOZm7/NmWCciI6Nw9VycESrEdpse3jyeELrymammeMAQDopp8CALEF6vqqDvbvKfQFT+QVTXe5ndDA6Q3PtimBzgOHOINRYoyBPJj9PwFnMEomi/0HPZd5xeFw3qguVGhdyCnO/psDyIa6xBfz43dTg8pff7wIjlMUTdUeENzvYRClXYzQNMuuRS3PHxbq2luFsJ1HiUlFva+AN0bncHY9+/TF5t1Zr6V0HwBQQjZXoDzvkWPzJ7e4K7efef0Yz3NGZebOCnaGSxCTGbpS0L0H9nuut+9emcskrwKAzgAeYCCEQE6vflYSahiw7nzm5ER0Jns7aRAdaxtQUwrU31N6sqQ4d1w38/LorUsbeVkmhIAxdp+AEAKmaTpTla9EZxn9/tx7Zv/sP3QuLWB+ZFX3xGV6pa3D7JCKBMPq4sajz/hQEEzW1mDtOYlhx3pSrmc2G0yJ5eysq3w0kU5ciM1EPlFVRWG6vmmy22ymro7Opt6e/e2lRUXiQ93r8DSHd3XckADD4x6OAMDxQ0cHQ0829cbTGXgryvH5++ePFNiddUMT04Kz1OZWGIkoubyxsMDMZbJyXslk9Ezkl7eZpqYIIQQuuzN4tP/V8YGBgdxHX3xpuReZwp/TURjcFbj80wi8ZR5sDdXgm0vf4qlwLaxWK4Y+Pe9KJuNLPGMMjY2NgT0vvSxubWjAd0MX9arqgJKNx+gbxw5TeSaC2ppyvczvQWX3cwjUhNQtJjON3BwZvHn9agt1WK1F3b0H3znVf0RfSaYEp8sOX3W10NX3AkZHx3D6rTO6O1jLLy8vo7WzE2PjU0JO1cSulpZmoyiF+Z7uvmvl4e1P7GtbUJmm8T/+/CsW4ymk0mtChb8KX596Ez6fH4sLC8KV4ctYSiQg5+XsxK1JMxOk04RwQrHH6/+gwlfVMz39N70XW3yXyekPAeoE9Dyo4IKuTIIKNaA0STiOsPz6XfDiNp4jY/8BJ7hlPLFrS3gAAAAASUVORK5CYII=",
    "CIN": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADwElEQVR4nE2Tb0yUdQDHv7/nfhzP3eE9D3hXJMdxKAy4y7soyo18wU4q0sECR+IYSRvONa2FZiazZVrkilzzhWGTCuTPklpbIaZu2Wa1OLYSDk9LiX8BQw+4O+4enufud8/Ti2bz8/6zfd58CAAQQqBpGgDAbrebTQbDTkEQG9NF8TEdpZwkSf5QKNwZlWJ9srwai0ajhOM4pKamquS+zPM8NuTm7six53y5ddtWftNTm2BIS0MwGMTf4+Pwj47C5/NBZYzlOByIxWKQ48oEAQCe51FYUHiy3OttPnDwoEppCvvm0kV69bsBbnp8HKLFopZ5vUwUBb0gmLGjrg43AwHsbto9QQFgfe76+nKvt/n9Ex9Ex8YCaW3tp/X49geMJxWVlJZgZ/0ursTj1ttz7DCZjNA0TdXpdBzhiMrZsmxrHHZ796GWw/FbN/9MO9vbjdT+QXxGbewAn8l5/BNcb1sba+/ugm9oGLOzc2CMIZFIAAA4k9HYWF1Tg8CNAIb9o5i6cBnHaCaYjtDSjEz5qDk72jGj0dCpDvmL833yvXtBGYAsiqKsqppCM9IzXnZ7POg7102DUPHkksyy9AI9u45vfXdu7GhC1XAsz72/c0E80XT5Gk5qGorz8hFcWoKR552k4plnE6fPtNPmfa9i6K9b6icrBpRZbHH38oj57tx8AgBSjEbU5LuKllic3FFiAGMAIRDMgkKTyaRqMhiRYc9G07VRlBstWEYSlHC4T0oKJS5qcN9NgptJZRwIBxWA0WgkNBwO+5cWg09UVVern389wCWIxrJCEv+ezdn6DiFHkpqqtWQ739w7px4/tRrBQtXTaKx6ATOzs+jt6QEXjkQ6frz6Eyq3bGGPNNRiD5ujf0gh1E2uvDEsFEWHxEdX6mek45PSsvy9qItXb6uUyyuei1ofssrBxeDbxGazpTkLi8Jf9Z9niqzQ012d3K8DF7DunyBbw1TqZhQNMLNmaYqyXdtx5PX9sFjXynW1L/L+wA0LAMBV5Kx9be8+TVGUlVVpVRv+/brW9mm7VvJ8RfLxtQ8nG9KztJqGBm3k+qimKMpKy6G3NJfTtQcACADo9Xq4XRtbXS7n4dLNm7G4uBj/7edf6ML8PGdz5KCsslKtq6pimqbSjz/8iLt05Ur77Tu3X4nFYvh/Jr1ej4L8gmpRMHcVFxenbfR4sCEvD1arFavRKIZ8PlwcHJSnZmaaJiYneiRJAiHkv4IHd3Y4HKZ0QdguCOJLBoOhWE0muVA4PBKJRM7FVqX+6enpyIPOv253tAiXgv74AAAAAElFTkSuQmCC",
    "FLA": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACdUlEQVR4nMWSu2tTYRjGn+8715wk7UnSps2lbdpKoQ61UNCC4OAgVEQQhy6CiINDV/8AFx1ddHDXv0BQVOwg3gZtKVSaqk1LY3M5MRdPbs055zvf55ChqDj3Wd53ePnxvPADjjvkaJOAcERHeGRCG5u+pMQSl9ueGAt6w3Yn9/Im8p/XQSgg+B8AGSB9jKQRklq4ai6eeKJRDZIbgtrwGBvQJmnFnOWErIMQQOBvgABAQARHLKmkO0qFtYpRN8wNvUM6jA6WqFTbX+VCAMIHCDnqLgAKEEAIEKoQ35xacaoxOeJmdMYkimBLDVHGA3FzRk/MxKGEKYQAhAB4f5J+LQEEx0P0wvmdkDsSYz2dyhO71DdKiCtTMKPAdq0ApWxu6VXxulHf+yBrrZZf5wcElAKcQ51duha9MvCYWFrPIUJ3jDK6joDUjeHU4BnXlvMo1m3V82VEEgQ95qCb677rP6QPqwPXz1lNuTiAVgREkmhSGUcwoEF1DCym5hExgihVGywcklgmGWf3796Zt3be5GQAoOZwollUvlxcWD7NDFmdNhPIxGNwPZc73OdUYrzjdHgioaNc7yL/qxtqVLYLAEAplcDLW/tjueqt+ficPDea7nKJ9WzHdqWAoE3Pk6EYanI0pWfSab3tB/S6lX8lU+ETQiBz7iM8uXhy6cbKW48f0iaXDN2IYGgojE67xVm7vraR3Xh/aFfWrOKPr267Vvq2+anAmSNACEgwmg7cvvco2xLBiXbNshy79Hwnu/m0sJtdswp71qH90wX8/0gsIKfOLj882M+9+Lj67MHu9sb3XrPi/n1KKQUhpC+hADjn+EfJY8tvILEdBl36F5oAAAAASUVORK5CYII=",
    "FW": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACF0lEQVR4nO1SS2sTYQCc/fbr5sXu5ktItjGPmgcFG9sIhZLiUQXrA60niYIoKHiQeuhVBAv24slDvPUgPehBpFAFC9KCUFDswVotGmJimlrzamjem8RdD8VC/QeCc5uBGQZmgH8e3D7CcSAcwGw201DAFfC4D1yKnRgZn332cmKlxOvZb1+XqpWdzl+e3Qxd1/fEa5cvPoyPSbf4L4ugkg2olpALnMSjhfXppx+KS04m9m/9zL3ieV7Za8DzBBaLaLx5Nnp1KlJ9oBZSqPDMmKwLUGHQ1utG8p33kuXPKQT9B7G5+QM+n69BZVm2+f3+mNPpPG+xWI4FIoN4nHmP1VwYK9kaSo0u7HZGtktFHBnkuvVKpS2KkllVU/i0tvaa9irKbUrpHcYYdF3HzNxiu1xtCg4mIZfPw8YY0G1CAyDJDKJsNScSibe1Wu1NOp2+zymKck6SpCetVkuLRkdptbqjtVWV5so1Qo0WIpkF9Fs5OBob7QsjHmG+qMzdi8+OA9ABgGqapomiSFwul9DtdkihUITXpWDUY0BfZ6MbkeokaG7C7rALyypdnXm+EAOg84RA03UQr9c7YTKZBLfbvZ1MJqczmcyQradz9/RwX+t6hNDhgSAhzIePvWdqN+bLk9mtfIMQgl+atrtcOBx+EQqFjlNKDX8W6REMnJkp7Mqpo2Pxqcl3hwcORZhVNhAOINy+6/wHgN/CXMJRJIlcawAAAABJRU5ErkJggg==",
    "GSO": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACj0lEQVR4nM3TS2sTURwF8HPv3Jkmk2TymLyapE/TmlbakrZoK4LgprgU/Apu3Lr0AyjduBMEv4Hgwo3dFPpALAhqxbaUPq3FtElD0iRNZ+7M3OuiCtKluPDs/nD+v90B/ruEAlAGc533ivnB5VxSi2TiqlHMDy4XurL3QwGwy3365xEP+8L9ybF3mhh/fXZ+fpBOhkdzmVixZbV3VDH+Kp+aXElE9CgAkMuAr4MgYyafe3bXjVr7wKo2y7cFSy0Go70LjbPKnUpzx3KtzolMLPXC30EgfxH0t8Y5cFw/mmWKJxzacD1Vz5arjVat6baMZF/XOa+7qirEUf3HrO0ABPICIAQAIRBSwggEMoQIeJ5DNaa6x0clXXhc7+vrd4UnKYhLw4FgRggJEAJCAColIOWFVqrW55ru5id4ft2yLaEoBEE/c9fXVwUhin5qb334Vq6+AS5+pASYabBQIm7OALKye3iyaLmlxz41N3elK8wrdRUhnQjFaUBhpiC09KxYGL3rePVrtuN9L1eq8yydMB4Wp2eern39jJ6MnI8nErWNjZI4LIe0dDqFNqdUZTr1aENkewYf7e9ZE90Dfbiay+Lj+7cPSG82OlYYub6ytb1rjYyMRRhTwLkl2u02HO4gkUzBtm2ojGJhcYmOjg5ZQjAueAM7m6tD1BOeGolE2dTUTWaaca7rIStmpkXMTCGZzkFhGhRFQ9AwkR8o8FxuQNvf32PxVLceNGLdLOBXbnHbYkf720HJa9zvV5njCBBCBKQLTwCUAOUDAdMw6OaXBT5cGNAJBDTFmSbhINN0n1Lwq7Jjcji85HpSeK6kABAMMDiuhEIJbNvljFH95JQ/Wd1qvdQ0FmmcOWv/ckZ/l595Nh1qTl/1sQAAAABJRU5ErkJggg==",
    "GVL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADLklEQVR4nKXTXWxTZRgH8P/79m17zs45XTs2WgbrBKFMFxdB5jY252JBQECjZJoY/CDekOiVId4Yb7jw48IrNSbcaEiIMfGCOTUIqGNsdIxsNtJMx5bajXXQtV3T049zenbO+3o1YrI7/V89efJPnosnP+B/hmxYEIL29nYtvPWhA1s05RSxRJfwyGup/OLLo+PjNxzbAefOgy5bHwBAUerISydOfpy3fe8ZC7NoNWewM1Sxt0bALix2vfnLb9YNAFA1jTq2LQzDEAQAKKXgXKB/ILpP3bLnVuaPmEngQs122MFOBa5QxF5eWv78z7mlUUHdmeeOHvvKccB/vfLDIFu/Dgi4XF5fX2nSdp7usJsf65Jux3+kj/vjkDR4HunZcaa46fSZbLUOQxe/x/EjvShXajEqhADnHLIsI1jvPWWE22j7kUFPzibUMGw+eq8DSbMZX48HrMTf5erR6D6rPrAJk9N3YJmlEbatpcXb3bnnHVkJ+KHPn8T24/a588OeSxd/xouHmnG6ewmdvhV8OtTIzo4k2d2FpKUX7g8vl4qJ2PXLZ8lbr78WGzy4u3tGb0Vscsp++9UonZ27i/trfmxPfwmaXUEiE0LG8pit4WDdxEqx/9JPw9fXv0ZHxmLHhuLs20iIWntdE/jsg3eRSi4iEvTiwpiGZGknuKTytibCJm+nkCxIH+7vjz7xwvMn3tgVaQsQADgcPRDt2axcXdGNqgNZwpoBVVR4g1+lLmEjVWZIVwl+zwJ92xjd1SRD9rgxbSmfMFlVyaObA++7Ld1UwVlHg87jBYa8pdFyCUgZCmTU+JMhlx1WHW5ZVTq7oLP+3UG2mk1fZqqqUdPt21EPXVrVwnw6vwwTLsDt5vmKSV9pKVs5k0gqamzV7UOW+ADVEx/L6eemp26OEADo6+7paKj3P+xVVGmgrnK+VilZBies7DCuKKpUJLJZcMR389niN5ncvYn0Yqqg67rYYOHZ3v1PdYUaRyl1rNDeAU8+m8OVqanemfm5W9n0wtoGROsWKKWAEFCbQsG/IH/UqPqeqZStO/FE4otr167e/Dc0QgiEEBBCAEL8Z8UP8g9tD2XQzjV70wAAAABJRU5ErkJggg==",
    "IDH": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACYElEQVR4nM2SP0gbYRjG3+/zu3ghuUsCSQg5Ek+HYvS0QaNpQbkTEgcHhVYqIq5dOpS6CC1dHOvgFLp0ENsOnYQ2dNHYKgqixXZoo/VPkQZMPYwR0/vjcbnrUBQK2rX9jS/P88ALP4B/Dbr0iBDYtg0AAAzL1kQikXiXJI3zPN+zMD9/930uN1utVsG2bSBXlTHGEGtqbmprb391LdYo3BRFWFtZAYZhJIzxrGVZlw/Ytg2JzqTIceEHXp9voLaWho7ubv37/r6+s7397G02O24Yxp8viJIkDfT3369UfpobHzdy0bq6ezWEEk5KR0ZzPI6NM4OsvFv45GKYNy0trVGKInjm+YtHm/kvBUQIgZGRkZnp6enRp5kMNAsCsCwL62trZiqdJoc/DmF3ZxvaEgmQZRlYhgGPxwOvs9nc2NhYCpumCQCQL5fL5urq6mkgEFANwzDqGxqIoigW7aStYCgECCHT5XKpp5WKvrO7a7QIQpKmaZo4HI4aSeq5pWuadVwqsd/29qBQKMBmPm+FOQ5blgXVatX8urVFVEUhic5OoChKDQSDjsZYrJHcGRp6mU6nOjRdB9O2C08mJ7cQwsA31Kc/z82te7xep6GfCYQiy8Vi8agoy77h4WHR6/HAjWTyIeoWxZSqKAeyLMuapp2Uj49NiqKgt69vvkuSeE1R8PLi4oflpaUhTVVtyuGAUCjk8/v9QafTGb7cLoQg3to6NZXJVB5PTNhut9t1tYoIAcYYMMaA0G8xCSEQiUbd/kCg9vbg4EGY47jzLCB00TnP/5Xr8XhvHc+HLwb+O34BxdTvZyKJpRoAAAAASUVORK5CYII=",
    "IND": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACcklEQVR4nMXTy0tUUQAG8O+ce+6duXcejuOMY6lJForNNJZERE8XQW6CCHKRtgnaVPsWuW7RpvY9oEVBQoFBUVCbNhkUJYo4aqJO6jSTOnrnzn2dOadFD6J99f0B3+b7fcD/DiGEgBKCmhAAgL3d6VRzKn626jj9ruvvYqrCVIXOGrr+pLi6ee/dh4lZzjkopZBSgvxsisYTdH9P15UNs3JtuVjBwMAgwuEITMsCd2w8HhlBnUHQkkrcHZ+cu5TPLzoAwI4cO9obcStKLBa9vFYsnioXLB6LhWGtLFBaF6HOZgXTSwVBXVtYVSlWHOd8d7rtYFtTsn++UJon7Z0dyQuZ7S/7csvZvERVxFUjRoDXhTJGFY6rRMewLtEvQnAIMBOU3PBqzNVDuCG0i3QuN11yVqtjYZ/wiXpFe1jzkFqXeK5oOKzEUDIMdEkdcVdiNCzwjPu0xyL8heWtzOdyt2hnNt3U54pzU4oQJdNn3TbBupBgAeCkoHhDOTIuwWgYmDR97LaJ+MIkW4pHx3Y0JuroiebG69Q1MSQc7Y7jYJHXECYEN6WOV2GBBo0iLoAWDnREVBwKMFYviBgy1/ratyS/kuO9vUO2XW1bNvnJQM1qMEIECUhm2hL5msA2RiEJUM8IlmwhFKrwuGFooWDw7ecabv+aMZ3J7pRadIZ7NijxPUpqTJWC+iCQUgpJVe76FFTTtQCTZxY+TT2yymVJfleVye45oBrRp7btxTWVwXE9BDQVvs+haiooAaj0B8c/vr/POf8u8U+aLa2tejK19bQgyqAeDO5zXI9pqjph29awbW48mJ3Jrf4gDCnl33jHv843fPMdocn91o8AAAAASUVORK5CYII=",
    "JAX": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC1klEQVR4nM2TW0jTYRjGn+/b1za3aastT39NpdKaZhaZVmZBYUEmZEVBJ8oiiaLowurCjpIkFBREdBEZBZWFFRaUoUma2dFUNPGAzrn+aduK6Zzu8H1d2Dm666Ln6r14n4eHl98L/GsRQkYHbfDYHflF5aty81wInRbxt332mxsQAkxj0B48fqw5Z3WmdL6oAGHBxmJHQNJWAaL2uNwGBBoEfJ4eWBrlXwIoIeAAYmclZ8+aHCldvPPIWWd1aZaZwhY3Yaa5102xf2EU+oeB7r5P6DKbjhB8qywAQgkE54Bkik9OXdAoq0KH4hV2ddpEHS992cG9hPL8AwcxJ3ocjZRCaOGNKiX53n40AwhLMJ0sOFxtsVh0kiGItjU3ob3+ObXKMgVTocuYwgtXJfItmzewtYfOlRGotIQFGVR+h3VYTFuyZt/6rJK8Xdtw9MJ1XzgZ4C2dZhalGKTXn7VxTYAK3pgUbtFGIdbxlnZU3Z7ApmRtz/VrDUe6qsqWn9qzqWTv1nW+E5fv4smDe7T6ymkKIWjlq2ZeYX8IVeRUyO/7MOzlrF0YbcPuISeTktLO+muuMZtmTF5Z1bNcHRNFFTVNSjvRscyd+TTQlMKtQo/gedl8DGOI1pqR/rnVRyOM/GK5UkEbbpyNd7pctmjmXtM8QI3FL7p1rX692s20GDLEcXXUdD57UhjXjzj4UlWvZ7LX6slYNJ8lzl0YDIUqYPSI4yN10XMz7iuTV6a72l9dcthtU0LiZszLTpB8HofsCw1kSElK0Jh7ZTTIA6h9+brOYuk53f+mspQQQiEEBw0yUkEUjOhD9Tm5ux/7/SJCy0SQZNSjQ7ZjxOPtrKytO9Pf3XbL2/PuA7wuAQBMCA4QAu60cQAeqlQPJsSEmz4OjOBpQ6tc19J5ob728VWfubULXif/AS2FEOJnDClACIg+hMVuzL9pSF2RBr2k/ONPCP1Kzf+iL6++LJ4E4tubAAAAAElFTkSuQmCC",
    "KAL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC2UlEQVR4nL1TTWhUVxg99747f5kZ5yVv8jPRGVM1VTRSG3VlCVUiWtT+CAmt1Eq1uLCKf7hzYQtdSKGlFEptoV1URUF0IdJFqfizcxHagomKxpgxZpLM5GV+3rx57953PzcSdC307D44B77zne8A/wcYY+CMz88D6fRiZNZkETUNMU8CQADWJk2LpDAlBToWDvFY1PBvzkzmCQQOYENHz2CydeHO+PDfHztaQ7wsbgHYhnd3j/XuGkwIrTCSr+DpL18dte3ir60tyzZbb6ze1f35/gF+9dJs70MjddtVZQCYX29NpHnpmd//okajUZZSuj99d8HZbfWcO3H0h+Darfs0bnuUr3relk2H6c1oNPKySwDA+ys2nv53zCbfV95owabl7xyh3y7epgYRSSldpZT3oOgEe/q/LG+Jx9IAw4sbELoMEVq16b0Dq3MpDUAM3c3j4LFPsOeDdYoRcV8jGuhAj4xOIajYVSeZknBcsLYlb2ey6z88s0CwDqszt16BtOtK3tlmwm34iIYFlCZU6x6e5GeQTMbgTE/P2Uw8C9fy54WIW7kJN75jpFqBVXuG7oUWL1frIACPC3Po6jDhegp2tQ4zEfGFEDwwWxZkY02mX6U+jlRuW2G2ArdWaxSKFRicodlM6Eg4pJZmmuH7Ck1hAaUIT0peeHLOFUwpjM44mLx745iw0q1d2UhsuiO3JC04gyIGZ3qWe9EIz2SaNWece1LqifGpRhsvnfaqbFHNaBuI++N/jD8aGkEqFGL7t+67XqpL8n3fGXpYDD5b1Xdq8K3N39waniKllFeqecGBT08VsoABAKbVPv+AWGkkOr/+9hKVlQ5sGcjvf7xKK0S8PQ3wLz46Pnav5AZ1Kd0//5mg7Su3/iyAV+Jnh7p7T/g9/ScjYeYbPNQUjN27f/7O5XXFQOs+s315b//eYZGIKDJC2ssXonP/XVl7dmpiiAPQRK/ds9fHc3KIVWK+OSMGAAAAAElFTkSuQmCC",
    "KC": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC+UlEQVR4nMXT728TZQAH8O89d7270mu3bndXWelqb2BZUoivRMnQbGo0TF1IIEYRjGJigFcki85k+CMmOjALvuAdvFETXy1G5YXvjC8wmGUxS7VdR2nYsKuj63Z37V3X3l2fx5f+CXz+hw/wqHEzMzOv1ev1n1KpVCCJIur1ujCoql/WqrVj2dHs2O+3b9OMYRDDMNBqNmm73QYDgo1qVVQ1bQocx2FiYuLs5dnZXrfT8W/euMHGjh5lf+Xz7NbPt9ipkyfZn0tLbGFhgeXz+W63221dmbuyOz4+/g4hBAJjDIuLi98Np1JfiJKUrO+Y9MQbbxFN1+n09DSdfOVVksmOkvMXLmJ4OCWeO/eeWFotoVAofEMpBQGAaDQq6Jo2yDoupo49hUtvTtJr8/Nkf/bgZ+j5jf7AxuTxl8E47synn1weM82d53zfZwAgAEA4oogxSZD9z6dowjhC2r9V6HFQfCsdeFd0tmJ0/m2gM4pwONzrSRHHctpQlAhvmmZAOI6DHFEUBR54gQUf/XoPXz8IkWe1DmitkimU12TSF4Ht7mL1353vP37x0PJLTx5cTqaNNAAQxhj4kNjXz1MgFIXUN+DdD+lexQTeHwnR1W0XD5rA6/EWZg8r3gvhLUtXJBBBiAKAEIvGuGwmfaDYpPhKHhGlMEpRSb5+089e36soVI1XyDU7jn1hDmKIkqvbcqxqu/Ntc7ssyzK4XC7XP/PBh6scz6u7XZ9khpPBH3fubBx5+pn0w8Y29j2mo9lqgUhhOI6LxsNNqg30/12p3C/MXZ07TdbX1ppDyaHeoVwOEmGenkjAMEbSG9Wqt7y06NmtljeUTHq//PiDx7rtoOO2PMuyDrd3Xdi2zYShZDJSLpf3rq+vw3EcsbSyAs/3UN2oioqiYLNWQ2NrC6qmodFooOt5wj/FIp7IZp/XNZ0XEomEapnWXdO28q7ruivF0mbQ8y3G4BKeBMVikch79oQG43FlxzQHGJDQVfVx13F5jnDcozr4v/8AUQdayw1zPMQAAAAASUVORK5CYII=",
    "MNE": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACDklEQVR4nN2Su2tTYQDFz/fdm+Tm5tG8aqAasWnVvKiK0RJ1qNSKa+lQsQiig4p/g24OjtXBxUWQguLgpkgLRilWqUofpKmaKLVJU0mTtDe5Se7j+xy07rrpmc50OJzfAf55kW1jtVmRGjgVl2SnvDg7M2d3OKW98b6osrFeIBbHLkfsyOvWRmlCalbuLc1/mF3N5xTGGOh2gNbWEIn1DTx+9PDt8PlLd2/cvPXk9vj4TLL/xJgRjU6tvUsf5YXcdX/3/qvJwTNXwt1hGwCIAHD6wthZxWEboUGvt1xcNYYGT170eTwwVMX40tLPZcmKfCjaPaq1GS9old2Wpjqt6zoD8LPBZmk9s/X128ThWHzf9PsFjXFoc5nlVrFcbSV6wgnBEFt6pfaKVKvPXaaYFzgUDg4AoIRSvHk2Od9YzD/dEwyF1KZqTL14eT/76eODRltzHujtocf9ByVly+yyUkl2Ojw7JUnuFAWR/B6REILeSMTp9AR8hq6xZq38nYoWQXJ5AwIF73B3OLg3dK1eXZvklVI6u5TZVFX1FwVCAc7+kB0lBOBcEKmIUHQY7h2jZGXhMvEEj6GpLMPdOQS9XUS7/hmyLwWmVxhjHASUmmaZ2139vF5Nw2rroiCCDZXCHe4KJBkV/UxyJZhpNJlpqAxUYlojxwh1gwoyCBUZMzRuGjVwZsDuTv3tAf8n/QCsBOU4j5bhbAAAAABJRU5ErkJggg==",
    "NM": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC9UlEQVR4nHWS3UtTcRjHv7/fzs6WbXNTl26BraETk7EiwWqUGZSUJGVa2H11I0HRXV103X9gdBUEhWYvUGLMYr0u0zItIzU3k+V82Zxn87jT2fn9upBVk/pePTx8n8/zwkMAADodjA0nTh7013XGEsn5d8FgK0aej0InAFoW8NX7av3+Lmep3d734s0Z5Wl3NxgDABAA0O9o8LX4vcM+M5jFVkYfTsXxJPBsCybff4en1nVw/95wk8uKjJxkg4ksvf9qxJv9GPyEnIR9RwMGg6jqdFDb2xqVxz13eW3H5RC27jDvunB18FF3l3aq5ZBCKVSDqFeFvc29v2sBgDG+G26fAGcFZhJhJNIL8M2F6yRRJ3mjE5iXSvB9aVkkDaehRcfBNL4nD0BKNheIqSXGtFUWl4jw+uIVbMwwdkQA2OMpDPT30UR5BfSFcpYaDVSxOyw5AAUAFo1IhqJi2limCfroN4gmC7gg0ifZLIUgUuNGCwpiYTQ6uaC3FlH2I5LIn0BJ/1g2mYcGMgXxygpHa3lTPRN6Byn9OAF3jQu8qY5Ze5/Ttxlbl4RUKcksWfnfAFjtLxGfG5lN6h95HGWtfaGxn5VqxihIaUyqCiZCn39yU4kxNh29SphyGLZid94KPJXspM4tm4iSMVmIxo67yuAwm3H+wTU4bYVoLi+FTeCMZOQCnWOrnUtL1/MB4x+GUFg8xUVhcXpgkk7dDlBX+wG8TiZQ3n4A0z1BGnn1lfINxjjMtjE+PjySB8DKMs/2d93Ecjw+U+WdDmmKmE7L7O7tAFZSMhtQV8VIlXcOyYWYFrhzC7KUO0FO5E/o2WZAtf/LpbPHtMHQLfVyR5sGz65JVG/f8C//2gTgACEApcD4mELU7FGTxwt3kSgHIykQo+EIvgyvgtI1H/h6AAC+lqSEgCuynJTSdGFmlpXYiyhfTacpIXm+vD/4G8I5B1YWYzdehIc8+pWdo7LxHeZnYpyvX/t/ynVyey36lnP34Kqx5OXX6RcmqlJn37sanwAAAABJRU5ErkJggg==",
    "NOR": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACgUlEQVR4nL2Tz0tUURTHv+fe++a9ec6MM9OkaSWlglQjVNQiiFpIi2hVuBCSVkVgy4II2hVUUP0DQYuCoiRwIyGki34SGQZK4ioqh6isppk3v967954WZmW1Czqrc+B7PnC+5xzgH4OWFQQwA/F4yj15aP2J7T3NRwDg2dzXKxeuvbpYq5UaS5o/AEQEgJFOJt3RS/nJHTuRvz2SgGVgYH+AJw8xs+/4zLZiudwACPydIpYAQiySh/q7TnV3ePlawQQrUxqr0hq1ggm6O7z8UH/XKeZF7Y++pcQYhpQObepMDl4eTtiYB3923sVcIYaYB//ScNLmO5ODUjpkzM8Z1K8eGEvobtUY6PuA9wsKPe0hhAA+flE4d/g9JqcFjF1m2/IRwCFPTFVu1Kwn7jxK1O9O+Rib8u3IY79aieJi4kX1JjhiJX9ClpnIzGjLJdyzRzffsyq58/DeTwAD18dzCErB/TNXn+95t1AJ/7JGQjrX2ydJpUKjS61Zd92uLdljq1fIXm0pLAbl0bGn9Yn5wutbMdfPStXUXvr88gGzBREJgAT5Te1rhHRTUrnZMDKNat0EruvmdL0waWymLZFs6pAUVZitFtLNFD9Nj4MBalmz+7SOKq90GMwym4a1UdWLr9hootIbreufhYznhAAZHQVC+auisPy6Fsy/zbRsPQi2gZIq3gM2WipvrbW2LIRMsdFFx2vZoEhIKZwcmA2IFAB4fqsDtueFiGViXvMBUk7CIZJCStcDGMY0akRSMpiJhGC2ltkYIinBlqWK+yASYGuIlENCOOS46RTAlq2OiKTC4r0zwBDCiemoXAKkUE68yZiwLkgqy0ZHjWL99+f6//EN3Ukes2xHftMAAAAASUVORK5CYII=",
    "ORL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACyUlEQVR4nM2Sy0tUYQDFz3fn686dO3dSx0HHyhlfk+YjepMQqCFmLXoR0aJFQW0yWkVgtAqiiAiiFhGJBfYgsRalYhikaC/DmfAxluYrU686zozjzFzH6/e1sKDoD6izOnA4h7P4Af9a5JcRCCBLIPNR8PXZMOlLYEU5yHr9BQOUg3T1Q7PIyznnv6p8eUASAS0G7NpObMVZps2FVulAZnrcfrZkiQtGgkE1EKjrCS4233sTbfJ4eYQaCPQlDkn67cHJvStyD2bEHS13WCp7wgqehS4gf4sLlBNkjpzHOuLB07HAubqeaO3DZgzvLt20Z2O6q5ImWECcDkglqdhZ7pQrH3uHznQZj7gKSndUCJY5PX6Nk7aM7xkKzzR9Ks7efbVXU2cKQ8GOta5D9W3td7OJIADXz+bd2mZNqFAjrsi8bePgh1eBNPuGIsWWbYVmViAGfFp3w53prWWnkmfVCdHdWV0zMuC+3Orp76WuDIjpZlMRD+tsLGwT+ap9+YllfphtMkpL0pGkACZTmvScHUuV7DKTWSTm409uN3yDVyAEgjqFxermj2WF8e9ghEEYVKeYMTSDXF1F56UbqKqsQSikI8kaDxMBPJOKmJxzui0lnhoZ56Bz8+Auh5TxSioR3i7k6StiMzTqbkV9hwmTWXbMCWb0XWxE2MJ1/1RQW7A7xVQffdH9VdcAAirLIMraw9eu9B+HnOhncSSqu8tKdOOgJvolxowOsz46y0RiUahdUBSJBhCebaslP+GhZiPIWDgtkacwXTFbxRgXkYAIpWoQ/rzVgjXKqH1hHGyyuy38zX3/80jXS+/Q9HfBADDGQPMdK5MsdI0rmUVg930OGMa7n/sm3j8qyEo6IQ47p+cG3j1oGR32dI3GQpr2N8o006nkSvONNxfbP1S9HPre1zOKBQCwJ3ubJlWwP7gnBgiEgXGOZZz/B/0AkAU1WnFLWNgAAAAASUVORK5CYII=",
    "RC": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACjElEQVR4nMWTzUtUURjGn3PumZl7xxmd64w6I+rAmKNOWiEKChVGgkEQfWxykbRuU0Gr6B8IoXa1C10IbdqJ4sZACjJKrDDzK79Txo+ZOzree+eeOadFJumuTT3wwgsPz7t5fi/wv0WOL/IPMwjiCivuaJnHey6oeTt0r9biZe5KR0rMbiWffjQzj8jxoA5Co0yN1wSCt6tKgt0unz+yxygMmYdhWjBsE26Ph8fhYmNTXy+y38EI8ygxj9ZZGw73hErLEis5C4PJdfz4sciNbFaAcwrg1yhU1LWc5QpBEdOogkav/3yMul9cSjRWt127gkFqZwZ6+1ixrqsZzplhGLhxugmqpqH/3VvEwhGq2g5L5uwPrCsQvr8h+JMsgN7JCexs7yDW0lTY6Q+iKqDjeSoFQgguxxMYnZ9FVUWFuF5/io2PvZ9PK2SVRN2ayqV02gv0DkZp90rOrHcs81kRlJOhRO29lzOT3M7lWDRahcWlZZSEgnjQ0MzfTEzwdSvbRpdyprXmWPn+9PrwqJm+O2lnm9cY7WNezV3g9wvLskRrTS1GLlxFTTiCzeQmtlwKbWxuUqs132tKDiokABasbMoSQiZc6ucTifo7c9mMUCh1r6R3MKTYWN3eAgD0DA+ItYzBbZEfOmyBApAS+SBRNK/PVzftmHx4YpwBwJZhCGnZQhAiQoGAaI/XoSC1q45l0g/ZUaYkfCDlxQGdz0Na8YpKd6m/kMWDIboyOUVvNpyBCoLd5DbGN9a7vuXtxcMD8gAlzeVqXd41WENhha/cryNv2dientv7spsZk8C0I8SMKfKvZri1egRlAKCE4JYeebxg78fyDh8xpfi0L8X3fcjUJoFtOvbfvso/0E81bh4sg1dMLQAAAABJRU5ErkJggg==",
    "REA": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACnUlEQVR4nG2TS09TQRiGv5meOT09LS2tREBisAho1LgwCCEBg6Is1GiK+gtcGDf8AoNLf4FRl5qgCxIvYDCaUBUlKSVcLMg1lQIttIGetvT09NyYcWMjtP1W79yevN/MOwiKiiME2tvaWhwVzjOMIQ6A7udkeXEiGAzqula8HbiDA4wxmIYBCJNqpyi+1BVZJYJN0FT9nq5rQYQQMMbKAxBCQCkFq9UKOs3rO9EIVeSUabdXUt0m5AVBAFVVoRiCC4IxBoQQ6Lna++gInPqSltymi1x3pFJVpnO/4eO1bt9jQkiJA1QQHo8HdXXefLa7BA84qDBtgp3L5uPgdhwDJZ8zTZA5dzN78e3H0ENJklgJoKX14i3RYv/g6+pTMxlZuHv/CoyPTQHYEYRG14AXeHVi4bVgYNU3OTH5vqSF2qoT/Wy3ngoOgb/U0wqxsARtl8/CzoYMpy80ArFhnux5aV1VU/+hiy8Iq3HUm1c0zCjFtfVO2IlnYHxkFQyZAVdhAjCMNU3DvFnjLfsKWRqLZ42ER88RurWRxI3nqyESoaDzOcilNMC6SGU9hvdMI17WwXZyvdftZdKn4c/USmwwH9iEOX8CMhsGYERgYXqFOo8zaUv601sWEJqdWSY27mlGXeeWpuNq+HcC5gMxkKJ5SK5rqqzHOIuAnodmZhfLtiCKdsAWMsPEtPkrsIr7ntwA2UzBXCgCPweieF9ImciCp0TRgRRFZiUOFCUH30e/vrNU5gYCi4P80KuAkkwqMDmyqSxH/bzpiL8Z84+9PXj4UA4KEa2prSPNTQ2DmYR+u4brMGXLAmdxy8MrK+E78e0tozjK6BDt36LL5UINTY3nHILoz+bl7rXw2lwmnWblPlNJIfSf2d7RebLc/MH6C1l6SqUZztFcAAAAAElFTkSuQmCC",
    "SAV": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADG0lEQVR4nLWT728TdQDGn+9xXK/raAu7u167UdeWSanbcDR2BUU0SqK+ACYLIb5Qg/GNrzQh/iTiC18RxYTExJjpW1/MgAqLMUaYiYlsa91KywrS3nq2V7eutDvSbbe7650vFvQPID6vnjfP53nzPMADigR7gkzPzu7ehVKpyPO8O5lIvCvwvlMNtflHtVxWW+vr57weT9eViYmfNE0DIQS2bf8HOP3hW5cOJZ869u03F1/zicJLy0u1ZyRJgmHo4HkelmlD9IvYwtInvhr7erzdbsO27X8hdD6dfy79a7qVGE66lUplgKEZ3dRNWvpzAYvVRWxYmu7Xfey+gcc+oihq3DCMzWZCNgHbBS9L2VRalv/6cbm29IZFTM5iDbhCDsofFsyIuJvRmtor1yenL94P0zQN0zQ3Pd/t+2Qwuff09M+pAwcPPrmelTJUf7zfuttsICxEqEejCeq7S+MHBl8cejUWzc5v3UrP1ev12ZlUapYQAuLxeMhQYu/zzz59eCKZfAIXzn+Ks2c/ho8XUF0qYy47i1RmCpVKBaVyCTucXYgPJqY83m3CuqbVCQCwLIsP3j+Tuqs2htL53+FltlO+gIBMbg4rahNdbs7kPDwe3hUFx/OWg3Ew7baJwp3C3zQABINBptvvj3zx5QUIQR60ewuschuPhAbQHxuEKPrptbVVgNhoNBqwrHbLttG5oW/8RsLhMDty9NjnbdN8GQRUIBCgOlgXJKmIbW43QpEQWq0W6st1SFIR91TV5DiOdrk69Vx+/hC9f3h4xON2nwrviqw5nU6qqlQZ9d4KVV2sop/bgWu/XMPt27eQfHy/Lvp7aJfLdb6sKGPZq1fLsixrNNfFJx/q7V0rFgodq61VGIaBUmnBisVilLqyYr5w5Cht/2Ajvi/BFOUCdLTeVqaUc7Isa4QQ0KyTDd3K5zty8zfHarXaZ/F4/M2R46Ovnzh50sxkbtBXLl9GUSrumTzzXsXhcNii6NupVBX1/pBIX19fp18UA9lc7k6z2bT3RKPe46Oj3xOQ3RWlMnkzl3tnemZGftDT/X/6ByF5Wu4EIz5oAAAAAElFTkSuQmCC",
    "SC": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACiElEQVR4nMWSW0iTYRzGn/f9vm/bt5Or6WZqiXYiMNNKIqjMiAgiDBtGFxF1k0hFF1EEXUTgRWAlgUgXQpAx7OBNdpOE0BFyMdRMXLS56TzMM3Pu2/a979vFgi7qxpt6rp//8zz8+QH/WwQAqo/WnyrdWnE6ldGL9laV7bJbTFxLZahECSRJBhccnDGeTOv03acBv8OmRoKBfu+bbm+nTAiB01VQ7qmrrfX1D2MxwQECyrmEeEKD3SYBoDCrKo0vLeHY0ZpKo2qtDIVHhwghnbIQAvF4fPa9b1B32SSdyIoJqgymc9hVGzQtDYXp0NMCqpEiGo1qGldkg4x5IQTkHLuNWHKc+8bGJ2W9OA99viFYxsYhLyeQMhiRIBSu3TvAhMDsxCScDrNctq1UdrkL99ts1nvkSH1jqzN/U6PZwMLUP1JcFv6OGKOI5RcgnUiikqRQ4lCxcrIOcsV2+H1fEY2Ep9Nccc9PBVup1SCCvV0tarTv7Q3EFvlj63rtSd5GBDIUQcUMNZVEKhRBblMTUpevahskSU8l55p7n7eoFgP/Qbs62u5OjUe0kVj4de5aC41zxmcUE7doGgyMwcYyWAFFJqkhoZp0wzq37P/Y+3RqYkzr6mi7T0EIKKUIDQ/MDSrLDdfIsvnETCj9TbWnR41WSIsLmHSsSQcuXtG2tD+09vS8vDky6ItQSkEIyXJACAGEAFUUHDpYe/ZcXH8UXkjis2TGngM7sdlzHPmFubhz63Zj97P2NiE4AEAIkQ3IIpUNAYDC8qq8anfJpSLNcD3nTD3Cw1+aX73wPohGAtOrwrTGc/5CzWFPw+8O8odH/tuhJElgjCHa/8FLJAnk158YY6sa8G/0E7WvFNxQf4k4AAAAAElFTkSuQmCC",
    "TAH": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC5klEQVR4nLVSS0hUURj+zrnn3rkzjuY4jY7z8FIzJqaVltmLkgoRekEQQRQVPQiSNtGiFi2CaFEQLYIgggoKKloEURASRRiVRdPTJk0dE5vMGR9z5+W9M+e0sOhB7epbf4//+/8f+B8ghAAAtDJr4dplgXXL5noDf+X+SSyEQG215q5d0PRYheGPfokNpj+HDzx5E71mmnkI8YNPf3cTAihkIA1rtraNly3XwoPmWG/W7X/3SVytr9F2CfFr6q8GlIISYN7iebuHpEBtorcDTjVV4paHwzmLwyjW5pxxFslMAPjWEuzndM45AGAkHrs/NXSxbeT98/3h0Wx4mre4Mbho+0NJfIJFYSpgJr/NO2lAKQHnAtP9zoJgQNvt9VasinS9bHe5psoSibnhW3jUUeaDEu3qi8czKYCAkMm67LvYX16k+j2uUMvqTZWUybh173lzY+OsI7pFh2PJHtD+BzlW4JrQZgTsXe97dM4nF04AwFMiS4WF1kdJyTdfq549NjFhqPYCK1cUkksOvKbZimbFJnEMvGpXtMogF7Hwtu7u/itDQ/Ec8ZU7LRv3Hb55/fy5Zm7q6Ya5M5lsjoDl05CQx5fRJI3qMpiYQI3fxrmZ4inPSjVYW9f28NKJraymyhOImyoLzvBnNfQwCYOQbQx2+xSaGE9CTtvgyunIGQZ6s9Ny6aSuVMlPD1w8fuNUJp3h9M79152qSHUmiuqU0LvPnCkKEok0evuHaSRVTNs7ujHoXM3JwoMoW7EfXpeVC56vi8UT+VTGFJQSAmLoiQXrW2kk6zRuPhpmfe7N9K3awl/FHAZ3VrP6tTuUxqYVPPf0tNpQIRRJsWYpnbwEASHwuIqU1hMXHoeilvobx3aCWVT4Zi2FrMiYXmLera6pGs37mjaM3T508GPkY+JZ59DZcT2bJwQg33/f7bTKLVv2tgpb6d7+zlC5zW6NWIhx+cW9WyczBkSpu9TR96FnOJnJC/xLfAVwUThhPypvCgAAAABJRU5ErkJggg==",
    "TOL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADD0lEQVR4nKWTSUwTcRTGv/90Op1WLIVibQGhUKogEBSJVokaFBV3UGM0RrlpNBoOXtR48qAe1APGg3GLS9yFGCQEjcE1NlGR0roVLLvQFlroTOlQpjMejBgjJ/0d3uV77+X7kveA/4QABJt2rD9eZiMH+wIJzN03qiPtTVdPjEfHfnbIE2VSKF3WEuPyRdmHi9N5prsvdGWg7cMNWRJBCAFkeWKYEGryDVt277t+6W5tzLbl8J7JdIWS+W2XkL90Oj8luMn7+WKX/X79+UTjDMZo21FtYds4T1/kMWsp26nRqKyiMNQ75H572v2q1k4IgSz/jkRS84otleXpzU+cqqOiNufAYpPTWmZxo7EjBxHWgimGWWj1pyA82AXOdW+bq6n2Dn45kWXQva7X32oyFjTqMgqrSbANC6e5olpGxtxEh6TWSbTdq8Cc8XppacE3PFTbbguR1V3t9gb7RARCACHQfU2ZNXejUTsscQoz6/AKMBgzMRBOQonhCdbmuhEaY8V45TNxbDT/WN/n5NUkxkujPCdTsgxwPc5nfJQVk9lOWmVci5LN5+ALjKC6pgtR3RqcerkCe2/ZqNPNFVQnl80UVez/qi/aehaQQQDANLvYsm5dYXup2SO8E3ayEpuEdMYDb08znD0MAkI8ZIUWcRolEuJo5FrT4PGF+AeXz+TQADA86P8ucN7hDi5X2+4XpOeOp1S+2YSFBeWwxAtYZpgKXyCImZkzwChpoWi2WTp0ro4dj3BhWm+dn7ZkfWWNzpjMKKarqQUGCqVF6fAFQ8hI00GvnQJapUbYNS4tmmMVT1xpZL/2BNHyyeNNteZl0pq4BOP2DSXz0pI0owNDvKjTagBCAR4vhniK6vcPYipDRApgLjxqZu7duVkpDrY10NGRYFTgY3Th4lUntWoVOgc4zRtnBxyOL0g0JEHPRmCKCyAwIqIzpGcEMdby4VVDFe96/OKPZzLPW1mgMuVV+Xs9TTHe9541WHep2PiUbH2/Mis1mvuxW93d6h65wHnsdWI4GAMAQlGALP9xkf/MD2RQTFrJgRVTAAAAAElFTkSuQmCC",
    "TR": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC60lEQVR4nK2TXUiTYRiG7/fd5+dqtjZdxszKMnOVzUpXGSGD4cL1i9ovZlJBIUFBlER20D/RQRlK0FmJUhAxpaADw6mRlJqZ/TiN1ZbTlVkxdbr17Xs6aZFYZz1Hz8F93UfXDfzlGOMAgFSj2Zi5JtcEAIwr/hb9E2IT4JQlWSmVVc10/FyNM9Vg1E3MsAnk71ehEAAAxgyz4czVOgoODwXdvmGyFF4bnZU4bypjDPxXJlLEQQQAUKnUPByWEB0tInVVfp0lIwFh4jxeoxxfkDx3apa1uJyIIIclqFRqDgBEBC6K0VibU7hx37EbHuumvQUaXVJszmrDXJ2ayeIUleD2flUe2mWS19tyimbMTJpuzt2TV3Tk+ocsy87NYpTIsGHb4dKmlm7yfuynLqePrLvLfZcr7429bntGgdEA/ZDCRERUccsRXJN/ceiF8wsFQzL1evy0vfhEGTt5oYZ2WueHRgNBHqeNkbq8TDkckGAzxSIqJg5qjQYAUGVvxXS1CrbsheOcc4GI5IqbDpG/93ifhCQGpTKaj4wGxZR4khrbXLh6twfjoTDGgz9w6soDNDxzwZwxS3L3dIvvnU7u//add7162yE8f1Jb3Jlt6vH29/s/+Zm6ZGs6P1qQjKaOAQx6+6DVLIJxQRzKDpjheucSrtW0QR8b5Z+TqFc3PqzOYwBgSDcvTlm41Pr5y1Bf2oq1xy0rk01p8zTyh8EQ18+ejYy0OXJLey8vv2Hv+Oh6eUmnjVG97Gyvd/e2eQQA6O50vOnudLwBgGlxSeuCmYblgCzXOt6JJDtRcbZQGgnI3Ofrb255VH3nD4nAI/YxrgAYRzjQZ0/U64TBbwHJkKTFMkMCBgb9kn6mVpBHPHYwDq5Q/DKWJm+AMwaDaYvttv0pvWptGRtwu8YaWvsoOd2Wyxj7rfq/BgEAEAQFduw/XVF3/zHVO15QUcn5K5xHlGcTkckdkcEoYNl8sJTAeb298iKDjIi+//V+AgPvNHdxuse2AAAAAElFTkSuQmCC",
    "TRE": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAACj0lEQVR4nMWTXUhTcRiHf/9zjmdbTrfmpttsTVILzLIwMtOMqDCIaEu8iK5EhYSgCLryxgiiuzC6SaiL7lJKZLObkJSMMOgDEU2zmnNfuna2tjO3s3N2/l3Eioiom+i5fp73hRde4H9DCCGglP6N+JNnt9kdeqOpj6GUghACQshvQwDf49LSUltfT8/Ny1dv+FN5Mg+9vsRQkBmG+SUsUFFevrW3u/veg+EROjLmpYdd5ySe5aq43U2tAzUOW8Yz9uh6PJ4QC0FhY2Xllur2Y0ev7dnffDaeFBEKBHLxjKzSIk2McGyKW5ibHXV3dEwdPNB0xev1Xhr3eoYoQIwGo8Hldg/ta2x0GYxGTMy8zemLwJi2VkJleW3w4/uYqihJotFtMnd2nQ821jr59bQENZMKvnw6odTurHc2t7QgshbNLfsDDFVkbpvdgjynw2tfBNOekTZhLfiMAIDNWX385OkzdxFbszQcOaH1J0XE52aQyWQUWQW32WiE1VqBaHJD/BSOzs48eXxHiEXuA8CPS7Ec2+VwzE8KwoVsTcOttl07ttc67UhJElNmNqtiVoY/HA2+eD7VH1ic86g5OUFV9duAqhK9NZ1XM1FJSrW2nxqor6u7SHTF+uDEOFNvqQCnyBATCVCGhymdxpvw6vRoJHwIlIIjAJKynGwot9zOrguDupUP/QJRGElRclI4DHk1AE1xMfKEQDKU5jhrGZ9Ixh5SSsEQAg4AhKy08SoU6e1saZ1sc7uYuCzDZDLxjFYHyvNQFAU1Wg2WF5d4s8OBxODgArAMEAKOAmBZFklFyfv0+uG9Gq0tGAy9W/L5AkIsthIOhQPC52hIlpVoKBSKcxwrpkTxCwCoqvrHF/j3fAWvkjAm7pJOqgAAAABJRU5ErkJggg==",
    "TUL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADgklEQVR4nF2QW0ybZQCG3+/r1/L3/JdTocBghDClcxwUhDlrMtzQZc6ou3GJ2XZJTPTKBOPFsmnGlogag/FGs2WJhxk3TFAnjsFYkBkYkLHRjVMhlEGhhdLSE3////u8ICS49/p5n+R9CXaEEAIhBGx2mb11/N1TrzU1fWi1WMsSieR81983Ll798crlWGyDb3N4ugwAzrx8/bnWr/qiG3Fx9uI3Yv/hEyIWiwnv4xlx7nzbb7Is05083SmhlOK55z1fzvqDnqmJ8cQfXX184N9R9Pb24WZ3T2zowdyb9S8fav5fZ8tGIYRA0a5iqX/E9/68f0GJxxKmOf8ShQAi0RgURTF1/vSr6p1bO5/ndFIhBAghYFseAZ2OoWJv9RuegjJemGvHg0fTONZ0AGlNQ3h9Azqdjp5sfk/VM4NtdHCzOrC8PAxCwLa31NbW5ZSV7zmmoxI3ZWaz+9NPsBQIwpZhQOetuyAAHBl6GuHgFXtrzoSDi+/4fL402d7OOYe7sjqn9eMzi99/9gU3CW4whkLo5nrMUwNyoGG3klAWc12GilJrXc/NG0Oaxp8+kVmy8pys5YNTuPTnD0BJMVaMZmRbTTBYzZixOqhJtiMSXn2iqioIASghBIQQ6ChFOBRY+PTC5y1Sw34mnE5VU1VkcA0a5whygnKS5m4ljuVIVNl6DqBCCGjaFrTg96fX1gK/L4yO0fBKUH3JokcBFdARgko1icNqHFgKcGtm4XFZlgkBASGEoGpfVZZF0JLBiYfDufklpQf0jokXKsvVuyPj0rVQAh5bBlwOKzatNmiyPSXkLGlybKDm8cPhUdbW3n46PeRtT3XfNj1b52ktPvpqv9nuXL3TM5BjP9TITzJGDTqKvCIXjMYM5Mh2mkop3CHx0zo1PklONLcI1tOLwkgoZd5VLB25cBYdbV/DaDGj5edLGLzeiWtt7TA4s6GuhiHZ7ZBdefCPTyKzyh1lPf/cmymNJYvcRiNCK0F18t4INhYWWSSt4vq332Hqdj9WZmZh0zOw8DoSKyFEk0m+vhyAcd4WIO7qBk9EMfcd3Ahhtyub13/ykfJozCuZJAnxpSVosgNGriEai8OU5YCREExPz6olRQVsLRG9Siil2FP5YiMFy2fpSJfn9bfv3Bq4/0yhK5fX1+7D5SsdaGxswJTPD2VTwSsNNfil4y9+9MhBJtIp738HYZJj4TmcMwAAAABJRU5ErkJggg==",
    "WHL": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADlElEQVR4nG2TXUxbdQDFz//2emnh4r1AW8QwV9YCxm0OJUEXeICY7QGzEQyGD8GuGJcApQHUQR+cL9PITEoDL8YMZFpGnMZlZn5EEGU4NGOusknE4EoQKLUFSj9I29vb+/fBsGj093x+5+kcgv8iCILQqNVqT5WXlx9xu91gWXbe4/GMhkKhcQCh/3Hu0/B8XV3C5XLR+vp6+vvSErXZbHRwcJDq9Xra3NycACENKpXqvsACACEEj+zb57BaO7oj0V2lqLBQ4jMy2ImJCUYUs7C9taWYzWbZZDSymXz6uGts/KlYLNYtyzIIALAs29jW1nGp59Xe6BeffcIHd4I4drwaGRkaaNJY+APbmJ2dRSIeg+Xlzqjrg2Hebj/TJMupcQDgT59uS50/Z0/YWiqoyfgY9W5sUkop3Zy2UFtbC1UUSr1eLzXsL6JvvVJD3x3qTzx9tCJFCOGJTqezfnrl6pBOTJMmPzrLra4Hsb6bh+FuBjHvDA5ZUygpLYegBgzin3jycSPUhlqJqNI5u723kzUYDK3fTk1iZuZ7tufMG+h4Zj+WxyoAfxgp9aMoMsmYmJzCYZMI19wPmJhdw/Wpa+yGdx07O6FW5OTkJAHQvIf01OsL0tjGLI1/VUwTiw7q//I4rXm2ivb3v0NNpiJ648ZNur0VoAcOFFCWZalWq00yarUaAw4HjEYj4gkJD7AAk9oB3bwOJhVBJBLFd9PTCId3oEkjkGUFoiCi5uRJMAyjMMlk8u78nTu451lW/vD8ihR/GIuBh6Ha/RlUpYFao4HbfRsHiwtgKj6EhYUFpBRFqayshCRJC0QQBGs8Hh9iVCrJ2tHJHSzIRFGhAaU5M4guX0Npl4xj1XVobzqKgH8TY5//goujFySe5zmGYboIx3GZeXl5YafTKd2b/4bT6vUwt70OANj68TW89zWB/ex5AIDzzU6o2RR8sVxpZGSY8/l8AgGA3NzcxlbLqUsvWV6MnnvbyYuCBtXVJ1BgLIaGo1j8bQnu2z9BnS4i50FVVJebz5strc1er3eMEEJAKYUoigPt7R1dLS80Ke+PjsrZ2Vns6uoqE45E8URJicIwjNzU2MBeGLnIOJ2OAb/f30MI+XvKe2RnZzc+V1s7WlZWxul0OoTDYczduoW+3l709vVBFEX548uXLf5AwLXn/Ktg7875+fnNWVlZ5qqqqiNra2uKimHu3pyb+3BlZcUFIPjP8F/IWokRCBsvGQAAAABJRU5ErkJggg==",
    "WIC": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAC6ElEQVR4nMWSW0iTcRjG3+//Hbb1bbK5rbmDlVttrdhkbrbonEVFJiFBF90UpNFFVBdRmNFNIFHQRURhQSfKDIqaWRcWHZXMrDCjpZYzxxxzG07d1ty+7//vwhZFdNVFz90D7/N74OUB+EdRvxqEEGCMwWw2s+71W2/rFFLn2iUuNBgY7j139vSWgYGBTP7mTxI1zeI4DrbV7q1jKk+SZXU3iSiKuUg0TlatrlgwXUL/lkM/wz8AR47UH3rJLmrAqrlpfwzDheZWYFkWKtasa6BpGgj5vZ3JAzDGULW5erGpSH+8OJFJBoai8njsI5wa/DbR+7qjcSwWfiSTyah0Ok0QQkAImQbQDAMYYzCaTLTHXX6v6+377AarXc6G+l4tX7fYbuTJp9ramsN/eyIjCgIAAJS5yhwSjtOotTMFvXLGc4cWHSigpi5/Dmc8W3YdPJYh9PxY79N9I6FQVKlSKXQ63cx0KjVBVW6qsluttlV2u30nhRiXTlsYaXv28n7rIFVj1hdCJDIK3jIHjCfi4NZiodhkwAiAKyhQAMtJgDpztnHS7XHLEQBcvXYDZDKpwEqkTCKZwR6HDWKRMLicC7OiKOLZFht35VoTY7HOn3CXl8Pdm023mBbfHc88S0mXWq2WrlyxFBkMRqbnw0dYYbUhnUaNgWZR55seqUgQjA2NAqcy4HGBLmjv7oWMIESZ4PDXiEJrkIYSKS4YT0KCjAkJgWXe9w9D/EUnkkkkmKbgXXQ03J1Ojvu9i7wnHre1VPf3+d/mcrlJZo7ZYvsyEud6ujraIJctElMTTpOmUIhGR5qftDTtCQSGJnmeRzzP0xUVa/e/6+6sb75x/cHPAdbs2r0xHoulW+/5nhqNRmb79h13pVK+slCthmDw66XwSPjhrNklR2X8DE1/n7/+6uWL53OCAIiigBAClFwup5LJJMkT9Xo97Swt1SmVqlKPx9vIsWzxVDab9Plul3S0t8fyw8sP6f/rO1BdNQGKoX7YAAAAAElFTkSuQmCC",
    "WOR": "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAADHUlEQVR4nK3T3WtbZQDH8d/z5MnJSXKSnCSzTdqepCVNmtKZrbXQ7AVqnYNdCAO9cLsSRMRd71b/gbI/wAvxYiBsIqUUHWMqVASHVJup7drSF9ImadJkSZOcnCR9cnIeL8YEr/V7/b39AP8xAgCTqdmxm+/e+rRSPe1LTv9tf0BViBAglKJldCA77Kg3DSgu2bIxRguFfEYb8Gb+/GP9MSOE4PLVhU/evn79w1bLwOPVNTSNLgAgFgnj2fYhJmMa4rEIGrpBXU4ZwYA6HQyo05LsXqBCCKRS5+cohLn03U/dG/MzgBBwSAyAhaeZ55hKaNg9yGEyNoLhARVXZ5PdQrHMl5cefkyT52ci8cTEFRsVCAZVORYdgtstI3TOj2arg7kLSfh9CiqnOpLjGp7v5vD5V4+khUsXpEqpsEHufra4OhpLzhdPKmbf7DPZwUBAAELglB2AsNA+68Fus2H38BjpixPmUHiQPfh6+dGDL++9Q7RozG9Txz4aS04vykzwVHxYUr0KOtyE1e+D2SV8u5rB1PgI3C4nKCXdpR9+l5l+cPNo65cVmjvcP+VG7eeJ0TDuvP+WpShuFMunUN0O6AbHN0/WQAnwZjqFxGgIkQEFly/GISxeBQBKCEXf5K1qvWFx3oPqVdDQ28ifNLC5X0CtrsPncWHxi2Ws/LiGSMgPxSWh0zZqAMCEsGB29eN6s02fbR+ynWwJsZHXsLlfhN5qIxENYSdbQsDrQt+ysLFfYgf5MrfOWkUAYADQrp/Uqi9Kaw+fVN6gQvBuj0g+NYDJiXH8tbUHp8MO2WEH5z1z76hCPbKdnxm1BgAwQgg63S5q2fX3bOH00fxszHo9oZmmBcZNC6rHiXRqDOdUxXxRN/DbVoEqZvGO2esJQgioEAKEEGR3N3OoblzaK9TkTrfDVLfEi6WyFQ0FrWtzU3x4MMByZZ0ZhfX0r6sr9884hxDipYWXKgggBEJafMijzdzXtOg1bdAHyxLIlRvIH2W/1/OZD07ye8VX7z+Y/m1LwOfzEjWcvOIJx+8RQUSztHO3frz9tNHUxavnf+tveYBj1gmEh2gAAAAASUVORK5CYII=",
}

TEAM_COLORS = {
    "ADK": "#C8102E",
    "ALN": "#24436B",
    "ATL": "#6B292A",
    "BLM": "#2C566B",
    "CIN": "#6B101D",
    "FLA": "#00573F",
    "FW": "#C75B00",
    "GSO": "#2E4B3F",
    "GVL": "#243A6B",
    "IDH": "#002D62",
    "IND": "#A6192E",
    "JAX": "#164B6B",
    "KAL": "#1D3F6B",
    "KC": "#B35C00",
    "MNE": "#041E42",
    "NM": "#02536B",
    "NOR": "#00205B",
    "ORL": "#432C6B",
    "RC": "#6B1A24",
    "REA": "#572C84",
    "SAV": "#3F6B35",
    "SC": "#2A446B",
    "TAH": "#34526B",
    "TOL": "#005DAA",
    "TR": "#0B2C5C",
    "TRE": "#7A1E2B",
    "TUL": "#233E6B",
    "WHL": "#111111",
    "WIC": "#1F3A5F",
    "WOR": "#2C466B",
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
    # Full ECHL record format: W-L-OTL-SOL, always all four numbers.
    return "%s-%s-%s-%s" % (
        g[side + "Wins"],
        g[side + "RegulationLosses"],
        g[side + "OTLosses"],
        g[side + "ShootoutLosses"],
    )

def tight_text(text):
    # CG-pixel-3x5-mono with 1px squeezed out between characters, so a
    # full four-part record fits beside the abbreviation (this is the
    # font the NHL app itself switches to for pre-game records).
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

CREST_SIZE = {"ATL": 20, "FLA": 20, "FW": 20, "GSO": 20, "IDH": 20, "IND": 20, "KC": 20, "MNE": 24, "ORL": 20, "RC": 20, "SC": 20, "TRE": 20}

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

    # Fixed geometry, same as the SHL/Liiga side-by-side boards: the
    # crest sits at a pinned position and the bottom line lives in its
    # own full-width strip, so flipping between the code and the
    # (wider) record never moves the crest.
    return render.Stack(
        children = [
            render.Box(width = 32, height = 24, color = TEAM_COLORS.get(code, "#222222")),
            render.Padding(
                pad = ((20 if code == "MNE" else 22) - CREST_SIZE.get(code, 16) // 2, 9 - CREST_SIZE.get(code, 16) // 2, 0, 0) if align_end else ((12 if code == "MNE" else 10) - CREST_SIZE.get(code, 16) // 2, 9 - CREST_SIZE.get(code, 16) // 2, 0, 0),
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
                            child = render.Text(content = "ECHL", font = "tb-8", color = ECHL_BLUE),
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
                    render.Text(content = "ECHL", font = "6x10", color = ECHL_BLUE),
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
                    schema.Option(display = "All Teams", value = "all"),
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
