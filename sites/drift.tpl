@@ words
title: Where the boots went | Flotsam arithmetic | The long way ashore | Lost overboard | What the tide owes us | Backwards from the beach | Adrift since March | Twelve hundred bottles | Slow post | Everything floats somewhere
ttl: {{title}} | {{title}}: working out where beach finds set out from | {{title}}. Ocean drift, calculated at home | {{title}} — drift paths for things found on beaches | Home computers and ocean currents: {{title}}
touched: 7..65
dateform: %-d %B %Y | %B %-d, %Y | %-d %b %Y
point: .

css: shore | tide | sand
js: basin | floats | swell
ico: buoy | bottle | boot
ab: how-a-path-is-made | from-find-to-path | paths

o.sea: sea | water | pond
o.can: floats | chart | map
o.say: log | told | report
o.key: deck | keys | rail
o.top: mast | bow | head
o.sub: under | lead | about
o.fin: finds | catch | things
o.duo: pair | halves | hull
o.end: keel | wake | stern
o.num: days | count | miles

bg, in, pal, lin, rul, acc, sea1, sea2, cur: #f2f1ec ~ #1d2b30 ~ #59676a ~ #0f5f73 ~ #cfd3cc ~ #0f5f73 ~ #bfe0dc ~ #a4cfcc ~ #4d8d90 | #eef2f1 ~ #22282e ~ #5b666d ~ #1d4f86 ~ #c9d2d4 ~ #1d4f86 ~ #c3dced ~ #a6c8e0 ~ #557fa6 | #f4f1ee ~ #2b2622 ~ #6a6059 ~ #22664b ~ #d8d0c8 ~ #22664b ~ #c9e3d0 ~ #aed2ba ~ #55906e
i1, i2, i3, i4, i5: #c8321f ~ #7a2a8c ~ #12324f ~ #b3590a ~ #a3195b | #b5261e ~ #3b2f8f ~ #0c4a3e ~ #a34e00 ~ #8c1f6a
fam: "Trebuchet MS", "Lucida Grande", "Lucida Sans Unicode", "Fira Sans", sans-serif | "Gill Sans", "Gill Sans MT", "Trebuchet MS", Calibri, sans-serif | Candara, "Trebuchet MS", "Gill Sans", Optima, sans-serif
fs: 16 | 17
hs: 44..56
wide: 1000..1080

kom: 420..960
uni: 4..6
umb: 380..520
bmb: 110..190
fld: 70..130
yrs: 3..9
amp: 26..32
eps: 35..45
turn: 1 | -1
vrem: 50..60

sub: Somebody finds a boot on a beach. We calculate where it may have fallen in, several hundred thousand times, and see which places keep coming up. | Things wash ashore. {{kom}} home computers work out, night after night, where they set off. | A find on the beach, a year of ocean currents and a lot of borrowed computers. Together they say roughly where it went into the water.
toy: This is a toy ocean with two currents that lean on each other. Click to drop a float. Two that start side by side can end up in different corners, which is why we calculate so many. | A practice ocean: two slow whirls and nothing else. Click anywhere to drop a float, then a second one next to it, and see how long they stay together. | Two currents, one basin, no wind. Click to throw something in. The real calculation is this, with wind, tides and forty layers of water.
nojs: The lines show the two currents. With JavaScript you can drop floats into them. | Without JavaScript the water stands still, but these are the currents.
b.two: Drop two together | Two, side by side | A pair
b.ten: Drop ten in a row | A line of ten | Ten in a line
b.clr: Empty the basin | Fish them out | Clear
j.day: Day | Simulated day
j.one: One float. | One float in the water.
j.fl: floats
j.nil: Nothing in the water. | The basin is empty.
j.gap: The first two started {{j0}} km apart and are now | Between the first two: {{j0}} km at the start, now

