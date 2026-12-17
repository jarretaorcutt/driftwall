// name: Christmas - Puppy Catches Snowflakes
// collection: Christmas
// fps: 30
// A pitbull puppy, in a Santa hat and knit scarf, sits in the snow catching
// snowflakes on her tongue on a soft Christmas night. Detailed six-sided ice
// crystals fall at three depths, with a lit tree, presents, garland lights,
// snowy pines and a big winter moon.

#define PI 3.14159265

const vec3 OUT   = vec3(0.11, 0.12, 0.22);
const vec3 PUP   = vec3(0.52, 0.55, 0.66);
const vec3 PUPD  = vec3(0.39, 0.41, 0.52);
const vec3 WHITE = vec3(0.97, 0.97, 1.00);
const vec3 PINK  = vec3(0.96, 0.56, 0.64);
const vec3 RED   = vec3(0.80, 0.12, 0.16);
const vec3 GOLD  = vec3(1.00, 0.80, 0.42);
const vec3 PINE  = vec3(0.08, 0.26, 0.23);
const vec3 GREENL = vec3(0.25, 0.85, 0.40);
const vec3 BLUEL  = vec3(0.35, 0.60, 1.00);

float AA, LW, SC = 1.0, PX;

// ---------------------------------------------------------------- helpers
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash1(float n) { return fract(sin(n) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 3.1; a *= 0.5; } return v; }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }
float sdBox(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sdRBox(vec2 p, vec2 b, float r) { return sdBox(p, b - r) - r; }
float sdSeg(vec2 p, vec2 a, vec2 b, float r) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h) - r; }
float sdEll(vec2 p, vec2 r) { float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 1e-5); }
float sdTri(vec2 p, vec2 p0, vec2 p1, vec2 p2) {
    vec2 e0 = p1 - p0, e1 = p2 - p1, e2 = p0 - p2, v0 = p - p0, v1 = p - p1, v2 = p - p2;
    vec2 q0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
    vec2 q1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
    vec2 q2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
    float s = sign(e0.x * e2.y - e0.y * e2.x);
    vec2 d = min(min(vec2(dot(q0, q0), s * (v0.x * e0.y - v0.y * e0.x)), vec2(dot(q1, q1), s * (v1.x * e1.y - v1.y * e1.x))), vec2(dot(q2, q2), s * (v2.x * e2.y - v2.y * e2.x)));
    return -sqrt(d.x) * sign(d.y);
}
float smin(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
float sdHex(vec2 p, float r) {
    const vec3 k = vec3(-0.866025404, 0.5, 0.577350269);
    p = abs(p); p -= 2.0 * min(dot(k.xy, p), 0.0) * k.xy;
    p -= vec2(clamp(p.x, -k.z * r, k.z * r), r);
    return length(p) * sign(p.y);
}
float sdStar5(vec2 p, float r, float rf) {
    const vec2 k1 = vec2(0.809016994375, -0.587785252292);
    const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
    p.x = abs(p.x);
    p -= 2.0 * max(dot(k1, p), 0.0) * k1;
    p -= 2.0 * max(dot(k2, p), 0.0) * k2;
    p.x = abs(p.x);
    p.y -= r;
    vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0, 1);
    float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
    return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
float sdHeart(vec2 p) {
    p.x = abs(p.x);
    if (p.y + p.x > 1.0) return sqrt(dot(p - vec2(0.25, 0.75), p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0;
    vec2 a = p - vec2(0.0, 1.0), b = p - 0.5 * max(p.x + p.y, 0.0);
    return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

float inside(float d) { return smoothstep(AA, -AA, d * SC); }
// Soft storybook paint: thin navy outline, edges shaded for roundness, fur grain.
void paint(inout vec3 col, float d, vec3 c, vec2 q) {
    if (d * SC > LW + AA * 1.01) return;   // past the outline: skip the fur noise
    col = mix(col, OUT, inside(d - LW / SC) * 0.85);
    float rim = smoothstep(-0.06, 0.0, d);
    vec3 s = c * (1.03 - 0.24 * rim);
    s *= 0.95 + 0.07 * noise(q * vec2(60.0, 130.0));
    col = mix(col, s, inside(d));
}
void soft(inout vec3 col, float d, vec3 c, float a) { col = mix(col, c, smoothstep(0.008, -0.008, d) * a); }

// ---------------------------------------------------------------- snow
// One six-fold ice crystal, unit radius. h varies the branch pattern.
float crystal(vec2 p, float h) {
    float r = length(p);
    float a = abs(mod(atan(p.y, p.x) + PI / 6.0, PI / 3.0) - PI / 6.0);
    vec2 q = r * vec2(cos(a), sin(a));
    vec2 dir = vec2(0.5, 0.866);
    float h2 = fract(h * 7.31), h3 = fract(h * 13.7);
    float d = sdSeg(q, vec2(0.0), vec2(0.92, 0.0), 0.0);
    float b1 = 0.28 + 0.10 * h, l1 = 0.22 + 0.14 * h2;
    float b2 = 0.55 + 0.08 * h3, l2 = 0.13 + 0.10 * h;
    float b3 = 0.76, l3 = 0.07 + 0.04 * h2;
    d = min(d, sdSeg(q, vec2(b1, 0.0), vec2(b1, 0.0) + dir * l1, 0.0));
    d = min(d, sdSeg(q, vec2(b2, 0.0), vec2(b2, 0.0) + dir * l2, 0.0));
    d = min(d, sdSeg(q, vec2(b3, 0.0), vec2(b3, 0.0) + dir * l3, 0.0));
    vec2 m = vec2(b1, 0.0) + dir * l1 * 0.6;
    d = min(d, sdSeg(q, m, m + vec2(0.05 + 0.11 * h3, 0.0), 0.0));
    d = min(d, abs(sdHex(p, 0.12 + 0.07 * h3)));
    if (h2 > 0.55) d = min(d, sdHex(p, 0.06));
    d = min(d, length(q - vec2(0.95, 0.0)) - 0.035);
    return d;
}

void drawFlake(inout vec3 col, vec2 lp, float size, float h, float blur, float a) {
    float r = length(lp);
    if (r > size * 1.6) return;
    float d = crystal(lp / size, h) * size;
    float w = size * 0.035 + PX * 0.35;
    float bl = max(blur, PX * 0.8);
    float core = smoothstep(w + bl, w - bl, d) * (w / (w + bl * 0.4));
    float glow = exp(-max(d, 0.0) / (size * 0.10)) * 0.22 * smoothstep(size * 1.5, size * 0.6, r);
    float ph = r / size * 9.0 + h * 6.0;
    vec3 ice = mix(vec3(0.62, 0.80, 1.0), vec3(1.0), core);
    ice += 0.07 * vec3(sin(ph), sin(ph + 2.1), sin(ph + 4.2)) * core;
    col = mix(col, ice, core * a);
    col += vec3(0.55, 0.72, 1.0) * glow * a;
}

void flakeLayer(inout vec3 col, vec2 p, float t, float cell, float speed, float sz, float blur, float a, float seed, float dens) {
    vec2 q = p / cell + vec2(0.17 * sin(t * 0.21 + seed), t * speed / cell);
    vec2 id = floor(q);
    float h = hash(id + seed * 17.0);
    if (h > dens) return;
    h /= dens;
    vec2 f = fract(q) - 0.5;
    vec2 o = (vec2(hash(id + seed + 3.7), hash(id + seed + 9.1)) - 0.5) * 0.35;
    o.x += 0.08 * sin(t * (0.6 + h) + h * 40.0);
    vec2 lp = rot(t * (h - 0.5) * 0.8 + h * 6.283) * ((f - o) * cell);
    drawFlake(col, lp, sz * (0.75 + 0.5 * fract(h * 17.3)), h, blur, a);
}

void dotLayer(inout vec3 col, vec2 p, float t, float cell, float speed, float r, float a, float seed) {
    vec2 q = p / cell + vec2(0.3 * sin(t * 0.25 + seed) + t * 0.04, t * speed / cell);
    vec2 id = floor(q), f = fract(q) - 0.5;
    float h = hash(id + seed);
    if (h < 0.35) return;
    vec2 o = (vec2(h, fract(h * 13.7)) - 0.5) * 0.6;
    o.x += 0.1 * sin(t * 1.3 + h * 30.0);
    float d = length(f - o) * cell;
    float rr = r * (0.6 + 0.6 * fract(h * 7.1));
    col += vec3(0.9, 0.95, 1.0) * smoothstep(rr + PX, rr * 0.2, d) * a;
}

// Out-of-focus foreground flakes: soft hexagonal bokeh.
void bokehLayer(inout vec3 col, vec2 p, float t, float cell, float speed, float sz, float a, float seed) {
    vec2 q = p / cell + vec2(0.1 * sin(t * 0.17 + seed), t * speed / cell);
    vec2 id = floor(q), f = fract(q) - 0.5;
    float h = hash(id + seed);
    if (h < 0.6) return;
    vec2 o = (vec2(h, fract(h * 31.7)) - 0.5) * 0.4;
    vec2 lp = rot(0.3) * ((f - o) * cell);
    float s = sz * (0.7 + 0.6 * fract(h * 5.3));
    float d = sdHex(lp, s);
    float m = smoothstep(s * 0.3, -s * 0.3, d);
    float ring = smoothstep(s * 0.2, 0.0, abs(d + s * 0.08));
    col += vec3(0.78, 0.87, 1.0) * (m * 0.13 + ring * 0.07) * a;
}

// ---------------------------------------------------------------- landscape
float ridge(float x, float base, float seed) { return base + 0.03 * sin(x * 1.7 + seed) + 0.014 * sin(x * 4.3 + seed * 2.1); }

void pines(inout vec3 col, vec2 p, float base, float seed, float cw, float hmax, vec3 c, vec3 snow, float lights, float t) {
    for (int k = -1; k <= 1; k++) {
        float cx = floor(p.x / cw) + float(k);
        float h = hash(vec2(cx, seed));
        if (h < 0.3) continue;
        float x0 = (cx + 0.5 + (hash(vec2(cx, seed + 3.0)) - 0.5) * 0.6) * cw;
        float ht = hmax * (0.55 + 0.45 * h);
        vec2 q = vec2(p.x - x0, p.y - ridge(x0, base, seed) + 0.01) / ht;
        if (abs(q.x) > 0.45 || q.y < -0.15 || q.y > 1.05) continue;
        float d = sdBox(q - vec2(0.0, -0.04), vec2(0.04, 0.07));
        float sn = 1e5;
        for (int i = 0; i < 3; i++) {
            float fi = float(i);
            float yb = fi * 0.26;
            float w = 0.38 - fi * 0.09;
            float td = sdTri(q, vec2(-w, yb), vec2(w, yb), vec2(0.0, yb + 0.50 - fi * 0.05));
            d = min(d, td);
            sn = min(sn, max(abs(td + 0.03) - 0.03, -(q.y - yb - 0.06)));
        }
        float e = PX / ht * 1.2;
        float m = smoothstep(e, -e, d);
        vec3 tc = mix(c, snow, smoothstep(e, -e, sn) * 0.85);
        if (lights > 0.0 && h > 0.72) {
            vec2 lq = q * vec2(9.0, 7.0);
            vec2 li = floor(lq);
            float lh = hash(li + cx);
            float ld = length(fract(lq) - 0.5);
            vec3 lc = lh < 0.33 ? RED : (lh < 0.66 ? GOLD : GREENL);
            float tw = 0.5 + 0.5 * sin(t * (1.0 + 2.0 * lh) + lh * 30.0);
            tc += lc * smoothstep(0.22, 0.0, ld) * step(0.6, lh) * tw * lights;
        }
        col = mix(col, tc, m);
    }
}

vec3 background(vec2 p, float ar, float t) {
    vec3 col = mix(vec3(0.32, 0.39, 0.60), vec3(0.04, 0.06, 0.16), smoothstep(0.12, 1.0, p.y));
    col += vec3(0.45, 0.30, 0.28) * exp(-abs(p.y - 0.30) * 7.0) * 0.22;
    vec2 sg = p * 90.0, sid = floor(sg);
    float sh = hash(sid);
    if (sh > 0.93) {
        float tw = 0.5 + 0.5 * sin(t * (1.0 + sh * 3.0) + sh * 50.0);
        float d = length(fract(sg) - 0.5 - (vec2(hash(sid + 1.0), hash(sid + 2.0)) - 0.5) * 0.6);
        col += vec3(0.8, 0.85, 1.0) * smoothstep(0.12, 0.0, d) * tw * smoothstep(0.45, 0.9, p.y) * 0.8;
    }
    vec2 mc = ar < 1.0 ? vec2(ar * 0.72, 0.80) : vec2(ar * 0.80, 0.78);
    float md = length(p - mc);
    col += vec3(0.75, 0.82, 1.0) * exp(-md * 4.0) * 0.30;
    col += vec3(0.85, 0.9, 1.0) * exp(-md * 14.0) * 0.25;
    float moon = smoothstep(0.086, 0.082, md);
    if (md < 0.0861) {
    vec3 mcol = vec3(0.98, 0.98, 0.96) * (0.92 + 0.08 * fbm((p - mc) * 28.0));
    mcol = mix(mcol, vec3(0.80, 0.84, 0.92), smoothstep(0.55, 0.8, fbm((p - mc) * 12.0 + 4.0)) * 0.6);
    mcol = mix(mcol, vec3(0.85, 0.88, 0.95), smoothstep(0.03, 0.09, length(p - mc + vec2(0.03, -0.02))) * 0.25);
    col = mix(col, mcol, moon);
    }
    if (p.y > 0.38) {
    float cl = fbm(vec2(p.x * 1.6 + t * 0.008, p.y * 4.0));
    col = mix(col, vec3(0.45, 0.50, 0.68), smoothstep(0.55, 0.85, cl) * smoothstep(0.38, 0.75, p.y) * 0.32);
    }
    return col;
}

// String of Christmas lights swagged along the top edge.
void garland(inout vec3 col, vec2 p, float t) {
    if (p.y < 0.80) return;   // the bulbs' glow has faded out by here
    float sw = 0.55, n = 8.0;
    float k = floor(p.x / sw), xl = p.x - k * sw;
    float y = 0.985 - 0.06 * sin(PI * xl / sw);
    col = mix(col, vec3(0.04, 0.10, 0.07), smoothstep(PX * 1.5, 0.0, abs(p.y - y) - 0.0016) * 0.85);
    float bi = floor(xl / sw * n);
    for (int j = -1; j <= 1; j++) {
        float idx = bi + float(j);
        if (idx < 0.0 || idx >= n) continue;
        float bx = (idx + 0.5) / n * sw;
        float by = 0.985 - 0.06 * sin(PI * bx / sw) - 0.014;
        vec2 bp = p - vec2(k * sw + bx, by);
        float ci = mod(idx + k * n, 4.0);
        vec3 c = ci < 1.0 ? RED : (ci < 2.0 ? GREENL : (ci < 3.0 ? GOLD : BLUEL));
        float hh = hash(vec2(idx, k));
        float tw = 0.7 + 0.3 * sin(t * (1.0 + hh * 1.5) + hh * 40.0);
        col += c * exp(-length(bp) * 70.0) * 0.55 * tw;
        col = mix(col, vec3(0.12, 0.16, 0.12), smoothstep(PX, -PX, sdBox(bp - vec2(0.0, 0.012), vec2(0.004, 0.005))));
        float bulb = sdEll(bp, vec2(0.0072, 0.0115));
        col = mix(col, mix(c, vec3(1.0), 0.35 + 0.2 * tw) * (0.8 + 0.3 * tw), smoothstep(PX, -PX, bulb));
        col = mix(col, vec3(1.0), smoothstep(PX, -PX, length(bp - vec2(-0.002, 0.003)) - 0.0022) * 0.7);
    }
}

// ---------------------------------------------------------------- Christmas tree
void xmasTree(inout vec3 col, vec2 q, float t) {
    col += GOLD * 0.10 * exp(-length((q - vec2(0.0, 0.5)) * vec2(1.6, 1.0)) * 2.2);
    vec2 sp = q - vec2(0.0, 1.06);
    float pulse = 0.8 + 0.2 * sin(t * 1.4);
    col += GOLD * exp(-length(sp) * 9.0) * 0.45 * pulse;
    if (abs(q.x) > 0.75 || q.y < -0.1 || q.y > 1.25) return;
    paint(col, sdBox(q - vec2(0.0, 0.07), vec2(0.05, 0.05)), vec3(0.36, 0.23, 0.15), q);
    float d = 1e5, sn = 1e5;
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float yb = 0.08 + fi * 0.2;
        float w = 0.42 - fi * 0.085;
        float td = sdTri(q, vec2(-w, yb), vec2(w, yb), vec2(0.0, yb + 0.36 - fi * 0.03));
        float sc = max(length(vec2(mod(q.x + 0.04, 0.08) - 0.04, q.y - yb)) - 0.034, abs(q.x) - w + 0.02);
        td = smin(td, sc, 0.01);
        d = min(d, td);
        sn = min(sn, max(abs(td + 0.022) - 0.02, -(q.y - yb - 0.07)));
    }
    paint(col, d, PINE, q);
    // needle texture
    if (d * SC < AA * 1.01) col = mix(col, PINE * 0.7, inside(d) * smoothstep(0.55, 0.8, noise(q * vec2(90.0, 40.0))) * 0.5);
    soft(col, max(sn, d), vec3(0.90, 0.94, 1.0), 0.9);
    // tinsel swags
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float yb = 0.08 + fi * 0.2 + 0.12;
        float w = 0.33 - fi * 0.085;
        float gd = abs(q.y - (yb - 0.04 * cos(q.x / w * 1.5))) - 0.006;
        gd = max(gd, abs(q.x) - w);
        if (max(gd, d) * SC < AA * 1.01) col = mix(col, GOLD * (0.85 + 0.3 * noise(q * 200.0)), inside(max(gd, d)) * 0.9);
    }
    // ornaments
    for (int i = 0; i < 16; i++) {
        float fi = float(i);
        float hy = hash1(fi * 3.1 + 0.7);
        float y = 0.13 + hy * 0.78;
        float wAt = 0.40 * (1.0 - (y - 0.08) / 1.0);
        float x = (hash1(fi * 7.7 + 1.3) - 0.5) * 2.0 * wAt * 0.8;
        vec2 op = q - vec2(x, y);
        float ci = mod(fi, 4.0);
        vec3 c = ci < 1.0 ? RED : (ci < 2.0 ? GOLD : (ci < 3.0 ? vec3(0.30, 0.48, 0.92) : vec3(0.82, 0.86, 0.95)));
        float od = length(op) - 0.028;
        paint(col, od, c, op);
        col = mix(col, vec3(1.0), inside(length(op - vec2(-0.009, 0.010)) - 0.007) * 0.85);
    }
    // twinkle lights
    for (int i = 0; i < 22; i++) {
        float fi = float(i);
        float y = 0.12 + hash1(fi * 5.3 + 2.0) * 0.82;
        float wAt = 0.40 * (1.0 - (y - 0.08) / 1.0);
        float x = (hash1(fi * 9.1 + 4.0) - 0.5) * 2.0 * wAt * 0.85;
        float tw = 0.5 + 0.5 * sin(t * (1.5 + hash1(fi)) + fi * 2.0);
        vec3 c = mix(GOLD, vec3(1.0, 0.95, 0.8), 0.5);
        float ld = length(q - vec2(x, y));
        col += c * (smoothstep(0.012, 0.004, ld) * (0.6 + 0.6 * tw) + exp(-ld * 45.0) * 0.25 * tw);
    }
    // star
    paint(col, sdStar5(rot(0.05 * sin(t * 0.7)) * sp, 0.085, 0.45), vec3(1.0, 0.86, 0.45) * (0.9 + 0.15 * pulse), sp);
}

void present(inout vec3 col, vec2 q, vec2 b, vec3 c, vec3 rib) {
    float d = sdRBox(q, b, 0.008);
    paint(col, d, c, q);
    col = mix(col, rib, inside(max(min(abs(q.x) - 0.011, abs(q.y) - 0.011), d)));
    // thin snow cap along the lid
    soft(col, max(d + 0.002, -(q.y - b.y + 0.014 + 0.005 * noise(q * 120.0))), vec3(0.93, 0.95, 1.0), 0.95);
    // bow: two loops and a knot
    vec2 bq = q - vec2(0.0, b.y + 0.012);
    vec2 aq = vec2(abs(bq.x), bq.y);
    paint(col, sdEll(rot(-0.45) * (aq - vec2(0.022, 0.004)), vec2(0.024, 0.013)), rib, aq);
    col = mix(col, rib * 0.6, inside(sdEll(rot(-0.45) * (aq - vec2(0.024, 0.004)), vec2(0.011, 0.005))) * 0.8);
    paint(col, length(bq - vec2(0.0, 0.002)) - 0.011, rib, bq);
}

// ---------------------------------------------------------------- Kitten
// A black kitten, tucked under the tree out of the snow. Cat units: about
// 1.0 wide; wide = startled, annoy = grumpy side-eye, shake = head shake, flick = tail flick, squint = one eye cracked open.
const vec3 CAT = vec3(0.12, 0.11, 0.16);
const vec3 CATEYE = vec3(0.98, 0.80, 0.25);

void catFill(inout vec3 col, float d, vec2 c) {
    if (d * SC > LW + AA * 1.01) return;
    col = mix(col, vec3(0.03, 0.03, 0.07), inside(d - LW / SC));
    vec3 s = CAT * (0.88 + 0.22 * noise(c * vec2(40.0, 90.0)));
    s += vec3(0.20, 0.22, 0.38) * smoothstep(-0.07, 0.0, d) * 0.75;
    col = mix(col, s, inside(d));
}

void kitten(inout vec3 col, vec2 c, float t, float wide, float annoy, float shake, float flick, float squint) {
    if (abs(c.x) > 1.3 || c.y < -0.25 || c.y > 1.4) return;
    float breathe = 1.0 + 0.025 * sin(t * 1.6) * (1.0 - annoy);
    float body = sdEll(c - vec2(0.15, 0.29 * breathe), vec2(0.56, 0.29 * breathe));
    catFill(col, body, c);
    vec2 hc = vec2(-0.30, 0.55);
    // collar band behind the chin
    paint(col, sdSeg(c, hc + vec2(-0.25, -0.2), hc + vec2(0.25, -0.2), 0.04), RED, c);
    // paws, then the tail curled along the front (its tip lashes when he is grumpy)
    catFill(col, sdEll(c - vec2(-0.44, 0.06), vec2(0.11, 0.065)), c);
    catFill(col, sdEll(c - vec2(-0.17, 0.05), vec2(0.11, 0.065)), c);
    float lash = 0.15 + 0.15 * sin(t * 1.1) + 0.5 * abs(sin(t * 6.0)) * annoy + 1.7 * abs(sin(t * 11.0)) * flick;
    vec2 a = vec2(0.66, 0.12);
    float tail = 1e5;
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float ang = PI + 0.08 - fi * 0.04 - lash * (fi / 5.0) * (fi / 5.0) * 0.9;
        vec2 b = a + 0.15 * vec2(cos(ang), sin(ang));
        tail = min(tail, sdSeg(c, a, b, 0.055 - fi * 0.005));
        a = b;
    }
    catFill(col, tail, c);

    // head
    float jit = shake * 0.3 * sin(t * 45.0) + 0.05 * sin(t * 0.5) * (1.0 - annoy);
    vec2 h = rot(jit) * (c - hc);
    vec2 eh = vec2(abs(h.x), h.y);
    vec2 eq = rot(-0.95 * annoy + 0.12 * wide) * (eh - vec2(0.19, 0.17));
    float ear = sdTri(eq, vec2(-0.11, -0.02), vec2(0.11, -0.02), vec2(0.04, 0.24 + 0.04 * wide)) - 0.02;
    float head = sdEll(h, vec2(0.36, 0.30));
    catFill(col, min(head, ear), c);
    col = mix(col, PINK * 0.65, inside(sdTri(eq, vec2(-0.055, 0.01), vec2(0.07, 0.01), vec2(0.035, 0.17 + 0.03 * wide))) * 0.8);

    // eyes
    float sx = h.x < 0.0 ? -1.0 : 1.0;
    vec2 e = vec2(abs(h.x) - 0.14, h.y - 0.03);
    // squint = one grumpy eye cracked open (the one nearer the puppy)
    float la = max(annoy, sx > 0.0 ? squint : 0.0);
    if (wide + la < 0.02) {
        // dozing: soft closed curves
        float cl = max(abs(length(e - vec2(0.0, 0.065)) - 0.075) - 0.013, e.y - 0.025);
        col = mix(col, vec3(0.50, 0.46, 0.66), inside(cl));
    } else {
        float eo = sdEll(e, vec2(0.085, 0.08 + 0.02 * wide));
        col = mix(col, mix(CATEYE, vec3(0.75, 0.85, 0.3), smoothstep(0.06, -0.06, e.y) * 0.35), inside(eo));
        // pupils: round when startled, slits glaring sideways at the puppy when grumpy
        vec2 pc = vec2(h.x - sx * 0.14 - 0.035 * la, h.y - 0.03);
        float pup = sdEll(pc, vec2(mix(0.045, 0.016, la), 0.068));
        col = mix(col, vec3(0.04, 0.03, 0.06), inside(max(pup, eo)));
        col = mix(col, WHITE, inside(length(pc - vec2(-0.02, 0.035)) - 0.016) * (1.0 - la * 0.6));
        // heavy grumpy lids, slanting down toward his nose
        float lidY = 0.012 + 0.35 * e.x;
        col = mix(col, CAT * 1.1, inside(max(eo, lidY - e.y)) * la);
        col = mix(col, vec3(0.35, 0.32, 0.48), inside(max(abs(e.y - lidY) - 0.009, eo - 0.004)) * la);
        col = mix(col, vec3(0.03, 0.03, 0.07), inside(abs(eo) - 0.006));
    }
    // nose, mouth, whiskers
    col = mix(col, PINK * 0.85, inside(sdTri(h, vec2(-0.03, -0.065), vec2(0.03, -0.065), vec2(0.0, -0.1)) - 0.005));
    vec3 lc = vec3(0.52, 0.48, 0.66);
    if (annoy > 0.5) {
        col = mix(col, lc, inside(sdSeg(h, vec2(-0.045, -0.16), vec2(0.045, -0.16), 0.008)));
        col = mix(col, lc, inside(sdSeg(eh, vec2(0.045, -0.16), vec2(0.065, -0.18), 0.008)));
    } else {
        col = mix(col, lc, inside(max(abs(length(vec2(eh.x - 0.035, h.y + 0.105)) - 0.035) - 0.008, h.y + 0.105)));
    }
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float droop = 0.05 * annoy;
        float wh = sdSeg(eh, vec2(0.16, -0.09 + fi * 0.025), vec2(0.40, -0.10 + fi * 0.05 - 0.04 - droop), 0.005);
        col = mix(col, vec3(0.78, 0.78, 0.88), inside(wh) * 0.8);
    }
    // jingle bell
    vec2 bp = c - (hc + vec2(0.0, -0.31));
    paint(col, length(bp) - 0.055, GOLD, bp);
    col = mix(col, vec3(0.45, 0.32, 0.1), inside(sdSeg(bp, vec2(-0.025, -0.015), vec2(0.025, -0.015), 0.006)));
    col = mix(col, vec3(1.0), inside(length(bp - vec2(-0.018, 0.02)) - 0.012) * 0.8);
}

