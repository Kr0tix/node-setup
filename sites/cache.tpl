@@ words
title: Already built | The warm shelf | Someone else compiled it | Second helpings | Built last night | No fans spinning | The long compile | Kept warm | Built once | Leftovers
ttl: {{title}} | {{title}}: a shared binary cache | {{title}}. Nix builds for about a hundred machines | {{title}} — binary cache | Binary cache: {{title}} | {{title}}, a cache for slow laptops
touched: 4..40
dateform: %-d %B %Y | %B %-d, %Y | %-d %b %Y
point: .

css: shelf | look | plain
js: blocks | sizes | fill
ico: jar | crate | stack
faq: questions | notes | how-it-runs
kn: warm-shelf | prebuilt | leftovers | nightly | pantry | long-compile | spare-heat
lk: A | E | I | M | Q | U | Y | c | g | k | o | s | w | 0 | 4 | 8

q.map: blocks | disk | shelves
q.row: run | level | tier
q.say: about | detail | caption
q.set: setup | client | config
q.day: day | flows | counts
q.two: pair | halves | beside
q.end: end | foot | tail
q.qa: answers | notes | asked
q.top: top | intro | lead
q.on: on | open | picked

bg, ink, dim, link, rule, code: #f3f4f1 ~ #20241f ~ #5c6459 ~ #1a5c4c ~ #c9cec4 ~ #e4e8e0 | #f4f3f6 ~ #24212b ~ #615c6c ~ #5a3596 ~ #cfcad8 ~ #e7e4ed | #f1f4f6 ~ #1c242a ~ #566169 ~ #0f5787 ~ #c4ced5 ~ #e1e8ed
s1, s2, s3, s4, s5, s6, s7, s8: #1f4e5f ~ #2f6f73 ~ #467b6e ~ #60794e ~ #8c6e31 ~ #a56139 ~ #8a4450 ~ #5c4a72 | #6b3e26 ~ #8f5a2b ~ #916c30 ~ #70773f ~ #4f7a5a ~ #2f6b72 ~ #375a84 ~ #544a80 | #37415f ~ #4a5f86 ~ #4a788a ~ #4f7a6a ~ #6e7641 ~ #906c35 ~ #a95f45 ~ #87455f
head: "Gill Sans", "Gill Sans MT", "Trebuchet MS", Candara, sans-serif | Optima, Candara, "Gill Sans MT", "Noto Sans", sans-serif | "Lucida Grande", "Lucida Sans Unicode", "DejaVu Sans", sans-serif
mono: Menlo, Consolas, "DejaVu Sans Mono", monospace | Consolas, "Liberation Mono", Menlo, monospace | "Lucida Console", Monaco, "DejaVu Sans Mono", monospace
fs: 16 | 17
hs: 38..46
wide: 980..1060

mach: 72..140
bld: 3..6
tb: 24..61
seed: 100..99000
hit: 91..97
out: 21..48
inn: 6..14
keep: 45..90
yrs: 3..7
z1: 30..38
z2: 21..28
z3: 24..30
z4: 16..22
z5: 15..20
z6: 12..17
z7: 10..14
z8: 8..12
ho1: 9..16
ho2: 5..9
ho3: 4..8
ho4: 3..6
ho5: 2..5

