@@ words
title: Same carpet, different towns | The long carpet | Four metres apart | Loud rooms | Count us in | Band practice, far away | Room seven is free | Neighbours asleep | From the top | Tuesdays at eight
ttl: {{title}} | {{title}}: rehearsal rooms for bands that live apart | {{title}}. Play together over the network | {{title}} — a server with rehearsal rooms | Rehearsing over a distance: {{title}}
touched: 5..60
dateform: %-d %B %Y | %B %-d, %Y | %-d %b %Y
point: .

css: room | rug | studio
js: backline | band | pa
ico: plectrum | cymbal | jack
ned: before-you-play | first-evening | what-to-bring

y.top: door | poster | intro
y.rug: carpet | floor | stage
y.kit: drums | drummer | kit
y.gtr: guitar | player | strings
y.ctl: desk | mixer | amp
y.say: reading | counter | meter
y.tri: trio | cases | racks
y.lst: listing | bring | gear
y.end: exit | curtain | outro

bq, iq, dq, lq, vq: #ebeef0 ~ #1b2230 ~ #566072 ~ #a11d33 ~ #16307a | #f0ecf1 ~ #241a2b ~ #6a5c70 ~ #8b1f4f ~ #1d4a45 | #eef0ea ~ #20261c ~ #5c6654 ~ #9a2d12 ~ #2b3f7c
r1, r2, r3, r4: #8f1f2c ~ #1c2f55 ~ #e2c48d ~ #c9673f | #1f3b5c ~ #7c1f2b ~ #e6d3a8 ~ #4f8a86 | #6d1f3f ~ #20453f ~ #ecd7a6 ~ #c98a2e | #274a3a ~ #7a2420 ~ #ead9b0 ~ #c77f45
blk: "Arial Black", "Archivo Black", "Helvetica Neue", "DejaVu Sans", sans-serif | "Helvetica Neue", "Arial Black", "Liberation Sans", sans-serif | Verdana, "Arial Black", "DejaVu Sans", sans-serif
bod: "Segoe UI", "Helvetica Neue", Roboto, "Liberation Sans", sans-serif | Roboto, "Segoe UI", "Liberation Sans", sans-serif
fs: 16 | 17
hs: 42..52
wide: 1000..1080

roo: 34..88
bas: 55..70
rou: 135..150
yrs: 2..8
bpm: 92..108
st: 600..900

sub: A server with rehearsal rooms. The band plugs in at home and plays at the same time, as long as nobody lives too far away. | For bands whose members moved away. Everybody stays at home, everybody plays at once. | Rehearsal rooms on a server: no stairs, no damp, no drummer from next door through the wall.
expl: Sound needs three milliseconds for a metre of air. A cable carries it six hundred kilometres in the same time. So distance in the network can be paced out on a carpet. | On any stage you hear the others late, because sound takes three milliseconds per metre. The network adds its own delay, and it can be measured in the same metres. | Three milliseconds of delay are one metre of carpet, whether they come from air or from cable.
lab: How far away is the guitarist? | Kilometres to the guitarist | Distance to the guitarist
hear: Play four bars | Hear four bars | Let them play
hush: Stop | Enough | Quiet
what: You are the drummer. What comes back from the guitarist has travelled twice. | You sit at the drums and hear the guitar after it has heard you. | From the drum stool: the guitarist plays to what arrives there, and that has to come back.
nojs: The guitarist stands where somebody {{xy st / 50 * 50}} km away would. With JavaScript you can push the guitar further away and listen. | Shown for {{xy st / 50 * 50}} km. Moving the guitarist needs JavaScript.
m.1: Tight enough for anything. | Nobody would notice. | That is closer than most stages.
m.2: A normal stage. | As on any larger stage. | Comfortable with a good drummer.
m.3: Slow songs only. | Ballads, and the drummer must not listen too hard. | It starts to drag.
m.4: Too far. Good for long chords and for arguing. | This no longer works as a band. | Beyond this, take turns.

