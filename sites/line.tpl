@@ words
title: Is it the line | Dropouts | Leave it running | Every second counts | The long ping | Line watch | Gaps | Steady | Paper trace | Overnight trace
ttl: {{title}} | {{title}}: watch a connection for as long as it takes | {{title}}. Find the dropouts | {{title}} — a connection recorder | {{title}}, one answer a second
touched: 8..70
dateform: %-d %B %Y | %B %-d, %Y | %-d %b %Y
point: .

css: paper | ink | grid
js: pen | recorder | trace
ico: needle | pulse | roll
tick: tick | beat | pong
how: reading-it | read-a-trace | what-it-shows

r.pap: paper | sheet | strip
r.can: trace | drawing | pen
r.bar: knobs | panel | front
r.num: numbers | readout | figures
r.say: verdict | result | word
r.txt: text | words | below
r.col: column | part | block
r.ex: examples | samples | shapes
r.end: bottom | foot | close
r.wide: machine | case | housing
r.lost: lost | missing | gap

cs, cs2, lab, pap, gr, gr2, ink, pen, bgg, tx, dim, lnk: #3f4a3c ~ #2f382d ~ #eef0e6 ~ #f7fbf3 ~ #cfe3cb ~ #a5cba0 ~ #27332a ~ #c22f1f ~ #e6e9e1 ~ #23291f ~ #5a6355 ~ #8f2c12 | #39485a ~ #2a3644 ~ #e9eef3 ~ #fdf9f4 ~ #f2d9cd ~ #e2b39d ~ #2b2a33 ~ #1f4fa8 ~ #e2e6ea ~ #1f262d ~ #56616c ~ #1b4b94 | #54483a ~ #40372c ~ #f3eee4 ~ #f6fafc ~ #cddfea ~ #9fc2d6 ~ #28323a ~ #b3246b ~ #e9e6e0 ~ #2a251e ~ #645c50 ~ #8f1d58
lost: #e9b8a8 | #f0c4b0 | #e6b6bf
sans: "Helvetica Neue", Helvetica, Arial, sans-serif | Helvetica, "Liberation Sans", Arial, sans-serif | "DIN Alternate", "Helvetica Neue", Bahnschrift, sans-serif
fs: 16 | 17
hs: 32..40
wide: 980..1060
ph: 250..290

nod: 46..140
kb: 4..8
nig: 180..620
yrs: 3..8
wb1: 6..18

sub: Your browser asks this server one short question a second and draws how long the answer took. Dropouts show up as gaps. | One tiny request every second, one dot of ink for each answer. Leave it open and go and do something else. | A recorder for connections that are fine whenever somebody looks at them. | For the kind of fault that is gone by the time support picks up the phone.
go: Start | Start the paper | Start recording
halt: Stop | Stop the paper | Pause
nojs: The recorder needs JavaScript. The traces below show what it would draw. | Without JavaScript there is no pen. Some finished traces are shown below.
n.a: Typical | Middle value | Usual
n.b: Worst | Slowest | Longest
n.c: No answer | Lost | Unanswered
n.d: Running | Time | On paper
idle: Nothing on paper yet. | The paper is empty. | Press start and give it a minute.
ok: Steady so far. | Nothing to complain about. | Clean so far.
jit: Uneven: every now and then an answer takes several times longer than usual. That is often Wi-Fi or a full upload. | The line answers, but not evenly. Try again over a cable before blaming the provider.
bad: There are gaps. If they also appear over a cable, this is something to show your provider. | Some questions went unanswered. Note the times: they matter more than the number.
off: This device has no connection at all right now. | The browser says it is offline.
hid: The tab was in the background, so the browser slowed the pen down. Keep it visible for an honest trace. | Background tabs are slowed down by the browser. For a full trace, leave this one in front.
pri: Everything stays in this tab. Closing it throws the paper away. | The trace is kept in this tab only and is gone when you close it. | Nothing is saved anywhere. Take a screenshot if you need the trace.