t.fin: On the table this week | Being traced now | Finds in progress
c1: Find
c2: Where it lay | Found
c3: Traced back | Days calculated
c.of: of
fo, fw, fd: Left work boot, size 45 ~ Sandy beach, after a westerly gale ~ 240 | Blue fish crate ~ Shingle below a cliff ~ 160 | Bottle with a letter, undated ~ Dunes, high above the tide line ~ 410 | Glass net float ~ Driftwood in a river mouth ~ 620 | Yellow toy digger ~ Harbour steps at low water ~ 120 | Half a lifebelt, name gone ~ Rocks above the tide line ~ 290 | Sea heart, a tropical seed ~ In weed on a sandy beach ~ 450 | Barrel lid with goose barnacles ~ Mud flat, half sunk ~ 310 | Mooring buoy, chain torn ~ South side of an island ~ 130 | Wooden hatch cover ~ Beach at the end of a fjord ~ 380 | Coconut, still sound ~ Shingle, between ropes ~ 520
pc: 12..88
stp: 4..9
fn: Every night each find goes a few days further back. Barnacles tell us when to stop: they grow about as fast everywhere. | The number grows by a few days each night. Where a path runs onto land, it is dropped and another one starts.

t.net: Who does the sums | Borrowed computers | Where the work goes
k1: Around ten in the evening the new ocean arrives: {{fld}} GB of currents, wind and waves for the whole globe. This server cuts it into pieces of {{umb}} MB. | Each evening the ocean models send their day, {{fld}} GB of it. It is cut up here into pieces of about {{umb}} MB, one patch of sea and one week each. | The raw material is a fresh ocean every evening: {{fld}} GB of currents and wind. We cut it into packets of {{umb}} MB.
k2: {{kom}} computers fetch {{uni}} pieces each, calculate while their owners sleep and send the paths back. On an average night {{calc.1 ( kom * uni * umb + 50000 ) / 100000}} TB goes out and {{calc kom * uni * bmb / 1000 + fld}} GB comes in. | Every one of the {{kom}} computers takes {{uni}} of them a night and returns its paths, which are smaller. That makes {{calc.1 ( kom * uni * umb + 50000 ) / 100000}} TB out and {{calc kom * uni * bmb / 1000 + fld}} GB in, mostly between eleven and seven. | They go to {{kom}} computers in spare rooms, {{uni}} pieces a night each, and come back as paths. In total {{calc.1 ( kom * uni * umb + 50000 ) / 100000}} TB leaves and {{calc kom * uni * bmb / 1000 + fld}} GB arrives, nearly all of it in the dark.
k3: The connections stay open all night, because a computer that finishes early asks for more. | A computer keeps its line open until morning and reports every few minutes, so that we notice when somebody closes the lid.
t.own: Found something? | Have you found a boot?
m1: Write down the day, the place and the side it was lying on, and take a picture with something for scale. Leave the barnacles on. Then give it to whoever told you about us; they know where it goes. | Photograph it before you wash it. Date, place and the barnacles matter more than the thing itself. Members pass finds on, so start with the one who sent you this page. | Please do not clean it. A photo with a coin for scale, the date and the stretch of beach are enough, and any member can hand it in.
m2: Computers are welcome in the same way. New ones join at the start of a month, because the first nights have to be checked by hand. | You can lend a computer as well. We add new ones a few at a time and compare their first results with an old hand's.
abl: How one path is made | From a boot to a path | How a path is calculated
back: Back to the basin | To the front page | Back to the finds
foot: {{yrs}} years of looking at the sea. Text from {{date touched}}. | Last changed on {{date touched}}. | Updated {{date touched}}.

a.h: How one path is made | From a boot to a path | One path, step by step
a0: The same four steps, a few hundred thousand times per find. | None of this is clever. There is just a great deal of it.
q1: Set it down where it was found | Start on the beach
q2: Run the water backwards | Turn the clock round
q3: Add the wind | Let the wind push
q4: Shake it a little | Add some luck
w1: The start is not a point but a few kilometres of coast and two or three days, since nobody was there when it landed. | Nobody saw it land. So every path starts somewhere else on the same stretch of coast, and up to three days earlier.
w2: The currents of that hour are read from the ocean model and the thing is moved half an hour against them. Then again, {{calc 48 * 240}} times for 240 days. | Half an hour at a time, against the current of that hour. For 240 days that makes {{calc 48 * 240}} steps.
w3: What sticks out of the water is pushed by the wind. How much depends on the shape, and it decides more than anything else whether a path is right. | Wind takes hold of everything above the surface. We tested that with real boots in a harbour, on a string.
w4: Small eddies are missing from every model. Each step gets a random nudge for them, and that is why no two paths are the same. | The model does not know the small whirls. A random push at every step stands in for them.
q5: How much wind a thing takes | The wind share
q6: Share of the wind speed | Of the wind speed
u1, v1: Boot, floating sole up ~ about 1 % | Boot, sole up ~ 1 %
u2, v2: Seed or net float ~ 1 to 2 % | Glass float, seeds ~ 1.5 %
u3, v3: Bottle, closed ~ 2 to 3 % | Closed bottle ~ 2.5 %
u4, v4: Empty crate ~ 3 to 4 % | Crate, empty ~ 3.5 %
a9: When all paths are in, we colour the places where many of them cross. Sometimes that is a harbour. Mostly it is a large patch of sea, and then the honest answer is that we do not know. | The result is a map with darker and lighter places. About one find in five ends at a shipping lane or a harbour, the rest in a shrug.

