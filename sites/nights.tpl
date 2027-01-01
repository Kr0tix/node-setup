@@ words
title: Bats, slowed down | Above hearing | What the hedge heard | Ten times slower | Night shift in the hedge | Everything after dusk | The loud silence | Recorders in the trees | Too high for us | After the blackbird
ttl: {{title}} | {{title}}: night recorders and the bats they hear | {{title}}. Ultrasound from gardens and barns | {{title}} — sound recorders that run all night | Bat recordings by night: {{title}}
touched: 6..60
dateform: %-d %B %Y | %B %-d, %Y | %-d %b %Y
point: .

css: moss | hedge | bark
js: play | slow | listen
ico: wing | ear | call
id: telling-them-apart | who-is-who | by-ear

p.strip: strip | call | tape
p.list: calls | tapes | wall
p.head: head | top | lead
p.now: playing | live | sounding
p.meta: meta | peak | note
p.two: two | split | wide
p.tab: table | keys | species
p.end: end | last | fine
p.line: head-line | cursor | playhead

pg, ink, dim, lnk, rul, btn: #fbfcf7 ~ #1f2419 ~ #5b6350 ~ #5c3b12 ~ #d3d9c6 ~ #3d5a2a | #fafbfc ~ #20222b ~ #5c6070 ~ #6a2a5b ~ #d2d5df ~ #4b3a78 | #fcfaf8 ~ #28211d ~ #665c55 ~ #1f5a5a ~ #ddd4cb ~ #7a3b22
d1, c1, c2, c3: #1a1030 ~ #5b2a86 ~ #e0566f ~ #ffe08a | #0d1b2a ~ #1f5f8b ~ #3fc1a5 ~ #f4f5a6 | #1c120c ~ #8a3a1a ~ #ee8a35 ~ #fff0b8
slab: Rockwell, "Bookman Old Style", "URW Bookman", "Roboto Slab", serif | "Bookman Old Style", "URW Bookman", Rockwell, serif | "Roboto Slab", Rockwell, "Bookman Old Style", serif
text: Verdana, "DejaVu Sans", Geneva, sans-serif | Geneva, Verdana, "DejaVu Sans", sans-serif | "DejaVu Sans", Verdana, sans-serif
fs: 15 | 16
hs: 40..50
wide: 980..1060

rec: 42..88
gbn: 22..26
yrs: 4..9
sp: 9..14
jt: 0..9
of: 12..60

sub: Recorders in hedges, attics and one church tower listen from dusk to dawn. Most of what they hear is too high for us, so we play it ten times slower. | A garden at midnight is not quiet. It is only loud above our hearing. | Every night the recorders switch on at sunset and take down everything up to 190 kilohertz. Bats, mainly. Also gates.
how: Each strip is {{j.ms}}, with lines at 20, 60 and 100 kHz. These are typical calls, drawn and played clean. Real ones come with rain, moths and a motorbike. | Six calls to start with, redrawn without the noise. A strip is {{j.ms}} long; the lines mark 20, 60 and 100 kHz. | Textbook calls, {{j.ms}} of each. The lines are 20, 60 and 100 kHz. Out in the field there is usually a cricket on top.
j.ms: six tenths of a second | 0.6 seconds | 600 milliseconds
nojs: The picture works everywhere; the sound needs JavaScript. | Without JavaScript you can look at the calls but not hear them.
b.go: Play | Listen | Hear it
b.no: Stop | Quiet | Enough
ax: kHz

