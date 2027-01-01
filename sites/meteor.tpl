@@ words
title: The barn roof network | Falling overnight | Every clear night | Two cameras, one streak | Sky over the sheds | Nightly fall | Streaks | Lids open at dusk | Cameras that look up | Shooting stars, counted
ttl: {{title}} | {{title}}: meteor cameras on ordinary roofs | {{title}}. What fell last night | {{title}} — a small meteor camera network | Meteor cameras: {{title}}
touched: 5..30
dateform: %-d %B %Y | %B %-d, %Y | %-d %b %Y
point: .

css: dusk | roof | dome
js: stars | dome-view | tonight
ico: streak | spark | lens
mk: build-a-camera | your-own-camera | on-your-roof

m.hero: hero | front | opening
m.disc: disc | allsky | bowl
m.side: side | beside | notes
m.pick: stations | sites | cams
m.said: said | under | reading
m.time: turn | hours | clock
m.tab: showers | streams | calendar
m.soon: next | soon | coming
m.cols: cols | spread | pages
m.end: end | base | colophon

bg, bg2, ink, dim, acc, rule, sky: #1b2750 ~ #24336a ~ #e8ecf8 ~ #aab6d8 ~ #ffb37c ~ #3a4a82 ~ #070c1e | #26213f ~ #322b54 ~ #efeaf7 ~ #b9b0d2 ~ #f6c65b ~ #4a4270 ~ #0a0817 | #17343a ~ #1f444c ~ #e6f2f1 ~ #a3c2c3 ~ #ffc46b ~ #34606a ~ #04110f
ser: Palatino, "Palatino Linotype", "Book Antiqua", "URW Palladio L", serif | "Book Antiqua", Palatino, "Palatino Linotype", "TeX Gyre Pagella", serif | Cambria, Palatino, "Palatino Linotype", serif
fs: 17 | 18
hs: 42..52
wide: 1020..1100
ds: 500..540

cam: 62..138
gbn: 11..15
st: 21..38
yrs: 4..9
n1, la1, lo1: The barn ~ 52 ~ 9 | The sheepfold ~ 54 ~ 357 | The old dairy ~ 51 ~ 4
n2, la2, lo2: School roof ~ 47 ~ 11 | Town library ~ 46 ~ 7 | Fire station ~ 48 ~ 16
n3, la3, lo3: The orchard ~ 44 ~ 1 | The mill ~ 43 ~ 13 | The vineyard ~ 45 ~ 19
n4, la4, lo4: The lighthouse ~ 58 ~ 11 | The pilot house ~ 57 ~ 8 | The boathouse ~ 60 ~ 18

sub: Small cameras on ordinary roofs film the sky from dusk to dawn. When two of them catch the same streak, we know where it came from. | Every clear night about a hundred lids open and the cameras look up until morning. | We film the whole sky, every night, from barns, schools and one lighthouse.
cap: Drawn from star positions, not a photograph: this is where the stars stand over that roof. Tap one for its name. | A computed view, with north at the top and east on the left, as if you lay on your back. Tap a star. | The sky as that camera has it, calculated here. Tap a star to see which one it is.
nojs: The view of tonight needs JavaScript. The calendar below does not. | Without JavaScript the dome stays closed; the calendar works anyway.
slid: Turn the sky, hours from now | Hours from now | Earlier, later