// ---------------------------------------------------------------- Puppy
vec3 knit(float v, float u) {
    float st = smoothstep(0.30, 0.36, abs(fract(v) - 0.5));
    vec3 c = mix(RED, vec3(0.97, 0.95, 0.93), st);
    return c * (0.86 + 0.14 * abs(sin(u * 150.0)));
}

void puppy(inout vec3 col, vec2 q, float t, vec2 look, float open, float happy, float blep, float tilt) {
    if (abs(q.x) > 0.75 || q.y < -0.1 || q.y > 1.4) return;
    float wag = sin(t * (7.0 + 7.0 * happy));
    paint(col, sdSeg(q, vec2(0.2, 0.12), vec2(0.40, 0.22 + 0.07 * wag), 0.034), PUP, q);
    float body = sdEll(q - vec2(0.0, 0.27), vec2(0.27, 0.27));
    body = smin(body, sdEll(q - vec2(0.0, 0.45), vec2(0.2, 0.22)), 0.05);
    body = min(body, sdEll(q - vec2(-0.21, 0.12), vec2(0.12, 0.1)));
    body = min(body, sdEll(q - vec2(0.21, 0.12), vec2(0.12, 0.1)));
    paint(col, body, PUP, q);
    soft(col, max(sdEll(q - vec2(0.0, 0.36), vec2(0.115, 0.21)), body + 0.004), WHITE * 0.96, 1.0);
    // snow resting on her back haunches
    soft(col, max(sdEll(q - vec2(-0.20, 0.215), vec2(0.07, 0.022)) + 0.006 * noise(q * 90.0), body - 0.002), WHITE, 0.9);
    soft(col, max(sdEll(q - vec2(0.21, 0.21), vec2(0.06, 0.02)) + 0.006 * noise(q * 90.0), body - 0.002), WHITE, 0.9);
    for (int i = 0; i < 2; i++) {
        float s = float(i) * 2.0 - 1.0;
        float leg = sdRBox(q - vec2(s * 0.09, 0.14), vec2(0.055, 0.15), 0.04);
        paint(col, leg, PUP, q);
        soft(col, max(leg + 0.004, q.y - 0.13), WHITE * 0.97, 1.0);
        paint(col, sdEll(q - vec2(s * 0.09, 0.025), vec2(0.075, 0.045)), WHITE, q);
        col = mix(col, OUT, inside(sdSeg(q, vec2(s * 0.09 - 0.02, 0.0), vec2(s * 0.09 - 0.02, 0.03), 0.0025)) * 0.7);
        col = mix(col, OUT, inside(sdSeg(q, vec2(s * 0.09 + 0.02, 0.0), vec2(s * 0.09 + 0.02, 0.03), 0.0025)) * 0.7);
    }
    // scarf tail
    vec2 tq = rot(0.10 + 0.06 * sin(t * 1.1)) * (q - vec2(-0.085, 0.53));
    float tail = sdRBox(tq - vec2(0.0, -0.11), vec2(0.048, 0.12), 0.03);
    for (int k = 0; k < 5; k++) {
        float x = -0.034 + float(k) * 0.017;
        paint(col, sdSeg(tq, vec2(x, -0.225), vec2(x + 0.004 * sin(t * 2.0 + float(k)), -0.27), 0.0065), RED, tq);
    }
    paint(col, tail, knit(tq.y * 9.0, tq.x), tq);
    // scarf wrap
    vec2 sq = q - vec2(0.0, 0.6);
    float wrap = sdRBox(sq, vec2(0.185, 0.05), 0.045) + 0.004 * sin(sq.x * 70.0);
    paint(col, wrap, knit(sq.x * 7.0 + 0.5, sq.y * 0.6 + sq.x * 0.3), sq);

    // head
    vec2 hq = rot(tilt) * (q - vec2(0.0, 0.8));
    float flop = 0.06 * sin(t * 0.7) + 0.22 * happy;
    paint(col, sdEll(rot(0.75 + flop) * (hq - vec2(-0.2, 0.08)), vec2(0.11, 0.058)), PUPD, hq);
    paint(col, sdEll(rot(-0.75 - flop) * (hq - vec2(0.2, 0.08)), vec2(0.11, 0.058)), PUPD, hq);
    float head = sdEll(hq, vec2(0.23, 0.18));
    head = smin(head, sdEll(hq - vec2(-0.12, -0.06), vec2(0.13, 0.11)), 0.04);
    head = smin(head, sdEll(hq - vec2(0.12, -0.06), vec2(0.13, 0.11)), 0.04);
    paint(col, head, WHITE, hq);
    // her gray patch over her left eye (viewer's right), sweeping up that side of her head
    float pa = atan(hq.y - 0.06, hq.x - 0.11);
    float spot = smin(sdEll(hq - vec2(0.095, 0.035), vec2(0.095, 0.1)), sdEll(hq - vec2(0.11, 0.15), vec2(0.12, 0.07)), 0.05);
    spot = smin(spot, sdEll(hq - vec2(0.19, 0.03), vec2(0.07, 0.12)), 0.04);
    spot += 0.006 * sin(pa * 5.0 + 1.0);
    spot = max(spot, -sdEll(hq - vec2(0.0, -0.1), vec2(0.115, 0.075)));
    soft(col, max(spot, head + 0.004), PUP * (0.95 + 0.07 * noise(hq * vec2(60.0, 130.0))), 1.0);
    // muzzle light + rosy cheeks
    soft(col, sdEll(hq - vec2(0.0, -0.085), vec2(0.12, 0.08)), vec3(1.0), 0.35);
    soft(col, sdEll(vec2(abs(hq.x) - 0.15, hq.y + 0.065), vec2(0.035, 0.02)), PINK, 0.4);

    // eyes look up at the snowflake
    float sx = hq.x < 0.0 ? -1.0 : 1.0;
    vec2 ec = vec2(sx * 0.085, 0.035);
    vec2 e = hq - ec;
    if (happy > 0.5) {
        float arc = max(abs(length(e + vec2(0.0, 0.02)) - 0.032) - 0.0055, -e.y + 0.002);
        col = mix(col, OUT, inside(arc));
    } else {
        // big glossy puppy eyes, glancing up at the snowflake
        float blink = mix(1.0, 0.1, step(0.965, fract(t * 0.19 + 0.3)));
        vec2 lk = look - ec;
        vec2 dir = length(lk) > 1e-4 ? normalize(lk) : vec2(0.0, 1.0);
        vec2 ep = e - dir * 0.005;
        float eye = sdEll(ep, vec2(0.033, 0.038 * blink));
        col = mix(col, vec3(0.12, 0.08, 0.09), inside(eye));
        col = mix(col, vec3(0.46, 0.28, 0.16), inside(max(sdEll(ep - vec2(0.0, -0.015), vec2(0.024, 0.017 * blink)), eye + 0.004)) * 0.7);
        if (blink > 0.5) {
            col = mix(col, WHITE, inside(sdEll(ep - vec2(-0.010, 0.013), vec2(0.0125, 0.0135))));
            col = mix(col, WHITE, inside(length(ep - vec2(0.012, -0.013)) - 0.0055) * 0.9);
        }
    }
    if (open > 0.12) {
        // happy open smile, tongue ready for the catch
        float mo = max(sdEll(hq - vec2(0.0, -0.098), vec2(0.04, 0.05 * open)), hq.y + 0.098);
        paint(col, mo, vec3(0.45, 0.12, 0.16), hq);
        float tg = sdEll(hq - vec2(0.0, -0.098 - 0.046 * open), vec2(0.027, 0.022));
        col = mix(col, PINK, inside(max(tg, mo + 0.003)));
        col = mix(col, OUT, inside(sdSeg(hq, vec2(-0.042, -0.098), vec2(0.042, -0.098), 0.0035)));
    } else {
        // soft closed smile, with a little tongue tip poking out
        col = mix(col, OUT, inside(max(abs(length(vec2(abs(hq.x) - 0.025, hq.y + 0.095)) - 0.025) - 0.0045, hq.y + 0.095)));
        if (blep > 0.5) {
            float bl = sdEll(hq - vec2(0.012, -0.136), vec2(0.027, 0.026));
            paint(col, max(bl, hq.y + 0.119), PINK, hq);
            col = mix(col, PINK * 0.8, inside(max(sdSeg(hq, vec2(0.012, -0.124), vec2(0.012, -0.15), 0.002), bl)));
            col = mix(col, vec3(1.0, 0.86, 0.9), inside(sdEll(hq - vec2(0.0, -0.14), vec2(0.006, 0.008))) * 0.6);
        }
    }
    col = mix(col, OUT, inside(sdSeg(hq, vec2(0.0, -0.07), vec2(0.0, -0.095), 0.003)) * 0.8);
    paint(col, sdEll(hq - vec2(0.0, -0.045), vec2(0.048, 0.032)), vec3(0.30, 0.26, 0.32), hq);
    col = mix(col, WHITE, inside(length(hq - vec2(-0.015, -0.033)) - 0.009) * 0.8);

    // Santa hat
    vec2 hp = rot(-0.2) * (hq - vec2(0.01, 0.13));
    float sway = sin(t * 1.3);
    float tipx = 0.24 + 0.02 * sway;
    vec2 tipEnd = vec2(tipx + 0.11, 0.19 + 0.02 * sin(t * 1.3 + 0.8));
    float cone = sdTri(hp, vec2(-0.17, 0.0), vec2(0.17, 0.0), vec2(tipx, 0.30)) - 0.012;
    cone = smin(cone, sdSeg(hp, vec2(tipx - 0.01, 0.28), tipEnd, 0.022), 0.03);
    paint(col, cone, RED, hp);
    soft(col, max(cone + 0.004, -(hp.x - 0.02 - hp.y * 0.6)), RED * 0.72, 0.45);
    soft(col, max(sdEll(hp - vec2(-0.04, 0.14), vec2(0.05, 0.02)) + 0.008 * noise(hp * 80.0), cone), WHITE, 0.85);
    float brim = sdRBox(hp - vec2(0.0, 0.01), vec2(0.2, 0.045), 0.04) + 0.01 * (fbm(hp * 40.0) - 0.5);
    paint(col, brim, WHITE, hp);
    float pom = length(hp - tipEnd) - 0.05 + 0.012 * (fbm((hp - tipEnd) * 50.0) - 0.5);
    paint(col, pom, WHITE, hp);
}

