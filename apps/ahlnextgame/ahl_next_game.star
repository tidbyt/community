"""
Applet: AHL Next Game
Summary: Your team's next AHL game
Description: Your AHL team's next game in the style of the NHL Live
    app: both crests, the matchup, and the date, start time and venue
    scrolling across the bottom. During the game it shows the live
    score and period instead. Pick your team in the settings; it
    defaults to the Providence Bruins. Data from the league's
    HockeyTech schedule feed; crests are the league's own, embedded.
Author: gomipanda666
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

FEED = "https://lscluster.hockeytech.com/feed/?feed=modulekit&key=ccb91f29d6744675&client_code=ahl&site_id=3&league_id=4"
GOLD = "#FFC72C"
GREY = "#8A93A6"

TEAM_LOGOS = {
    "ABB": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUnYWBUXW1CU3V6lZOVpbElPF5CTFRuepS6zc0lHiUjP2k6Q0szRl5AREp9hIukrsYAAAAWFxkIN2kBJlINNFZmeI2Ll6ZVaooaIi4MSVQMWU0JbDckKS4hJjAsNDkeIygAK2YKQYIJeD4wOUIxOkQ5SFx0h5mUqLMSKE0BPoIObEYjNUUqOU48RFI9SlooRFs3SmU3TW8hYU1GVGdteYd9jqKBjqisvM8ABzYZHyMRHCkAEUMZJTcfL0gAOD8fM1QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADBU+GDAAAAQHRSTlPtn+/y6aZL4f8H/ze8Pnv9AAf7+/n7+f8s+/n5GykuFv39/jdFg//7yvv/dJBXb+u7+cyOu//9//sQKv9VfP/HlR0ZEwAAAOBJREFUeNpt0MdywkAMANB1oQRCstq+7t30XgIk4f//KlwcG481ukhvRtII4WYo4yOHqkB1HwAr80K2LVquwwPa+2/sqxweXskrCn6eJ3t94udta6DiYuOghA05W0Fr1ze3F3NHuzpxUdAgbwA4Ky2XOM9EJ97/p0DIHKa/ltCu0/NMLnhFoZB3hsiMDmydPUfsirwiQ07fI0LiWSQ/e7c0hRQqAgXwoJQyRk27HF36rxeGjC79YEPj42LltY73fYx/opjUj2v8EAeEINVJV8GoAZ20FnInx50EE+NoZXX9B9roI663y7ZwAAAAAElFTkSuQmCC",
    "BAK": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWYZ2xgZHOar8sOHVlmZHdrVG5nbYVsdZJ4gpubMyd1ICakqr7CSjjKc2TW2NwZICA8Gz0/TYBbNVdteYy1Rj2JdITErLMAAABqdJORZG4LF1KLW2ZFSVKXd4SFiqYWGRkxQXFtWHCNlq+taWQzNTctN2hMXIV5iaqrpbJRU3ZuZ4R2eY6oS0uxdXH7//8SJFxQUllSY42PcnuNg5a6w9DPORTR09oqKiokLGc0PEY3Qk9NJ0daZXVZY3dvNEJzSFkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAecwdIAAAAQHRSTlPrXv39kv6b2eL9/fv+/f8E////Z//T/wD5/f39Kvz+Avz2+v4P/f7+/f/usP7+//03+7T7+P3+B/8aJv9bbP7/9ErAiQAAAP9JREFUeNpdz9dug1AMANALhJXVXey72DuQUMhOk///q0hVBtQvtnxkyybOLVw+Mi2wSn5vOOSWuQmJt4QMov/E3+Il1bwuDj6iIUWJZzYxzeQcjkRZ9UkB74IQb6yare2d6fYpoev1a1ND/T22R4OFhqad7bEnvXndvg9J2VEqW0opbFIjGtBJBTVQVWFrsVwNLjRElgW57NJjftY7hfPtg8jUv0C6TPIkTfNAIo6etFAFqTAUQSVCn/mgPOhnETCczVAPfQxDWZGoRxNEwkJWITK2mXz+9kht/aIQaHwVjV5kU3hQSQjxt6774rjuSiDTn1PcKsvT/Z394bD/K64r9y4A8nEH6QAAAABJRU5ErkJggg==",
    "BEL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEXmo6DYYWLEDx6xGSOhXVmeiYa4qqeko6PbPUTjfoQAAAAEAgLPIzENFhdNSUeIhIXGFSQrKSlGRkZpZ2aRc293g4LNiInTl5STV1Pirah7DBN5enmzjIrnZ2h9fHypeXQlCgovNjeOamatExzjsKxdV1VrKCdgXlyFhYW2tLPcqKPimJkWFhY4QUFdAABQUVFzNDOCDxeDNjaVgX6rCRW+fYOhmJbBnJjLoZ3jKDnwq6Y9ExUsLCx2b259g4OISkgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADcmwMyAAAAQHRSTlPl/f///2KS////AP7//v74//4T/v73//7/y//3/v9N//////vK////T//O/wL7+xn7/////f//lav/+v8IOFL/CDXESQAAAQFJREFUeNpt0dl2gyAQBmDsXgcQAwGNGuMeNXvTbN3e/62KGpu2J//d8DGcwwwy2zxUqeumabX/mJl9kGkOdFwZh6EQsX86LJt60FFZcO4oD4BbnMxVzDkvyo68RZLcMkRJjYMX4MY2SRZeR8P1EWNmUCLZjSTRM8PH9fBMI6wp6MlgGI8uxFqqmX5w9/SX2i6wRBGVwRZfyIIJANxR8EQWZXIDurZ6auJQonJHEaKai//pFWDjA/+6QhLgzYfMud6V+yBWujp/+dG2bTIJKah8pWxb6tLedTQdj6fI1zOklpjTuvoc64OOmpz8dvJCof37r6XozBDS+3Ldw/3yZ13mNwpZIb4fVhw0AAAAAElFTkSuQmCC",
    "CGY": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEXpo1/y017mQjnGfV3XeWHqpzvupYL1w44AAADPFizMBiXQmnPTJC3OBRwaGhonJyfYRzLlh0aaiWzldlPnhjozMzPZVzbOh2bMmnPlVkTzx0m0kWq6qIzWOTHca1DPfFrYc1vWpHbjNTHpaEzidTzsqERKSkdnZ1NycmqBfmiMhWeweVjPemHOpXzcrIHaum/iIiXgaDvqnDpaPj5RUUldXVideFibgVyfj4a6Zk67hl+ulHivqZTdFB/eVEvcaD0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAS8HMTAAAAQHRSTlPv6v+64Pv//wD9/cL+/gIG/vtk+/4K/Mi8/v+QkP/1z+nG/////xUpM0NQkdC4ycL///0mGiJtZmmqnn97///58f2+HAAAAPtJREFUeNpV0dd6wyAMBlDcKQnwwNtJ6jqxs9OM7pn3f6uK5mtscyPE4RcXCIChlDJ7WJgq4zL/5E5WXwAgAMyYUE/ilx2iDr3VN5cgPtE0J6TSTQkRPzzBzeQZThTfcfc+zy2tljwCB9CldKMRiTZSc+jpnzwmfRMSqr2+/eFQBme651SgkPwCA47msx7hCFEVjeJCKZzJtcSraBKf8xeLDl3xwSjaR0nDF0i4HVrbt+rALxRvxktoCdZEda0iweOQQq9LJSURXYtQ8Tw1gC5dUoAH561UNjTtUYrHxDHu38A2ZGmWaz/awqM4IO1ee2T/SxgYbp1KStPSL5ElGoJ9BFDyAAAAAElFTkSuQmCC",
    "CHI": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAABWV1NJSUY3NzUDAwN2dm8nJycnJyQVFRUWFhY1NTVmaGaHiIaXl5BEREU4Nzc4ODg3NzdGRkZpaWmrq6onJyc4ODhHSTFISEhBQUFISEhFRUVOUTlWVlZRUVFXV1hnWFhiY1RoaGhnZ2azs7QZGRkgIB4qKiouLi4qKio7Ozs8REJYPDxNTU1QUE5caWZ+NTlvREViYmN6enqPHCeKSUyHaGiKiImTk5GgoJ/KDBsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA1b2H0AAAAQHRSTlMA+/39/fwM9QL+Evz5/NMnU4gVl/862f8oQnOQ/26jxf//a9H/Lv9RiK+5Xf+qS5X//VbK//f/063/8wAAAAAAXmCiPgAAANlJREFUeNplkNd2xCAMRK0Gptnrsr2X9N7L/39YyMtmIXrg6HCZkZii+F+zQXZR/h7WxgaajPj7QjVg1p/zdSY6o/BcIVJ/DipDQ3aARE54n88esJYAoolxmqEJSQhbiULSZULaJfoFuPEWCThZXr0g4gIAxw4ARqeyFhDAf+FByKAz9QmyHcQtDqaPT1DzLHHczRFks9FEYLhKM5p8yOPrkxNE5tER3V3HAFT98PZ964GReHVEFYWdLdu9f4foxtT9RaW63hutaXkzVBdXTZ382E4vq5VN8/kB2sIL6iRggzYAAAAASUVORK5CYII=",
    "CLE": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAApJyYaFxkNN09ZVlJrVDMtJBNVRzNoZmlJPCp0dnNVRStMSUaHhogTJjUBWpAjGxkjHA5JOyNiXFqui025lFMaFQspIh05NzNURCtaSjBaSjCUeEbJoVoKFiUbWXUQZ5IAbKU7LxlKOyBMPCNgTzN1ZkWAfHq1tLMIK0QeMDoHQWIAfrU9MRwhNkNDNRxGNhtFNyBQPyRBP0J1YD19fYCFbEGegEudmpmcnaCyrKrFnVbKyckAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACaBQzqAAAAQHRSTlMA/vz///wP+Pz6/Iz9+///+whP/v//BP//d6jM////////JnON2f//+P////8g/1GAPK39//////n5+//3AAAAUL8EVgAAAOpJREFUeNptUUdyxDAMMynJ6pLXfV22t/Te8/93xZeM5U3IC4cYABwwin4rvts1Oo2jP1XOJaXCgNSzM2TWghVWKWFrNiWWeyMU58+Mim+6L0NoayxleZ9/5Yyesm0oJ/GJFX0Ob33BBr9A8gEwKXjHFrzjRYWQjtAckHUOKlKBe2UIeoQ0IKVIYOiFoZg0ISshF6x2l65mjiQhK4UEvDoAwkH5YQ68YolI/GpJlitPEMMLI42KEr++XnuSGdSTnLg9ZY5ckdvju+DTpGIpPj5VpqwV8uYs37jhxxdBqXn85y2b+5a3u824+AH69A77eRqZqQAAAABJRU5ErkJggg==",
    "CLT": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEViMjpsdXaAGCehmZvc3uAAAAATFxe2uLhqaGl2dXWYmJj8/PzY2NkwFxs3ODmLhYYkJiYoLCw1NTdbWlvDxsYNFxVTJy2qGC6lpKXSFTErLC00Jyo0ODg9PT1KHSRGRkfyGjvm5+gvNzdFRkdEREVcYmJ+JzRjTlRpamt2d3mGZmuSdnquITUTDg4eHyAeJCQaLSskHyEyMTI6P0A/QEE+QUFBFBtLKC5BOj1ZOT5FREVNS0xXV1hbXF57Dx9pGSYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAnd7d7AAAAQHRSTlPahf///wAI/Pn8/v38/1P+DzD7+f/98v/+/U3/bIj7qPv/M1yN/+7L1tb//v//Gw0m/6OyfPv33IWryv+o0f//QQ13wgAAAN5JREFUeNpd0cdSw0AMAFBD8Gqr11vceyokoff+/38VMwRmZF10eKMyUhAeg5jlZlPfkPA/gmOO1lmRZcU+mE+IvGanfd+u+7bYv2C6Tp8S9V2pr6QtAoIb1iA9ZWxFrTKTWYQLwb0QMqflpCpsBnkmRuIgaYQpdlaKYRhN8AdM4d2ly8GDe2cfePmxrEqUtbdvXRcj+mxMfJ/Yx9VJHHURonOgaapUpZ5TBpguNJvp3Xa70xxoiYlRCZx74MD4pKHPtabUMaZzWCBytDGERIZclUtWI1r8Hof8JPL3lgNkBRXaRD0WQgAAAABJRU5ErkJggg==",
    "COL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVfX19iYGBqZVjo4try2FyelZjJpprx5rJVTDleW0/oS3XlToA8OjoIBwk5Y5pCOyqQfTmomEuitdXnJFUtLTdAPz9SY4NQerCGeVaCgIPnBj/PPF3/1j4AAAAZGRn8+/yQiW7Ox69HRkYBN41GRkaXknLa1sRiWkVvZk2HfWKpnI7Kyc781EUlJSU3ODiPg0+KiYaYlpGtpYm6sZfKpqzX0rn97ZksKSY2NzhOTEpYVVFIbKaimXuppHq3ta7nDUYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC5zwKuAAAAQHRSTlNan+35/evu8v8p/f9K/+n7/v/+/iBcgP//hfu5/wAE/fv7Uv42//79/f77/f0QNPv6/P39//39/RRnc/n7+/7+rO0qXwAAAQRJREFUeNpdkNdywjAQRVXcMB3SE6vFHbCNe4X//ys8hEGE86CHPXO1ugLWDfIKo+hALAm4iSZJ1N3uiAR5UofreEcpxrgmI1LBZPArVlC66d67xaIDdyViZWSv083vlbf7hS9rZb1axRqlJxe7bqHLXXYsYHXClCo/+xFlIhUZj2Y0uNT1siwn/x9vkZBiczqdmqb21MuyVLo9b8/nr2/yqEDTQnDU8jxXwxxEwiZ3BbnLWO+wYXCclB25U8sUZ0vPMwLPNzzkc4ZkqnXDeRqgzHDmqPBRER4eU56W9axPK58vA8alQhkPmBNwFmYfpzh1k0/5G9EMAmHbtmihgGJW/5W+AO4aNBFytKgOAAAAAElFTkSuQmCC",
    "CV": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAADSJinOFywOEyUFChVzJybONCWVNyTMCi8QESErGSRXGCiJKSarNiUNDBlTJyR0MySkJyjnKSkQDhsDCg8KEBxuFSqEFyqvFivjNicBDCITExcyIyKpDS60Ux/WSCLqQiX4Xh8ADyQqGRMhFxclFRwkGR0wHh49GiNQDClGGxxCHCNDKiRcMR1ZMyJvDStkNx/gHCzxbhsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACd5cC6AAAAQHRSTlMA/v76VP75/f/M9P79/nP9/v77jTCZ/////9Nq7P///P7/+U9tlaLByPuXys7F//39/f8AAAAAAAAAAAAAAAAARS5mdgAAAMtJREFUeNptkOduwzAMhEXS1LCkaDi24+yke4/3f7gWaA1ITe8PCX4keDghZjVVKXU/o6e/hNSMuK3JgmP303XMXYVa5ze/S0mF6sjK6U6IzfPL1dbLsChQz/DBzWOKQbmVdDcFWnvQimx+J3pD6U35agAM54e8J7IaYumxUwlTtPoY2YN3twVqrESNoOF0ApShSsTJKaHW+HlYAbhl5X7E8fV7yu3+oK7rOAy1BJNUvKX1RYgWMxxzHukyejPsEHeDEf9o2RvTFw6+AMgiCo9oMgKXAAAAAElFTkSuQmCC",
    "GR": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVjWVtOLCNQKCykpadbRCeEbGGfjGoyKSovKypQMzVMTlBlPkFTRjNNTlKAZjuChX2goqW/wcHExMYAAAAYGBg2NTZqaGj4+PmNiYcpKSpURC2UlJampqZMSk1WVVZzVy11ZFKKckonJypYVVJoSyo4MjB1dnjs6+ovJiI2NjY9PUBJKClKOBtVSTVEREVTVFdcV1NlQ0ViVVhrbHCRZ2ehl5CztbcSDQgeHR8dHiEbICAlFxcjGxo3HxMkHyA1HiEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACs8LR6AAAAQHRSTlPk7l7j4fT+VKqqIcC1nf+yr/f/AAr5/fv5Ef39+v/++/7/+Uz9Tf//LxX8hP2PSZCytP93///7//8IBCN8/R1cRnlicAAAANxJREFUeNpl0VdPxDAMAOCk1/YGGxJnr6674/Zkw///VxQeIGr9YlufLFsyeoiiLGfkv0N/lShvfZWlYt6n9f30413Uay76U4zj5HWypahHB8YAzzeUPooOkQFj05urVgzpTv0Q90tqUJdeWjqlLlTFprOLlFKfc+lCvkw7tMqxAylDcG5FSERk5LcHiuV1qKrLejSMaKwUKgrv5RM1FPhXRBecKm4aBRZBc6ZJRDtjtQZtB8DvFJzGEWGt0H4PhX0GmzV6F1FyRIvhZ3sZIbNFdqzj49/ityWT3/QNnbAnC4NreMUAAAAASUVORK5CYII=",
    "HAM": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVbXGguXpZOb5iSo7jl7fI0T213iqWRY13ekW7foYdYboVGZ4sxSlswS3xuZXiFb3IYHCIfM0QgO1c/Wn9CWmZRW3KWfoKmg3+avuIAAAA3RFR2lbhbhK4jKTAuOkpTaYwTFRZymcLLyshrirApNUJLeakcJi8tNTovZJ1PWHmTsM+qusu3ws3P19ssSWVIWm5OWHBIXIFoWWpnbohmeZBqc4+QcnSMgpGJjqWOp8SveWqymJKwyeXQdlHWk3kwUGAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAArCTJTAAAAQHRSTlNk6t7w/2Hj+/v8fJwt//+0BxlFvimw/+3/ADD8+w8n+gL99/4X/AwP/P/8+vz9RkuP/v/ujP3///3y9vP//f0kgnIa9wAAARdJREFUeNpNkYeSgyAYhCnW1Ot3Uuy9RNOLMXn/t4qR6AkDs/wfMLsAjK6ZBO86MTkTU5QM0M2VkknXZ8n8k3Kl+kd2Sd3C3ZStJEmrKLB7NClcXKvd2gZqjd1iNyAXqZuDuLo8bFQrH9CbcgR3dFxx058drTv4weFgg/v+8nK56TdNv/wu/YiPHBqg0bSbrjWarjfyyLxNADxB6nmOQ6m3V2SzdyhTJ4USlCQvk5xz4FzbDgT6SFMa5IEXMBYzyljOsnQiEMeYIstaz9uxtvaW126YCkTOAZt/owUihHwuUJVAnCkCTWEM5S+8fYYJt/UsgjHrT5k8AupePPj79gAiHtpDLv+U9GlWyYmMP8UgiL8QR6uXegCJKS7tgfNDyAAAAABJRU5ErkJggg==",
    "HER": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAABvVExoS0RTODh5YlNbQz2Qe2mymHU7JStdRUNiQz4aGBNGLTGDbFs4MiZGPC6ag2espKY0LCFNQjJTRDhXQztpVkR5aGiJclyRh4ubkpSkimy5s7PHrIIoIxpkTkFlVkJrWEZmUEV8ZVJ9cXOFbVijmJoqFCA5LyVAOCpMPDRRO0BdUD5gSkFhUD9pXER7a1B/bVKHcViMdFupn6C/o33ApX7Ps4fCv8PmyZXz154AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAw8IKFAAAAQHRSTlMA/f3+/vv8/P7//gP+/BEh//0RJ1uvdf7///79/f8Mvk6Xubb+0v3/KBVr/T3MWzVjhrzK///9////+wAAAAAAAtosDwAAAOdJREFUeNptkcdywzAMRAWABIuKJcuyurud3nv+/8PCHByTSXZ42jc7w11E0VHT2XY/n0R/NV2zehl7WJaLOCQT0bBSjEiI8jzIiNRaSRYBAHHmo02O366zERPIPJIJReAYIRClQeqSlXU+Oa7Vp7rxUNWnSaITiaT1+PEqt6cOVY4apc6J+AzHNy1XRxJXDUOtGiYjcgN9Mv8JPQAKsCBAuj+CwP2pdHwHZECkwj0w0tz7e2yI37td2xZtsZO48CtneDUM9fNh6Aqg63DDEqjmrjgw2NXv5bO1NOS0LP85y8Xt41Nwry/sfA04IfFa2AAAAABJRU5ErkJggg==",
    "HFD": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVgZZBkaXZpb4iWUG7iHB/KztxbXWRkcIWPlqzROEEWG107Qkg7XJGEdomIdY/eV1seMTE0NUA6Q1ZaZX5KUXdrhKqlLEWAiKHAu78AAABNWYiPl7RrdJuxQ1bNR1KUSGWrOE0XFxhbZ5RraZRESVR3VHh5hqqYOVSvts4pKSowNDsvPUQ2Rn1RRXRLVmmmrM3j5e1YZodweqidore2U2auqbnrMzQaOXoyPXc5SYNHSEtSXXVYY3VbY3dhO2VvSnMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACTnUh4AAAAQHRSTlPdVpX/+/ozd+H++xv/ovj8CSBAjMXc/7f9AP38+vz+//0C/v8u/fn8/gkVFv7+Uv/6pvr8///7//v/GXBWa/7+xTUsDgAAAOpJREFUeNpty0dyhDAARFGRYaKzjbLIOcPkmfvfyisLl/Hfdb1q4MrWqWK6IhA/G0hJgeK/WrYXLMmMMIQowuclZbjHMNxFlyUJPH71Oxyl/7yQjYxCPZvKyx8StwR5XvH22dW1+puC1o581I+wqI2mqYOZnpOkQ43RIAg9H8PkNlNloFWCThge4AaW97CdaXss75sCliVjMad7fpH0NDw0zsJYYw7l8UFnuaT1QCmh7GPcc+qQxzTMVFF9IiSOj3zFiUMJqSSp+qRrTAMnH3heB0LfkrQloQ9Uq1KCPEuFm12FpPy9vbqLvgEAezDRcxfUhgAAAABJRU5ErkJggg==",
    "HSK": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAAGBwYlJyiLjY8VGBk1Nzh0dndRVFfGycyUl5gcHiBBQ0Woq68mJiaHh4i0t7u9wcXR1dg4ODhCQkKLjY4YGBgfIiNGR0dlZ2hzdHWQkpSdoKKlp6jZ3eBNT09PUFBeYWR+gIGcnp6MkJGbnaClpqm7v8Te4uUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACIK9R7AAAAQHRSTlMA/f7Q/f79///N/vv/Bm7///4MEfQC/07/Qpf/0/2Ii///peLFpf//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAqYecAAAAAKlJREFUeNptkMkSwyAMQxHBNgESsrdJ9/3//7C5dKYD0cGXN9LIUuqnela7nZprlaqqzvYl5m4vVZWgI3uKVwrk+ZigwmBohU4MU6RIa9uIttHpFJUGHIXemy5wE0LDyF0OwbbWBrgyr3FoRdphM5A+JKcpD1wRouwPwFTkgbjJnpEHlquLyBOg0xr9oLE+vZ5Hn+7blR7GwD+7bHo11uwc16PaUr8s/5YvFBEHTkCx2vAAAAAASUVORK5CYII=",
    "IA": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAAAFAwCJBYAKhkBPCMDNyIGRSoDVTQAHREASSsASywtaklchmYaLSEBMB2OqIuhs5cALhkAPyMORi0bY0AjOiksTzk6dVNYfWFni2+dtJe0x6ktSDUvTDg1UTsxVz0sXT8vX0NMdFhwl3YAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACpahjIAAAAQHRSTlMAETJLk3Wr+iXP7/70K13//WqrlfxGgP7V+f//XGx0osra0/sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAh9k9RgAAAMBJREFUeNptkNlyQjEMQ2U5e+7GvrZA+///SAKdEu6gh4ztE0cZAf8S1WdBYibj/worzVRqM8RamXKnAfbRGFc3VKRBiMt6uhUCDcW1aHi43DZi6EQ5NIi5vIrDFhIMVF3Ql9lOxKHrg1IYlUivtY7qmYW0lorgG7ffrXEpQyvoo3eN2SUvkTyKB39Ou0UbhM0L2PLNTXc67vu3jLgWKM/7cZy+ZvGJL8gdx+kq82RJjT5Nh298EG1adwGfJavZ4A58bAXVJToEtQAAAABJRU5ErkJggg==",
    "LAV": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAAxN2kMFE1ma4+ZnKc7QnEmLmE5OTmTlrBUWoVFSneHi6kaIVh1eJimqLIiKl5EREVwcXGam6UGDUgTExOJiY2Ki5C1t8K0tcZbYImdoLikpay1tr1SV3+ZnK+jpbolJSVSUlJcXFxnZ2d3eHt+f4SBhJ2WlpueoKifoayoqrm6u8PGx88AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADkXTVJAAAAQHRSTlMA/vz+ov78Df7//v79/6z8EzaY/AFaaNDz//+UsP7e8wUaIypEVv9zmqDZvN4AAAAAAAAAAAAAAAAAAAAAAAAAzaM4jgAAAOFJREFUeNpdkelywyAQg9FiMGCO2E58xEnT+37/56uhmKT9frGjGa1WMMaG6pZlafdsoz1CQBTm46nepL1HUCDICAIR/y7aoGUjAs849Py0eR605bCUgZOk2iJBGTQJpQmcjM9Sp4lb+F3kcTzTanH3u62+WKMAX0cevvSN9NSQNJCNSvwxrD+DmEQO0a8xcI3xpq3BFt79C48JNh4cAGeJj+Xkgw6vkEiQmcktpcRhJgUzfnSdn0Drqkt77ZDOhPdk0PQwPaZdad4Auorv+1FDGLi8Lf1XVw1pePZdml4Y+wEfJw0DuIxqswAAAABJRU5ErkJggg==",
    "LV": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVUIR7YXjNYKyZyaWGjUiUACxnYdEjEqpUWDgpGMiJmTTqFMy+CYknrjEMYERAcFghvUz1tVECRMDCvk30AAAAEAwMDAQApKSoAAAEBAQBROShYRjWuaTYBAQIVFBJyKy1nWUiJZkvJeTY1NDTrWTnvZEX+hDVNSUWMNDGXYzaNeGanhWorEAVIKxZcOBFWU054MzZsRyyJWjXzeCsuFw9IKCNSJyZKMiFaRDJmExCNiYaqUkG9cza5e0Sup6HOWUEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACpsDGeAAAAQHRSTlPr/prw/+v8/Z9jlOXT/yV82aWy/wH+M/5vTff99o/+/f73+vv+/v/7//L9/f////z/9vX/TW//cXf/+////v/+yRDC+QAAARJJREFUeNplzgduwzAMBVB5JM7sJLUs721n75373ypu0iJu+wGCkB5BkAAApZQLyqkDwAWnX8/6F0hdnIuO4I5oAXcchwuHigdtw2JxLmQoCxWcwyA8zU9KFcNFTSptL1MzTBfLdK7N1VBTy1SF7S2QVbzuJ/Exvl41TWosTswkSY7t+AWIrgPJPc/LZ7PNxsM+Id7M0z/WjzOEb9tSjkf7PRlLadv+K/xcCFXGpO0HeR7UQ1H0SZ80uDBEdKe+Wzd2qOBJnYq5OMJ7XFaSBlHLiNCcII5NZFNr1SAIDqyFExcnoxYzKtqkrpVFj30suvSgSaD7+J3sDX4TvJfuXYwB/CXollPGsnIH/wlgZwQ9aOQGqpor59wGaygAAAAASUVORK5CYII=",
    "MB": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAABRaIs1eK0REhVDeKcmKC+NmaoeJDATN2slKzkvSXI2XIxod4t0gZc4aZlFhLMqPWIybKNNXG5GV3daZntpg6QbHiIvO1UpOFsmO2UjPGk3QlU7SGU6UHJDS11JVmVXYnivutAcJzgNKVsAK2geOFEMRIMbe7wnL0oyNDosNEEnQGwuToE8V3M9grRGTWhFXntIXHxWYXlaco9UeJ5BeKRhbYmBipqCjaGSkpGiqranrLHt6uMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACsWvZTAAAAQHRSTlMA/fsE/hX6Gv0r+/r98f35qv9m/fz/CWuQ1/1Oj/pVVaj+KPn/Pf/9Xhcq2v9w/5eOspvV+8/Trf3/1f37AAAAl648rwAAALhJREFUeNptkNcSgjAQRZNNIZAEpAkWUOy9d/3/79I3B5L7uGfO7s5F6B+CUNlDlhDULsk9JQZYRjxCbH+euQZy9ee1cjqTlmkxnGqJRdd2y5keOPYK7Nr+GDySp6eGFjLSP0sUXVNzKv7maawTU7tVXKtE4BifWEMSY6Vi/MuFHusoE5j6lFKg4LdqJAIFQAMIArqT9YXbOUAAoS+l5zUKuUo/3KyzhcvajaYGYaefO8RWRD9n5vALIm0LQboBRoIAAAAASUVORK5CYII=",
    "MIL": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAACJmLEtWIoVNmpld5eXpLtMaJFyiKYcGholRXE5YZKuuMonJylCV31Rc5sYRHowMzw3UXk6d6xygp66xdM0N0I2PUpqeZN7ka8AGlEgHh8vLjc8S149RmI1bqFBPjdBTmZOXG9GVXBEU3NKYn9Oao9Cd6tsgZaercIJKl8JKmAgPG88SnA/V3FFR1FCWoJcdZRhf6KEjqilrL3R1N0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADw1mMHAAAAQHRSTlMA/fz9+/78+gb//f8Q9f7/Kf//9P8vQdP/+wglWpD/EX5wj8ah0P/M//n5/8CFQf3O/f///wAAAAAAAAAAAAAAwwcYewAAANlJREFUeNpt0YduxCAMBuDYgE0gkH3J7b261/s/W1Elrtc0v5AR+mTJMklyi96+bXUyFn1ExOOoHXIBIj/8h2KB01SmU1wUQ9rQVUol5QNthrQmdAqUQ1r/hcmOER/rphaI/Dy5k8xUK5ELthzqqjLZTdoOUbg0LcMpy9DYtZGkhQ+QtmFmRWEUUDLSWUFI04TL9pdQeR+pswA/CuqLbei5nCPVPcievPfk6Z08A9SRXkgKgxWGRYVKgj9/x2+fMp25E77iyRU62w93NVsaY5az0V9J5rv5/fMb9vEMARK+twUAAAAASUVORK5CYII=",
    "ONT": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWulKLutCDesVtcWYeglt8bISE/KKo+Q2pJMqpBQ0lPT2NlYX1wTH59cM6Cbru+jz+8kEnzx2rewZoAAADJlUezhVKOaHHcozKneVPSmjh3ZZdqSop6Z65yVIqKdbEUFxSCXXibc2vmqS0uMzNLTFxdQZRsWKyIc8Sidmavh2YjKChXO5hPUltTVG5cWHZWVYVkXYNyZpCYbFemiJS8l3K4s+46Plg9QkZDLKhdVox5WHxmXJOCbY+ScoXFjjzGjkcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA0SLscAAAAQHRSTlP7//+X/wf/S/8yV5f////z////AP79/v/+/vb++v79Av7//hZO/fv9//0N/09rkJGx1fv7/P42L/+7/9H1///+CtARfQAAAP5JREFUeNpt0dduwzAMBVA5SfduSA1LlveKZ/ZO/v+v4hZw7BS9D4SEoweKJOMuxWE46V1Jd1wdZ275L/kVhny6tv/S03OhlUwdK66D4IZypSOCr8Tic6Xi0u5o/a5SArtsQDMxXxzi8koTHaNJxKP8du/54I3rUdBSHpHZaCE29CvdJGJ5BFW3ZC4XMzUwKBie4xlz67TULb1oMDg7C4YMgHHmadWSvRUgEOnukzqIAB71rx0WFK3MtSR3ZFPRnXbN+5HTPBYMhABAHuW9L9cIPKE/STiezbseVfhBLRmGoZQUT2ZvGmN/mgD7jQepGdyM114Nt3uzyb56aHd2AeqqK9tv1xgwAAAAAElFTkSuQmCC",
    "PRO": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAABAQH7+/v+xhUAAAB3d3YzNDcAAAAAAACEhYUAAABINQZ3VQqnp6cZGRkmJyixsrXUlgVHR0ZqSQNqaWiGYQyWlZapdwjS1+SCXgjDxtL8uhQyN0RGQC16YiO2vMjJjwjjogoqGgA9QEpfThxsaFZ4fIWAf36Plaa4kQD/4CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAi+CvFAAAAQHRSTlMA+Pz/Lf3+p9L9Qv///////f/7/////f////r//f//////////////////AAAAAAAAAAAAAAAAAAAAAAAAAAAAr3PnYAAAAM1JREFUeNplkeluxCAMhGMTE1gggdzXXu2eff8HLFRqC8n8QhqNPf7Isl/lBQAUebZTLioywGUltuYByM5n4PP8hEOaAahVp7tpuq0ASU5IgokFLR/UizhUIn42bDidBuYIy2hkQYijZt2I5FyLVPxb0ForNdMve79ea0sQWUGauWG4sEt4xyljHnpZfA137E0L+11KqeOIya7Q8NwwtXoeiElDfxdWzVfDsYcapUhpcFBv5SMS6pSGZ8hl/zONbxgG8lyWlaE9+b//iiLfxb8KV+PS3SAAAAAASUVORK5CYII=",
    "RFD": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAABXV1dIR0dramoCAgIpJyd0dHQmJSU1NDQ3NjaSKDCFhYVmZGRbWVltamqmJC1raWkZGRklHR55KC1gXl6aFB2VGyOSNTtdWlpkYmKLBg6VRkygk5S3p6m8vLzHt7nJwMHc4uHoGCxWFRlBQD9aZ2ZnHiR+NDZkSkxgXl53U1V9g4NykpCIW2CcYWeCf3+Ol5amER6kOEKufIC8yMfUFCPEKjLDf4XKoaXP393h3N7///8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACNFyB8AAAAQHRSTlMA/P38/f78DBf8//qXZL3/1v/+/7z///+Saf/////////////9/////2n//////+////////////////8AAAAA3SROpAAAAOFJREFUeNptkcduwzAQRLWNEou6Jbm32Om9l///rzCHwKSTBfY0mAHmTZL8XpaPqlGeJX8udaCpJgGXHikZIIjS6B9iY2pBI4JCAA0q8jkhhPn6argFVLULTUqJeuqkOe0WSoCCyHxHenPTDm17QhsgfXGQCmb4WpwN5335sCbm4iBVzPazL83L2/X03TJXkYtWvSlL0tNV7JoIy9K8lrN7Yz4abiZBYWQh2223xixtzRiWdr4wXT7O5s9KLLqIhm8sgHtfCsTGFLO7Hx6eFSo6hp+OPXWfiuP0n1n8XkW41zd3owzcQSxG0QAAAABJRU5ErkJggg==",
    "ROC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVfX6JaU23eYGlpI2qVaZjWGSjwmppSVo+jBSvT0eRgZIZ9g7faeYU2PGwECnwxNppYOzVgVVyJhLSZptU7RqBbM4B5kc+7bnPRO0gcHCQ1Nnw+Q2M8QoV6OT5ISHp7Qnxgd8SIIliFQjyZTla3TWupxusAAAAnKC0VFRUyN5jMAAlLR5j7/P1tTJBtdreTmMhQVqZ2iccOFIkbIo00MzY4O0RYJnhbYquyttXk6PQECYQpJIY5O0w1PI9ON49KRlgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALHQ3CAAAAQHRSTlPsV/z+/ff4pf//dOf/Yv/xHjPt///7/63qCKNCtE6G///9RXP/9wAKAvz/+fz9+fr+//r+Dxb/+/r///cl1P8381B1rQAAARBJREFUeNpt0dduwzAMBVBqWV7Zs3trWPHemf//V0nrFE2Q8o04uCJIgfgruXVHFy1ciMnX/F9Sh75pkvuHnquuqfhgfgptovXg8To1WgZ4Zdl5v1lFm+KCtpwSuvID7CRpG60HqPil5xoz7eDvHCO6H0cZOhPfjRhtfyQIrPm0bbJeR2ggh/svbPunWcx3LHufrbuU1Ej0IthMJ6nZ0JhWn1R7XN6VAlwtCh3uTZSEAHNCcNp4HgAgAZAdTD6mcVi9OBDOwjHU8bj2Iimg3JkD4lDPiHlNKpLGhCDkApxIKKUg31VkEr/ZdEIJCTnnSHV7lVuphu9Wtxhjw9vzPmHHCtgSlbefIiRaLE4vyXN7BJUzNe+H99+aAAAAAElFTkSuQmCC",
    "SD": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVfXV3W4OUbNUIoS11eZWapx9keTGhui5x9jpiHbF2sqKfOtKQAEBgULTkiHR01PUI3XHA3UV9AFwNRaG5peYJ8foC3kHeRn6TKdT7je0H/x6IAAAAFGSj5/P3siVCPZU2Ql5wOKjq0eFXIyckJJTQtKit1ZVxHSEpdZm2Wd2WxhmzVhFX9lFPxmWf5pnUKOFAcQVY0MjQ6Rks6SFYyV24vUmdSU1V4Tjh2dXWIhoWEmqiopqbSjWTal28NDBAADyIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD9aF42AAAAQHRSTlPp/imOoONsoffN4/oDSv9eN8j3a77/77D5//8AEf39/f0q+f8Y/vP//vn//v37/lda/EzOb9j+8v3/zf/7/fkRRgLd2QAAANJJREFUeNpl0OUSwyAMAGBqWzt3Qwt1m7u9/1uts9to+ZNw3xGSAFg6HcN+RVCm8WxRJLta2zzjKtMKZCtnIVCeoPqgQCcMehPrmRlmgQQWtT1AcFE9IZmQgrFiVGDlfHjLhxoaWJs5YbZmdL+VmkeB22IYi93xwII5lAqqu5vLmDt0gyPQ+xIhnS593/NCzslV/SNnMyJRFF0ySq+XlKjSKx5TQklCp2k9taS/HMITQrKYh3rbhhKtkjj0PH+5vf92+m1ea+aDdoEDS/QpO/+/PQBJtzF0kSLx7gAAAABJRU5ErkJggg==",
    "SJ": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWlo59SU1PO1dokYm1UZWMVHR5mQyJOmaWgpqkeKSs+PDssP0I3P0ExREdEOzVXWltGUlN2kXmZgWqtu8S6xMoAAAArhZQOhZkKCQlNZ2wWExMweocolaZtdXUoJyYxNTYvZ28bGRgKd4lHiJCutLoSjKE1NjcmMDIqODpRVVZvio+ChYeMmJyTo6oZGRoZHBweIyQbPEUjJCQiKCgyNDcvS08tTVQnTVMyWF48ZWtcRC5HSUpGfYZlaGpvi3qLkZYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACUGChJAAAAQHRSTlPwJ/3n82Vz+5f8IK39kU1htf////8A/v0s/DP4/v0O9PJK9/3//1SFuv379v/5C41NlDR3Fr3K/u/UTfD+/v/KmFUmvQAAAOxJREFUeNpl0dWOwzAQBVCH28UujCG2wwxlxv//q1bRpkqy98WWjkYzHiNoY6cbLYNO0N9peJiQeAPOP3oVhGgB9iFZrowepVbg+QBZdpCh1686hw0BF6ygPfIF82KCDcqtvOz3mosg32ln5op9PhqMsSVxVbATw+N6SGC/W5iEl+pXoluXZo/OVNbcLX+kXqtKhw58oYVFFEVqJRGKPh3nSRxfv67SfXMvSFW/9SRRWlphXd8v6PS0G7slM82PtXNsq2jzypeJINhe3hQTqejYWe9jSE5wCrAeKc60t3mwGd7azU0ZfAqdzWGQO4rPKpqX5dqGAAAAAElFTkSuQmCC",
    "SPR": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVrZTqTmKSQrMY7PDkwKUs2R2MyZJNIVV2hkTqOhVjW19t4IjdacYyHIjeAe2G/xs/Xqyr/4C4BAAEHV5MAZ677/PwIGTxJSjkRCRcZFCIHTIkRGDEJRXYBGkIIN2UAXaRJWXUDBiYWESEHIkoXNFc3SmdpZkqTgTQAByoBDS4RFCgTNVgTcrcjJzpaGjpDQ1daVzxuYzR6c0RsdYhyg5qGeza4ozmts73U1dgADTkUER8TIT4YQGYlHzs4GD4nLjoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABA8wDaAAAAQHRSTlP9///f/eb//v///Pn/+/////8B/vz9/PgqT/2R///+/v5XP///+/v5jtZtlvrQ/c/9///+/f///f/zPvmq2f//tHnB5QAAAOBJREFUeNp10GdzwjAMBmCHDZ1Ilh07ziKLUSh7dfD//1V99EohgD5Z95yl98Tgv9zh6HPUO7Xs9FJ1DDnn+preK2/8WF6ZrIRojNFoSuRGWqeLzE+Q6+E5jZ8mUtacJaJdh+Lh65dcT0E8qa26uUbO8RHx4zsG5bn2VzxfF8300Ho1PMQtBejLYj1Xx4FKrvKEzZ7bjcaWnAT9aSHV365qO2cyqzgdomaAgsmzhNVpa7bcvBBRPQjE+DJ8fxdZoI0QNkD5UH1rndSDGzeEwYKiAdwkEJmAO7T3e/cILgR+AEKwJn7vKvDVAAAAAElFTkSuQmCC",
    "SYR": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAG3xNNuiKusu8uImK6TqMRMaJUzV4vCy9NXdZvP2OPm6u7H0tzz9vkJFSYDFzGSpLkJNXgsRWZTdaHa4ekRJDsUKUUdR4I1UHV7k7EDKHEcNlYlOFFoe5qjrLYzTHEsS3MjSYRBXoVPYn9XaodNZIhdgat2hpzDz+AADSISJD8YLUUbNmAhPmIxRl8qRGUnRn09VG9GXX1QZHxbcIlmfamIn8CdtdCtsbcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABMbnPiAAAAQHRSTlMA/v3+/f7+/f78/v38/hgu/P+L/P00S/+0/f1rUv/5qsD/2qS10P///xhFOpWJZ3//ibeXsP/x//kAAAAAAAAA/W7RBAAAAQtJREFUeNptkFdyAkEMREdh8gwb2UDO4JzD/U/mBaoAY6v01U9SqVuIUz2OhMifxD9lSa7EW7vo/yF9+CRobteIee8KJSaYNBIGpezoLPde3nNUbJSLFD8kYHKcFmKJuIGIhczIoRp7SPXhZnK/+hoUWnrfQT/PBpkykfRoD18BM11sXIy227O21s9KKzvt0F3Leq6JFaGUtR7zlpXyxc3+YvrdrZHRO7dzg7oeb602Hg/2lukEOabMJFFZBiYgtsdHSjapowhAXZMHAFT50dYwaayhACGEEoKbODerzqbX5cQHA6YsAdIAw4uYckkQjHHOg5cSf0VcNZbbTpUtL4bX+faqh+msyauT/gO3mRBlqLpGrQAAAABJRU5ErkJggg==",
    "TEX": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAABFwmJiInIxsmrqKtLV1B3d3eWlJbW1NcFJxK5trno5+orOTH4+PkBIxELKRgZMyRKSEkFKhQcOCcyQjk8R0EAFQIKLRcKIxQbLCEGNBsTNiMiJiM8UERhZGJ8gn6BeX3DvMELCAkAEQAAHQkbEBUKJhYNNB8HMBcNQyUJQCELSygRQCQhOCsqOjAqQDMqRDUmUjhNZFiJf4SfoKGpn6XBu77f4uPi2+AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABXQHhBAAAAQHRSTlMACv7+/fL9/fxO/fz6+xCQhfsw9fX7OXHy9zDQ++///////3OL/89fz01mqMGVt5LAtfP//f//+f8AAAAAAAAA9MJSswAAAMlJREFUeNqNkeduQjEMheORcTO4m71baBmdjPb9n6wp8AfBlTiKrNjHVvwpQjwoaDVaL0XjUC9pspJpp8mSlN55HmJ8OtISBJyTfxVvWfZV+slE6cCocDz0m3b2kcSmms3sYKwmFxwFh8pYz6xxIFavyg1lrORIZHWNZm9y1pxvhfh0avFLu+nc/hhSTJpjBxpZiHU16nlZf1cyIAdddbvlyEs5iIQApyM6M5U+o01bEHW9fy7bkXn8fkubnWGTEm6Y+5dLHx75oT+pAwrnbHPMEQAAAABJRU5ErkJggg==",
    "TOR": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAEDKGkSNHMBEi4AGUQoRoMAG1aWaiSOd5Cwl6oADSEAG1kCIFIBIVUuRnyNd30ADiwAFjoAHEwAJmI7VIZBRYJCWIljXopxZYmEaYmZfTCrd47OsVP/mkMAFz8BGEB7eptiiR+fcxeQkWCcla6pVWukfm7/j0kAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAebKlZAAAAQHRSTlMA9v0yav6z//v+Gs6Vq/r6Nk2R1fn79vv/+/3///9hW/v///3///3/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA+VCSjQAAAJtJREFUeNp1kccSwjAMRLWyie303kPo/P8fEoYLjuO9aaR5q5WI/iTIJ4HC1wIjPO6USBF7cKgBxy6U8ss7MYiktKhnZogELScCzNKG1YwgvaQRuN1Bg224Nw/TMzjZLw5tpudkNLBfRGKYl/cyD7bTD9mNSqmxC9xUUXO/qeuricTBlXSWZZodK5LVlngTKteLijgv83j1fcWqPjkCBciX/umjAAAAAElFTkSuQmCC",
    "TUC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWNaFZsYVxrZWJyaF6ZhnOioJbUzrUuHyFhLzSCDyein5Ha28NVRzyKdGOBgHYfJCM6Ojo8Nzg+Q0FxN0FNQj+TfYAAAAA2NjUXGBkKBwYmJycwKSdtABZVAxCKeHVzKS6IIy0nGRY8OTpOPjNFRkZNRURPRkVVVVNrSDOIOTCSjIk2NzJKSUp0ODFyR0ljV09mWVJza2eNSTKMVDmKenakXD2rmItGMzlISEZbWFVVU1JsGCZ0O0NmR0V3UjhgXlsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC44OetAAAAQHRSTlPtp2Xt3uL/6+H6r/zRpmoGT7Uix1u3ABgD/Qf+/fz6+P75L/MzU/82/f74+JP79of8jP/70f38MHJFsP/8wv9PCzSHOwAAARVJREFUeNplkOeSgzAMhG0MBNKuW270Tnrvyfu/VWBCuMucfmnn06ykRfS3hJbsINwBe0j0B1HNPZ+KYoXYf8R+zo69QUh7IiHqJr4lMSwMpAq9bBHg2mBwzfOl508tc0sWT3RYI6AUL6Mc+eo0dXtmrwuNYUmuegYDZLhOmiq11rKhkT3OOLh93dTGaLKV5dyxvdofmgsZo7eR4288I3Wmyntr/4K4GvvggfI3k+1i5n/RFo1lJMSIVxUEpDcvtBaxUvIL7nA563PuuCiftSh0A7lUyvqkYu/ZZBXN4bEe0TEn2bd1qXU8IWK/0g3GQt2oEO4kjQNIPsKJYF2TSL37Em8oo7Qjq0SH+B1ek4cjXh8xPOUdn6croQ/OvvwAAAAASUVORK5CYII=",
    "UTC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEXanKGTKDFdHSOpYWZeLC+QO0LRW2XW1dU/Pz8mKShhPkFAQEB1X2G7n6K81tTFfoPsusAAAAASFxeVlZWtp6eHhoYrNzYECAcRGBhTVVW3Zmw1R0ZFR0eQREq2trY2ISN0JyxoZmaSKjKnSE/ManIqKipKJCZxMzeXU1awPUevUlqslpnHdHsUKCYmHBwzMjJPNjhKNTdbY2JvKy9tNjp2eXmHXGCiKDKtgYWyw8LJW2UdIB8cISElDQ8jFBUqLSwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADBplf9AAAAQHRSTlP+6eb+i+P//6LMfpf7+/3//wAM/fz8+//9/Pz5+9H9S/v9+/j+/XD9/f39/P38KS1v/fiwpvv7/f/9/wsm//2j03JK8QAAAO5JREFUeNpl0dduwzAMBVDZzuhuJGp775m90/X/f9WgRWEr5QMfeHAJAkT4twhZFDt/FC4I/iv00992vpO9nk5Op1NrZRC5tLHiPJfuns4sYlC28byYAVBg1DdTGVxne8amlFJ/mCJ2QwMGHsA0oOrznvT0UGoIWBBArOJ1DuKxJz/qQCkpxNxODtwTdz0trbESnstLq0EvTx9fg4V4ZSdVVUW1Pp/10TaPTw9OoxGluo7asXl8+uyuo2OSlLmLRgbhMGNCci75HNXEJFxMWimZcFH6jm8IhxO04QxZS/yPMNl26FL0PxnQNbgdAMbfIDomMZVK73YAAAAASUVORK5CYII=",
    "WBS": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVuaWFlZmWeIiCEc1eflpJra2lsZE6WmJxmUzGPXCGXjkPRpjF2MhJ9gYGEhHrCv6T1wS8AAAAFBAVFRkc4PEPXqin9/v5sAgswAgQ2ODdYWFPyuhg0NjBRU1OShFElJiclJidMSUZ3dm9ydnSijDz5xBoQERESEg8eJjNDRERXV1dlFg1zNCloZVZra2xzdWmJdjiXgSm7tpe7u7jMoBvcsiPRzM8aICwzNkJTAABZIiJZPzJDQj1TSSVKS0pUVD4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACMu7sPAAAAQHRSTlOpafzs/zXusv//+v3/q5Tc/wD9LjL+//z7Ev76/0/9B/v8Uf3/8wH++hwl/v6I/Nb8///6/P//CBT///83/1z/caMIqwAAAN1JREFUeNpl0ddywyAQQFHUXdKWBYFA1ZJsx72nx///V5HzoEjhPjGcGXaGJdD2fB9k0In8XiJjzNoUMcHP5sRw0dJryjmvUn8Wq+rM+bnCliAZ1zr9oE2Fw2u9/nsQpr4ez2ke31Dp0UuHgPFTebyErpIyTxPoEqxPZdhkC7naTvuUObkbhg4V9h6hT5C8S/fyRumQwH+KbHs5Wgm5WRgERIi7HY2L0jMIl2I4oD4hE5PcgX7azbeeOevgJbz+UsesRxF+WwcLwNkHQdT/+cfrTN0moGUsZfKAERj9AFhLJATTU0gYAAAAAElFTkSuQmCC",
}

TEAM_IDS = {
    "ABB": "440",
    "BAK": "402",
    "BEL": "413",
    "CGY": "444",
    "CHI": "330",
    "CLE": "373",
    "CLT": "384",
    "COL": "419",
    "CV": "445",
    "GR": "328",
    "HAM": "457",
    "HER": "319",
    "HFD": "307",
    "HSK": "437",
    "IA": "389",
    "LAV": "415",
    "LV": "313",
    "MB": "321",
    "MIL": "327",
    "ONT": "403",
    "PRO": "309",
    "RFD": "372",
    "ROC": "323",
    "SD": "404",
    "SJ": "405",
    "SPR": "411",
    "SYR": "324",
    "TEX": "380",
    "TOR": "335",
    "TUC": "412",
    "UTC": "390",
    "WBS": "316",
}

def current_season_id(today):
    resp = http.get(FEED + "&view=seasons", ttl_seconds = 86400)
    if resp.status_code != 200:
        return None
    best = None
    for s in resp.json()["SiteKit"]["Seasons"]:
        if s.get("playoff") == "1":
            continue

        # Skip short one-off events (the All-Star Challenge is listed
        # as its own "season"); a regular season spans months.
        span = time.parse_time(s["end_date"] + "T00:00:00Z").unix - time.parse_time(s["start_date"] + "T00:00:00Z").unix
        if span < 90 * 86400:
            continue
        if s["start_date"] <= today and today <= s["end_date"]:
            if best == None or s["start_date"] > best["start_date"]:
                best = s
    return best["season_id"] if best else None

def fetch_schedule(season_id, team):
    url = FEED + "&view=schedule&season_id=" + season_id + "&team_id=" + TEAM_IDS.get(team, "309") + "&lang=en&fmt=json"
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
# especially) mapped straight to their uppercase base letters: the
# marquee font is ASCII-only, and just dropping these letters left
# holes in the name.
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
    team = config.str("team", "PRO")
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
                default = "PRO",
                options = [
                    schema.Option(display = "Abbotsford Canucks", value = "ABB"),
                    schema.Option(display = "Bakersfield Condors", value = "BAK"),
                    schema.Option(display = "Belleville Senators", value = "BEL"),
                    schema.Option(display = "Calgary Wranglers", value = "CGY"),
                    schema.Option(display = "Charlotte Checkers", value = "CLT"),
                    schema.Option(display = "Chicago Wolves", value = "CHI"),
                    schema.Option(display = "Cleveland Monsters", value = "CLE"),
                    schema.Option(display = "Coachella Valley Firebirds", value = "CV"),
                    schema.Option(display = "Colorado Eagles", value = "COL"),
                    schema.Option(display = "Grand Rapids Griffins", value = "GR"),
                    schema.Option(display = "Hamilton Hammers", value = "HAM"),
                    schema.Option(display = "Hartford Wolf Pack", value = "HFD"),
                    schema.Option(display = "Henderson Silver Knights", value = "HSK"),
                    schema.Option(display = "Hershey Bears", value = "HER"),
                    schema.Option(display = "Iowa Wild", value = "IA"),
                    schema.Option(display = "Laval Rocket", value = "LAV"),
                    schema.Option(display = "Lehigh Valley Phantoms", value = "LV"),
                    schema.Option(display = "Manitoba Moose", value = "MB"),
                    schema.Option(display = "Milwaukee Admirals", value = "MIL"),
                    schema.Option(display = "Ontario Reign", value = "ONT"),
                    schema.Option(display = "Providence Bruins", value = "PRO"),
                    schema.Option(display = "Rochester Americans", value = "ROC"),
                    schema.Option(display = "Rockford IceHogs", value = "RFD"),
                    schema.Option(display = "San Diego Gulls", value = "SD"),
                    schema.Option(display = "San Jose Barracuda", value = "SJ"),
                    schema.Option(display = "Springfield Thunderbirds", value = "SPR"),
                    schema.Option(display = "Syracuse Crunch", value = "SYR"),
                    schema.Option(display = "Texas Stars", value = "TEX"),
                    schema.Option(display = "Toronto Marlies", value = "TOR"),
                    schema.Option(display = "Tucson Roadrunners", value = "TUC"),
                    schema.Option(display = "Utica Comets", value = "UTC"),
                    schema.Option(display = "Wilkes-Barre/Scranton Penguins", value = "WBS"),
                ],
            ),
        ],
    )