t.flow: From hedge to archive | What a night weighs | Where the sound goes
f1: Ultrasound is heavy. One recorder takes 384,000 samples a second, which makes {{gbn}} GB by morning, and it sends them here while it listens, over whatever line the farm has. | To catch a call at 110 kHz you have to sample at 384. That is {{gbn}} GB per recorder and night, sent here as it happens, because memory cards get wet. | A recorder fills {{gbn}} GB between dusk and dawn. It does not keep them; the connection to this machine stays open all night.
f2: {{rec}} recorders are out, so {{calc.1 ( rec * gbn + 50 ) / 100}} TB comes in. By noon most of it has gone out again to the computers of volunteers, who run the recognition at home and send back a list. That is another {{calc.1 ( rec * gbn * 15 + 500 ) / 1000}} TB. | With {{rec}} of them that is {{calc.1 ( rec * gbn + 50 ) / 100}} TB in. Out go about {{calc.1 ( rec * gbn * 15 + 500 ) / 1000}} TB: every night is checked on somebody's home computer, and half of them by a second person. | In: {{calc.1 ( rec * gbn + 50 ) / 100}} TB from {{rec}} recorders. Out: {{calc.1 ( rec * gbn * 15 + 500 ) / 1000}} TB, to the people who go through the nights at home and to two archives.
f3: In winter bats sleep. The recorders then move to cellars and tunnels, where hardly anything happens, and it takes just as many gigabytes. | From November on there is little to hear, but the recorders stay out. Silence weighs the same. | Winter nights are longer and emptier. We use them to go through what July left behind.
t.get: The recordings themselves | Can I have them | Who can listen
g1: The raw nights are for the people who sort them. Microphones that hear a bat at forty metres also hear a conversation at ten, and nobody in that garden agreed to be on the internet. | We do not publish whole nights. The microphones hear people too, and roosts are protected: where exactly these recorders hang is known to those who hang them. | Whole nights stay inside the group. They contain voices, and they would show where the roosts are.
g2: If you want to sort, ask the person who told you about us. It takes an evening to learn six species and ten years to learn the rest. | New ears are welcome. Whoever brought you here can open an account; the first month you only check what others have already named. | Sorting is open to anyone a member vouches for. Everybody starts with pipistrelles.
idl: How to tell them apart | Who is who, in a table | Telling them apart
back: Back to the calls | To the recordings | Front page
foot: Written {{date touched}}. | Last change {{date touched}}. | {{yrs}} summers so far; page from {{date touched}}.

i.h: Telling them apart | Who is who | By pitch and rhythm
i0: Start with the frequency where the call is loudest. Then look at the shape, then at where you were standing. | Three things decide: the loudest frequency, the shape of the call and the place. | Pitch first, rhythm second. The place rules out the rest.
i1: Species
i2: Loudest at | Peak
i3: Rhythm | How it sounds slowed down
i4: Where | Usually found
va1, vb1, vc1, vd1: Common pipistrelle ~ 46 kHz ~ Even, like a dripping tap ~ Gardens, street lamps, edges of woods | Common pipistrelle ~ 46 kHz ~ Steady dripping, nine or ten a second ~ Almost anywhere, most of all near hedges | Common pipistrelle ~ 46 kHz ~ A wet, regular tick ~ Villages, parks, any row of trees
va2, vb2, vc2, vd2: Soprano pipistrelle ~ 55 kHz ~ The same, a third higher ~ Near water | Soprano pipistrelle ~ 55 kHz ~ Like the first, only higher and faster ~ Rivers, ponds, wet woods
va3, vb3, vc3, vd3: Noctule ~ 19 and 23 kHz ~ Chip, chop, in turns ~ High over open ground, already at sunset | Noctule ~ 19 and 23 kHz ~ Two notes taking turns, slow and loud ~ Above the treetops, often before dark
va4, vb4, vc4, vd4: Serotine ~ 27 kHz ~ A lazy, uneven clap ~ Pastures, old roofs | Serotine ~ 27 kHz ~ Slow clapping that loses count ~ Over cattle, around farmhouses
va5, vb5, vc5, vd5: Greater horseshoe ~ 82 kHz ~ A held, warbling whistle ~ Warm valleys, large attics | Greater horseshoe ~ 82 kHz ~ One long whistle, bent at both ends ~ Near caves and big roof spaces in the south
va6, vb6, vc6, vd6: Daubenton's ~ 47 kHz ~ Dry rattle, very regular ~ Just above still water | Daubenton's ~ 47 kHz ~ A dry tick like a fast clock ~ A hand above the pond
i5: Two pipistrelles that hunt together shift apart by a few kilohertz, so 50 kHz can be either of them. Write down "pipistrelle" and be at peace. | Between 49 and 51 kHz nobody can tell the two pipistrelles apart, and people who say they can are guessing. | If the peak sits at 50 kHz, leave it at "pipistrelle". Honest lists have gaps.
e.h: Only crickets here | Nothing recorded | Silence
e1: This page does not exist. We listened twice. | No such page. The recorder was on, though. | There is nothing at this address, at any frequency.