// ---------------------------------------------------------------- captions
// A new line pops up over the puppy's head with every snowflake she catches.
const int NPH = 12;
// The lines, packed 5 bits a letter (letter + 1, so 0 is a space), six letters to an int; .w is
// the length. Don't turn this back into a plain 336-entry array: on Intel Iris Xe that took
// ~95% of the frame time, even while no caption was showing.
ivec4 phraseRow(int r) {
    if (r == 0) return ivec4(15991272, 28136, 0, 9);
    else if (r == 2) return ivec4(26755760, 20109804, 0, 11);
    else if (r == 3) return ivec4(691325187, 904237, 0, 10);
    else if (r == 4) return ivec4(26822829, 0, 0, 5);
    else if (r == 5) return ivec4(691325187, 904237, 0, 10);
    else if (r == 6) return ivec4(638432953, 908782, 0, 10);
    else if (r == 8) return ivec4(680546476, 930593376, 0, 12);
    else if (r == 10) return ivec4(180599082, 926647808, 0, 12);
    else if (r == 12) return ivec4(537017831, 29147669, 0, 11);
    else if (r == 14) return ivec4(235556002, 20681, 0, 9);
    else if (r == 15) return ivec4(28907205, 0, 0, 5);
    else if (r == 16) return ivec4(26755112, 0, 0, 5);
    else if (r == 17) return ivec4(144072168, 904993, 0, 10);
    else if (r == 18) return ivec4(15991272, 488, 0, 8);
    else if (r == 19) return ivec4(932725424, 0, 0, 6);
    else if (r == 20) return ivec4(369868243, 926076521, 0, 12);
    else if (r == 22) return ivec4(516953551, 178, 0, 8);
    else if (r == 23) return ivec4(187733392, 27, 0, 7);
    return ivec4(0);
}
int letter(ivec4 row, int i) {
    int w = i < 6 ? row.x : (i < 12 ? row.y : row.z);
    return ((w >> (5 * (i - (i / 6) * 6))) & 31) - 1;
}