sub: A binary cache for about a hundred Nix machines. What one of them compiles, the rest only download. | We compile the slow things once, at night, and hand out the results. | One shelf of finished builds, shared by people who got tired of hearing their laptops compile. | Browsers, kernels and toolchains, built overnight so that nobody has to build them twice.
say: The biggest things on the disk right now. Pick one. | What takes up the space. Tap a block for the details. | Drawn to size. Each block can be opened.
sayno: The biggest things on the disk, drawn to size. | What takes up the space, drawn to scale.
t.disk: What is on the shelf | The disk, to scale | What fills the disk
t.use: Using it | Pointing a machine at it | Client setup
u1: Add the address and the key, then rebuild. Order does not matter: each cache announces its own priority. | Two settings, then a rebuild. Nix asks every cache in the list and takes the first that has the path. | This goes into the system configuration. Without the key Nix ignores everything from here, which is what it should do.
u2: The same for a single command: | For trying it once, without changing anything: | On a machine that does not run NixOS:
t.day: A normal day | Traffic | In and out
d1: Out: {{calc.1 out}} TB. {{mach}} machines rebuild on a timer between one and five in the morning, and each of them fetches a few dozen gigabytes after a big update. | About {{calc.1 out}} TB leaves every day, nearly all of it at night, when {{mach}} machines upgrade themselves on a timer. | {{mach}} machines pull from here. Most upgrade at night, so {{calc.1 out}} TB goes out between midnight and breakfast.
d2: In: {{calc.1 inn}} TB. The {{bld}} builders push whatever they finish, debug symbols included, and a full rebuild keeps them uploading for hours. | {{calc.1 inn}} TB comes in from the builders. After a compiler update that is one connection per builder, open until morning. | The builders send {{calc.1 inn}} TB a day back here. When the C library changes they build everything again and the line stays full for two nights.
d3: {{hit}} of 100 requests find what they ask for. The rest get a 404, and Nix moves on to the next cache. | Hit rate over the last month: {{hit}} %. A miss is a plain 404, which is how Nix expects it. | Of 100 requests {{hit}} are hits. For the others this server says 404 and the client asks somewhere else.
t.who: Who it is for | Access | Can I use it
acc: The key is public, the bandwidth is not. Paths are served to the networks of the machines we know; everyone else sees a cache that never has anything. | It answers anyone, but it only finds things for machines on the list. From any other address every path is a miss and your builds go on as if we were not here. | You can add it, and it will do no harm: from unknown addresses every path comes back as a miss. To get hits, ask the person who told you about it to add your address.
t.faq: Questions people asked | How it is run | Notes on running it
back: Back to the shelf | Back | The front page
foot: Last change {{date touched}}. | Changed {{date touched}}. | This page is from {{date touched}}.

b1, w1: chromium ~ Takes most of a day on the fastest builder. Nobody should do this twice. | chromium ~ The reason this cache exists. | chromium ~ One build, most of a day, no excuses.
b2, w2: kernels ~ Nine configurations. Two of them boot only on one laptop each. | kernels ~ Ours have the drivers we need and little else. | kernels ~ Built for nine machines that all insist on being special.
b3, w3: llvm and clang ~ Three versions side by side, because something always needs the old one. | llvm and clang ~ Every graphics update pulls a fresh one in.
b4, w4: debug symbols ~ Seldom used, never deleted in time. | debug symbols ~ Half the upload and a hundredth of the downloads.
b5, w5: texlive ~ One person uses it. It is a very large person. | texlive ~ The full scheme. Somebody needed one font.
b6, w6: rust toolchains ~ Nightly means nightly. | rust toolchains ~ A new one every night, pinned for a month.
b7, w7: webkitgtk ~ Six hours for a mail window. | webkitgtk ~ Small on disk, terrible to build.
b8, w8: games ~ Open-source ones, with their artwork. The artwork does not compress. | games ~ Data files mostly. They never change, so they never get rebuilt.

c1, a1: What happens when this server is down? ~ Nix waits five seconds, prints a warning and builds the thing itself. Set connect-timeout if five seconds annoy you. | Is it a problem if you go offline? ~ No. Clients give up after the connect timeout and compile, exactly as they did before.
c2, a2: How long are paths kept? ~ {{keep}} days after the last download. Things that are still referenced by a running system stay longer, because its owner keeps asking for them. | When do you delete? ~ When nobody has asked for a path in {{keep}} days. The disk holds {{tb}} TB and is always nearly full.
c3, a3: Who can push? ~ Only the builders. Builds from laptops are not accepted, not even good ones: a signature should mean one thing. | Can I upload my own builds? ~ No. Everything here comes from {{bld}} builders with the same setup, and that is the only reason to trust the key.
c4, a4: Why not use a hosted cache? ~ We did. Then somebody enabled debug symbols. | Why run this yourselves? ~ Cost, mostly. {{calc.1 out}} TB a day is cheap on a flat line and not cheap anywhere else.
c5, a5: Is it compressed? ~ Yes, with zstd. The saving over xz is negative on disk and enormous in waiting. | xz or zstd? ~ zstd. Files are a tenth larger and unpack several times faster, and on a fast line that is what you notice.
c6, a6: Does it work over IPv6? ~ Yes, and most of the night traffic does. | How many connections does it take? ~ As many as Nix opens, which is 25 per machine unless you changed it. They stay open for the whole upgrade.
e.h: Cache miss | Not on the shelf | Never built here
e1: There is no such path. If Nix sent you here, this is normal: it will try the next cache or build it. | Nothing under this name. For a build tool that is an ordinary answer; for a person it is a wrong link. | We never built this, or it was deleted after {{keep}} quiet days.

