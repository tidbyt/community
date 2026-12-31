"""
Applet: SHL Next Game
Summary: Your team's next SHL game
Description: Your SHL team's next game in the style of the NHL Live
    app: both crests, the matchup, and the date, start time (Swedish
    time) and venue scrolling across the bottom. During the game it
    shows the live score instead. Pick your team in the settings; it
    defaults to Bjorkloven. Data from shl.se's public API; crests are
    the league's own, embedded.
Author: gomipanda666
"""

load("encoding/base64.star", "base64")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

# 2026/27 SHL regular season (Grundserie) season-series-game-type id on
# shl.se; it changes each season, so it lives in this one constant.
SSGT = "qa98unlbd6"
API = "https://www.shl.se/api/sports-v2"
GOLD = "#FFC72C"
GREY = "#8A93A6"

TEAM_LOGOS = {
    "BIF": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAACAgD+/vQAAAAAAABWRwdtWADQqQCQdAIAAADaswH9+NOEawW5lQAjHAA0KQCrigM9MgBHOQF8ZQz1568AAAAZFADRtkxiTwDCnQDgtwHq3q327ciOeiW0mSq7p1fItmfbxWzhxFD/87xBLwBdUR52ZyeeggueiTSgijTCpz3Bp0DArmPcwFD81kDu3p//5Xv75o8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABIkxBzAAAAQHRSTlMA+v8uzP79/P+O+v/+/f/9/P39//+4///8//v//////////////////////////////wAAAAAAAAAAAAAAAAAApdVOHAAAANZJREFUeNptkclyg0AMRJEYzb7BYBaDdyd29uT/fy7JIVUMpK9d3aV+Koo/lYoBU2Wx1gbaUIUWNkujBKoqy3kIPSyCwLX0iaS3Ww6Zw2ot6YgXPNZSE5vXtc7tzw2+Y3PeR9fOKlUt4sk/mC9D/iR1rWZ9XNiOwjO+BOqS4LNGsIJ/oGmmxpiRCwlZKqK54Bt+GrxlKUVavqIZr2ODh58T1XxwHOyEd3jCKQ0uG81IDHbXHbpdcqJnOY1+66R9TNItafwyjFrUQkeCck2+8uCrNfn//vUNITkMYEAsirwAAAAASUVORK5CYII=",
    "DIF": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEXqGR7NWUercEuveVC6qD+uiVLPtHAAAAADZrH+9A396Q7dOTXaRzrmKSwqfLDcKS5NgpllVzXWdFHkFSLwNzDq1TIAXrFRRyt7eVmHdzy3pD7Th1nrSjUxKBo0gK1yaklne4l5gIGRgTuzoEjaVkTXakzRmWTnVTvmWEHntzfpzDjy4CwLEwoKeLonHyAtJSBcUTNMi6ZfkqJuZEJsbFd1eWBsfXFxhW90iX2AXDqMXkGMaz+SZUKVhT2Mgn+xZEQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABy7MK0AAAAQHRSTlP97LTDw7z/APz+/P/9/v/6/0j//P/+9S2Pbbf9/xD/bP/9eLf//f////7//wH/DxM8//9dhZi8r9pifHB8hv+8/j1asAAAAMhJREFUeNpt0NkSgjAMBVBwS0tbKpuKoAjivu+7/v9fWfRBot6XTOZMJmk1+KTl+/Ncq72LlfhJ06OG1z2frhaiLs1i0MlACLeAqGlkoV7ak9J5ICrRlzBWsXlYxFOK6Jg5Dre1+wHRTe0ZSzsV3I1nW3yhQUdSE30exsTEFy4mI73HGAs7hFRbiKAsgiDgAyVkj58MdVf2bbeqpL38oqnuiGEm5Pj1UWpsyDOpreo/BJd1TYkZwS/BziTEbMA/gkY7L4hgE+W7J0MYFoWH8ka7AAAAAElFTkSuQmCC",
    "FBK": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVlUR9Rqnmady+6kjiCt6DQ8OIAAAAPFQmuiDT0+/iXdy0ElFUtJA1IOBQTQy9xVyIAh0pYRBqFZycBJBQFVzQiGQk0oXFqu5g5lnAnmmmaeS6wijS05tDG5tg3a1ZOrIBjTR10WiN7waGNx64BSisCZzwAaz8CgEs9MRJDNRVUtYulfzCifjCshzSt2scAKBcGLyEHMyAAPSABTy4WYUEAcD8adE4SdEgDpF0Vo2Y+MRMlUDwjVkAljmVIe2dBnHQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACbzzOvAAAAQHRSTlNU/3m30/8ACbD8k/4SJzdW8jVuFmwK/frQ9anH//9m/Edm9+5UlKjVIxz9kLKS/yAgJERhha+apf//Gz1MynPTC05/ZAAAAPxJREFUeNpVkNeWwyAMRL1NIAwB9xJ3b3rZ3tv//9ViOy6ZB8E5lxkJGdCKeNCLrE8Xo6089sD5yn6z7wcCZTFBXizu65skSRBx++jNxYhKBjPEqKoQa/MWjJj0yNtbQFL08xS3ynSAd7YGWUy/ukYfUz8ylR4kLnokmS4ZVqkZ5Kar0V72yKbaRZI6yo+BztOB5eCiTfarCo6+uWwazAeXoLaujgoC1ZoY5cPw9lXD3A+lJ2+IHP/Fd4xZn/DyvgBLUsqmi9owRnWqCzuqTzJFQISkl8IqDge5gbP1dpRzsYZRHSLuWxhdhD+hH/4tns4C79TKnXV6Xi1P6B/gbhg7c3aTfQAAAABJRU5ErkJggg==",
    "FHC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAACSua79/PyoxLzI2NMRGRV0pJeCeHaJq6EFDgoDUjgPWEMXZlA6fGlPiHd0a2lpnI67trS1y8QBSjFSQj5bkYLArK0UGxVZVVJVUk+RiIaawbe30srh6ucYIBsjOSwxbFpWSUVcem52b2t9cW95sKGAqp66p6jS4t3a6ubhzs8APiJ/rKCuoJ/EzsoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABdZtXSAAAAQHRSTlMA/fz9/TP/4/8h///////N/////////0Cdo/v6/f05///////N/////fv//////wAAAAAAAAAAAAAAAAAAAAAA/tWt4wAAAN5JREFUeNplkdluwyAQRT0zGBNWA4kdb9n3Lv//eaWVquDkIp6OroY5FMV/ynXVV+tN8Zby5NkEIXi3eCHtlYBGABpY087I4sqA7MUKS7f7V5kjR8QvK0qHc5pO+SAPwUANq3RNAJ/VOjaCEHVq1UIAsO6JKmQ1nDlY4Geob1g9UY9sd9wvf7M/7hj2eeuutgehohKHrZryVodopB4/P/iopUHMZpUPDFFJbrlUMeAjX8whgoya6SgB0c1sNIhktNGWEJu5xbbBAQgGGPDFYeo5/82S4nfzKZu//8pe8AM0OQ1BKFTptQAAAABJRU5ErkJggg==",
    "HV71": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEViaGnt5GqooWyWoJv686kuMDIpUHonT4Rgd5J4j6a8wqP/+RlpeohygpOAfmmbn3WhpaKtu8MAAAL91wIKN3IBKFXp2W4BKGfs11fIulzJxYr75VAAHFMbQ2xbanpZboP+6S9ldYNziJLNxXIPEhqgp4bU067+5A4JOIJbdY2bpZKipZuvtpevt6Xcy1f5zgAZHSYFMF0wN0lCRk5FY3xRbZRoZlSFgmqQjmiCi5Oxqm+lqXvIu2vZxEvl3Y735G0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADSpF0vAAAAQHRSTlNj75rd/xb//+v///+gt233mv8A/f7+/v740P79/f+ax/+b/vcE//n+/v/9rP/96vkM/h0q//9GcoWMrvvJ3f3/Ne9cdgAAAQpJREFUeNp10NdygzAQBVAB7unaVbEAh2bABdztxPX//yor8hDnwTujGV0d7UizjD8sxkbPjMWj78ymdjyiit9jG1lvhdcK1eBo6aWLGIqkhXOX6FOglkqcnr6IZrK+JuhrfKNoaV5NelXqsIzFRko1LjSOIXolEhh2QqE8xwsFtrZdHyQRpLbL5Ls+WT4JgrlRBn5p2LyVBmGfmldi28IkAtB4akiVMlXBxyQQ1JiUNwC4lVNLXmq0NvQ8CpE4RpLAbCAttX0bYFFMg05zDnDm+2hBxDfWaEW7aUE/oP2a80Nkie+dSz0b1pfcp6vrsz7Yubj6yP7GmblFtLkf7/2sHZc/ouXyIf2vHw39KawL5fFkAAAAAElFTkSuQmCC",
    "IFB": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAABviSZOeC+vqBUrZjeQmRyDkyEWGwkASEYPVz4FU0KdoRosNA43TRtPWRRfgyxhbBZuchR6kSZaaRmLhxGCjR2SoiTDtREdKhAgIQchLhEsPBVESBBQVRFYYhZccB5gYxFgeiRjfyZ1gRuFiBbpxgUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKp1coAAAAQHRSTlMA/f38/fv+D/38/v4ub2//lZX+kbHt//8nEClCTFx+tHHc5MzI/QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAauvDmwAAAKNJREFUeNp10ccSwyAMBFCvChhwr+k9//+LIbfg2DryZnbQKst+p7fZxlzwKNbejzpS7sH/WIGIxAu6/UJ2gVkEEv2WyikIazAmBMY1pQGOoAwBwG1CLw9DkFy8c/RMqCEGQ5XNrNKkBDExijT+sysTOgPic5fHTDcvNgOrktTEY90u9ipA/NZv4vDXhu1R09ShWivR3k152Ci+nKqtm9g2OdcHIyYFqHqa+6gAAAAASUVORK5CYII=",
    "LHC": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAACHmbFJaY5UdJZvi6Y4V3qpt8j7+/uTRmWkSWXz6ew2WYKQprsaJC8mM0HwhpNPaIVmU3UDNWYhLj07UmtagaBifZx2la7CzNfqd4cAJVgZRXJ9objL2OL3l6P3prACLmAnNEM1S2giSHQ9U208WHhaSGyXtci9y9jlV2voZXf7usEVHysVHyseUnw/YIdRW35YcIpzYH+LNVadrsOnPVqlQV2irsLfUGX/tr3vydD019z13OEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACpD0/2AAAAQHRSTlMA/Pv+/Or+//////78ITv/0P/+OaL//fz9//38/f////xAnf+cx//9/////x8g////yP//////////////AAAASlj8hgAAAOlJREFUeNplkUWSw0AMRS213GxmSBzGYab7n2smi6m0k6/lq19SPXnef8KFT/4i864SrNEyIMvWwQWZ4wtsqeorYGw+IrdYAiVSyQ3j1ox6cceYjD6PUaSYpdghoSFSRzH5m6mqcBmeUT5rk4Pmtd5xMU1maX5GvrmTg655zSdfB9n5voPaVDU/HHZgRaTS1kWnIzQvoeS6kVtyUA52sxeaP3AhmsSCsytDKOT0W2ihG1WQcW3FAEx9DEO0f2UI8cggAhZP8u05IazwZmQqJFOzvug7Qgwvzcfl/fsSUvMYXL8lW6HxV07lF/8lEAAzh51gAAAAAElFTkSuQmCC",
    "LHF": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAAEAQCSBgtVAwdURgBuBQitBw4YEgAyBgOUeABHPQAAAAADAgA1KwB5ZQBpWQAEAgAnHgAmGACoiAAyJwA4MQCCaADnuwAZFAAuJAC2kgDNqQAAAAADAgAZFQAbFQAdGQAbFAAqIgBMLgJCNACdgADHCRDauAD/0QAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAALk5lDAAAAQHRSTlMB/f/+/P///P39/iOx///+c7H7/8b9//9yqv/9gtESgKLFnf/Z/////wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAkYGCIwAAAMxJREFUeNptkccSwyAMRC0k0WzAJbbTe/v/L4x8yAQn2QMz8GZXhaJ4q6yrXVUXv9pXMMmY4zcp02CI+rRx3pRzBEBuHLq4GcU6I1Paeu3Hjh4BoMrjhITe07MLbZjbtgBWnowUggsCZH0uPCIoVmA1K40+S7wSMmql5EBBdMpcyTKyQsUs2MbVBx2SFc8krfgOlNUqI+EErGQy9yGfqyFgQVJIo+lWs5nJGelDUrF19LVDcr61aFu60c/qm+hSjG44//mWYtksmmV2fwHWrwhyAvf6TQAAAABJRU5ErkJggg==",
    "MIF": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEVmXVpfKDExGx9gJTFWW1ve4N+jn50pHB5kOkNeO0KeNEijWmjCS2MtHSA7ExtmWjhDSUmQNUeDcDupfYeikWDAEzbTrDHf1roAAAD6+vozBAtRAw9saGkGAwRsBBduGierrKmxsa4SERIxJymJenaqQ1jQ2Njn6OgXFRVCEhxGGSJUSUuHiYaYnZWuFjTEpqk3Kw8vNDM3OjlUIyxNVlRaW1lbZWNaY2Fxc2mxOFC2qI/QOVfEqVPLy8cfIiI0DhcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAJ8syAAAAQHRSTlPq5lmcqP76/5b/5vz/N4P/bbL///////8A//z6/ir79/39FjT7+fr/KP///fz9/v//OEn/nP/O9ff5/////xxtr43xkwAAAOFJREFUeNpl0NdywjAQBVDJjWJSSLUKltzBuJDYphP+/6+QxzhhyY4etHNmpTuLnN+aqTP7ax3UX3ytpXnwn745Whu1sdmsA0hzhBaUplVKacUNSFvmMiFcVQxDcp5HLlvYapIx/gOpTumAe6ecD9jyC1KIGklUmfmSI0Dau22SpDXi7Qr/lnAhOyBJHBbaLemRbEzyeVRDWTZ6AA+O49WTd/zYy1Vm9Tmuf4oyDtHb6WWbx3wyBuTjcu/JxJLlaxQdArjeRyFCEwusH6LJFJJa+9A6q9z6Lhjek1p/F/faXQAZ3C2+q8tyGgAAAABJRU5ErkJggg==",
    "OHK": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAADZAiRpVln4IUbiBSy3Fys3NzcxNTWHcnWYlZaBbG4CAgJESEeYc3WLioqxBhvIARbaHTnbIz7kW24mJiZ/aGsAAAAsLCwiMjBJOz1GQ0RLR0dcWlpcWVlaWlpwXV9xXGBmZmaTAAyZb3O4DiK4KzepM0OgfX+mfYKurK3fJEDaMUbQQFDFbnzWd4XgIz/mfYw7Pz87QD9gYGB4eHiysrIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADjTO7yAAAAQHRSTlMA+on///7b+7T2pKr+2P/7+fz+/96ikeAtnlt1eo6vfIVu99X////c3P/////x////QUHt//8AAAAAAAAAAAAAMMsK8wAAALxJREFUeNqNzscSgjAUBdAkEiBIr1KUIh0FbP//a4KMg4+VdzJZvLO4F6FPjpWinOswrM+KUh3Rb6RCo3lHSJdTrZAAiRdKNZMQU6P0IgIKYjbqO0J2+sjiABA6XDGeCePrAcqtx1/C/R12GZhbiMMG7HLMlUwHjh9WGuB4p12plf7tiiz9u1C3Irg+tSZKkomsFG1yKjPq+zQrTxvYyw9BFqY3fcIekqqyhj1frFGZCsn1eJufY9u85y63NzdvDMrGrXOzAAAAAElFTkSuQmCC",
    "RBK": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEWhr6afxZ2yGiaQoRWNtp2hdGnLuDff8OYAAAB0to+SyKhWpXX2+vjI5NQzlFpInWms07lqdm9prIQXFxcXhUS32cUCdSwqKCo7mGJiq3zc7ONNVFBuhXcri05aamFynIN8q5B0wJKIJx6Xu22GupuT0avC3c3i7+c9Oj1LT01dYF5cr4BkamZwfTRgf2xogl90gXlkjnR+iopmkHacDRCdICyXMzCKWR6aa16AdFybe2yEhASGiiOBhmyIm5CCmoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAC2MQoNAAAAQHRSTlOg6v//3f/9/wD8/P38/v7+/lD1Av/+/gf9+/0qcf5Is9L///br//3/DyIw/zv/df9Yomej///9/////////4n/fWOiqgAAANxJREFUeNpl0dduwzAMBVA5SduQFLVsecVJmp3uvdf//1UFFKhl50Iv4gEFghLjNqm9T9P2KloQyWqViOKQzh0mH8MrANsnuyir45enZ6eg6dIZkDPDz8HSAC1mMaWnUIH8WQ4ev5BgXUQ0wRocvB29v95cAJtZRNdG7mrPMmRXS55HdMc1oaPQuWXtT1xEDywVAWgD7LVkiKjxkgKFwx66D05wq0iVuiRVTY2xneFR6SxTuc4pR4yHD21IgbJAsLG9RaGppoFKv/nur/dyjX+5PfyUwooRjpr9f+EXKGsYVZzfLMMAAAAASUVORK5CYII=",
    "SAIK": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAD4twb+wwZMOAJ2VwO0hQQZEgCLaQMDAgAzJgGkeQS1hgTqrQVFMwFQOwKOaQOcdAMnHAEzJgFYQQJ6WgOmewPNlwThqgUkGwFaQgKbcwSofQTWoATcogX/0gZmTAJqTwJqUAJ6YAOAXwPCjwXKlQUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAX85wkAAAAQHRSTlMA+v7///4FV/0Q/Y/6GiT/cP//KUl8t9MI//+ExfL/Nf86SkH//wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAyQDGYQAAALpJREFUeNp1kNkWgyAMREkAQVDBfana/f9/sWAfBFt5gHAuZDJDSLCShJytS3sGAKC3f0DaOgIIIj2SO8kQN0bqCBQamwZUVXJormjzAInVPWdMloovCKvYyTB7nZFTxlTmqi4w0XkZKg031CHsAqltOMq4oqUvYRcbhL8bNjFZ+YY2NGARspe50bFaAONMtBN7cympcp115KvfJPi0HRCZTpwvwKfwOxzyzzXObq66R138xPv4ft/j/QC9OAb/xaTi3wAAAABJRU5ErkJggg==",
    "TIK": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAD8/Pw0Zan2ysf06enqVkvGyMnT1dblRjvzlo/zqqX6t7BkibnmTEHyoZwPEBBHc7CEosqyw9rsY1nsdWz419QGQ5qnqKkZJzYePGQnJiQmR3Q2VHorVYsjUpEpWp1maGiVl5iVtNW6vL3gHA/kPDHrbmbug3z2wb4GPo4cU5wYVKZZgbdylL+vsLCiuNa6zuTT2+jiLiL74N8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABPjdu4AAAAQHRSTlMA/f7+9/+wzf3//v77//4C//38///9/4UcaQeCf7vZ+Ddr/qL///////P////7kv//////AAAAAAAAAAAAAAAAVnmaFgAAAMtJREFUeNptz8dyAyEQBFCaoGWBRZuVc7IVben//02DLma33AcO82qKacZCEsRJWBQJeGVo+lWlgIyJtlJ1IvKV720lEEd9bPCq1anp0gA+yw4WQillMegSRC3oF58J2Se910+NbK8Puks7GFMbAyvqpsEupjsdl346hXcU04gG5n/ahLLUGyKcsYlpDdjK4ldalUqsY5o6vv0pzi0vyi1305jYpF253LmcX7/bSUfYcEEL5aO4lZfFkPVsnvOQfN4Xyni2XC1n47/BG9RSC2qKqs26AAAAAElFTkSuQmCC",
    "VLH": "iVBORw0KGgoAAAANSUhEUgAAABoAAAARCAMAAAD0U0w/AAAA/1BMVEUAAAAtSFtHW2cAJmBraFeRi3UROmITEQotS2ZPW1lndHgCKV0TOF1bYlePjXn1gzk5VGhNQi1nWj1nWkDxyqxYYWKSlIbvl1nvuZA8UV2LgmiLgWaJjoXyqHT5+fV0cFTsdy/sikbuwJgeQGZQRC1va2LOh0775tgfQV5ccHuJbFOZfmPfk1XqnWrxr4f7tX3r17/038sAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAyyC+9AAAAQHRSTlMA/f7//M//Af79//37++v//h44OP///////5ei/v//+/////8g////9////////////wAAAAAAAAAAAAAAAAAAH00/iQAAAORJREFUeNptkdduwzAMAE1RkjUtD3kl3mmS7vH/P1ejLWDZKF8P0oHHKPqbOD+xhJ3yODpOxhQhkhDFHg6kqC4wWmmpEV2+f1MZaDUiahihywISM0ENJ+qZlhyoYIGvUNCK19r1jasFSBV8eU6tKWs/fw61KzUl5w0lxOJ1br4G3/QUZZpsqGslXt3i776vKQIEKOFGk3nq/dA4og1PQpdEfmsGv9xvHGXoKpTmWC7v09tHiVw/5fu9AKmb3Goad3utNR5ty8lLyiU1VXZomFoKAJamh4a/5S/iv/Krr/i5V7F5vgFM9A78udb8YQAAAABJRU5ErkJggg==",
}