#define SG(a, b, c, e) d = min(d, sdSeg(p, vec2(a, b), vec2(c, e), 0.0));
// Rounded stroke font, letter box 0.6 x 1.0. A=0 .. Z=25, 26 = '!', -1 = space.
float glyph(int c, vec2 p) {
    float d = 1e5;
    if (c < 0) return d;
    if (c == 0) { SG(0., 0., .3, 1.) SG(.3, 1., .6, 0.) SG(.12, .4, .48, .4) }
    else if (c == 1) { SG(0., 0., 0., 1.) SG(0., 1., .4, 1.) SG(.4, 1., .55, .88) SG(.55, .88, .55, .64) SG(.55, .64, .4, .52) SG(0., .52, .42, .52) SG(.42, .52, .6, .38) SG(.6, .38, .6, .14) SG(.6, .14, .45, 0.) SG(.45, 0., 0., 0.) }
    else if (c == 2) { d = max(abs(sdEll(p - vec2(.3, .5), vec2(.3, .5))), -sdBox(p - vec2(.6, .5), vec2(.2, .2))); }
    else if (c == 3) { SG(0., 0., 0., 1.) SG(0., 1., .3, 1.) SG(.3, 1., .55, .8) SG(.55, .8, .6, .5) SG(.6, .5, .55, .2) SG(.55, .2, .3, 0.) SG(.3, 0., 0., 0.) }
    else if (c == 4) { SG(0., 0., 0., 1.) SG(0., 1., .6, 1.) SG(0., .5, .45, .5) SG(0., 0., .6, 0.) }
    else if (c == 5) { SG(0., 0., 0., 1.) SG(0., 1., .6, 1.) SG(0., .5, .45, .5) }
    else if (c == 6) { d = max(abs(sdEll(p - vec2(.3, .5), vec2(.3, .5))), -sdBox(p - vec2(.62, .66), vec2(.2, .14))); SG(.34, .44, .6, .44) }
    else if (c == 7) { SG(0., 0., 0., 1.) SG(.6, 0., .6, 1.) SG(0., .5, .6, .5) }
    else if (c == 8) { SG(.3, 0., .3, 1.) SG(.12, 0., .48, 0.) SG(.12, 1., .48, 1.) }
    else if (c == 9) { SG(.6, 1., .6, .25) SG(.6, .25, .45, 0.) SG(.45, 0., .15, 0.) SG(.15, 0., 0., .2) }
    else if (c == 10) { SG(0., 0., 0., 1.) SG(.6, 1., 0., .42) SG(.2, .58, .6, 0.) }
    else if (c == 11) { SG(0., 1., 0., 0.) SG(0., 0., .6, 0.) }
    else if (c == 12) { SG(0., 0., 0., 1.) SG(0., 1., .3, .5) SG(.3, .5, .6, 1.) SG(.6, 1., .6, 0.) }
    else if (c == 13) { SG(0., 0., 0., 1.) SG(0., 1., .6, 0.) SG(.6, 0., .6, 1.) }
    else if (c == 14) { d = abs(sdEll(p - vec2(.3, .5), vec2(.3, .5))); }
    else if (c == 15 || c == 17) { SG(0., 0., 0., 1.) SG(0., 1., .42, 1.) SG(.42, 1., .6, .85) SG(.6, .85, .6, .65) SG(.6, .65, .42, .5) SG(.42, .5, 0., .5) if (c == 17) { SG(.25, .5, .6, 0.) } }
    else if (c == 18) { SG(.6, .88, .45, 1.) SG(.45, 1., .15, 1.) SG(.15, 1., 0., .85) SG(0., .85, 0., .66) SG(0., .66, .15, .53) SG(.15, .53, .45, .47) SG(.45, .47, .6, .34) SG(.6, .34, .6, .15) SG(.6, .15, .45, 0.) SG(.45, 0., .15, 0.) SG(.15, 0., 0., .12) }
    else if (c == 19) { SG(0., 1., .6, 1.) SG(.3, 1., .3, 0.) }
    else if (c == 20) { SG(0., 1., 0., .25) SG(0., .25, .15, 0.) SG(.15, 0., .45, 0.) SG(.45, 0., .6, .25) SG(.6, .25, .6, 1.) }
    else if (c == 21) { SG(0., 1., .3, 0.) SG(.3, 0., .6, 1.) }
    else if (c == 22) { SG(0., 1., .12, 0.) SG(.12, 0., .3, .55) SG(.3, .55, .48, 0.) SG(.48, 0., .6, 1.) }
    else if (c == 24) { SG(0., 1., .3, .5) SG(.6, 1., .3, .5) SG(.3, .5, .3, 0.) }
    else if (c == 26) { SG(.3, 1., .3, .32) d = min(d, length(p - vec2(.3, .02))); }
    return d;
}