t.long: The overnight version | When a minute is not enough | Longer tests
l1: A browser tab can only ask small questions. For real faults a small program sends a steady stream both ways, {{kb}} Mbit/s up and {{kb}} down, from evening to morning, and writes down every packet that goes missing. | Some faults only show under load. For those we use a little program that keeps {{kb}} Mbit/s going in each direction all night and counts what does not arrive. | The serious test is a constant stream: {{kb}} Mbit/s to us, {{kb}} back, for ten hours. It hardly shows on a modern line, and every dropout is timed to the millisecond.
l2: {{nod}} households run it at the moment. That is {{calc.1 ( nod * kb * 450 + 5000 ) / 10000}} TB a day in, the same out, and nearly all of it from eight in the evening until breakfast. | On an ordinary night {{nod}} of them are connected at once. In total {{calc.1 ( nod * kb * 450 + 5000 ) / 10000}} TB arrives every day and as much goes back. | About {{nod}} are running tonight, which adds up to {{calc.1 ( nod * kb * 450 + 5000 ) / 10000}} TB a day each way.
l3: The program is for people whose fault we are already looking at, because each test occupies the line for a night. Ask whoever sent you here for a name to start it with. | We hand it out one at a time, to people who have tried the page above over a cable and still see gaps. The person who pointed you here can do that. | It is not a public download: two hundred curious people would fill the line and ruin the measurement for the rest.
t.read: How to read a trace | What the shapes mean | Reading the paper
back: Back to the recorder | Back to the paper | To the recorder
foot: Last changed {{date touched}}. | Page from {{date touched}}. | Revised {{date touched}}.

x1, y1: A flat line ~ Healthy. The height only says how far away you are; the evenness is what matters. | Flat and thin ~ Nothing wrong. Distance makes it higher, not rougher.
x2, y2: Regular teeth ~ Something takes its turn every few seconds. Usually Wi-Fi: the device looks around for other networks, and your answer waits. | Teeth at even distances ~ A device that saves power or scans for networks. Move to a cable and they vanish.
x3, y3: A slow hill ~ The line is full. Somebody is uploading, and your question queues behind a holiday video. | A hill that lasts minutes ~ A queue. Uploads fill it first, because that direction is the narrow one.
x4, y4: Single gaps ~ One lost question an hour is normal. One a minute is not. | A gap here and there ~ Radio links lose a few. On a cable there should be next to none.
x5, y5: A long gap ~ The connection was gone and came back. Write down the time and compare it with the lamp on the modem. | One wide gap ~ A real outage. If it comes back at the same hour every night, tell your provider the hour.
z1: Test over a cable first. Half of all bad lines turn out to be a good line behind a wall. | Start with a cable between the computer and the router. It rules out half of all causes in five minutes.
z2: Then let it run through the evening. Faults that depend on the neighbours appear between eight and eleven. | After that, give it an evening. Crowded lines behave well at noon.
z3: With a trace that shows three gaps at known times, a provider can look at its own side. With "it is slow" it cannot. | Providers react to times. Three gaps with the minute next to them are worth more than any average.
e.h: No answer | A gap in the paper | Nothing came back
e1: The server is fine, but this page does not exist. | The question arrived. There just is no page under this address. | One unanswered question. The address is probably wrong.