t.cal: Streams through the year | When to look up | The year in meteors
t1: Stream | Shower
t2: Peak | Strongest night
t3: An hour, at best | Per hour under a perfect sky
t4: We measured | Orbits from two cameras
t.how: What happens to a night | From lid to orbit | The way of one night
how1: Each camera writes {{gbn}} GB between dusk and dawn. It sends the film here as it records, because the cards in them are small and roofs are wet. | A camera films without a break and sends everything straight here, {{gbn}} GB in an average night. Nothing stays on the roof. | From dusk on every camera keeps one connection open and pours its film into this machine: {{gbn}} GB by morning.
how2: With {{cam}} cameras that is {{calc.1 ( cam * gbn + 50 ) / 100}} TB a night. Each film then goes out to two home computers that search it separately, so {{calc.1 ( cam * gbn * 2 + 50 ) / 100}} TB leaves again before noon. | {{cam}} cameras make {{calc.1 ( cam * gbn + 50 ) / 100}} TB. Searching is done by members at home, always by two of them, which sends {{calc.1 ( cam * gbn * 2 + 50 ) / 100}} TB back out. | In comes {{calc.1 ( cam * gbn + 50 ) / 100}} TB from {{cam}} roofs. Out goes twice as much, {{calc.1 ( cam * gbn * 2 + 50 ) / 100}} TB, because every film is searched on two machines that do not know of each other.
how3: Most of what they find is aircraft. Then satellites, moths and, once, a lantern festival. About {{st}} streaks a night survive. | Nine hits out of ten are aircraft or beetles. What is left, some {{st}} a night, gets an orbit. | On a good night {{st}} streaks are seen twice and get an orbit. The rest is aircraft, and owls.
t.film: Where the film is | Why there is no live picture | Can I watch
f1: The films are open to the people who host a camera or search films. A fisheye on a roof also sees the neighbour's garden, and the neighbour did not sign up for the internet. | Hosts and searchers see everything. We do not show it to the public, since most of these roofs look into somebody's yard. | Not in public. A lens that sees the whole sky sees the street as well, and we promised the streets not to.
f2: After a bright one we cut out the sky part and send it to whoever asks. | Bright ones are cut out and passed round, with the houses masked. | If you saw something bright yourself, write down the time to the minute and where it ended. That is worth more than a video.
mkl: Putting a camera on your own roof | How to build one | Building a camera
back: Back to the sky | To tonight | Front page
foot: Calendar checked {{date touched}}. | Numbers as of {{date touched}}. | Updated {{date touched}}.

k.h: A camera for your roof | Build one | One more roof
k0: The parts cost about as much as a pair of good boots. The difficult bit is the roof. | It is a weekend of work and then years of wiping a dome. | Nothing in it is special. What makes it useful is that it never skips a night.
ks1: A board camera with a sensitive sensor and a lens that sees at least 90 degrees. Wider is not better: a fisheye loses the faint ones. | Take a sensor made for low light and a lens around 4 mm. Full fisheyes look good and miss half the meteors.
ks2: A weatherproof housing with a flat window. Domes scatter moonlight. | A housing for a security camera. Choose a flat window, since domes smear the Moon.
ks3: A small computer with a wired connection. {{gbn}} GB a night over Wi-Fi works until it rains. | A cable to the house. The upload runs all night, about 3 Mbit/s, and radio links do not like that.
ks4: Exact time. Two cameras only match if their clocks agree to a few hundredths of a second. | A clock kept by the network. If it is off by half a second, the orbit is off by a planet.
ks5: A view with the horizon free on one side. Point it at a neighbour about 100 km away, so that both look at the same piece of air. | Somebody about 100 km away with the same plan. One camera counts meteors; only two can tell where they came from.
ks6: Turn off the porch light. Ask the neighbours about theirs, kindly, and bring cake. | Darkness. Street lamps are acceptable, motion-sensor floodlights are not.
e.h: Cloudy here | Nothing in this part of the sky | Lid closed
e1: No page under this address. | We looked at this spot for a whole night. There is no page. | This one burned up before it reached the ground.
j.day: The Sun is up. This lid opens at | Daylight. Recording starts at | Too bright now; the camera wakes at
j.on: Recording since | Filming since | Lid open since
j.vi: The dome shows | Drawn for | The picture is for
j.no: The nights are too bright here at the moment; the camera only takes stills. | It does not get dark at this latitude tonight.