t.in: What goes through here | Why a whole server | What the server does
x1: Every player sends {{rate}}, uncompressed, because packing the sound would take longer than sending it. The server hands each of the four to the other three. | Nothing is compressed: that would cost more time than the journey. So each player is a steady {{rate}} in and three times that out, from the first note to the last. | It copies. Four players come in at {{rate}} each, and each of them gets the other three back, as separate tracks.
x2: On a weekday evening {{roo}} rooms play at the same time. Between seven and midnight that makes {{calc.1 ( roo * 135 + 500 ) / 1000}} TB in and {{calc.1 ( roo * 405 + 500 ) / 1000}} TB out. | With {{roo}} rooms busy, an evening adds up to {{calc.1 ( roo * 135 + 500 ) / 1000}} TB in and {{calc.1 ( roo * 405 + 500 ) / 1000}} TB out. | {{roo}} bands on an ordinary evening mean {{calc.1 ( roo * 135 + 500 ) / 1000}} TB arriving and {{calc.1 ( roo * 405 + 500 ) / 1000}} TB leaving before midnight.
rate: 1.5 Mbit/s | one and a half megabits a second
t.nt: After midnight | At night | When everybody has gone to bed
x3: Then the recordings go out, one track per player and three hours long, to everybody in the band: {{calc.1 ( roo * 250 + 500 ) / 1000}} TB before breakfast. By that time the rooms fill up again on the other side of the ocean. | The recordings are sent while you sleep. Three hours, four tracks, four people, which is {{calc.1 ( roo * 250 + 500 ) / 1000}} TB over the whole house. The late rooms belong to people with another time zone. | Every rehearsal is recorded in separate tracks and sent to all four by morning, {{calc.1 ( roo * 250 + 500 ) / 1000}} TB in a night. Some rooms never close: for somebody it is always evening.
t.rm: Getting a room | Is there a room for us | Taking a room
x4: Rooms go by the month to bands who know somebody here, like in any cellar. They let you in, show you the plugs and tell the others if you are too loud. | You get in the way you get into any rehearsal cellar: a band that is already here lets you share. After a month you have your own evening. | Ask a band that rehearses here. There is no list and no form, just the question whether anybody has Thursdays free.
x5: If all of you live within {{far}} km, it will work. Beyond that, come for the recordings. | Measure first with the carpet above: under {{far}} km between any two of you is fine.
far: 1,500 | 1,600 | 1,400
nl: What you need for the first evening | Before you play here | What to bring
back: Back to the carpet | To the front page | Back upstairs
foot: {{yrs}} years without a noise complaint. Page from {{date touched}}. | Last changed {{date touched}}. | House rules of {{date touched}}.

n.h: Before the first evening | What to bring | The first evening
n0: Four things decide whether it grooves. None of them is the guitar. | Nine out of ten bad evenings have one of these reasons.
g1, e1: A cable to the router ~ Wi-Fi drops a few packets every minute. In a film nobody notices, in a snare roll everybody does. | A network cable ~ Over Wi-Fi the sound arrives in clumps. Five metres of cable cure that for good.
g2, e2: Headphones with a cord ~ Wireless ones add 150 ms or more. That is fifty metres of carpet. | Wired headphones ~ Cordless ones are late by 150 ms or more, which puts you in the next street.
g3, e3: A real sound card ~ Set it to 64 samples at 48 kHz. That is 1.3 ms each way; the chip on the mainboard needs ten times as long. | An audio interface ~ 48 kHz and a buffer of 64 samples. Anything above 128 and you can hear it.
g4, e4: A quiet line ~ You need 1.5 Mbit/s up and 4.5 down, all evening and evenly. Pause the backups of everybody else in the flat. | Room on the line ~ 1.5 Mbit/s up, 4.5 down. It is not much, but it must not be shared with an upload.
n9: Then count in and play something slow that all of you know. Talk about the sound after the second song, not before. | Start with a song you could play asleep. Most people stop hearing the delay after ten minutes. | Play for ten minutes before you change anything. The ear gets used to it faster than the settings do.
w.h: Wrong door | Nobody in this room | Locked
w1: There is no room at this address. Listen for the drums. | This room does not exist. Perhaps one floor down. | No such page. Somebody must have taken the sign with them.