@@ part hd
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="stylesheet" href="/{{css}}.css">
<link rel="icon" href="/{{ico}}.svg" type="image/svg+xml">
@@ file index.html
{{hd}}
<title>{{ttl}}</title>
<meta name="description" content="{{sub}}">
<script src="/{{js}}.js" defer></script>
</head>
<body>
<header class="{{q.top}}"><h1>{{title}}</h1>
<p>{{sub}}</p></header>
<h2>{{t.disk}}</h2>
<div class="{{q.map}}" id="{{q.map}}">
<div class="{{q.row}}" style="flex-grow:{{xy z1 + z2 + z3}}">{{for i 3}}<div style="flex-grow:{{z[i]}};background:{{s[i]}}"><b>{{b[i]}}</b> <span>{{calc.1 ( z[i] * tb * 4 + 50 ) / 100}} TB</span></div>{{end i}}</div>
<div class="{{q.row}}" style="flex-grow:{{xy z4 + z5 + z6 + z7 + z8}}">{{for i 5}}{{let k i + 3}}<div style="flex-grow:{{z[k]}};background:{{s[k]}}"><b>{{b[k]}}</b> <span>{{calc.1 ( z[k] * tb * 4 + 50 ) / 100}} TB</span></div>{{end i}}</div>
</div>
<p id="{{q.say}}" aria-live="polite">{{sayno}}</p>
<div class="{{q.two}}">
<section><h2>{{t.use}}</h2>
<p>{{u1}}</p>
<pre class="{{q.set}}"><code>nix.settings = {
  extra-substituters = [
    "https://<i>HOST</i>"
  ];
  extra-trusted-public-keys = [
    "{{key}}"
  ];
};</code></pre>
<p>{{u2}}</p>
<pre class="{{q.set}}"><code>nix build .#thing \
  --extra-substituters https://<i>HOST</i> \
  --extra-trusted-public-keys \
  {{key}}</code></pre></section>
