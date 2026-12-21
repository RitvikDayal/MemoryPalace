// Plays the tour: scroll position turns a line drawing of a palace into rooms, then links, then the install box.
// Every word is in index.html, which stays readable without this file.
(function () {
  const $ = q => document.querySelector(q),
    $$ = q => [...document.querySelectorAll(q)];
  const stage = $('.stage'),
    c = $('canvas'),
    g = c.getContext('2d'),
    flip = $('#flip'),
    walk = $('#walk'),
    cue = $('#cue'),
    says = $$('.say'),
    deep = $$('.room');
  const root = document.documentElement,
    touring = () => root.className == 'js';
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Rooms, clockwise from the top left. Their words and names come from the page.
  const ROOM = deep.map(d => ({
    title: d.querySelector('h2').textContent,
    names: [...d.querySelectorAll('li')].map(l => l.textContent),
  }));
  const NOTES = 1; // the one wide room
  const hits = deep.map((d, i) => {
    const b = document.createElement('button');
    b.type = 'button';
    b.className = 'hit js-only';
    b.setAttribute('aria-label', 'Open ' + ROOM[i].title);
    b.onclick = () => dive(i);
    b.onmouseenter = b.onfocus = () => {
      hover = i;
      wake();
    };
    b.onmouseleave = b.onblur = () => {
      hover = -1;
      wake();
    };
    d.before(b);
    return b;
  });

  let seed = 11;
  const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647,
    cl = t => (t < 0 ? 0 : t > 1 ? 1 : t),
    L = (a, b, t) => a + (b - a) * t,
    E = t => {
      t = cl(t);
      return t < 0.5 ? 4 * t * t * t : 1 - (2 - 2 * t) ** 3 / 2;
    },
    part = (t, d) => E(t * 1.35 - d * 0.35);
  // Each room's notes, in unit coordinates around its hub; the named ones sit evenly on a ring.
  const DOT = [];
  ROOM.forEach((r, h) => {
    const m = r.names.length,
      mine = [];
    for (let k = 0; k < 36; k++) {
      let a, d, name;
      if (k < m) {
        a = ((k + 0.5) / m) * 6.2832 - 1.57 + (m == 3 ? 0.5 : 0);
        d = 0.74;
        name = r.names[k];
      } else {
        a = k * 2.39996 + h;
        d = Math.sqrt((k - m + 1.5) / (37 - m)) * (0.86 + rnd() * 0.24);
      }
      mine.push({ h, k, name, d, x: Math.cos(a) * d, y: Math.sin(a) * d * 0.95, w: rnd(), fx: rnd() });
    }
    mine.forEach(n => {
      if (n.name) return;
      mine.slice(0, m).forEach(o => {
        if (Math.abs(n.y - o.y) < 0.13 && (n.x - o.x) * Math.sign(o.x) > -0.08) n.y = o.y + (n.y >= o.y ? 0.17 : -0.17);
      });
      const D = o => (o.x - n.x) ** 2 + (o.y - n.y) ** 2;
      n.p = mine.filter(o => o.d < n.d * 0.86).sort((a, b) => D(a) - D(b))[0] || null;
    });
    DOT.push(...mine);
  });
  DOT.forEach((n, i) => {
    if (!n.name && rnd() < 0.12)
      n.q = DOT.filter(o => (Math.abs(o.h - n.h) == 1 && o.h + n.h < 7) || (o.h + n.h == 4 && o.h * n.h == 0))[
        Math.floor(rnd() * 60)
      ];
  });
  const PAL = [
    [0, 610],
    [170, 610],
    [170, 572],
    [225, 572],
  ];
  for (let i = 0; i < 5; i++) {
    const x = 225 + i * 122.5;
    PAL.push([x, 572], [x, 300], [x + 60, 300], [x + 60, 572]);
  }
  PAL.push(
    [775, 300],
    [830, 300],
    [830, 262],
    [500, 120],
    [170, 262],
    [830, 262],
    [170, 262],
    [170, 300],
    [830, 300],
    [775, 300],
    [775, 572],
    [830, 572],
    [830, 610],
    [1000, 610],
  );
  const NP = 1500;
  function even(p) {
    const l = [0];
    for (let i = 1; i < p.length; i++) l.push(l[i - 1] + Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1]));
    const o = [];
    let j = 1;
    for (let i = 0; i < NP; i++) {
      const d = (l.at(-1) * i) / (NP - 1);
      while (j < p.length - 1 && l[j] < d) j++;
      const u = (d - l[j - 1]) / (l[j] - l[j - 1] || 1);
      o.push([L(p[j - 1][0], p[j][0], u), L(p[j - 1][1], p[j][1], u)]);
    }
    o.len = l.at(-1);
    return o;
  }
  let w, h, D, tall, gy, pal, rise, V, HUB, YOU, W, arcs, RC, RL, sp;
  function fit() {
    D = devicePixelRatio || 1;
    w = stage.clientWidth;
    h = stage.clientHeight;
    tall = w <= 820;
    c.width = w * D;
    c.height = h * D;
    const m = tall ? 14 : 30,
      t = tall ? 60 : 76,
      b = tall ? 84 : 30,
      X = v => m + (w - 2 * m) * v,
      Y = v => t + (h - t - b) * v,
      d = tall ? 20 : Math.min(36, w * 0.025);
    V = (
      tall
        ? [
            [0, 0.7, 0.5, 0.85],
            [0, 0.55, 1, 0.7],
            [0.5, 0.7, 1, 0.85],
            [0.5, 0.85, 1, 1],
            [0, 0.85, 0.5, 1],
          ]
        : [
            [0, 0, 0.26, 0.5],
            [0.26, 0, 0.74, 0.22],
            [0.74, 0, 1, 0.5],
            [0.74, 0.5, 1, 1],
            [0, 0.5, 0.26, 1],
          ]
    ).map(r => [X(r[0]), Y(r[1]), X(r[2]) - X(r[0]), Y(r[3]) - Y(r[1])]);
    HUB = (
      tall
        ? [
            [0.2, 0.64],
            [0.5, 0.55],
            [0.8, 0.64],
            [0.8, 0.88],
            [0.2, 0.88],
          ]
        : [
            [0.14, 0.27],
            [0.5, 0.2],
            [0.86, 0.25],
            [0.85, 0.76],
            [0.15, 0.78],
          ]
    ).map(q => [X(q[0]), Y(q[1])]);
    YOU = tall ? [X(0.5), Y(0.75)] : [X(0.5), Y(h < 740 ? 0.4 : 0.46)];
    // walls: x0 y0 x1 y1, then the two hubs each one becomes a link between (-1 is you)
    const s = (a, b, c2, d2, p, q, e0 = 0, e1 = 0) => {
      let A = [X(a), Y(b), X(c2), Y(d2)],
        v = a == c2;
      if (v) {
        A[1] += e0;
        A[3] -= e1;
      } else {
        A[0] += e0;
        A[2] -= e1;
      }
      return [...A, p, q];
    };
    W = tall
      ? [
          s(0, 0, 1, 0, -1, 1),
          s(0, 0, 0, 1, 0, 4),
          s(1, 0, 1, 1, 2, 3),
          s(0, 1, 1, 1, 4, 3),
          s(0, 0.55, 0.5, 0.55, 0, 1, 0, d),
          s(0.5, 0.55, 1, 0.55, 1, 2, d),
          s(0, 0.7, 0.25, 0.7, -1, 0, 0, d),
          s(0.25, 0.7, 0.75, 0.7, -1, 1, d, d),
          s(0.75, 0.7, 1, 0.7, -1, 2, d),
          s(0.5, 0.7, 0.5, 0.85, -1, 1),
          s(0.5, 0.85, 0.5, 1, -1, 3),
          s(0, 0.85, 0.25, 0.85, -1, 4, 0, d),
          s(0.25, 0.85, 0.5, 0.85, -1, 4, d),
          s(0.5, 0.85, 0.75, 0.85, -1, 3, 0, d),
          s(0.75, 0.85, 1, 0.85, -1, 2, d),
        ]
      : [
          s(0, 0, 1, 0, 0, 1),
          s(1, 0, 1, 1, 2, 3),
          s(0, 0, 0, 1, 4, 0),
          s(0, 1, 0.5, 1, -1, 4, 0, d),
          s(0.5, 1, 1, 1, 1, 2, d),
          s(0.26, 0, 0.26, 0.36, -1, 0, 0, d),
          s(0.26, 0.36, 0.26, 0.66, -1, 0, d, d),
          s(0.26, 0.66, 0.26, 1, -1, 4, d),
          s(0.74, 0, 0.74, 0.36, -1, 2, 0, d),
          s(0.74, 0.36, 0.74, 0.66, -1, 2, d, d),
          s(0.74, 0.66, 0.74, 1, -1, 3, d),
          s(0.26, 0.22, 0.5, 0.22, -1, 1, 0, d),
          s(0.5, 0.22, 0.74, 0.22, -1, 1, d),
          s(0, 0.5, 0.26, 0.5, -1, 4),
          s(0.74, 0.5, 1, 0.5, -1, 3),
        ];
    arcs = tall
      ? []
      : [
          [0.26, 0.36, -1],
          [0.26, 0.66, -1],
          [0.74, 0.36, 1],
          [0.74, 0.66, 1],
        ]
          .map(([a, b2, z]) => [X(a), Y(b2) - d, X(a) + z * 2 * d, Y(b2) - d, X(a), Y(b2) + d, z > 0 ? 1 : 0])
          .concat([[X(0.5) - d, Y(0.22), X(0.5) - d, Y(0.22) + 2 * d, X(0.5) + d, Y(0.22), 0]]);
    arcs.d = 2 * d;
    RL = tall ? Math.min(w * 0.16, h * 0.075) : Math.min(w * 0.1, h * 0.165);
    RC = V.map((r, i) => {
      const wide = i == 1;
      return tall
        ? [r[0] + r[2] / 2, r[1] + r[3] * 0.55, r[3] * 0.33]
        : wide
          ? [r[0] + r[2] * 0.74, r[1] + r[3] * 0.5, r[3] * 0.37]
          : [r[0] + r[2] / 2, r[1] + r[3] * 0.67, Math.min(r[2] * 0.32, r[3] * 0.27)];
    });
    sp = tall ? 9.5 : Math.min(17, V[1][3] / 10);
    says[1].style.top = (tall ? Y(0.27) : Y(0.65)) + 'px';
    says[2].style.top = (tall ? Y(0.24) : Math.min(Y(0.75), h - 112 - says[2].offsetHeight / 2)) + 'px';
    const top = tall ? 58 : 70,
      bot = says[0].offsetTop - (tall ? 18 : 30),
      k = Math.min((bot - top) / 500, (w * 0.92) / 700),
      y0 = bot - 500 * k;
    gy = bot;
    pal = even(
      PAL.map(q => [q[0] <= 0 ? -20 : q[0] >= 1000 ? w + 20 : (q[0] - 500) * k + w / 2, y0 + (q[1] - 110) * k]),
    );
    const B = $('#install .cmd').getBoundingClientRect(),
      S = stage.getBoundingClientRect(),
      bx = [B.left - S.left, B.top - S.top, B.right - S.left, B.bottom - S.top];
    const by = (a, f) => a.map((_, i) => i).sort((i, j) => f(a[i]) - f(a[j]));
    const hubOf = i => (i < 0 ? YOU : HUB[i]);
    rise = even(
      (tall
        ? [
            [0.5, 1],
            [0, 1],
            [0, 0.85],
            [0.25, 0.85, -d],
            [0, 0.85],
            [0, 0.7],
            [0.25, 0.7, -d],
            [0, 0.7],
            [0, 0.55],
            [0.5, 0.55, -d],
            [0, 0.55],
            [0, 0],
            [1, 0],
            [1, 0.55],
            [0.5, 0.55, d],
            [1, 0.55],
            [1, 0.7],
            [0.75, 0.7, d],
            [1, 0.7],
            [1, 0.85],
            [0.75, 0.85, d],
            [1, 0.85],
            [1, 1],
            [0.5, 1],
            [0.5, 0.85],
            [0.25, 0.85, d],
            [0.75, 0.85, -d],
            [0.5, 0.85],
            [0.5, 0.7],
            [0.25, 0.7, d],
            [0.75, 0.7, -d],
          ]
        : [
            [0.5, 1, -d],
            [0.26, 1],
            [0.26, 0.66, 0, d],
            [0.26, 1],
            [0, 1],
            [0, 0.5],
            [0.26, 0.5],
            [0.26, 0.66, 0, -d],
            [0.26, 0.36, 0, d],
            [0.26, 0.5],
            [0, 0.5],
            [0, 0],
            [0.26, 0],
            [0.26, 0.22],
            [0.5, 0.22, -d],
            [0.26, 0.22],
            [0.26, 0.36, 0, -d],
            [0.26, 0],
            [0.74, 0],
            [0.74, 0.22],
            [0.5, 0.22, d],
            [0.74, 0.22],
            [0.74, 0.36, 0, -d],
            [0.74, 0],
            [1, 0],
            [1, 0.5],
            [0.74, 0.5],
            [0.74, 0.36, 0, d],
            [0.74, 0.66, 0, -d],
            [0.74, 0.5],
            [1, 0.5],
            [1, 1],
            [0.74, 1],
            [0.74, 0.66, 0, d],
            [0.74, 1],
            [0.5, 1, d],
          ]
      ).map(q => [X(q[0]) + (q[2] || 0), Y(q[1]) + (q[3] || 0)]),
    );
    W.box = bx;
    W.forEach(q => (q.G = [...hubOf(q[4]), ...hubOf(q[5])]));
    by(W, q => (q.G[0] + q.G[2]) / 2).forEach(
      (i, n) => (W[i].X = [-20 + ((w + 40) * n) / 15, bx[3], -20 + ((w + 40) * (n + 1)) / 15, bx[3]]),
    );
    W.floor = bx[3];
    W.forEach(q => {
      const a = (q[0] + q[2]) / 2,
        b = (q[1] + q[3]) / 2;
      q.on = V.map(r => {
        const vert = Math.abs(q[0] - q[2]) < 1,
          o = (p0, p1, r0, r1) => Math.min(p1, r1) - Math.max(p0, r0) > 4;
        return vert
          ? (Math.abs(a - r[0]) < 2 || Math.abs(a - r[0] - r[2]) < 2) && o(q[1], q[3], r[1], r[1] + r[3])
          : (Math.abs(b - r[1]) < 2 || Math.abs(b - r[1] - r[3]) < 2) && o(q[0], q[2], r[0], r[0] + r[2]);
      });
    });
    DOT.forEach(n => {
      const r = V[n.h],
        wide = n.h == 1,
        col = wide ? 12 : 9,
        rows = 36 / col;
      n.gx = r[0] + r[2] / 2 + ((n.k % col) - (col - 1) / 2) * sp;
      n.gy = r[1] + r[3] * (tall ? 0.62 : n.h == 1 ? 0.58 : 0.6) + (Math.floor(n.k / col) - (rows - 1) / 2) * sp;
    });
    place();
  }
  // --- state
  let p = 0,
    goal = 0,
    intro = calm ? 1 : 0,
    at = -1,
    mode = -1,
    hover = -1,
    dv = [0, 0, 0, 0, 0],
    hv = [0, 0, 0, 0, 0],
    cam = [1, 0, 0],
    from = [1, 0, 0],
    to = [1, 0, 0],
    ct = 1,
    dim = 0,
    active = -1,
    bow = -1,
    bows = 0,
    awake = false,
    last = 0,
    diveY = 0;
  const ph = i => cl((p - i - 0.14) / 0.72);
  // Until someone scrolls, the palace presses down a little now and then to show that scrolling moves it.
  function invite() {
    if (scrollY > 4 || bows >= 4) return;
    bow = 0;
    bows++;
    wake();
    setTimeout(invite, 6000);
  }
  function draw() {
    const a = ph(0),
      b = ph(1),
      e = ph(2);
    g.setTransform(1, 0, 0, 1, 0, 0);
    g.clearRect(0, 0, c.width, c.height);
    g.setTransform(D * cam[0], 0, 0, D * cam[0], D * cam[1], D * cam[2]);
    g.strokeStyle = g.fillStyle = '#000';
    g.globalAlpha = 1;
    g.lineJoin = 'round';
    if (a < 0.84) {
      const press = bow < 0 ? 0 : 0.13 * Math.sin(Math.PI * E(bow));
      const up = a >= 0.42,
        P = up ? rise : pal,
        u = up ? 1 - E(a / 0.42 - 1) : E(a / 0.42);
      g.lineWidth = 2;
      g.lineCap = 'round';
      g.beginPath();
      P.forEach((q, n) => {
        const x = L(q[0], -20 + ((w + 40) * n) / (NP - 1), u),
          y = L(L(q[1], gy, press), gy, u);
        n ? g.lineTo(x, y) : g.moveTo(x, y);
      });
      if (intro < 1) g.setLineDash([pal.len * E(intro), pal.len * 2]);
      g.stroke();
      g.setLineDash([]);
      flip.style.clipPath = `circle(0px at 50% 40%)`;
      return;
    }
    const A = (a - 0.84) / 0.16,
      B = E(b),
      fall = cl(e * 1.9),
      lift = E((e - 0.54) / 0.46),
      out = 1 - cl(e * 2.2),
      fade = 1 - 0.93 * dim,
      tw = tall ? 5 : 9;
    if (b < 0.4)
      V.forEach((r, i) => {
        if (hv[i] > 0.01) {
          g.globalAlpha = 0.07 * hv[i] * (1 - b * 2.5) * (1 - dim);
          g.fillRect(r[0], r[1], r[2], r[3]);
        }
      });
    const da = cl(A * 3 - 2) * (1 - cl(b * 5)) * (1 - dim);
    if (da > 0) {
      g.globalAlpha = da;
      g.lineWidth = 1.2;
      arcs.forEach(q => {
        g.beginPath();
        g.moveTo(q[0], q[1]);
        g.lineTo(q[2], q[3]);
        g.arcTo && g.stroke(new Path2D(`M${q[2]} ${q[3]}A${arcs.d} ${arcs.d} 0 0 ${q[6]} ${q[4]} ${q[5]}`));
        g.stroke();
      });
    }
    g.lineCap = 'square';
    W.forEach((q, i) => {
      const s = ((i * 7) % 15) / 15,
        u = E(A),
        v = part(b, s),
        z = part(fall, s * 0.6),
        o = j => L(L(q[j], q.G[j], v), q.X[j], z);
      const ring = q[4] >= 0;
      g.globalAlpha = L(L(1, ring ? 0.28 : 0.8, v), 1, z) * (active >= 0 && !(q.on[active] && b < 0.5) ? fade : 1);
      g.lineWidth = L(L(L(2, tw, u), 1.5, v), 2, z);
      if (lift > 0) return;
      g.beginPath();
      g.moveTo(o(0), o(1));
      g.lineTo(o(2), o(3));
      g.stroke();
    });
    if (lift > 0) {
      const [x0, y0, x1, y1] = W.box;
      g.globalAlpha = 1;
      g.lineWidth = 2;
      g.beginPath();
      g.moveTo(-20, y1);
      g.lineTo(w + 20, y1);
      if (lift > 0.001) g.rect(x0, L(y1, y0, lift), x1 - x0, (y1 - y0) * lift);
      g.stroke();
    }
    const hub = ROOM.map((_, i) => {
      const r = RC[i];
      return [L(r[0], HUB[i][0], B), L(r[1], HUB[i][1], B)];
    });
    DOT.forEach(n => {
      const r = RC[n.h],
        i = E(dv[n.h] * (1 - B)),
        v = part(b, n.w),
        u = part(A, n.w),
        z = part(fall, n.w),
        x1 = L(n.gx, r[0] + n.x * r[2], i),
        y1 = L(n.gy, r[1] + n.y * r[2], i);
      n.cx = L(L(x1, HUB[n.h][0] + n.x * RL, v), -20 + (w + 40) * n.fx, z);
      n.cy = L(L(y1 + 10 * (1 - u), HUB[n.h][1] + n.y * RL, v), W.floor, z);
      n.v = Math.max(v, i);
      n.al = u * (1 - z) * (active >= 0 && n.h != active ? fade : 1);
    });
    g.lineWidth = tall ? 0.7 : 0.9;
    DOT.forEach(n => {
      const o = n.p ? [n.p.cx, n.p.cy] : hub[n.h],
        l = cl(n.v * 2 - 1) * out * n.al;
      if (l < 0.01) return;
      g.globalAlpha = 0.55 * l;
      g.beginPath();
      g.moveTo(n.cx, n.cy);
      g.lineTo(...o);
      g.stroke();
      if (n.q && b > 0.5) {
        g.globalAlpha = 0.14 * l * (1 - dim);
        g.beginPath();
        g.moveTo(n.cx, n.cy);
        g.lineTo(n.q.cx, n.q.cy);
        g.stroke();
      }
    });
    DOT.forEach(n => {
      g.globalAlpha = n.al;
      g.beginPath();
      g.arc(n.cx, n.cy, (tall ? 1.7 : 2.7) * (n.name ? 1 + 0.5 * dv[n.h] : 1) * L(1, 0.9, n.v), 0, 7);
      g.fill();
    });
    const lab = (s, x, y, size, al, halo) => {
      if (al < 0.01) return;
      g.font = `500 ${size}px "Hanken Grotesk"`;
      g.globalAlpha = al;
      if (halo) {
        g.lineWidth = size / 3.2;
        g.strokeStyle = '#fff';
        g.strokeText(s, x, y);
        g.strokeStyle = '#000';
      }
      g.fillText(s, x, y);
    };
    g.textAlign = 'center';
    const fs = tall ? 14 : 19,
      la = cl(A * 2 - 1) * out;
    ROOM.forEach((r, i) => {
      const q = V[i],
        R = Math.max(B, E(dv[i])) * (tall ? 5 : 7.5) * (1 + 0.35 * hv[i]) * out,
        x = L(q[0] + q[2] / 2, HUB[i][0], B),
        y = L(q[1] + q[3] * (i == 1 ? (tall ? 0.24 : 0.24) : tall ? 0.26 : 0.33), HUB[i][1] - (tall ? 11 : 15), B);
      g.globalAlpha = active >= 0 && i != active ? fade : 1;
      if (R > 0.1) {
        g.beginPath();
        g.arc(...hub[i], R, 0, 7);
        g.fill();
      }
      lab(r.title, x, y, fs, la * (1 - dv[i]) * (active >= 0 && i != active ? fade : 1), b > 0.3);
    });
    const yo = la * fade * (tall ? B : 1);
    lab('You', YOU[0], YOU[1] + L(6, tall ? 24 : 34, B), fs, yo, b > 0.3);
    if (B > 0) {
      g.globalAlpha = fade * out;
      g.beginPath();
      g.arc(...YOU, (tall ? 8 : 12) * B, 0, 7);
      g.fill();
    }
    g.setTransform(D, 0, 0, D, 0, 0);
    g.textBaseline = 'middle';
    DOT.forEach(n => {
      const l = cl(dv[n.h] * 2 - 1);
      if (!n.name || l < 0.01) return;
      const m = ROOM[n.h].names.length,
        mid = Math.abs(n.x) < 0.12;
      g.textAlign = mid ? 'center' : n.x < 0 ? 'right' : 'left';
      lab(
        n.name,
        n.cx * cam[0] + cam[1] + (mid ? 0 : n.x < 0 ? -9 : 9),
        n.cy * cam[0] + cam[2] + (mid ? (n.y < 0 ? -14 : 14) : 0),
        tall ? 13 : 16,
        l * out,
        true,
      );
    });
    g.textBaseline = 'alphabetic';
    const R = B * Math.hypot(Math.max(YOU[0], w - YOU[0]), Math.max(YOU[1], h - YOU[1])) * 1.02;
    flip.style.clipPath = `circle(${R}px at ${YOU[0]}px ${YOU[1]}px)`;
  }
  // On phones the words sit under the room, higher up when the screen is too short for them.
  const wordsTop = i => Math.min(h * 0.6, h - 72 - (deep[i].offsetHeight - 200));
  function target(i) {
    if (i < 0) return [1, 0, 0];
    if (mode == 1) {
      const r = V[i],
        t = tall ? 70 : 84,
        b = tall ? h * 1.04 - wordsTop(i) : 86,
        k = Math.min((w - (tall ? 28 : 60)) / r[2], (h - t - b) / r[3]);
      return [k, w / 2 - (r[0] + r[2] / 2) * k, t + (h - t - b) / 2 - (r[1] + r[3] / 2) * k];
    }
    const k = tall ? 2 : 2.1;
    return [k, (tall ? w / 2 : w * 0.66) - HUB[i][0] * k, h * (tall ? 0.32 : 0.5) - HUB[i][1] * k];
  }
  function place() {
    hits.forEach((b, i) => {
      const ok = at < 0 && (mode == 1 || mode == 2);
      b.hidden = !ok;
      if (!ok) return;
      const r = mode == 1 ? V[i] : [HUB[i][0] - RL, HUB[i][1] - RL, 2 * RL, 2 * RL];
      Object.assign(b.style, { left: r[0] + 'px', top: r[1] + 'px', width: r[2] + 'px', height: r[3] + 'px' });
    });
    if (at >= 0) {
      const d = deep[at].style,
        r = V[at];
      if (tall) d.width = w - 44 + 'px';
      to = target(at);
      d.right = 'auto';
      d.transform = 'none';
      if (tall) {
        d.left = '22px';
        d.top = wordsTop(at) + 'px';
      } else if (mode == 1) {
        d.left = r[0] * to[0] + to[1] + 34 + 'px';
        d.top = r[1] * to[0] + to[2] + 30 + 'px';
        d.width = (at == 1 ? Math.min(440, r[2] * to[0] * 0.42) : r[2] * to[0] - 68) + 'px';
        if (at != NOTES) {
          // In a short window, fit the graph and its names into whatever the words leave free.
          const floor = r[1] + r[3],
            free = floor - (deep[at].offsetTop + deep[at].offsetHeight - to[2]) / to[0],
            R = Math.min(r[2] * 0.32, r[3] * 0.27, free * 0.43, (r[2] / 2 - 115 / to[0]) / 0.74);
          RC[at] = [r[0] + r[2] / 2, Math.max(r[1] + r[3] * 0.67, floor - free / 2), R];
        }
      } else {
        d.left = 'max(44px,8vw)';
        d.top = '50%';
        d.width = Math.min(400, w * 0.3) + 'px';
        d.transform = 'translateY(-50%)';
      }
      if (ct >= 1) cam = [...to];
    }
  }
  function dive(i) {
    if (i == at) return;
    const was = at;
    at = i;
    if (i >= 0) {
      active = i;
      diveY = scrollY;
    }
    hover = -1;
    from = [...cam];
    place();
    to = target(i);
    ct = 0;
    deep.forEach((d, k) => d.classList.toggle('on', k == i));
    walk.classList.toggle('on', i >= 0);
    if (i >= 0) walk.setAttribute('aria-label', ROOM[i].title + ' room');
    if (i >= 0 && was < 0) $('#back').focus({ preventScroll: true });
    if (i < 0 && was >= 0 && !hits[was].hidden) (hits[was].focus({ preventScroll: true }), (hover = -1));
    wake();
  }
  function wake() {
    if (!awake) {
      awake = true;
      last = performance.now();
      requestAnimationFrame(tick);
    }
  }
  function tick(n) {
    // A frame can carry a time from before wake() ran, so never step backwards.
    const dt = Math.max(0, Math.min(50, n - last)) / 1000;
    last = n;
    if (!w || !touring()) {
      awake = false;
      return;
    }
    if (intro < 1) intro = Math.min(1, intro + dt / 2.3);
    p = calm ? Math.round(goal) : Math.abs(goal - p) < 0.0004 ? goal : p + (goal - p) * (1 - Math.exp(-dt * 7));
    ct = calm ? 1 : Math.min(1, ct + dt / 1.15);
    const u = E(ct);
    cam = from.map((v, i) => L(v, to[i], u));
    let busy = (p != goal && !calm) || intro < 1 || ct < 1;
    if (bow >= 0) {
      bow += dt / 1.5;
      busy = true;
      if (bow >= 1) bow = -1;
    }
    const mv = (v, t, s) => {
      if (calm) return t;
      const o = Math.abs(t - v) <= s ? t : v + Math.sign(t - v) * s;
      if (o != t) busy = true;
      return o;
    };
    dv = dv.map((v, i) => mv(v, i == at ? 1 : 0, dt / 1.05));
    hv = hv.map((v, i) => mv(v, i == hover ? 1 : 0, dt / 0.25));
    dim = mv(dim, at >= 0 ? 1 : 0, dt / 0.7);
    if (at < 0 && dim == 0) active = -1;
    const m = Math.round(p),
      md = Math.abs(p - m) < 0.13 ? m : -1;
    if (md != mode && at < 0) {
      mode = md;
      place();
    }
    says.forEach((s, k) => {
      const o = cl(1.25 - Math.abs(p - k) * 5) * (at >= 0 ? 0 : 1) * (k == 1 || k == 2 ? 1 - dim : 1);
      s.style.opacity = o;
      s.style.visibility = o > 0.01 ? 'visible' : 'hidden';
    });
    const k = Math.round(p),
      near = k < 3 ? cl(1.25 - Math.abs(p - k) * 5) * (1 - dim) * (k || intro >= 1 ? 1 : 0) : 0;
    if (k < 3) cue.firstChild.textContent = says[k].dataset.next;
    cue.style.opacity = near;
    cue.style.visibility = near > 0.01 || (k < 3 && document.activeElement == cue) ? 'visible' : 'hidden';
    draw();
    // Phones show a strip below the stage while the address bar slides away: keep it the same colour.
    document.body.style.background = p > 1.9 ? '#000' : '';
    if (busy) requestAnimationFrame(tick);
    else awake = false;
  }
  const span = () => $('#tour').offsetHeight - innerHeight;
  function onScroll() {
    goal = cl(scrollY / span()) * 3;
    if (at >= 0 && Math.abs(scrollY - diveY) > 60) dive(-1);
    wake();
  }
  addEventListener('scroll', onScroll, { passive: true });
  addEventListener('resize', () => {
    if (!touring()) return;
    if (stage.clientWidth != w || stage.clientHeight != h) fit();
    onScroll();
  });
  roomy.onchange = () => {
    dive(-1);
    deep.forEach(d => d.removeAttribute('style'));
    root.className = roomy.matches ? 'js' : '';
    if (roomy.matches) start();
  };
  cue.onclick = () => scrollTo({ top: (span() * (Math.round(p) + 1)) / 3, behavior: calm ? 'auto' : 'smooth' });
  $('#back').onclick = () => dive(-1);
  $('#next').onclick = () => dive((at + 1) % 5);
  addEventListener('keydown', e => {
    if (at < 0 || $('dialog').open) return;
    if (e.key == 'Escape') dive(-1);
    if (e.key == 'ArrowRight') dive((at + 1) % 5);
    if (e.key == 'ArrowLeft') dive((at + 4) % 5);
  });
  function start() {
    fit();
    onScroll();
    p = goal;
  }
  document.fonts.ready
    .then(() => {
      if (touring()) start();
      if (!calm) setTimeout(invite, 4200);
      requestAnimationFrame(() => removeEventListener('error', plain)); // once the first frame has drawn
    })
    .catch(plain);

  // Demo and copy buttons
  $$('[data-demo]').forEach(
    a =>
      (a.onclick = e => {
        e.preventDefault();
        $('dialog').showModal();
      }),
  );
  function copies(button, done) {
    const label = button.textContent;
    button.onclick = () =>
      navigator.clipboard
        .writeText($('#install-line').textContent)
        .then(
          () => done,
          () => 'Select and copy',
        )
        .then(t => {
          button.textContent = t;
          setTimeout(() => (button.textContent = label), 1500);
        });
  }
  copies($('#copy'), 'Copied');
  $$('.cmd button').forEach(b => copies(b, 'Copied'));
})();