@@ part hx
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="stylesheet" href="/{{css}}.css">
<link rel="icon" href="/{{ico}}.svg" type="image/svg+xml">
@@ words
mo: M30 4l26 26-26 26L4 30z | M30 2l10 18 18 10-18 10-10 18-10-18L2 30l18-10z | M30 3l12 12h15v15l-12 12v15H30L18 45H3V30l12-12V3z | M22 4h16v18h18v16H38v18H22V38H4V22h18z
mi: M30 18l12 12-12 12-12-12z | M24 24h12v12H24z | M30 16l5 9 9 5-9 5-5 9-5-9-9-5 9-5z
bo: M0 0l15 20L30 0z | M0 20L15 0l15 20z | M0 4h12v12H0zM15 10l8-8 7 8-7 8z | M0 0h10v10h10v10H0z
pf, pb: knots ~ hem | field ~ edge | weave ~ selvage
mt: 52..62
@@ part carpet
<svg aria-hidden="true"><defs><pattern id="{{pf}}" y="48" width="{{mt}}" height="{{mt}}" viewBox="0 0 60 60" patternUnits="userSpaceOnUse"><path fill="{{r1}}" d="M0 0h60v60H0z"/><path fill="{{r4}}" d="{{mo#1}}"/><path fill="{{r2}}" d="{{mi#1}}"/></pattern><pattern id="{{pb}}" y="8" width="30" height="20" patternUnits="userSpaceOnUse"><path fill="{{r2}}" d="M0 0h30v20H0z"/><path fill="{{r3}}" d="{{bo#1}}"/></pattern></defs><rect width="100%" height="100%" fill="{{r3}}"/><rect y="8" width="100%" height="20" fill="url(#{{pb}})"/><rect y="36" width="100%" height="100%" fill="{{r1}}"/><rect y="48" width="100%" height="{{xy 3 * mt}}" fill="url(#{{pf}})"/><svg y="100%" overflow="visible"><rect y="-48" width="100%" height="12" fill="{{r1}}"/><rect y="-36" width="100%" height="36" fill="{{r3}}"/><g transform="translate(0 -36)"><rect y="8" width="100%" height="20" fill="url(#{{pb}})"/></g></svg></svg>
@@ file index.html
{{hx}}
<title>{{ttl}}</title>
<meta name="description" content="{{sub}}">
<script src="/{{js}}.js" defer></script>
</head>
<body>
<header class="{{y.top}}"><h1>{{title}}</h1>
<p>{{sub}}</p></header>
<div class="{{y.rug}}" id="{{y.rug}}">{{carpet}}
<svg class="{{y.kit}}" viewBox="0 0 100 100" aria-hidden="true"><g stroke="#16130f" stroke-width="2"><circle cx="50" cy="38" r="21" fill="#f4efe6"/><circle cx="24" cy="62" r="14" fill="#f4efe6"/><circle cx="77" cy="64" r="17" fill="#f4efe6"/><circle cx="33" cy="16" r="11" fill="#f4efe6"/><circle cx="62" cy="13" r="11" fill="#f4efe6"/><circle cx="12" cy="36" r="12" fill="#d9b44a"/><circle cx="88" cy="30" r="12" fill="#d9b44a"/><circle cx="50" cy="82" r="13" fill="#3a3128"/></g></svg>
<svg class="{{y.gtr}}" viewBox="0 0 100 100" aria-hidden="true"><g stroke="#16130f" stroke-width="2"><path fill="#3a3128" d="M58 12h30v76H58z"/><circle cx="73" cy="32" r="10" fill="#8d8578"/><circle cx="73" cy="64" r="10" fill="#8d8578"/><path fill="#cfa468" d="M22 4h6v46h-6z"/><path fill="#d8452e" d="M25 48c12-6 20 2 14 12-3 5 7 12 4 21-4 13-32 13-36 0-3-9 7-16 4-21-6-10 2-18 14-12z"/></g></svg></div>
<div class="{{y.ctl}}" id="{{y.ctl}}"><noscript><p>{{nojs}}</p></noscript></div>
<main>
<p>{{expl}}</p>
<div class="{{y.tri}}">
<section><h2>{{t.in}}</h2>
<p>{{x1}}</p>
<p>{{x2}}</p></section>
<section><h2>{{t.nt}}</h2>
<p>{{x3}}</p></section>
<section><h2>{{t.rm}}</h2>
<p>{{x4}}</p>
<p>{{x5}}</p>
<p><a href="/{{ned}}.html">{{nl}}</a></p></section>
</div>
</main>
<footer class="{{y.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ file {{ned}}.html
{{hx}}
<title>{{n.h}} | {{title}}</title>
</head>
<body>
<header class="{{y.top}}"><h1>{{n.h}}</h1>
<p>{{n0}}</p></header>
<main>
<dl class="{{y.lst}}">{{for i 4}}<div><dt>{{g[i]}}</dt><dd>{{e[i]}}</dd></div>
{{end i}}</dl>
<p>{{n9}}</p>
<p><a href="/">{{back}}</a></p>
</main>
<footer class="{{y.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ file 404.html
{{hx}}
<title>{{w.h}}</title>
</head>
<body>
<header class="{{y.top}}"><h1>{{w.h}}</h1>
<p>{{w1}} <a href="/">{{back}}</a></p></header>
<div class="{{y.rug}}">{{carpet}}</div>
</body>
</html>
@@ file {{ico}}.svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><path fill="{{r1}}" d="M3 5q13-5 26 0 2 9-13 25Q1 14 3 5z"/><circle cx="16" cy="12" r="{{ic}}" fill="{{r3}}"/></svg>
@@ words
ic: 3..6
@@ file robots.txt
User-agent: *
Disallow: /404.html
@@ part cr
*{box-sizing:border-box}
body{margin:0;background:{{bq}};color:{{iq}};font:{{fs}}px/1.6 {{bod}}}
@@ part cr
.{{y.top}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:34px 24px 26px}
.{{y.top}} p{font-size:1.15em;max-width:38em}
h1{font:900 {{hs}}px/1.02 {{blk}};letter-spacing:-.04em;margin:0 0 14px;color:{{vq}}}
@@ part cr
h2{font:900 {{h2}}px/1.25 {{blk}};letter-spacing:-.02em;margin:0 0 8px;color:{{vq}}}
p{margin:0 0 12px;max-width:42em}
a{color:{{lq}}}
@@ part cr
.{{y.rug}}{position:relative;height:{{xy 96 + 3 * mt}}px;overflow:hidden;background:{{r1}}}
.{{y.rug}}>svg{position:absolute;left:0;top:0;width:100%;height:100%;display:block}
.{{y.rug}}>.{{y.kit}},.{{y.rug}}>.{{y.gtr}}{width:{{mu}}px;height:{{mu}}px;top:50%;left:3%;margin-top:-{{xy mu / 2}}px;filter:drop-shadow(0 3px 5px rgba(0,0,0,.5))}
.{{y.rug}}>.{{y.gtr}}{left:{{let dl bas * 2000 + st * rou}}{{xy dl * 212 / 2000000 + 3}}%;margin-left:{{xy mu - 14}}px}
@@ part cr
.{{y.ctl}}{background:{{iq}};color:#fff}
.{{y.ctl}}>*{max-width:{{xy wide + 48}}px;margin:0 auto;padding:10px 24px}
.{{y.ctl}} div{display:flex;flex-wrap:wrap;gap:12px 28px;align-items:center;padding-top:18px}
.{{y.ctl}} label{flex:1 1 300px}
.{{y.ctl}} input{display:block;width:100%;margin:8px 0 0;accent-color:{{r3}}}
.{{y.ctl}} button{font:900 1em {{blk}};background:{{r3}};color:#1a1510;border:0;border-radius:4px;min-width:190px;padding:12px 18px;cursor:pointer}
.{{y.ctl}} small{display:block;font-size:.94em;opacity:.8;padding-bottom:16px}
.{{y.say}}{font-size:1.2em;min-height:1.6em;font-variant-numeric:tabular-nums}
@@ part cr
button:focus-visible,a:focus-visible,input:focus-visible{outline:3px solid {{r4}};outline-offset:3px}
main{max-width:{{xy wide + 48}}px;margin:0 auto;padding:24px 24px 0}
main>p:first-child{font-size:1.1em}
.{{y.end}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:12px 24px 26px;color:{{dq}}}
@@ part cr
.{{y.tri}}{display:grid;grid-template-columns:1.25fr 1fr 1fr;gap:24px 44px;margin-top:26px}
.{{y.lst}}{margin:0 0 22px;display:grid;grid-template-columns:1fr 1fr;gap:22px 48px}
.{{y.lst}} dt{font:900 1.1em/1.3 {{blk}};color:{{vq}};margin-bottom:4px}
.{{y.lst}} dd{margin:0}
@@ words
h2: 19..22
mu: 104..120
@@ file {{css}}.css
{{for i 7}}{{cr#i}}
{{end i}}@media (max-width:800px){
.{{y.top}}{padding:24px 16px 18px}
h1{font-size:{{hm}}px}
.{{y.rug}}{height:{{xy 96 + 2 * mt}}px}
.{{y.rug}}>.{{y.kit}},.{{y.rug}}>.{{y.gtr}}{width:72px;height:72px;margin-top:-36px;left:2%}
.{{y.rug}}>.{{y.gtr}}{margin-left:60px;left:{{let dm bas * 2000 + st * rou}}{{xy dm * 177 / 2000000 + 2}}%}
.{{y.ctl}}>*{padding:10px 16px}
.{{y.ctl}} button{width:100%}
.{{y.say}}{min-height:3.4em}
main{padding:20px 16px 0}
.{{y.tri}},.{{y.lst}}{grid-template-columns:minmax(0,1fr)}
.{{y.end}}{padding:10px 16px 22px}
}
@@ words
hm: 30..36
@@ file {{js}}.js
(function () {
  var desk = document.getElementById('{{y.ctl}}'), guitar = document.querySelector('#{{y.rug}} .{{y.gtr}}'), row = document.createElement('div'), label = document.createElement('label'), far = document.createElement('input'), button = document.createElement('button'), says = document.createElement('p'), note = document.createElement('small');
  var sound, out, noise, timer, playing = false, step, at, LONG = 60 / {{bpm}} / 4, NOTES = [{{gn}}], ms;
  function delay(km) { return {{bas}} / 10 + km * {{rou}} / 100 / 200; } // sound cards and waiting for stragglers, then glass fibre with its detours
  function show() {
    var km = +far.value, m; ms = delay(km); m = ms.toFixed(1) * .343;
    guitar.style.left = (innerWidth > 800 ? 3 + m / 12 * 74 : 2 + m / 12 * 62) + '%';
    says.textContent = (km ? km + ' km' : 'Next door') + ': ' + ms.toFixed(1) + ' ms, or ' + m.toFixed(1) + ' m of carpet. ' + (ms < 11 ? '{{m.1}}' : ms < 20 ? '{{m.2}}' : ms < 27 ? '{{m.3}}' : '{{m.4}}');
  }
  function env(t, loud, len, side) { var g = sound.createGain(), p = sound.createStereoPanner ? sound.createStereoPanner() : null; g.gain.setValueAtTime(loud, t); g.gain.exponentialRampToValueAtTime(.001, t + len); if (p) { p.pan.value = side; g.connect(p); p.connect(out); } else g.connect(out); return g; }
  function hiss(t, loud, len, hz, side) { var s = sound.createBufferSource(), f = sound.createBiquadFilter(); s.buffer = noise; f.type = 'highpass'; f.frequency.value = hz; s.connect(f); f.connect(env(t, loud, len, side)); s.start(t, Math.random() * .5, len + .05); }
  function tone(t, from, to, bend, loud, len, type, side, cut) { var o = sound.createOscillator(), f = sound.createBiquadFilter(); o.type = type; o.frequency.setValueAtTime(from, t); o.frequency.exponentialRampToValueAtTime(to, t + bend); f.type = 'lowpass'; f.frequency.setValueAtTime(cut, t); f.frequency.exponentialRampToValueAtTime(cut / 5, t + len); o.connect(f); f.connect(env(t, loud, len, side)); o.start(t); o.stop(t + len + .05); }
  function beat() {
    while (at < sound.currentTime + .25) {
      if (step === 80) { timer = setTimeout(stop, 700); return; }
      var s = step % 16, t = at, late = at + 2 * ms / 1000;
      if (step < 16) { if (s % 4 === 0) tone(t, 1900, 1700, .02, .2, .05, 'square', -.1, 6000); } // four beats to count in
      else {
        if (s === 0 || s === 8 || s === 10) tone(t, 150, 46, .09, .8, .32, 'sine', -.15, 900);
        if (s === 4 || s === 12) { hiss(t, .32, .16, 1400, -.15); tone(t, 210, 160, .05, .3, .12, 'triangle', -.15, 2500); }
        if (s % 2 === 0) hiss(t, s % 4 ? .09 : .14, .05, 7500, -.35);
        if (s === 0 || s === 3 || s === 6 || s === 8 || s === 12 || s === 14) { var n = NOTES[(step >> 4) % 4 * 2 + (s > 6 ? 1 : 0)]; [1, 1.498, 2].forEach(function (k) { tone(late, n * k, n * k, .01, .13, .17, 'sawtooth', .45, 3200); }); }
      }
      step++; at += LONG;
    }
    timer = setTimeout(beat, 60);
  }
  function stop() { clearTimeout(timer); if (!playing) return; playing = false; button.textContent = '{{hear}}'; out.gain.setTargetAtTime(0, sound.currentTime, .02); }
  function play() {
    if (!sound) { sound = new (window.AudioContext || window.webkitAudioContext)(); noise = sound.createBuffer(1, sound.sampleRate, sound.sampleRate); for (var i = 0, d = noise.getChannelData(0); i < d.length; i++) d[i] = Math.random() * 2 - 1; }
    sound.resume(); out = sound.createGain(); out.gain.value = .7; out.connect(sound.destination);
    playing = true; button.textContent = '{{hush}}'; step = 0; at = sound.currentTime + .1; beat();
  }
  far.type = 'range'; far.min = 0; far.max = 4000; far.step = 50; far.value = {{xy st / 50 * 50}};
  label.textContent = '{{lab}}'; label.appendChild(far); button.type = 'button'; button.textContent = '{{hear}}'; note.textContent = '{{what}}';
  says.className = '{{y.say}}'; says.setAttribute('aria-live', 'polite'); row.appendChild(label); row.appendChild(button);
  desk.appendChild(row); desk.appendChild(says); desk.appendChild(note);
  far.addEventListener('input', show); addEventListener('resize', show); button.addEventListener('click', function () { if (playing) stop(); else play(); });
  show();
})();
@@ words
gn: 110, 110, 130.8, 130.8, 98, 98, 146.8, 123.5 | 82.4, 82.4, 98, 98, 110, 110, 123.5, 98 | 146.8, 146.8, 130.8, 130.8, 116.5, 116.5, 110, 130.8 | 98, 98, 116.5, 116.5, 130.8, 130.8, 87.3, 98