@@ part up
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="icon" href="/{{ico}}.svg" type="image/svg+xml">
<link rel="stylesheet" href="/{{css}}.css">
@@ part rows
<tr data-d="0104"><th>Quadrantids</th><td>{{date.dm k1}}</td><td>110</td><td>{{o1}}</td></tr>
<tr data-d="0422"><th>Lyrids</th><td>{{date.dm k2}}</td><td>18</td><td>{{o2}}</td></tr>
<tr data-d="0506"><th>Eta Aquariids</th><td>{{date.dm k3}}</td><td>50</td><td>{{o3}}</td></tr>
<tr data-d="0730"><th>Southern Delta Aquariids</th><td>{{date.dm k4}}</td><td>25</td><td>{{o4}}</td></tr>
<tr data-d="0813"><th>Perseids</th><td>{{date.dm k5}}</td><td>100</td><td>{{calc o5}}</td></tr>
<tr data-d="1021"><th>Orionids</th><td>{{date.dm k6}}</td><td>20</td><td>{{o6}}</td></tr>
<tr data-d="1117"><th>Leonids</th><td>{{date.dm k7}}</td><td>10</td><td>{{o7}}</td></tr>
<tr data-d="1214"><th>Geminids</th><td>{{date.dm k8}}</td><td>150</td><td>{{calc o8}}</td></tr>
<tr data-d="1222"><th>Ursids</th><td>{{date.dm k9}}</td><td>10</td><td>{{o9}}</td></tr>
@@ words
dm: %-d %B
k1: last 01-04
k2: last 04-22
k3: last 05-06
k4: last 07-30
k5: last 08-13
k6: last 10-21
k7: last 11-17
k8: last 12-14
k9: last 12-22
o1: 40..310
o2: 60..190
o3: 20..90
o4: 50..160
o5: 1100..2900
o6: 110..420
o7: 50..170
o8: 900..3400
o9: 12..70
@@ file index.html
{{up}}
<title>{{ttl}}</title>
<meta name="description" content="{{sub}}">
<script src="/{{js}}.js" defer></script>
</head>
<body>
<header class="{{m.hero}}">
<div class="{{m.side}}"><h1>{{title}}</h1>
<p>{{sub}}</p>
<div id="{{m.pick}}" class="{{m.pick}}" hidden>{{for i 4}}<button type="button" data-a="{{la[i]}}" data-o="{{lo[i]}}">{{n[i]}}</button>{{end i}}</div>
<p id="{{m.said}}" aria-live="polite">{{nojs}}</p>
<p class="{{m.time}}" hidden><label>{{slid}} <input type="range" min="-12" max="12" step="0.25" value="0"></label></p>
<p class="{{m.said}}" hidden>{{cap}}</p></div>
<canvas id="{{m.disc}}" class="{{m.disc}}" hidden></canvas>
</header>
<main>
<h2>{{t.cal}}</h2>
<table class="{{m.tab}}"><thead><tr><th>{{t1}}</th><th>{{t2}}</th><th>{{t3}}</th><th>{{t4}}</th></tr></thead><tbody>
{{rows}}
</tbody></table>
<div class="{{m.cols}}">
<section><h2>{{t.how}}</h2>
<p>{{how1}}</p>
<p>{{how2}}</p>
<p>{{how3}}</p></section>
<section><h2>{{t.film}}</h2>
<p>{{f1}}</p>
<p>{{f2}}</p>
<p><a href="/{{mk}}.html">{{mkl}}</a></p></section>
</div>
</main>
<footer class="{{m.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ file {{mk}}.html
{{up}}
<title>{{k.h}} - {{title}}</title>
</head>
<body>
<main class="{{m.said}}">
<h1>{{k.h}}</h1>
<p>{{k0}}</p>
<ul>
{{for i 6}}<li>{{ks[i]}}</li>
{{end i}}</ul>
<p><a href="/">{{back}}</a></p>
</main>
<footer class="{{m.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ file 404.html
{{up}}
<title>{{e.h}}</title>
</head>
<body>
<header class="{{m.hero}}"><div class="{{m.side}}"><h1>{{e.h}}</h1>
<p>{{e1}}</p>
<p><a href="/">{{back}}</a></p></div>
<svg class="{{m.disc}}" viewBox="0 0 400 400" aria-hidden="true"><circle cx="200" cy="200" r="198" fill="{{sky}}"/><g fill="{{dim}}">{{for i 40}}<circle cx="{{sx#i}}" cy="{{sy#i}}" r="{{sr#i}}"/>{{end i}}</g><path stroke="{{acc}}" stroke-width="2" d="M{{sx#1}} {{sy#1}}l{{sx#2}} {{xy sy#2 / 3}}"/></svg></header>
</body>
</html>
@@ words
sx: 70..210
sy: 70..320
sr: 1..2
@@ file {{ico}}.svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><circle cx="16" cy="16" r="15" fill="{{sky}}"/><path stroke="{{acc}}" stroke-width="3" stroke-linecap="round" d="M{{ix}} 7L21 22"/><circle cx="21.500" cy="22.500" r="3" fill="#fff"/></svg>
@@ words
ix: 7..13
@@ file robots.txt
User-agent: *
Allow: /
@@ part cm
*{box-sizing:border-box}
body{margin:0;background:{{bg}};color:{{ink}};font:{{fs}}px/1.6 {{ser}}}
@@ part cm
.{{m.hero}}{background:{{bg2}};display:grid;grid-template-columns:minmax(0,1fr) {{ds}}px;gap:20px 50px;align-items:center;padding:30px max(24px,calc(50% - {{xy wide / 2}}px))}
.{{m.disc}}{display:block;width:100%;aspect-ratio:1;cursor:crosshair}
.{{m.disc}}[hidden]{display:none}
@@ part cm
h1{font-size:{{hs}}px;line-height:1.08;font-weight:400;margin:0 0 14px}
h2{font-size:{{h2}}px;line-height:1.2;font-weight:400;margin:0 0 10px;color:{{acc}}}
p{margin:0 0 12px;max-width:38em}
a{color:{{acc}}}
@@ part cm
.{{m.pick}}{display:flex;flex-wrap:wrap;gap:8px;margin:20px 0 16px}
.{{m.pick}}[hidden]{display:none}
.{{m.pick}} button{font:inherit;color:{{ink}};background:none;border:1px solid {{dim}};border-radius:99px;padding:4px 16px;cursor:pointer}
.{{m.pick}} button[aria-pressed=true]{background:{{acc}};border-color:{{acc}};color:{{bg}}}
button:focus-visible,a:focus-visible,input:focus-visible{outline:3px solid {{acc}};outline-offset:3px}
@@ part cm
#{{m.said}}{min-height:3.200em}
p.{{m.said}}{color:{{dim}};font-size:.94em}
.{{m.time}} input{display:block;width:100%;margin-top:6px;accent-color:{{acc}}}
@@ part cm
main{max-width:{{xy wide + 48}}px;margin:0 auto;padding:34px 24px 0}
main.{{m.said}}{max-width:760px}
main.{{m.said}} li{margin-bottom:12px}
.{{m.cols}}{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:20px 56px;margin-top:34px}
.{{m.end}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:10px 24px 28px;color:{{dim}};font-size:.92em}
main.{{m.said}}+.{{m.end}}{max-width:760px}
@@ part cm
.{{m.tab}}{border-collapse:collapse;width:100%}
.{{m.tab}} th,.{{m.tab}} td{font-weight:400;text-align:left;padding:7px 14px 7px 0;border-bottom:1px solid {{rule}}}
.{{m.tab}} thead th{color:{{dim}};font-size:.9em;vertical-align:bottom}
.{{m.tab}} .{{m.soon}} th::after{content:attr(data-in);color:{{acc}};margin-left:.6em;font-size:.92em}
@@ words
h2: 25..29
@@ file {{css}}.css
{{for i 7}}{{cm#i}}
{{end i}}@media (max-width:860px){
.{{m.hero}}{display:block;padding:22px 16px}
h1{font-size:{{hm}}px}
.{{m.disc}}{margin:16px auto 0;max-width:480px}
main{padding:24px 16px 0}
.{{m.cols}}{grid-template-columns:minmax(0,1fr);margin-top:26px}
.{{m.tab}} th,.{{m.tab}} td{padding-right:8px;font-size:.94em}
.{{m.end}}{padding:10px 16px 22px}
}
@media (max-width:360px){
.{{m.tab}} th,.{{m.tab}} td{padding-right:6px;font-size:.84em}
}
@@ words
hm: 34..40
@@ file {{js}}.js
(function () {
  // right ascension in hours, declination in degrees, magnitude
  var STARS = ('Sirius 6.752 -16.72 -1.5|Arcturus 14.261 19.18 0|Vega 18.616 38.78 0|Capella 5.278 46 .1|Rigel 5.242 -8.2 .1|Procyon 7.655 5.22 .4|Betelgeuse 5.919 7.41 .5|Altair 19.846 8.87 .8|Aldebaran 4.599 16.51 .9|Antares 16.49 -26.43 1|Spica 13.42 -11.16 1|Pollux 7.755 28.03 1.1|Fomalhaut 22.961 -29.62 1.2|Deneb 20.69 45.28 1.3|Regulus 10.139 11.97 1.4|Castor 7.577 31.89 1.6|Bellatrix 5.419 6.35 1.6|Elnath 5.438 28.61 1.7|Alnilam 5.604 -1.2 1.7|Alnitak 5.679 -1.94 1.8|Mintaka 5.533 -.3 2.2|Saiph 5.796 -9.67 2.1|Alioth 12.9 55.96 1.8|Dubhe 11.062 61.75 1.8|Merak 11.031 56.38 2.4|Phecda 11.897 53.69 2.4|Megrez 12.257 57.03 3.3|Mizar 13.399 54.93 2.3|Alkaid 13.792 49.31 1.9|Mirfak 3.405 49.86 1.8|Algol 3.136 40.96 2.1|Polaris 2.53 89.26 2|Hamal 2.12 23.46 2|Mirach 1.162 35.62 2.1|Alpheratz .14 29.09 2.1|Almach 2.065 42.33 2.3|Scheat 23.063 28.08 2.4|Markab 23.079 15.21 2.5|Algenib .22 15.18 2.8|Enif 21.736 9.88 2.4|Caph .153 59.15 2.3|Schedar .675 56.54 2.2|Navi .945 60.72 2.5|Ruchbah 1.43 60.24 2.7|Segin 1.907 63.67 3.4|Kochab 14.845 74.16 2.1|Pherkad 15.345 71.83 3|Alphecca 15.578 26.71 2.2|Denebola 11.818 14.57 2.1|Algieba 10.333 19.84 2.3|Zosma 11.235 20.52 2.6|Sadr 20.371 40.26 2.2|Albireo 19.512 27.96 3.1|Aljanah 20.77 33.97 2.5|Fawaris 19.749 45.13 2.9|Rasalhague 17.582 12.56 2.1|Eltanin 17.943 51.49 2.2|Rastaban 17.507 52.3 2.8|Alhena 6.629 16.4 1.9|Menkalinan 5.992 44.95 1.9|Mahasim 5.995 37.21 2.6|Hassaleh 4.95 33.17 2.7|Diphda .727 -17.99 2|Menkar 3.038 4.09 2.5|Alcyone 3.791 24.11 2.9|Tarazed 19.771 10.61 2.7|Sheliak 18.835 33.36 3.5|Sulafat 18.982 32.69 3.2|Izar 14.75 27.07 2.4|Alphard 9.46 -8.66 2|Mirzam 6.378 -17.96 2|Adhara 6.977 -28.97 1.5|Wezen 7.14 -26.39 1.8|Arneb 5.545 -17.82 2.6|Alderamin 21.31 62.59 2.5|Errai 23.656 77.63 3.2|Cor Caroli 12.934 38.32 2.9|Nunki 18.921 -26.3 2.1').split('|').map(function (s) { var p = s.split(' '), n = p.length; return {name: p.slice(0, n - 3).join(' '), ra: +p[n - 3] * 15, de: +p[n - 2], mag: +p[n - 1]}; });
  var LINES = 'Betelgeuse-Bellatrix-Mintaka-Alnilam-Alnitak-Betelgeuse Alnitak-Saiph-Rigel-Mintaka Dubhe-Merak-Phecda-Megrez-Dubhe Megrez-Alioth-Mizar-Alkaid Caph-Schedar-Navi-Ruchbah-Segin Deneb-Sadr-Albireo Aljanah-Sadr-Fawaris Alpheratz-Scheat-Markab-Algenib-Alpheratz-Mirach-Almach Markab-Enif Castor-Pollux-Alhena Capella-Menkalinan-Mahasim-Elnath-Hassaleh-Capella Regulus-Algieba-Zosma-Denebola-Regulus Vega-Sheliak-Sulafat-Vega Arcturus-Izar Kochab-Pherkad Mirfak-Algol Aldebaran-Elnath Altair-Tarazed Eltanin-Rastaban Sirius-Mirzam Sirius-Wezen-Adhara'.split(' ').map(function (l) { return l.split('-').map(function (n) { return STARS.find(function (s) { return s.name === n; }); }); });
  var disc = document.getElementById('{{m.disc}}'), pen = disc.getContext('2d'), said = document.getElementById('{{m.said}}'), picks = document.getElementById('{{m.pick}}'), turn = document.querySelector('.{{m.time}} input');
  var RAD = Math.PI / 180, lat = 0, lon = 0, size, chosen = null, where = '';
  function sin(x) { return Math.sin(x * RAD); } function cos(x) { return Math.cos(x * RAD); }
  function days(t) { return t / 864e5 - 10957.5; } // since noon on 1 January 2000
  function sidereal(d) { return (280.46061837 + 360.98564736629 * d + lon) % 360; }
  function place(ra, de, st) { // altitude and azimuth from north through east
    var h = st - ra, a = Math.asin(sin(lat) * sin(de) + cos(lat) * cos(de) * cos(h)) / RAD;
    return [a, (Math.atan2(-cos(de) * sin(h), sin(de) * cos(lat) - cos(de) * cos(h) * sin(lat)) / RAD + 360) % 360];
  }
  function sun(t) {
    var d = days(t), g = 357.529 + .98560028 * d, l = 280.459 + .98564736 * d + 1.915 * sin(g) + .02 * sin(2 * g), e = 23.439 - 4e-7 * d;
    return place(Math.atan2(cos(e) * sin(l), cos(l)) / RAD, Math.asin(sin(e) * sin(l)) / RAD, sidereal(d));
  }
  function moon(t) { return (1 - Math.cos(2 * Math.PI * (((t - 947182440000) / 864e5) % 29.530588) / 29.530588)) / 2; }
  function crossing(t, step) { var dark = sun(t)[0] < -8; for (var i = 0; i < 480; i++) { t += step; if (sun(t)[0] < -8 !== dark) return t; } return 0; }
  function clock(t) { return new Date(t).toTimeString().slice(0, 5); }
  function spot(p) { var r = (90 - p[0]) / 90 * size * .46; return [size / 2 - r * sin(p[1]), size / 2 - r * cos(p[1])]; }
  function now() { return Date.now() + turn.value * 36e5; }
  function draw() {
    var k = window.devicePixelRatio || 1, t = now(), st = sidereal(days(t)), s = sun(t), day = Math.max(0, Math.min(1, (s[0] + 12) / 14)), base = [{{skr}}], up = [112, 152, 200], R;
    size = disc.clientWidth; disc.width = disc.height = size * k; pen.setTransform(k, 0, 0, k, 0, 0); R = size * .46;
    pen.fillStyle = 'rgb(' + base.map(function (v, i) { return Math.round(v + (up[i] - v) * day); }) + ')'; pen.beginPath(); pen.arc(size / 2, size / 2, R, 0, 7); pen.fill();
    pen.strokeStyle = '{{rule}}'; pen.lineWidth = 1; [30, 60].forEach(function (a) { pen.beginPath(); pen.arc(size / 2, size / 2, R * (90 - a) / 90, 0, 7); pen.stroke(); });
    pen.font = '15px {{fo}}'; pen.fillStyle = '{{dim}}'; pen.textAlign = 'center'; pen.textBaseline = 'middle';
    [['N', 0], ['E', 90], ['S', 180], ['W', 270]].forEach(function (c) { pen.fillText(c[0], size / 2 - size * .482 * sin(c[1]), size / 2 - size * .482 * cos(c[1])); });
    if (s[0] > 0) { var q = spot(s); pen.fillStyle = '#fff3c4'; pen.beginPath(); pen.arc(q[0], q[1], 11, 0, 7); pen.fill(); }
    pen.globalAlpha = 1 - day;
    STARS.forEach(function (x) { x.at = place(x.ra, x.de, st); x.xy = spot(x.at); });
    pen.strokeStyle = '{{dim}}'; pen.globalAlpha = (1 - day) * .35;
    LINES.forEach(function (l) { for (var i = 1; i < l.length; i++) if (l[i].at[0] > 0 && l[i - 1].at[0] > 0) { pen.beginPath(); pen.moveTo(l[i - 1].xy[0], l[i - 1].xy[1]); pen.lineTo(l[i].xy[0], l[i].xy[1]); pen.stroke(); } });
    pen.globalAlpha = 1 - day; pen.textAlign = 'left';
    STARS.forEach(function (x) {
      if (x.at[0] < 0) return;
      pen.fillStyle = '#fff'; pen.beginPath(); pen.arc(x.xy[0], x.xy[1], Math.max(.9, 3.6 - x.mag * .85), 0, 7); pen.fill();
      if (x.mag < 1.3 || x === chosen) { pen.fillStyle = x === chosen ? '{{acc}}' : '{{dim}}'; pen.textAlign = x.xy[0] > size * .74 ? 'right' : 'left'; pen.fillText(x.name, x.xy[0] + (x.xy[0] > size * .74 ? -8 : 8), x.xy[1] + 1); }
    });
    if (chosen && chosen.at[0] > 0) { pen.strokeStyle = '{{acc}}'; pen.lineWidth = 1.5; pen.beginPath(); pen.arc(chosen.xy[0], chosen.xy[1], 9, 0, 7); pen.stroke(); }
    pen.globalAlpha = 1;
  }
  function tell() {
    var t = Date.now(), x, line;
    if (sun(t)[0] < -8) { x = crossing(t, -3e5); line = (x ? '{{j.on}} ' + clock(x) + ' your time' : 'Dark') + ', Moon ' + Math.round(moon(t) * 100) + ' % lit.'; } else { x = crossing(t, 3e5); line = x ? '{{j.day}} ' + clock(x) + ' your time.' : '{{j.no}}'; }
    said.textContent = where + '. ' + line + (+turn.value ? ' {{j.vi}} ' + clock(now()) + '.' : '');
  }
  function pick(b) { chosen = null; lat = +b.dataset.a; lon = +b.dataset.o; where = b.textContent; picks.querySelectorAll('button').forEach(function (x) { x.setAttribute('aria-pressed', x === b); }); draw(); tell(); }
  picks.querySelectorAll('button').forEach(function (b) { b.addEventListener('click', function () { pick(b); }); });
  turn.addEventListener('input', function () { draw(); tell(); });
  disc.addEventListener('click', function (e) {
    var q = disc.getBoundingClientRect(), best = 22, x = e.clientX - q.left, y = e.clientY - q.top; chosen = null;
    STARS.forEach(function (s) { var d = Math.hypot(s.xy[0] - x, s.xy[1] - y); if (s.at[0] > 0 && d < best) { best = d; chosen = s; } });
    draw();
    if (chosen) said.textContent = chosen.name + ': ' + Math.round(chosen.at[0]) + '° above the horizon, ' + ['north', 'north-east', 'east', 'south-east', 'south', 'south-west', 'west', 'north-west'][Math.round(chosen.at[1] / 45) % 8] + '.'; else tell();
  });
  var soon = null, left = 999, today = new Date(); today.setHours(0, 0, 0, 0);
  document.querySelectorAll('.{{m.tab}} tbody tr').forEach(function (r) { var d = r.dataset.d, y = today.getFullYear(), p = new Date(y, d.slice(0, 2) - 1, +d.slice(2)); if (p < today) p.setFullYear(y + 1); var n = Math.round((p - today) / 864e5); if (n < left) { left = n; soon = r; } });
  soon.className = '{{m.soon}}'; soon.firstChild.dataset.in = left ? left > 1 ? 'in ' + left + ' days' : 'tomorrow' : 'tonight';
  document.querySelectorAll('.{{m.hero}} [hidden]').forEach(function (x) { x.hidden = false; });
  pick(picks.querySelector('button'));
  if (sun(Date.now())[0] >= -8) { var dusk = (crossing(Date.now(), 3e5) - Date.now()) / 36e5; if (dusk > 0 && dusk < 11) { turn.value = Math.ceil(dusk * 4 + 5) / 4; draw(); tell(); } } // by day the dome shows the coming night
  addEventListener('resize', draw);
  setInterval(function () { if (!chosen && !+turn.value) { draw(); tell(); } }, 60000);
})();
@@ words
skr: 7, 12, 30 | 9, 8, 24 | 4, 17, 19
fo: Georgia, serif | sans-serif | serif