float textLineD(vec2 p, ivec4 row, int n, float size) {
    float adv = size * 0.82;
    float fi = floor(p.x / adv);
    float d = 1e5;
    for (int j = -1; j <= 1; j++) {
        int i = int(fi) + j;
        if (i < 0 || i >= n) continue;
        d = min(d, glyph(letter(row, i), (p - vec2(float(i) * adv, 0.0)) / size) * size);
    }
    return d;
}

// Candy-cane lettering: cream fill, red rim, soft navy halo and a warm glow.
void caption(inout vec3 col, vec2 p, vec2 c, int ph, float size, float alpha) {
    if (alpha <= 0.0 || abs(p.x - c.x) > size * 7.5 || p.y < c.y - size * 0.6 || p.y > c.y + size * 3.2) return;
    ivec4 r1 = phraseRow(ph * 2), r2 = phraseRow(ph * 2 + 1);
    int n1 = r1.w, n2 = r2.w;
    float lh = size * 1.5;
    float y1 = n2 > 0 ? c.y + lh : c.y;
    float w1 = (float(n1) - 1.0) * size * 0.82 + 0.6 * size;
    float d = textLineD(p - vec2(c.x - w1 * 0.5, y1), r1, n1, size);
    if (n2 > 0) {
        float w2 = (float(n2) - 1.0) * size * 0.82 + 0.6 * size;
        d = min(d, textLineD(p - vec2(c.x - w2 * 0.5, c.y), r2, n2, size));
    }
    float sw = size * 0.1;
    col = mix(col, vec3(0.06, 0.08, 0.20), smoothstep(sw * 4.5, sw * 1.5, d) * 0.4 * alpha);
    col = mix(col, RED, smoothstep(sw * 2.0 + PX, sw * 2.0 - PX, d) * alpha);
    vec3 fillc = mix(vec3(1.0, 0.97, 0.92), vec3(1.0, 0.88, 0.74), smoothstep(c.y + size * 2.5, c.y - size * 0.2, p.y) * 0.5);
    col = mix(col, fillc, smoothstep(sw + PX, sw - PX, d) * alpha);
    col += GOLD * exp(-max(d, 0.0) / (size * 0.3)) * 0.10 * alpha;
}