# Feed codes vs. what fits the bitmap fonts.
DISPLAY_CODE = {
    "SAIK": "SKE",
    "OHK": "ORE",
}

# Team uuids on shl.se, keyed by feed code. Needed for the per-team
# upcoming-games endpoint, which (unlike next-game-day) includes
# today's game on a game day.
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

def fetch_day(which):
    resp = http.get("%s/%s?seasonSeriesGameType=%s" % (API, which, SSGT), ttl_seconds = 600)
    if resp.status_code != 200:
        return []
    return resp.json().get("games", [])

def fetch_upcoming(team):
    uuid = TEAM_UUID.get(team)
    if uuid == None:
        return []
    resp = http.get("%s/upcoming-games/%s" % (API, uuid), ttl_seconds = 600)
    if resp.status_code != 200:
        return []
    return resp.json().get("upcomingGames", [])

def team_game(games, team):
    for g in games:
        if g["homeTeamInfo"]["code"] == team or g["awayTeamInfo"]["code"] == team:
            return g
    return None

def ascii_upper(text):
    # Tidbyt fonts are ASCII-only, so transliterate Swedish/French
    # diacritics to their base letters instead of dropping them
    # (e.g. "Löfbergs Arena" -> "LOFBERGS ARENA", not "LFBERGS ARENA").
    # Note: text.elems() yields UTF-8 bytes here (verified on device
    # renders), so a diacritic arrives as two elems: a shared lead byte
    # plus a second byte that names the letter. ord() is no use on
    # those byte elems (it reports the replacement char), so compare
    # the elems themselves against elems taken from known literals.
    out = ""
    elems = text.elems()
    byte_mode = len("ö".elems()) == 2
    lead = "ö".elems()[0] if byte_mode else ""
    a_secs = ["å".elems()[-1], "ä".elems()[-1], "Å".elems()[-1], "Ä".elems()[-1]]
    o_secs = ["ö".elems()[-1], "Ö".elems()[-1]]
    e_secs = ["é".elems()[-1], "è".elems()[-1], "É".elems()[-1], "È".elems()[-1]]
    skip_next = False
    for i in range(len(elems)):
        if skip_next:
            skip_next = False
            continue
        ch = elems[i]
        if byte_mode and ch == lead and i + 1 < len(elems):
            second = elems[i + 1]
            if second in a_secs:
                out += "A"
                skip_next = True
            elif second in o_secs:
                out += "O"
                skip_next = True
            elif second in e_secs:
                out += "E"
                skip_next = True
            continue
        if not byte_mode and ch in "åäÅÄ":
            out += "A"
            continue
        if not byte_mode and ch in "öÖ":
            out += "O"
            continue
        if not byte_mode and ch in "éèÉÈ":
            out += "E"
            continue
        o = ord(ch)
        if o >= 97 and o <= 122:
            out += chr(o - 32)
        elif o >= 32 and o <= 126:
            out += ch
    return out