<section><h2>{{t.day}}</h2>
<p>{{d1}}</p>
<p>{{d2}}</p>
<p>{{d3}}</p>
<h2>{{t.who}}</h2>
<p>{{acc}}</p>
<p><a href="/{{faq}}.html">{{t.faq}}</a></p></section>
</div>
<footer class="{{q.end}}"><p>{{foot}} <a href="/nix-cache-info">nix-cache-info</a></p></footer>
</body>
</html>
@@ words
key: {{kn}}-1:{{letters 42 pub}}{{lk}}=
@@ file nix-cache-info
StoreDir: /nix/store
WantMassQuery: 1
Priority: {{prio}}
@@ words
prio: 30..48
@@ file {{faq}}.html
{{hd}}
<title>{{t.faq}} - {{title}}</title>
</head>
<body>
<header class="{{q.top}}"><h1>{{t.faq}}</h1></header>
<dl class="{{q.qa}}">
{{for i 6}}<dt>{{qq#i}}</dt><dd>{{aa#i}}</dd>
{{end i}}</dl>
<p><a href="/">{{back}}</a></p>
<footer class="{{q.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ words
qq, aa: {{c1}} ~ {{a1}} | {{c2}} ~ {{a2}} | {{c3}} ~ {{a3}} | {{c4}} ~ {{a4}} | {{c5}} ~ {{a5}} | {{c6}} ~ {{a6}}
@@ file 404.html
{{hd}}
<title>{{e.h}}</title>
</head>
<body>
<header class="{{q.top}}"><h1>{{e.h}}</h1>
<p>{{e1}}</p>
<p><a href="/">{{back}}</a></p></header>
</body>
</html>
@@ file {{ico}}.svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><path fill="{{s1}}" d="M2 3h{{xy iz}}v16H2z"/><path fill="{{s5}}" d="M{{xy iz + 3}} 3h{{xy 27 - iz}}v16h-{{xy 27 - iz}}z"/><path fill="{{s3}}" d="M2 20h10v9H2z"/><path fill="{{s7}}" d="M13 20h17v9H13z"/></svg>
@@ words
iz: 12..18
@@ file robots.txt
User-agent: *
Disallow: /*.narinfo
Disallow: /nar/
@@ part ls
*{box-sizing:border-box}
body{margin:0 auto;max-width:{{xy wide + 48}}px;padding:30px 24px 26px;background:{{bg}};color:{{ink}};font:{{fs}}px/1.55 {{head}}}
@@ part ls
h1{font-size:{{hs}}px;line-height:1.1;font-weight:400;margin:0 0 8px}
h2{font-size:{{h22}}px;line-height:1.25;font-weight:700;margin:0 0 8px}
p{margin:0 0 12px;max-width:40em}
p+h2{margin-top:26px}
a{color:{{link}}}
a:focus-visible,[tabindex]:focus-visible{outline:3px solid {{s5}};outline-offset:2px}
.{{q.top}}{margin-bottom:28px}
.{{q.top}} p{font-size:1.1em}
@@ part ls
.{{q.map}}{display:flex;flex-direction:column;gap:3px;height:{{mh}}px}
.{{q.row}}{display:flex;gap:3px;flex-basis:0;min-height:0}
.{{q.row}}>div{flex-basis:0;min-width:0;overflow:hidden;color:#fff;padding:9px 12px;line-height:1.3}
.{{q.row}} b,.{{q.row}} span{display:block}
.{{q.row}} span{font-size:.9em}
.{{q.row}} [tabindex]{cursor:pointer}
.{{q.row}} .{{q.on}}{box-shadow:inset 0 0 0 4px {{ink}}}
#{{q.say}}{min-height:3.200em;margin:12px 0 22px}
@@ part ls
.{{q.two}}{display:grid;grid-template-columns:minmax(0,1.15fr) minmax(0,1fr);gap:20px 48px}
.{{q.set}}{margin:0 0 16px;padding:12px 14px;background:{{code}};border-left:4px solid {{s2}};overflow-x:auto;font:{{fm}}px/1.5 {{mono}}}
.{{q.set}} code{font:inherit}
.{{q.set}} i{font-style:normal}
@@ part ls
.{{q.qa}}{max-width:44em;margin:0 0 24px}
.{{q.qa}} dt{font-weight:700;margin-bottom:3px}
.{{q.qa}} dd{margin:0 0 18px}
.{{q.end}}{margin-top:22px;border-top:1px solid {{rule}};padding-top:10px;color:{{dim}};font-size:.92em}
@@ words
h22: 20..23
mm: 600..660
mh: 290..350
fm: 13 | 14
@@ file {{css}}.css
{{for i 5}}{{ls#i}}
{{end i}}@media (max-width:760px){
body{padding:20px 16px}
h1{font-size:{{hm}}px}
.{{q.map}}{height:{{mm}}px}
.{{q.row}}{flex-direction:column}
.{{q.row}}>div{min-height:0;padding:6px 12px}
.{{q.row}} b,.{{q.row}} span{display:inline}
.{{q.two}}{grid-template-columns:minmax(0,1fr)}
.{{q.set}}{font-size:12.500px}
}
@@ words
hm: 31..35
@@ file {{js}}.js
(function () {
  var host = location.host, shelf = document.getElementById('{{q.map}}'), said = document.getElementById('{{q.say}}'), DAY = 864e5, seed = {{seed}};
  var more = [{{for i 7}}'{{w[i]}}', {{end i}}'{{w8}}'], hours = [{{ho1}}, {{ho2}}, {{ho3}}, .4, {{ho4}}, {{ho5}}, 6, .5];
  document.querySelectorAll('.{{q.set}} i').forEach(function (x) { x.textContent = host; });
  function ago(t) { var h = (Date.now() - t) / 36e5; return h < 1.5 ? 'an hour ago' : h < 20 ? Math.round(h) + ' hours ago' : h < 40 ? 'yesterday' : Math.round(h / 24) + ' days ago'; }
  function show(block, i) {
    var old = shelf.querySelector('.{{q.on}}'), every = (3 + (seed * (i + 3)) % 9) * DAY, built = Date.now() - (Date.now() + seed * 1e6 * (i + 1)) % every;
    if (old) old.classList.remove('{{q.on}}');
    block.classList.add('{{q.on}}');
    said.textContent = more[i] + ' Last built ' + ago(built) + (hours[i] >= 1 ? ', ' + hours[i] + ' hours on all cores.' : ', in a few minutes.');
  }
  shelf.querySelectorAll('.{{q.row}} > div').forEach(function (block, i) {
    block.tabIndex = 0; block.setAttribute('role', 'button');
    block.addEventListener('click', function () { show(block, i); });
    block.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); show(block, i); } });
  });
  said.textContent = '{{say}}';
})();