// ---------------------------------------------------------------- main
void mainImage(out vec4 O, in vec2 F) {
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    vec2 uv = F / iResolution.xy;
    float t = iTime;
    PX = 1.0 / iResolution.y;
    AA = 1.2 * PX;
    LW = 0.0042;

    float S = 0.46 * min(1.0, ar / 0.95);
    float X0 = ar * 0.5;

    vec3 col = background(p, ar, t);

    // far ridge with misty pines, then a nearer ridge with village-lit pines
    vec3 fog1 = vec3(0.50, 0.57, 0.76);
    col = mix(col, fog1 + 0.06, smoothstep(PX, -PX, p.y - ridge(p.x, 0.33, 2.0)));
    pines(col, p, 0.33, 2.0, 0.05, 0.09, mix(PINE, fog1, 0.72), fog1 + 0.12, 0.0, t);
    vec3 fog2 = vec3(0.62, 0.69, 0.87);
    col = mix(col, fog2, smoothstep(PX, -PX, p.y - ridge(p.x, 0.25, 5.0)));
    pines(col, p, 0.25, 5.0, 0.10, 0.19, mix(PINE, fog2, 0.42), vec3(0.86, 0.90, 1.0), 0.8, t);
    dotLayer(col, p, t, 0.03, 0.025, 0.0018, 0.45, 1.0);

    // foreground snow field
    float g = ridge(p.x, 0.16, 4.0);
    if (p.y < g + PX * 2.0) {
        float depth = clamp((g - p.y) / max(g, 0.01), 0.0, 1.0);
        vec3 sf = mix(vec3(0.82, 0.87, 0.98), vec3(0.60, 0.68, 0.88), depth);
        sf *= 0.93 + 0.09 * fbm(p * vec2(3.0, 14.0));
        sf += vec3(0.08) * smoothstep(0.02, 0.0, g - p.y);
        col = mix(col, sf, smoothstep(PX, -PX, p.y - g));
        vec2 gi = floor(F / 3.0);
        float gh = hash(gi);
        if (gh > 0.985) col += vec3(0.8, 0.9, 1.0) * (0.5 + 0.5 * sin(t * (2.0 + gh * 4.0) + gh * 90.0)) * 0.6;
        // pawprints wandering in from the right
        for (int i = 0; i < 9; i++) {
            float fi = float(i);
            float k = fi / 8.0;
            vec2 c = vec2(X0 + S * 0.62 + fi * 0.07 * S / 0.46 * (1.0 - 0.4 * k), 0.02 + 0.11 * k);
            c.y += (mod(fi, 2.0) - 0.5) * 0.018 * (1.0 - 0.5 * k);
            float s = 0.012 * (1.0 - 0.55 * k) * S / 0.46;
            vec2 pp = (p - c) / s;
            float d = sdEll(pp, vec2(0.9, 0.7));
            d = min(d, length(pp - vec2(-0.95, 0.9)) - 0.38);
            d = min(d, length(pp - vec2(0.0, 1.25)) - 0.38);
            d = min(d, length(pp - vec2(0.95, 0.9)) - 0.38);
            col = mix(col, vec3(0.50, 0.58, 0.80), smoothstep(0.15, -0.15, d) * 0.55);
        }
    }

    // the snowflake she is about to catch
    float T = 9.0, C = 0.62;   // cycle length, and the moment of the catch within it
    float cyc = floor(t / T), f = fract(t / T);
    float hs = hash1(cyc * 3.7 + 1.0);
    vec2 mouth = vec2(X0, 0.035 + S * 0.69);
    vec2 start = vec2(X0 + (hs - 0.5) * min(ar, 1.4) * 0.7, 1.08);
    float k = clamp(f / C, 0.0, 1.0);
    vec2 fp = vec2(mix(start.x, mouth.x, smoothstep(0.0, 1.0, k)) + 0.05 * sin(t * 1.6 + hs * 6.0) * (1.0 - k), mix(start.y, mouth.y, k));
    float chomp = smoothstep(C, C + 0.01, f) * (1.0 - smoothstep(C + 0.04, C + 0.06, f));
    float happy = smoothstep(C + 0.015, C + 0.03, f) * (1.0 - smoothstep(0.95, 0.98, f));
    float open = f < C ? smoothstep(C - 0.16, C - 0.03, f) : 0.0;
    float blep = chomp < 0.5 ? 1.0 : 0.0;
    float tilt = clamp((fp.x - X0) / S * 0.6, -0.28, 0.28) * (1.0 - happy);

    // the Christmas tree, presents and the kitten, beside the puppy when there is room
    if (ar > 1.25) {
        float TS = 0.60 * S / 0.46;
        float tx = X0 - S * 1.55;
        vec2 to = vec2(tx, ridge(tx, 0.16, 4.0) - 0.03);
        vec2 tq = (p - to) / TS;
        SC = TS; xmasTree(col, tq, t);
        soft(col, sdEll(tq - vec2(0.0, -0.005), vec2(0.34, 0.035)) + 0.01 * noise(tq * 30.0), vec3(0.84, 0.89, 1.0), 0.9);
        // cosy shade under the lowest branches
        col = mix(col, vec3(0.30, 0.36, 0.55), smoothstep(0.03, -0.03, sdEll(tq - vec2(0.08, 0.035), vec2(0.3, 0.05))) * 0.5);

        // The kitten stays put under the tree, timed opposite the puppy. While she waits a
        // stray flake finds him: one round it lands on his head (startle, grumpy
        // side-eye, head shake), the next on his tail (one eye cracks open, tail flick).
        float D = 0.30;
        bool headEv = mod(cyc, 2.0) < 0.5;
        float ev = headEv ? 1.0 : 0.0;
        float wide = ev * smoothstep(D, D + 0.005, f) * (1.0 - smoothstep(D + 0.045, D + 0.055, f));
        float annoy = ev * smoothstep(D + 0.045, D + 0.06, f) * (1.0 - smoothstep(D + 0.22, D + 0.27, f));
        float shake = ev * smoothstep(D + 0.12, D + 0.125, f) * (1.0 - smoothstep(D + 0.155, D + 0.165, f));
        float flick = (1.0 - ev) * smoothstep(D + 0.03, D + 0.04, f) * (1.0 - smoothstep(D + 0.09, D + 0.12, f));
        float squint = (1.0 - ev) * smoothstep(D + 0.01, D + 0.025, f) * (1.0 - smoothstep(D + 0.17, D + 0.2, f));
        float CS = 0.2;
        vec2 cpos = vec2(0.07, 0.0);
        SC = TS * CS;
        kitten(col, (tq - cpos) / CS, t, wide, annoy, shake, flick, squint);
        SC = TS;
        present(col, tq - vec2(-0.36, 0.06), vec2(0.07, 0.06), vec3(0.16, 0.45, 0.42), vec3(0.95, 0.93, 0.90));
        present(col, tq - vec2(0.34, 0.065), vec2(0.075, 0.065), vec3(0.75, 0.12, 0.16), GOLD);
        present(col, tq - vec2(0.48, 0.04), vec2(0.045, 0.04), vec3(0.28, 0.40, 0.78), vec3(0.95, 0.93, 0.90));
        SC = 1.0;

        // the flake that lands on him, sits there, then gets shaken or flicked off
        vec2 land = to + TS * (cpos + CS * (headEv ? vec2(-0.22, 0.86) : vec2(-0.16, 0.2)));
        float hitT = headEv ? D + 0.12 : D + 0.035;
        vec2 away = headEv ? vec2(-0.12, 0.05) : vec2(0.10, 0.14);
        float fs = 0.011 * TS / 0.6;
        if (f > D - 0.16 && f < hitT + 0.05) {
            vec2 dp;
            float fa = 1.0;
            if (f < D) {
                float kk = (f - (D - 0.16)) / 0.16;
                dp = mix(land + vec2(0.10 * TS, 0.5 * TS), land, kk) + vec2(0.02 * TS * sin(t * 2.0) * (1.0 - kk), 0.0);
            } else if (f < hitT) {
                dp = land;
                fa = 1.0 - 0.25 * (f - D) / 0.12;
            } else {
                float kk = (f - hitT) / 0.05;
                dp = land + (away + vec2(0.0, -0.1 * kk)) * TS * kk;
                fa = 0.8 * (1.0 - kk);
            }
            drawFlake(col, rot(t * 0.5) * (p - dp), fs, 0.61, PX * 0.3, fa);
        }
        // grumpy anger mark next to his ear
        if (annoy > 0.01) {
            float ms = 0.045 * TS * (0.8 + 0.2 * annoy + 0.06 * sin(t * 10.0));
            vec2 m = (p - (to + TS * (cpos + CS * vec2(0.10, 0.95)))) / ms;
            vec2 am = abs(m);
            float vein = abs(length(am - vec2(0.6)) - 0.45) - 0.09;
            vein = max(vein, max(am.x, am.y) - 0.6);
            vein = max(vein, 0.14 - min(am.x, am.y));
            col = mix(col, vec3(0.92, 0.30, 0.36), smoothstep(0.06, -0.06, vein) * annoy);
        }
    }

    // snow behind the puppy: fine flurries and two depths of ice crystals
    dotLayer(col, p, t, 0.045, 0.045, 0.0028, 0.7, 7.0);
    flakeLayer(col, p, t, 0.12, 0.05, 0.017, PX * 0.4, 0.85, 3.0, 0.55);
    flakeLayer(col, p, t, 0.24, 0.07, 0.036, PX * 0.3, 1.0, 11.0, 0.5);
    garland(col, p, t);

    // her shadow and the drift she sits in
    col = mix(col, vec3(0.50, 0.57, 0.80), smoothstep(0.025 * S, -0.025 * S, sdEll(p - vec2(X0 + 0.04 * S, 0.04), vec2(0.40 * S, 0.035 * S))) * 0.5);
    SC = S;
    vec2 pq = (p - vec2(X0, 0.035)) / S;
    vec2 look = rot(tilt) * ((fp - vec2(X0, 0.035)) / S - vec2(0.0, 0.8));
    puppy(col, pq, t, look, open, happy, blep, tilt);
    // little tufts of snow over her front paws
    for (int i = 0; i < 2; i++) {
        float s = float(i) * 2.0 - 1.0;
        float tuft = sdEll(pq - vec2(s * 0.09, -0.012), vec2(0.095, 0.022)) + 0.01 * (fbm(pq * vec2(30.0, 12.0) + s) - 0.5);
        soft(col, tuft, vec3(0.86, 0.90, 1.0) * (0.97 + 0.05 * noise(pq * 60.0)), 0.95);
    }
    SC = 1.0;

    if (f < C) {
        col += vec3(0.6, 0.78, 1.0) * exp(-length(p - fp) * 30.0) * 0.18;
        drawFlake(col, rot(t * 0.7) * (p - fp), 0.026 * (0.8 + 0.2 * S / 0.46), 0.37 + hs * 0.5, PX * 0.3, 1.0);
    } else {
        // a new Christmas line pops up over her head with each catch
        float ca = smoothstep(C + 0.01, C + 0.04, f) * (1.0 - smoothstep(0.93, 0.98, f));
        float pop = 0.75 + 0.25 * smoothstep(C + 0.01, C + 0.05, f) + 0.08 * sin(clamp((f - C - 0.01) / 0.06, 0.0, 1.0) * PI);
        float tsize = min(0.05, ar * 0.8 / (13.0 * 0.82)) * pop;
        caption(col, p, vec2(X0, 0.035 + S * 1.45 + (f - C) * 0.04), int(mod(cyc, float(NPH))), tsize, ca);
        // a little ring of twinkles bursting out around her head
        float e = clamp((f - C) / 0.2, 0.0, 1.0);
        float fade = smoothstep(0.0, 0.12, e) * (1.0 - smoothstep(0.5, 1.0, e));
        vec2 hc = vec2(X0, 0.035 + S * 0.82);
        for (int i = 0; i < 8; i++) {
            float fi = float(i);
            float a = fi / 8.0 * 2.0 * PI + hs * 3.0;
            vec2 sp = p - (hc + vec2(cos(a) * 1.2, sin(a)) * (0.30 + 0.12 * e) * S);
            float sz = 0.009 * (1.0 - 0.5 * e);
            float sd = min(sdEll(sp, vec2(sz, sz * 0.16)), sdEll(sp, vec2(sz * 0.16, sz)));
            col += vec3(0.88, 0.94, 1.0) * (smoothstep(PX * 1.5, -PX, sd) + exp(-length(sp) * 160.0) * 0.5) * fade;
        }
    }

    // snow in front: flurries and soft out-of-focus flakes near the lens
    dotLayer(col, p, t, 0.085, 0.09, 0.0055, 0.75, 13.0);
    bokehLayer(col, p, t, 0.42, 0.11, 0.05, 1.0, 21.0);

    // finish: gentle vignette, slight lift, fine grain
    col *= 1.0 - 0.22 * pow(length((uv - 0.5) * vec2(1.0, 1.15)) * 1.3, 2.0);
    col = pow(max(col, 0.0), vec3(0.96));
    col += (hash(F + floor(t * 30.0)) - 0.5) * 0.012;
    O = vec4(clamp(col, 0.0, 1.0), 1.0);
}