def marquee_text(g):
    # Dates and start times are shown in US Eastern time (converted from
    # the feed's Stockholm-local timestamp).
    start = time.parse_time(g["startDateTime"]).in_location("America/New_York")
    venue = ascii_upper((g.get("venueInfo") or {}).get("name") or "")
    if g["state"] == "pre-game":
        text = start.format("Mon Jan 2").upper() + " @ " + start.format("3:04 PM")
    elif g["state"] == "post-game":
        label = "FINAL"
        if g["shootout"]:
            label = "F/SO"
        elif g["overtime"]:
            label = "F/OT"
        text = label + " - " + start.format("Mon Jan 2").upper()
    else:
        text = "LIVE - " + start.format("Mon Jan 2").upper()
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
    label = DISPLAY_CODE.get(code, code)
    return render.Padding(
        pad = (center - len(label) * 2, 17, 0, 0),
        child = render.Text(content = label, font = "CG-pixel-3x5-mono", color = "#FFFFFF"),
    )

def main(config):
    team = config.str("team", "IFB")
    next_game = team_game(fetch_day("next-game-day"), team)
    last_game = team_game(fetch_day("last-game-day"), team)
    upcoming = fetch_upcoming(team)
    upcoming_game = upcoming[0] if upcoming else None

    # next-game-day skips today's slate on a game day, so the per-team
    # upcoming list (which starts with today's game) wins whenever it
    # starts earlier. A live game anywhere wins over both.
    game = None
    for candidate in [upcoming_game, next_game, last_game]:
        if candidate and candidate["state"] != "pre-game" and candidate["state"] != "post-game":
            game = candidate
            break
    if game == None:
        pre = [g for g in [upcoming_game, next_game] if g and g["state"] == "pre-game"]
        if pre:
            game = pre[0]
            for g in pre:
                if g["startDateTime"] < game["startDateTime"]:
                    game = g
        else:
            game = next_game if next_game else last_game

    children = [render.Box(width = 64, height = 32, color = "#000000")]
    if game == None:
        children.append(crest(team, 19))
        children.append(abbrev(team, 32))
        scroll = "NO UPCOMING GAME FOUND  -  "
    else:
        away = game["awayTeamInfo"]["code"]
        home = game["homeTeamInfo"]["code"]
        children.append(crest(away, 0))
        children.append(crest(home, 38))
        children.append(abbrev(away, 13))
        children.append(abbrev(home, 51))
        if game["state"] == "pre-game":
            center = "VS"
            center_font = "5x8"
            center_x = 27
        else:
            center = str(int(game["awayTeamInfo"]["score"])) + "-" + str(int(game["homeTeamInfo"]["score"]))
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
                default = "IFB",
                options = [
                    schema.Option(display = "Björklöven", value = "IFB"),
                    schema.Option(display = "Brynäs", value = "BIF"),
                    schema.Option(display = "Djurgården", value = "DIF"),
                    schema.Option(display = "Färjestad", value = "FBK"),
                    schema.Option(display = "Frölunda", value = "FHC"),
                    schema.Option(display = "HV71", value = "HV71"),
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
        ],
    )