@@ part hd
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="icon" href="/{{ico}}.svg" type="image/svg+xml">
<link rel="stylesheet" href="/{{css}}.css">
@@ file index.html
{{hd}}
<title>{{ttl}}</title>
<meta name="description" content="{{sub}}">
<script src="/{{js}}.js" defer></script>
</head>
<body>
<div class="{{r.wide}}"><div>
<h1>{{title}}</h1>
<p>{{sub}}</p>
<div class="{{r.pap}}"><canvas id="{{r.can}}" hidden></canvas><noscript><p>{{nojs}}</p></noscript></div>
<div class="{{r.bar}}" id="{{r.bar}}" hidden><button type="button">{{go}}</button>
<dl class="{{r.num}}"><div><dt>{{n.a}}</dt><dd>-</dd></div><div><dt>{{n.b}}</dt><dd>-</dd></div><div><dt>{{n.c}}</dt><dd>0</dd></div><div><dt>{{n.d}}</dt><dd>0:00</dd></div></dl></div>
</div></div>
<main class="{{r.txt}}">
<p id="{{r.say}}" class="{{r.say}}" aria-live="polite" hidden>{{idle}}</p>
<div>
<section class="{{r.col}}"><h2>{{t.long}}</h2>
<p>{{l1}}</p>
<p>{{l2}}</p>
<p>{{l3}}</p></section>
<section class="{{r.col}}"><h2>{{t.read}}</h2>
<ul class="{{r.ex}}">
{{for i 3}}<li>{{shape}}<b>{{x[i]}}</b> {{y[i]}}</li>
{{end i}}</ul>
<p><a href="/{{how}}.html">{{more}}</a></p></section>
</div>
<p>{{pri}}</p>
<footer class="{{r.end}}"><p>{{foot}}</p></footer>
</main>
</body>
</html>
@@ words
more: All five shapes, and what to do about them | The other shapes, and what to try | More shapes and some advice
@@ part shape
<svg viewBox="0 0 120 44" aria-hidden="true"><path fill="{{pap}}" d="M0 0h120v44H0z"/><path stroke="{{gr}}" d="M0 11.500h120M0 22.500h120M0 33.500h120M20.500 0v44M40.500 0v44M60.500 0v44M80.500 0v44M100.500 0v44"/><path fill="none" stroke="{{pen}}" stroke-width="1.6" d="{{sh[i]}}"/></svg>
@@ words
sh1: M0 32l6-1 6 1 6-1 6 1 6 0 6-1 6 1 6-1 6 1 6 0 6-1 6 1 6-1 6 1 6-1 6 1 6 0 6-1 6 1 6-1
sh2: M0 34l16 0 2-22 2 22 18 0 2-20 2 20 18 0 2-23 2 23 18 0 2-21 2 21 18 0 2-22 2 22 12 0
sh3: M0 34l14 0 10-4 10-8 10-7 12-5 14-1 12 2 10 6 10 8 8 7 10 2
sh4: M0 33l24-1M29 33l38-1M72 32l20 1M97 33l23 0
sh5: M0 33l12-1 12 1 10-1M84 32l12 1 12-1 12 1
@@ file {{how}}.html
{{hd}}
<title>{{t.read}} - {{title}}</title>
</head>
<body>
<main class="{{r.txt}}">
<h1>{{t.read}}</h1>
<ul class="{{r.ex}}">
{{for i 5}}<li>{{shape}}<b>{{x[i]}}</b> {{y[i]}}</li>
{{end i}}</ul>
<p>{{z1}}</p>
<p>{{z2}}</p>
<p>{{z3}}</p>
<p><a href="/">{{back}}</a></p>
<footer class="{{r.end}}"><p>{{foot}}</p></footer>
</main>
</body>
</html>
@@ file {{tick}}.txt
{{okk}}
@@ words
okk: ok | 1 | .
@@ file 404.html
{{hd}}
<title>{{e.h}}</title>
</head>
<body>
<div class="{{r.wide}}"><div><h1>{{e.h}}</h1>
<div class="{{r.pap}}"><svg viewBox="0 0 960 120" aria-hidden="true"><path fill="none" stroke="{{pen}}" stroke-width="2" d="M0 86{{for i 24}}l16-{{ea#i}} 0 {{ea#i}}{{end i}}M620 86{{for i 20}}l16-{{ea#i}} 0 {{ea#i}}{{end i}}"/></svg></div>
<p>{{e1}} <a href="/">{{back}}</a></p></div></div>
</body>
</html>
@@ words
ea: 1..7
@@ file {{ico}}.svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect width="32" height="32" rx="{{ir}}" fill="{{cs}}"/><path fill="{{pap}}" d="M4 7h24v18H4z"/><path fill="none" stroke="{{pen}}" stroke-width="2" d="M4 20h7l3-9 3 9h3M24 20h4"/></svg>
@@ words
ir: 2..6
@@ file robots.txt
User-agent: *
Disallow: /{{tick}}.txt
@@ part cl
*{box-sizing:border-box}
body{margin:0;background:{{bg2}};color:{{tx}};font:{{fs}}px/1.55 {{sans}}}
@@ part cl
.{{r.wide}}{background:{{cs}};color:{{lab}};border-bottom:10px solid {{cs2}}}
.{{r.wide}}>div{max-width:{{xy wide + 48}}px;margin:0 auto;padding:24px 24px 20px}
.{{r.wide}} a{color:inherit}
@@ part cl
h1{font-size:{{hs}}px;line-height:1.12;font-weight:700;margin:0 0 6px;letter-spacing:-.01em}
h2{font-size:{{h2}}px;line-height:1.25;margin:0 0 8px}
p{margin:0 0 12px;max-width:42em}
a{color:{{lnk}}}
a:focus-visible,button:focus-visible{outline:3px solid {{lost}};outline-offset:2px}
@@ part cl
.{{r.pap}}{margin:16px 0;background:linear-gradient({{gr2}} 1px,transparent 1px) 0 -1px/100% 50px,linear-gradient(90deg,{{gr2}} 1px,transparent 1px) -1px 0/60px 100%,linear-gradient({{gr}} 1px,transparent 1px) 0 -1px/100% 10px,linear-gradient(90deg,{{gr}} 1px,transparent 1px) -1px 0/12px 100%,{{pap}};color:{{ink}};border:6px solid {{cs2}};border-width:6px 0}
.{{r.pap}} canvas{display:block;width:100%;height:{{ph}}px}
.{{r.pap}} canvas[hidden]{display:none}
.{{r.pap}} svg{display:block;width:100%}
.{{r.pap}} p{margin:0;padding:40px 20px}
@@ part cl
.{{r.bar}}{display:flex;gap:16px 40px;align-items:center;flex-wrap:wrap}
.{{r.bar}}[hidden]{display:none}
.{{r.bar}} button{font:700 1.1em {{sans}};min-width:150px;padding:12px 22px;border:0;border-radius:{{br}}px;background:{{lab}};color:{{cs2}};cursor:pointer;box-shadow:0 4px 0 {{cs2}}}
.{{r.bar}} button:active{transform:translateY(3px);box-shadow:0 1px 0 {{cs2}}}
.{{r.num}}{display:flex;flex-wrap:wrap;gap:8px 36px;margin:0}
.{{r.num}} dt{font-size:.85em;opacity:.85}
.{{r.num}} dd{margin:0;font-size:1.5em;line-height:1.2;font-variant-numeric:tabular-nums}
@@ part cl
.{{r.txt}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:22px 24px 20px}
.{{r.txt}}>div{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:20px 52px;margin:14px 0}
.{{r.say}}{font-size:1.15em;min-height:3em}
.{{r.end}}{color:{{dim}};font-size:.92em}
@@ part cl
.{{r.ex}}{list-style:none;margin:0 0 14px;padding:0}
.{{r.ex}} li{margin:0 0 14px;min-height:54px;padding-left:142px;position:relative;max-width:44em}
.{{r.ex}} svg{position:absolute;left:0;top:3px;width:120px;border:1px solid {{gr2}}}
.{{r.ex}} b{display:block}
@@ words
bg2: #e9ebe5 | #e4e8ec | #eceae6
h2: 19..22
br: 3 | 5 | 8
@@ file {{css}}.css
{{for i 7}}{{cl#i}}
{{end i}}@media (max-width:760px){
.{{r.wide}}>div{padding:18px 16px}
h1{font-size:{{hm}}px}
.{{r.pap}} canvas{height:210px}
.{{r.bar}} button{width:100%}
.{{r.num}}{gap:8px 24px}
.{{r.txt}}{padding:18px 16px}
.{{r.txt}}>div{grid-template-columns:minmax(0,1fr)}
}
@@ words
hm: 27..31
@@ file {{js}}.js
(function () {
  var paper = document.getElementById('{{r.can}}'), pen = paper.getContext('2d'), bar = document.getElementById('{{r.bar}}'), button = bar.querySelector('button'), out = bar.querySelectorAll('dd'), said = document.getElementById('{{r.say}}');
  var marks = [], lost = 0, total = 0, since = 0, spent = 0, timer, next, running = false, slowed = false, STEP = 12, WAIT = 4000, W, H, K;

  function size() { K = window.devicePixelRatio || 1; W = paper.clientWidth; H = paper.clientHeight; paper.width = W * K; paper.height = H * K; draw(); }
  function median(a) { var b = a.slice().sort(function (x, y) { return x - y; }); return b.length ? b[b.length >> 1] : 0; }
  function answers() { return marks.filter(function (m) { return m.ms; }).map(function (m) { return m.ms; }); }
  function time(s) { var h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, x = Math.floor(s % 60); return (h ? h + ':' + (m < 10 ? '0' : '') : '') + m + ':' + (x < 10 ? '0' : '') + x; }
  function draw() {
    var room = Math.floor((W - 46) / STEP), seen = marks.slice(-room), ms = seen.map(function (m) { return m.ms || 0; }), top = Math.max.apply(0, ms.concat(40)), full = [50, 100, 200, 400, 800, 1600, 4000].find(function (x) { return x >= top * 1.1; }) || 4000, last = null, i, x, y;
    pen.setTransform(K, 0, 0, K, 0, 0); pen.clearRect(0, 0, W, H);
    pen.font = '12px ' + getComputedStyle(document.body).fontFamily; pen.fillStyle = '{{ink}}';
    for (i = 1; i < 5; i++) pen.fillText(Math.round(full * i / 5) + (i === 4 ? ' ms' : ''), 4, H - H * i / 5 - 3);
    seen.forEach(function (m, i) { if (m.ms === 0) { pen.fillStyle = '{{lost}}'; pen.fillRect(46 + i * STEP - STEP / 2, 0, STEP, H); } });
    pen.fillStyle = '{{ink}}';
    seen.forEach(function (m, i) { if (m.at.getSeconds() === 0 || i === 0 && seen.length < 20) pen.fillText(m.at.toTimeString().slice(0, m.at.getSeconds() ? 8 : 5), 48 + i * STEP, 13); });
    pen.strokeStyle = '{{pen}}'; pen.lineWidth = 1.8; pen.lineJoin = 'round'; pen.beginPath();
    for (i = 0; i < seen.length; i++) { if (!seen[i].ms) { last = null; continue; } x = 46 + i * STEP; y = H - Math.min(1, seen[i].ms / full) * H; if (last === null) { pen.moveTo(x - .1, y); pen.lineTo(x, y); } else pen.lineTo(x, y); last = y; }
    pen.stroke();
  }
  function tell() {
    var a = answers(), m = median(a), worst = a.length ? Math.max.apply(0, a) : 0, rough = a.filter(function (x) { return x > m * 3 + 30; }).length;
    out[0].textContent = a.length ? Math.round(m) + ' ms' : '-'; out[1].textContent = a.length ? Math.round(worst) + ' ms' : '-';
    out[2].textContent = lost + ' of ' + total; out[3].textContent = time(spent + (running ? (Date.now() - since) / 1000 : 0));
    said.textContent = total < 5 ? '{{idle}}' : navigator.onLine === false && !marks[marks.length - 1].ms ? '{{off}}' : slowed ? '{{hid}}' : lost > 1 && lost / total > .004 ? '{{bad}}' : rough > 2 && rough / total > .03 ? '{{jit}}' : '{{ok}}';
  }
  function ask() {
    var mark = {at: new Date(), ms: null}, began = performance.now(), stop = new AbortController(), late = setTimeout(function () { stop.abort(); }, WAIT);
    function done(ms) { clearTimeout(late); if (mark.ms !== null || !running && ms === 0) { return; } mark.ms = ms; total++; if (!ms) lost++; marks.push(mark); if (marks.length > 43200) marks.shift(); draw(); tell(); }
    fetch('/{{tick}}.txt', {cache: 'no-store', signal: stop.signal}).then(function (r) { if (!r.ok) throw r; done(Math.max(.5, performance.now() - began)); }).catch(function () { done(0); });
    var now = Date.now(); next += 1000; if (now - next > 1500) { slowed = document.hidden; next = now + 1000; }
    timer = setTimeout(ask, Math.max(0, next - now));
  }
  button.addEventListener('click', function () {
    running = !running; button.textContent = running ? '{{halt}}' : '{{go}}';
    if (running) { since = Date.now(); next = Date.now(); ask(); } else { clearTimeout(timer); spent += (Date.now() - since) / 1000; }
    tell();
  });
  document.addEventListener('visibilitychange', function () { if (!document.hidden) setTimeout(function () { slowed = false; }, 20000); });
  window.addEventListener('resize', size);
  paper.hidden = false; bar.hidden = false; said.hidden = false; size(); tell();
})();