@@ part hh
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="stylesheet" href="/{{css}}.css">
<link rel="icon" href="/{{ico}}.svg" type="image/svg+xml">
@@ part sv
<svg viewBox="0 0 960 120" preserveAspectRatio="none" aria-hidden="true"><path fill="{{d1}}" d="M0 0h960v120H0z"/><g stroke="{{c1}}" stroke-width="1" opacity=".55"><path d="M0 20.500h960M0 60.500h960M0 100.500h960"/></g><g fill="none" stroke-linecap="round" filter="url(#{{fb}})">
@@ words
fb: haze | glow | soft
of1: 8..90
of2: 8..80
of3: 20..140
of4: 20..120
of5: 8..60
of6: 8..70
@@ part s1
{{sv}}{{for i 7}}{{let x#i of1 + i * 144 - 144 + jt#i}}{{end i}}<path stroke="{{c1}}" stroke-width="11" d="{{p1}}"/><path stroke="{{c2}}" stroke-width="5" d="{{p1}}"/><path stroke="{{c3}}" stroke-width="2.2" d="{{for i 7}}M{{xy x#i + 4}} 71l7 3{{end i}}"/></g></svg>
@@ part p1
{{for i 7}}M{{x#i}} 36c1 24 2 33 11 38{{end i}}
@@ part s2
{{sv}}{{for i 8}}{{let x#i of2 + i * 128 - 128 + jt#i}}{{end i}}<path stroke="{{c1}}" stroke-width="11" d="{{p2}}"/><path stroke="{{c2}}" stroke-width="5" d="{{p2}}"/><path stroke="{{c3}}" stroke-width="2.2" d="{{for i 8}}M{{xy x#i + 4}} 62l7 3{{end i}}"/></g></svg>
@@ part p2
{{for i 8}}M{{x#i}} 30c1 22 2 30 11 35{{end i}}
@@ part s3
{{sv}}{{for i 3}}{{let x#i of3 + i * 380 - 380 + jt#i}}{{end i}}<path stroke="{{c1}}" stroke-width="10" d="{{p3}}"/><path stroke="{{c2}}" stroke-width="5" d="{{p3}}"/><path stroke="{{c3}}" stroke-width="2.4" d="{{for i 3}}M{{xy x#i + 10}} 97h18M{{xy x#i + 190}} 101h26{{end i}}"/></g></svg>
@@ part p3
{{for i 3}}M{{x#i}} 90q5 7 32 7M{{xy x#i + 180}} 99q8 2 40 2{{end i}}
@@ part s4
{{sv}}{{for i 4}}{{let x#i of4 + i * 240 - 240 + jt#i * 3}}{{end i}}<path stroke="{{c1}}" stroke-width="11" d="{{p4}}"/><path stroke="{{c2}}" stroke-width="5" d="{{p4}}"/><path stroke="{{c3}}" stroke-width="2.4" d="{{for i 4}}M{{xy x#i + 7}} 91l10 3{{end i}}"/></g></svg>
@@ part p4
{{for i 4}}M{{x#i}} 62c2 20 3 28 18 32{{end i}}
@@ part s5
{{sv}}{{for i 7}}{{let x#i of5 + i * 138 - 138 + jt#i}}{{end i}}<path stroke="{{c1}}" stroke-width="10" d="{{p5}}"/><path stroke="{{c2}}" stroke-width="5" d="{{p5}}"/><path stroke="{{c3}}" stroke-width="2.4" d="{{for i 7}}M{{xy x#i + 8}} 38h64{{end i}}"/></g></svg>
@@ part p5
{{for i 7}}M{{x#i}} 50q1 -12 7 -12h66q5 0 7 14{{end i}}
@@ part s6
{{sv}}{{for i 8}}{{let x#i of6 + i * 122 - 122 + jt#i / 3}}{{end i}}<path stroke="{{c1}}" stroke-width="10" d="{{p6}}"/><path stroke="{{c2}}" stroke-width="4" d="{{p6}}"/><path stroke="{{c3}}" stroke-width="2" d="{{for i 8}}M{{xy x#i + 3}} 66l2 13{{end i}}"/></g></svg>
@@ part p6
{{for i 8}}M{{x#i}} 38l7 52{{end i}}
@@ file index.html
{{hh}}
<title>{{ttl}}</title>
<meta name="description" content="{{sub}}">
<script src="/{{js}}.js" defer></script>
</head>
<body>
<svg width="0" height="0" aria-hidden="true" style="position:absolute"><filter id="{{fb}}" filterUnits="userSpaceOnUse" x="0" y="0" width="960" height="120"><feGaussianBlur stdDeviation="1.1"/></filter></svg>
<header class="{{p.head}}"><h1>{{title}}</h1>
<p>{{sub}}</p></header>
<div class="{{p.list}}" id="{{p.list}}">
<section class="{{p.strip}}" data-c="84 46 7 90"><h2>Common pipistrelle</h2><p class="{{p.meta}}">46 {{ax}}</p>{{s1}}</section>
<section class="{{p.strip}}" data-c="90 55 7 80"><h2>Soprano pipistrelle</h2><p class="{{p.meta}}">55 {{ax}}</p>{{s2}}</section>
<section class="{{p.strip}}" data-c="28 22.5 20 112 21 19 25 125"><h2>Noctule</h2><p class="{{p.meta}}">19 and 23 {{ax}}</p>{{s3}}</section>
<section class="{{p.strip}}" data-c="58 26 12 150"><h2>Serotine</h2><p class="{{p.meta}}">27 {{ax}}</p>{{s4}}</section>
<section class="{{p.strip}}" data-c="82 82 50 86"><h2>Greater horseshoe bat</h2><p class="{{p.meta}}">82 {{ax}}</p>{{s5}}</section>
<section class="{{p.strip}}" data-c="82 30 5 76"><h2>Daubenton's bat</h2><p class="{{p.meta}}">47 {{ax}}</p>{{s6}}</section>
</div>
<main>
<p>{{how}} <noscript>{{nojs}}</noscript> <a href="/{{id}}.html">{{idl}}</a></p>
<div class="{{p.two}}">
<section><h2>{{t.flow}}</h2>
<p>{{f1}}</p>
<p>{{f2}}</p>
<p>{{f3}}</p></section>
<section><h2>{{t.get}}</h2>
<p>{{g1}}</p>
<p>{{g2}}</p></section>
</div>
</main>
<footer class="{{p.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ file {{id}}.html
{{hh}}
<title>{{i.h}} - {{title}}</title>
</head>
<body>
<header class="{{p.head}}"><h1>{{i.h}}</h1>
<p>{{i0}}</p></header>
<main>
<table class="{{p.tab}}"><thead><tr><th>{{i1}}</th><th>{{i2}}</th><th>{{i3}}</th><th>{{i4}}</th></tr></thead><tbody>
{{for i 6}}<tr><th>{{va[i]}}</th><td>{{vb[i]}}</td><td>{{vc[i]}}</td><td>{{vd[i]}}</td></tr>
{{end i}}</tbody></table>
<p>{{i5}}</p>
<p><a href="/">{{back}}</a></p>
</main>
<footer class="{{p.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ file 404.html
{{hh}}
<title>{{e.h}}</title>
</head>
<body>
<header class="{{p.head}}"><h1>{{e.h}}</h1>
<p>{{e1}} <a href="/">{{back}}</a></p></header>
<div class="{{p.list}}"><section class="{{p.strip}}">{{sv}}<path stroke="{{c1}}" stroke-width="3" d="{{for i 60}}M{{nx#i}} {{ny#i}}h{{nw#i}}{{end i}}"/></g></svg></section></div>
</body>
</html>
@@ words
nx: 4..950
ny: 96..118
nw: 1..9
@@ file {{ico}}.svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect width="32" height="32" rx="{{ir}}" fill="{{d1}}"/><path fill="none" stroke="{{c2}}" stroke-width="3.500" stroke-linecap="round" d="M7 6q0 14 7 18M19 6q0 14 7 18"/><path fill="none" stroke="{{c3}}" stroke-width="1.600" stroke-linecap="round" d="M9 18q2 4 5 6M21 18q2 4 5 6"/></svg>
@@ words
ir: 2..9
@@ file robots.txt
User-agent: *
Disallow: /404.html
@@ part cp
*{box-sizing:border-box}
body{margin:0;background:{{pg}};color:{{ink}};font:{{fs}}px/1.62 {{text}}}
@@ part cp
.{{p.head}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:34px 24px 22px}
.{{p.head}} p{font-size:1.08em}
h1{font:700 {{hs}}px/1.08 {{slab}};margin:0 0 12px;letter-spacing:-.02em}
h2{font:700 {{h2}}px/1.25 {{slab}};margin:0 0 10px}
p{margin:0 0 12px;max-width:42em}
a{color:{{lnk}}}
@@ part cp
.{{p.list}}{background:{{d1}};padding:10px 0}
.{{p.strip}}{position:relative;max-width:{{xy wide + 48}}px;margin:0 auto;padding:10px 24px;display:grid;grid-template-columns:minmax(0,1fr) auto auto;gap:4px 20px;align-items:center;color:#fff}
.{{p.strip}} h2{font-size:17px;margin:0}
.{{p.meta}}{margin:0;opacity:.85}
.{{p.strip}} svg{grid-column:1/-1;display:block;width:100%;height:{{sh}}px;outline:1px solid {{c1}}}
@@ part cp
.{{p.strip}} button{font:700 .94em {{text}};min-width:84px;color:{{d1}};background:{{c3}};border:0;border-radius:3px;padding:6px 14px;cursor:pointer}
.{{p.now}} button{background:{{c2}};color:#1a0d10}
.{{p.line}}{position:absolute;bottom:10px;height:{{sh}}px;width:2px;background:#fff;left:24px}
button:focus-visible,a:focus-visible{outline:3px solid {{c2}};outline-offset:2px}
@@ part cp
main{max-width:{{xy wide + 48}}px;margin:0 auto;padding:24px 24px 0}
.{{p.two}}{display:grid;grid-template-columns:minmax(0,1.3fr) minmax(0,1fr);gap:18px 56px;margin-top:26px}
.{{p.end}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:10px 24px 28px;color:{{dim}};font-size:.92em}
@@ part cp
.{{p.tab}}{border-collapse:collapse;width:100%;margin:0 0 20px}
.{{p.tab}} th,.{{p.tab}} td{text-align:left;vertical-align:top;padding:9px 18px 9px 0;border-bottom:1px solid {{rul}}}
.{{p.tab}} thead th{color:{{dim}};font-weight:400}
.{{p.tab}} td:nth-child(2){white-space:nowrap}
@@ words
h2: 21..24
sh: 76..88
@@ file {{css}}.css
{{for i 6}}{{cp#i}}
{{end i}}@media (max-width:760px){
.{{p.head}}{padding:22px 16px 16px}
h1{font-size:{{hm}}px}
.{{p.strip}}{padding:9px 16px}
.{{p.line}}{left:16px;bottom:9px}
main{padding:20px 16px 0}
.{{p.two}}{grid-template-columns:minmax(0,1fr)}
.{{p.tab}} tr{display:block;border-bottom:1px solid {{rul}};padding:8px 0}
.{{p.tab}} th,.{{p.tab}} td{display:block;border:0;padding:0}
.{{p.tab}} thead{display:none}
.{{p.end}}{padding:10px 16px 22px}
}
@@ words
hm: 30..36
@@ file {{js}}.js
(function () {
  var sound, room, playing = null, line, began, frame, SLOW = 10, LONG = 6; // six hundred milliseconds become six seconds
  function call(t, from, to, ms) {
    var o = sound.createOscillator(), g = sound.createGain(), d = ms * SLOW / 1000, flat = from === to, steep = from > to * 2.5;
    o.type = 'sine';
    if (flat) { o.frequency.setValueAtTime(from * 85, t); o.frequency.linearRampToValueAtTime(from * 100, t + d * .1); o.frequency.setValueAtTime(from * 100, t + d * .9); o.frequency.linearRampToValueAtTime(from * 84, t + d); } else if (steep) { o.frequency.setValueAtTime(from * 100, t); o.frequency.linearRampToValueAtTime(to * 100, t + d); } else { o.frequency.setValueAtTime(from * 100, t); o.frequency.exponentialRampToValueAtTime(to * 104, t + d * .45); o.frequency.exponentialRampToValueAtTime(to * 100, t + d); }
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(flat ? .22 : .1, t + d * .12); g.gain.linearRampToValueAtTime(.26, t + d * (steep ? .68 : .7)); g.gain.linearRampToValueAtTime(0, t + d);
    o.connect(g); g.connect(room); o.start(t); o.stop(t + d + .02);
  }
  function echo() { var n = sound.sampleRate * .5, b = sound.createBuffer(1, n, sound.sampleRate), d = b.getChannelData(0), c = sound.createConvolver(), g = sound.createGain(); for (var i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / n, 5); c.buffer = b; g.gain.value = .12; room.connect(c); c.connect(g); g.connect(sound.destination); }
  function stop() {
    if (!playing) return;
    playing.classList.remove('{{p.now}}'); playing.querySelector('button').textContent = '{{b.go}}'; playing = null;
    cancelAnimationFrame(frame); line.remove(); room.gain.setTargetAtTime(0, sound.currentTime, .02);
  }
  function play(s) {
    if (!sound) sound = new (window.AudioContext || window.webkitAudioContext)();
    sound.resume();
    room = sound.createGain(); room.gain.value = .8; room.connect(sound.destination); echo();
    var svg = s.querySelector('svg'), t0 = sound.currentTime + .08, c = s.dataset.c.split(' ').map(Number);
    svg.querySelectorAll('path')[2].getAttribute('d').split('M').slice(1).forEach(function (m, i) { var k = c.length > 4 && i % 2 ? 4 : 0; call(t0 + parseFloat(m) / 960 * LONG, c[k], c[k + 1], c[k + 2]); });
    playing = s; s.classList.add('{{p.now}}'); s.querySelector('button').textContent = '{{b.no}}';
    line = document.createElement('i'); line.className = '{{p.line}}'; s.appendChild(line);
    (function step() {
      var q = (sound.currentTime - t0) / LONG; if (q > 1.03) { stop(); return; }
      line.style.transform = 'translateX(' + Math.max(0, Math.min(1, q)) * svg.getBoundingClientRect().width + 'px)'; frame = requestAnimationFrame(step);
    })();
  }
  document.querySelectorAll('#{{p.list}} section').forEach(function (s) {
    var b = document.createElement('button'); b.type = 'button'; b.textContent = '{{b.go}}'; b.setAttribute('aria-label', '{{b.go}}: ' + s.querySelector('h2').textContent);
    s.insertBefore(b, s.querySelector('svg'));
    b.addEventListener('click', function () { var again = playing === s; stop(); if (!again) play(s); });
  });
})();