z.h: Drifted off | Not in this basin | Gone with the tide
z1: This page is not here. It may turn up on another coast. | Nothing at this address. The current must have taken it. | There is no such page, and we have looked along the whole beach.

@@ part hd
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="stylesheet" href="/{{css}}.css">
<link rel="icon" href="/{{ico}}.svg" type="image/svg+xml">
@@ words
lev: M494 250C494 283 496 314 492 350 488 387 492 444 468 468 444 492 387 488 350 492 314 496 283 494 250 494 217 494 186 496 150 492 113 488 56 492 32 468 8 444 12 387 8 350 4 314 6 283 6 250 6 217 4 186 8 150 12 113 8 56 32 32 56 8 113 12 150 8 186 4 217 6 250 6 283 6 314 4 350 8 387 12 444 8 468 32 492 56 488 113 492 150 496 186 494 217 494 250z | M484 250C484 282 487 312 481 346 475 379 471 426 449 449 426 471 379 475 346 481 312 487 282 484 250 484 218 484 188 487 154 481 121 475 74 471 51 449 29 426 25 379 19 346 13 312 16 282 16 250 16 218 13 188 19 154 25 121 29 74 51 51 74 29 121 25 154 19 188 13 218 16 250 16 282 16 312 13 346 19 379 25 426 29 449 51 471 74 475 121 481 154 487 188 484 218 484 250z | M473 250C473 280 474 310 468 340 461 371 454 411 432 432 411 454 371 461 340 468 310 474 280 473 250 473 220 473 190 474 160 468 129 461 89 454 68 432 46 411 39 371 32 340 26 310 27 280 27 250 27 220 26 190 32 160 39 129 46 89 68 68 89 46 129 39 160 32 190 26 220 27 250 27 280 27 310 26 340 32 371 39 411 46 432 68 454 89 461 129 468 160 474 190 473 220 473 250z | M460 250C460 278 460 306 453 334 446 362 437 397 417 417 397 437 362 446 334 453 306 460 278 460 250 460 222 460 194 460 166 453 138 446 103 437 83 417 63 397 54 362 47 334 40 306 40 278 40 250 40 222 40 194 47 166 54 138 63 103 83 83 103 63 138 54 166 47 194 40 222 40 250 40 278 40 306 40 334 47 362 54 397 63 417 83 437 103 446 138 453 166 460 194 460 222 460 250z | M445 250C445 276 444 302 437 328 430 353 419 383 401 401 383 419 353 430 328 437 302 444 276 445 250 445 224 445 198 444 172 437 147 430 117 419 99 401 81 383 70 353 63 328 56 302 55 276 55 250 55 224 56 198 63 172 70 147 81 117 99 99 117 81 147 70 172 63 198 56 224 55 250 55 276 55 302 56 328 63 353 70 383 81 401 99 419 117 430 147 437 172 444 198 445 224 445 250z | M429 250C429 274 428 298 421 321 414 344 403 369 386 386 369 403 344 414 321 421 298 428 274 429 250 429 226 429 202 428 179 421 156 414 131 403 114 386 97 369 86 344 79 321 72 298 71 274 71 250 71 226 72 202 79 179 86 156 97 131 114 114 131 97 156 86 179 79 202 72 226 71 250 71 274 71 298 72 321 79 344 86 369 97 386 114 403 131 414 156 421 179 428 202 429 226 429 250z | M413 250C413 271 411 294 404 314 398 334 387 357 372 372 357 387 334 398 314 404 294 411 271 413 250 413 229 413 206 411 186 404 166 398 143 387 128 372 113 357 102 334 96 314 89 294 87 271 87 250 87 229 89 206 96 186 102 166 113 143 128 128 143 113 166 102 186 96 206 89 229 87 250 87 271 87 294 89 314 96 334 102 357 113 372 128 387 143 398 166 404 186 411 206 413 229 413 250z | M396 250C396 269 394 289 387 307 381 325 371 344 357 357 344 371 325 381 307 387 289 394 269 396 250 396 231 396 211 394 193 387 175 381 156 371 143 357 129 344 119 325 113 307 106 289 104 269 104 250 104 231 106 211 113 193 119 175 129 156 143 143 156 129 175 119 193 113 211 106 231 104 250 104 269 104 289 106 307 113 325 119 344 129 357 143 371 156 381 175 387 193 394 211 396 231 396 250z | M377 250C377 266 374 284 369 299 363 315 354 331 342 342 331 354 315 363 299 369 284 374 266 377 250 377 234 377 216 374 201 369 185 363 169 354 158 342 146 331 137 315 131 299 126 284 123 266 123 250 123 234 126 216 131 201 137 185 146 169 158 158 169 146 185 137 201 131 216 126 234 123 250 123 266 123 284 126 299 131 315 137 331 146 342 158 354 169 363 185 369 201 374 216 377 234 377 250z | M358 250C358 264 355 279 350 292 345 305 338 318 328 328 318 338 305 345 292 350 279 355 264 358 250 358 236 358 221 355 208 350 195 345 182 338 172 328 162 318 155 305 150 292 145 279 142 264 142 250 142 236 145 221 150 208 155 195 162 182 172 172 182 162 195 155 208 150 221 145 236 142 250 142 264 142 279 145 292 150 305 155 318 162 328 172 338 182 345 195 350 208 355 221 358 236 358 250z | M335 250C335 261 333 273 329 283 325 293 319 303 311 311 303 319 293 325 283 329 273 333 261 335 250 335 239 335 227 333 217 329 207 325 197 319 189 311 181 303 175 293 171 283 167 273 165 261 165 250 165 239 167 227 171 217 175 207 181 197 189 189 197 181 207 175 217 171 227 167 239 165 250 165 261 165 273 167 283 171 293 175 303 181 311 189 319 197 325 207 329 217 333 227 335 239 335 250z | M310 250C310 258 308 266 306 273 303 280 298 287 293 293 287 298 280 303 273 306 266 308 258 310 250 310 242 310 234 308 227 306 220 303 213 298 207 293 202 287 197 280 194 273 192 266 190 258 190 250 190 242 192 234 194 227 197 220 202 213 207 207 213 202 220 197 227 194 234 192 242 190 250 190 258 190 266 192 273 194 280 197 287 202 293 207 298 213 303 220 306 227 308 234 310 242 310 250z | M286 250C286 255 285 259 283 264 281 268 278 272 275 275 272 278 268 281 264 283 259 285 255 286 250 286 245 286 241 285 236 283 232 281 228 278 225 275 222 272 219 268 217 264 215 259 214 255 214 250 214 245 215 241 217 236 219 232 222 228 225 225 228 222 232 219 236 217 241 215 245 214 250 214 255 214 259 215 264 217 268 219 272 222 275 225 278 228 281 232 283 236 285 241 286 245 286 250z
gid: whirl | gyre | ring
lvn: 7..9
@@ part cu
<svg viewBox="0 0 1000 500" preserveAspectRatio="none" aria-hidden="true"><path fill="{{sea1}}" d="M0 0h1000v500H0z"/><g id="{{gid}}" fill="{{sea2}}" fill-opacity=".16" stroke="{{cur}}" stroke-opacity=".5">{{for i lvn}}<path d="{{lev#i}}"/>{{end i}}</g><use href="#{{gid}}" x="500"/></svg>
@@ file index.html
{{hd}}
<title>{{ttl}}</title>
<meta name="description" content="{{sub}}">
<script src="/{{js}}.js" defer></script>
</head>
<body>
<header class="{{o.top}}"><h1>{{title}}</h1>
<p class="{{o.sub}}">{{sub}}</p></header>
<div class="{{o.sea}}" id="{{o.sea}}">{{cu}}</div>
<div class="{{o.key}}" id="{{o.key}}"><p>{{toy}}</p><noscript><p>{{nojs}}</p></noscript></div>
<main class="{{o.duo}}">
<section><h2>{{t.fin}}</h2>
<table class="{{o.fin}}"><thead><tr><th>{{c1}}</th><th>{{c2}}</th><th>{{c3}}</th></tr></thead><tbody id="{{o.fin}}">
{{for i 5}}{{let do#i fd#i * pc#i / 100}}<tr><th>{{fo#i}}</th><td>{{fw#i}}</td><td><progress value="{{do#i}}" max="{{fd#i}}" data-s="{{stp#i}}"></progress> <span class="{{o.num}}">{{do#i}} {{c.of}} {{fd#i}} days</span></td></tr>
{{end i}}</tbody></table>
<p>{{fn}}</p>
<h2>{{t.own}}</h2>
<p>{{m1}}</p>
<p>{{m2}}</p></section>
<section><h2>{{t.net}}</h2>
<p>{{k1}}</p>
<p>{{k2}}</p>
<p>{{k3}}</p>
<p><a href="/{{ab}}.html">{{abl}}</a></p></section>
</main>
<footer class="{{o.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ file {{ab}}.html
{{hd}}
<title>{{a.h}} | {{title}}</title>
</head>
<body>
<header class="{{o.top}}"><h1>{{a.h}}</h1>
<p class="{{o.sub}}">{{a0}}</p></header>
<main class="{{o.duo}}">
<section>{{for i 4}}<h2>{{i}}. {{q[i]}}</h2>
<p>{{w[i]}}</p>
{{end i}}</section>
<section><h2>{{q5}}</h2>
<table class="{{o.fin}}"><thead><tr><th>{{c1}}</th><th>{{q6}}</th></tr></thead><tbody>
{{for i 4}}<tr><th>{{u[i]}}</th><td>{{v[i]}}</td></tr>
{{end i}}</tbody></table>
<p>{{a9}}</p>
<p><a href="/">{{back}}</a></p></section>
</main>
<footer class="{{o.end}}"><p>{{foot}}</p></footer>
</body>
</html>
@@ file 404.html
{{hd}}
<title>{{z.h}}</title>
</head>
<body>
<header class="{{o.top}}"><h1>{{z.h}}</h1>
<p class="{{o.sub}}">{{z1}} <a href="/">{{back}}</a></p></header>
<div class="{{o.sea}}">{{cu}}</div>
</body>
</html>
@@ file {{ico}}.svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><path fill="{{acc}}" d="M0 20q4-3 8 0t8 0 8 0 8 0v12H0z"/><path fill="{{i1}}" d="M{{xy ix}} 4h7v8l5 2v6H{{xy ix}}z"/><path fill="none" stroke="{{bg}}" stroke-width="2" d="M0 26q4-3 8 0t8 0 8 0 8 0"/></svg>
@@ words
ix: 8..12
@@ file robots.txt
User-agent: *
Disallow: /404.html
@@ part cb
*{box-sizing:border-box}
body{margin:0;background:{{bg}};color:{{in}};font:{{fs}}px/1.6 {{fam}}}
@@ part cb
.{{o.top}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:30px 24px 24px;display:grid;grid-template-columns:minmax(0,1.1fr) minmax(0,1fr);gap:8px 48px;align-items:end}
h1{font-size:{{hs}}px;line-height:1.02;letter-spacing:-.03em;margin:0}
.{{o.sub}}{margin:0;font-size:1.08em}
@@ part cb
h2{font-size:{{h2}}px;line-height:1.25;margin:0 0 10px}
p+h2,table+h2{margin-top:26px}
p{margin:0 0 12px;max-width:40em}
a{color:{{lin}}}
@@ part cb
.{{o.sea}}{position:relative;height:{{seah}}px;overflow:hidden;background:{{sea2}};border-top:1px solid {{cur}};border-bottom:1px solid {{cur}}}
.{{o.sea}} svg,.{{o.can}}{position:absolute;left:0;top:0;width:100%;height:100%;display:block}
.{{o.can}}{cursor:crosshair}
@@ part cb
.{{o.key}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:16px 24px 6px}
.{{o.key}} button{font:inherit;color:{{bg}};background:{{acc}};border:0;border-radius:2px;padding:7px 15px;margin:0 8px 10px 0;cursor:pointer}
.{{o.key}} button+button+button{background:none;color:{{acc}};box-shadow:inset 0 0 0 1px {{acc}}}
.{{o.say}}{font-weight:700;min-height:1.6em;margin:0 0 8px;font-variant-numeric:tabular-nums}
button:focus-visible,a:focus-visible{outline:3px solid {{i1}};outline-offset:2px}
@@ part cb
.{{o.duo}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:22px 24px 0;display:grid;grid-template-columns:minmax(0,1.5fr) minmax(0,1fr);gap:26px 56px;align-items:start}
.{{o.end}}{max-width:{{xy wide + 48}}px;margin:0 auto;padding:14px 24px 26px;color:{{pal}}}
@@ part cb
.{{o.fin}}{border-collapse:collapse;width:100%;margin:0 0 14px}
.{{o.fin}} th,.{{o.fin}} td{text-align:left;vertical-align:top;padding:8px 16px 8px 0;border-bottom:1px solid {{rul}}}
.{{o.fin}} thead th{font-weight:400;color:{{pal}}}
.{{o.num}}{display:block;white-space:nowrap;color:{{pal}};font-variant-numeric:tabular-nums}
progress{width:130px;height:8px;accent-color:{{acc}}}
@@ words
h2: 20..23
seah: 380..430
@@ file {{css}}.css
{{for i 7}}{{cb#i}}
{{end i}}@media (max-width:760px){
.{{o.top}},.{{o.duo}}{grid-template-columns:minmax(0,1fr);padding-left:16px;padding-right:16px}
h1{font-size:{{hm}}px}
.{{o.sea}}{height:{{seam}}px}
.{{o.key}},.{{o.end}}{padding-left:16px;padding-right:16px}
.{{o.fin}} th,.{{o.fin}} td{padding-right:10px}
progress{width:84px}
}
@@ words
hm: 34..40
seam: 250..280
@@ file {{js}}.js
(function () {
  // the basin is 2000 km wide and 1000 km high; one unit of length is 1000 km, one unit of time ten days
  var A = {{amp}} / 100, E = .{{eps}}, W = 20 * Math.PI / {{vrem}}, TURN = {{turn}}, PACE = .{{pace}}, COLOURS = ['{{i1}}', '{{i2}}', '{{i3}}', '{{i4}}', '{{i5}}'];
  var box = document.getElementById('{{o.sea}}'), keys = document.getElementById('{{o.key}}'), sea = document.createElement('canvas'), c = sea.getContext('2d');
  var said = document.createElement('p'), t = 0, floats = [], haze = [], start = 0, w, h, last, calm = matchMedia('(prefers-reduced-motion: reduce)').matches, shown = -9;
  function flow(x, y, s) {
    var e = E * Math.sin(W * s), f = e * x * x + (1 - 2 * e) * x, d = 2 * e * x + 1 - 2 * e;
    return [-TURN * Math.PI * A * Math.sin(Math.PI * f) * Math.cos(Math.PI * y), TURN * Math.PI * A * Math.cos(Math.PI * f) * Math.sin(Math.PI * y) * d];
  }
  function move(p, s, k) {
    var a = flow(p[0], p[1], s), b = flow(p[0] + a[0] * k / 2, p[1] + a[1] * k / 2, s + k / 2), q = flow(p[0] + b[0] * k / 2, p[1] + b[1] * k / 2, s + k / 2), r = flow(p[0] + q[0] * k, p[1] + q[1] * k, s + k);
    p[0] = Math.max(.002, Math.min(1.998, p[0] + k * (a[0] + 2 * b[0] + 2 * q[0] + r[0]) / 6)); p[1] = Math.max(.002, Math.min(.998, p[1] + k * (a[1] + 2 * b[1] + 2 * q[1] + r[1]) / 6));
  }
  function far() { var a = floats[0].at, b = floats[1].at, d = Math.hypot(a[0] - b[0], a[1] - b[1]) * 1000; return d < 20 ? Math.round(d) : Math.round(d / 10) * 10; }
  function drop(x, y) { if (floats.length > 39) floats.splice(2, 1); floats.push({ at: [x, y], way: [[x, y]], ink: COLOURS[floats.length % COLOURS.length] }); if (floats.length === 2) start = far(); tell(); if (calm && t) run(6); }
  function tell() {
    var n = floats.length, s = '{{j.day}} ' + Math.round(t * 10) + '. ';
    s += !n ? '{{j.nil}}' : n === 1 ? '{{j.one}}' : n + ' {{j.fl}}. ' + '{{j.gap}}'.replace('{{j0}}', start || 'under 1') + ' ' + far() + ' km.';
    said.textContent = s; shown = t;
  }
  function step(k) {
    haze.forEach(function (p) { move(p, t, k); });
    floats.forEach(function (f) { move(f.at, t, k); f.way.push(f.at.slice()); if (f.way.length > 900) f.way.shift(); });
    t += k;
  }
  function draw() {
    c.clearRect(0, 0, w, h);
    c.fillStyle = '{{cur}}'; c.globalAlpha = .55; haze.forEach(function (p) { c.fillRect(p[0] * w / 2 - 1, p[1] * h - 1, 2, 2); });
    floats.forEach(function (f) {
      c.globalAlpha = .75; c.strokeStyle = c.fillStyle = f.ink; c.lineWidth = 1.6; c.beginPath();
      f.way.forEach(function (p, i) { c[i ? 'lineTo' : 'moveTo'](p[0] * w / 2, p[1] * h); }); c.stroke();
      c.globalAlpha = 1; c.beginPath(); c.arc(f.at[0] * w / 2, f.at[1] * h, 5, 0, 7); c.fill(); c.lineWidth = 1.5; c.strokeStyle = '#fff'; c.stroke();
    });
  }
  function run(k) { for (var i = 0; i < k * 50; i++) step(.02); draw(); tell(); }
  function frame(now) {
    var k = Math.min(.06, (now - (last || now)) / 1000 * PACE); last = now;
    if (k) { step(k); draw(); if (t - shown > .1 || t < shown) tell(); }
    requestAnimationFrame(frame);
  }
  function size() { var r = Math.min(2, window.devicePixelRatio || 1); w = box.clientWidth; h = box.clientHeight; sea.width = w * r; sea.height = h * r; c.setTransform(r, 0, 0, r, 0, 0); draw(); }
  function button(text, act) { var b = document.createElement('button'); b.type = 'button'; b.textContent = text; b.onclick = act; keys.insertBefore(b, said); }
  sea.className = '{{o.can}}'; box.appendChild(sea); said.className = '{{o.say}}'; said.setAttribute('role', 'status'); said.setAttribute('aria-live', 'off'); keys.insertBefore(said, keys.firstChild);
  function pair(from, units) { // tries a few places and takes the one where the two part most
    var best = [0], k, i, a, b, x, y, d;
    for (k = 0; k < 24; k++) {
      x = .15 + Math.random() * 1.7; y = .15 + Math.random() * .7; a = [x, y]; b = [x + .018, y + .009];
      for (i = 0; i < units * 25; i++) { move(a, from + i * .04, .04); move(b, from + i * .04, .04); }
      d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (d > best[0]) best = [d, x, y];
    }
    drop(best[1], best[2]); drop(best[1] + .018, best[2] + .009);
  }
  button('{{b.two}}', function () { pair(t, 10); });
  button('{{b.ten}}', function () { var y = .15 + Math.random() * .7, i; for (i = 0; i < 10; i++) drop(.1 + i * .2, y); });
  button('{{b.clr}}', function () { floats = []; draw(); tell(); });
  sea.addEventListener('click', function (e) { var b = sea.getBoundingClientRect(); drop((e.clientX - b.left) / b.width * 2, (e.clientY - b.top) / b.height); draw(); });
  for (var i = 0; i < 260; i++) haze.push([Math.random() * 2, Math.random()]);
  size(); addEventListener('resize', size);
  pair(0, {{ahead}}); drop(.{{x1}}, .{{y1}}); drop(1.{{x1}}, .{{y0}}); drop(1.{{x2}}, .{{y1}}); for (i = 0; i < 250; i++) step(.02); draw(); tell(); if (!calm) requestAnimationFrame(frame);

  var nights = Math.floor((Date.now() - Date.parse('{{iso touched}}')) / 864e5);
  document.querySelectorAll('#{{o.fin}} progress').forEach(function (p) { p.value = (p.value + nights * p.dataset.s) % p.max + 1; p.parentNode.querySelector('span').textContent = Math.floor(p.value) + ' {{c.of}} ' + p.max + ' days'; });
})();
@@ words
pace: 70..88
ahead: 6..9
y0: 42..62
x1: 15..75
x2: 15..85
y1: 15..85
j0: @
