// name: Retro - Rainy Noir City
// A rainy night seen through an apartment window: theater marquee, fire escapes, the El.
// Rare events: lightning, and a stranger crossing a lit window across the street.

const vec3 INK = vec3(0.09, 0.07, 0.08);
const vec3 CREAM = vec3(0.96, 0.91, 0.78);
const vec3 ORANGE = vec3(0.94, 0.45, 0.13);
const vec3 RED = vec3(0.80, 0.18, 0.15);
const vec3 TEAL = vec3(0.27, 0.55, 0.52);
const vec3 MUSTARD = vec3(0.93, 0.72, 0.22);
const vec3 PURPLE = vec3(0.30, 0.18, 0.36);

float AA, LW, SC = 1.0;
vec2 FRAG;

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
float halftone(float v) { vec2 q = rot(0.785) * FRAG / (iResolution.y / 140.0); float r = sqrt(clamp(v, 0.0, 1.0)) * 0.62; return smoothstep(r + 0.12, r - 0.12, length(fract(q) - 0.5)); }
float inside(float d) { return smoothstep(AA, -AA, d * SC); }
void fill(inout vec3 col, float d, vec3 c) { col = mix(col, INK, inside(d - LW / SC)); col = mix(col, c, inside(d)); }
void inkd(inout vec3 col, float d) { col = mix(col, INK, inside(d)); }
void dots(inout vec3 col, float d, vec3 c, float v) { col = mix(col, c, halftone(v) * inside(d)); }

// Stroke font, letter box 0.6 x 1.0. 0 E 1 A 2 T 3 S 4 R 5 I 6 Z 7 D 8 V 9 N
float letter(int c, vec2 p) {
    float d = 1e5;
    if (c == 0) { d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0)), min(sdSeg(p, vec2(0, 0.5), vec2(0.45, 0.5), 0.0), sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0))); }
    else if (c == 1) { d = min(min(sdSeg(p, vec2(0, 0), vec2(0.3, 1), 0.0), sdSeg(p, vec2(0.3, 1), vec2(0.6, 0), 0.0)), sdSeg(p, vec2(0.12, 0.4), vec2(0.48, 0.4), 0.0)); }
    else if (c == 2) { d = min(sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0), sdSeg(p, vec2(0.3, 1), vec2(0.3, 0), 0.0)); }
    else if (c == 3) { d = min(min(sdSeg(p, vec2(0.6, 1), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0, 0.5), 0.0)), min(min(sdSeg(p, vec2(0, 0.5), vec2(0.6, 0.5), 0.0), sdSeg(p, vec2(0.6, 0.5), vec2(0.6, 0), 0.0)), sdSeg(p, vec2(0.6, 0), vec2(0, 0), 0.0))); }
    else if (c == 4) { d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0)), min(min(sdSeg(p, vec2(0.6, 1), vec2(0.6, 0.5), 0.0), sdSeg(p, vec2(0.6, 0.5), vec2(0, 0.5), 0.0)), sdSeg(p, vec2(0.2, 0.5), vec2(0.6, 0), 0.0))); }
    else if (c == 5) { d = min(sdSeg(p, vec2(0.3, 0), vec2(0.3, 1), 0.0), min(sdSeg(p, vec2(0.1, 0), vec2(0.5, 0), 0.0), sdSeg(p, vec2(0.1, 1), vec2(0.5, 1), 0.0))); }
    else if (c == 6) { d = min(sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0), min(sdSeg(p, vec2(0.6, 1), vec2(0, 0), 0.0), sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0))); }
    else if (c == 7) { d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.35, 1), 0.0)), min(min(sdSeg(p, vec2(0.35, 1), vec2(0.6, 0.7), 0.0), sdSeg(p, vec2(0.6, 0.7), vec2(0.6, 0.3), 0.0)), min(sdSeg(p, vec2(0.6, 0.3), vec2(0.35, 0), 0.0), sdSeg(p, vec2(0.35, 0), vec2(0, 0), 0.0)))); }
    else if (c == 8) { d = min(sdSeg(p, vec2(0, 1), vec2(0.3, 0), 0.0), sdSeg(p, vec2(0.3, 0), vec2(0.6, 1), 0.0)); }
    else if (c == 9) { d = min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), min(sdSeg(p, vec2(0, 1), vec2(0.6, 0), 0.0), sdSeg(p, vec2(0.6, 0), vec2(0.6, 1), 0.0))); }
    return d;
}


float fbm2(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 3; i++) { v += a * noise(p); p = p * 2.1 + 1.3; a *= 0.5; } return v; }

// One row of buildings. Returns coverage in .x, lit-window mask in .y, roofline height in .z.
vec3 skyline(vec2 p, float layer, float t) {
    float w = 0.07 + layer * 0.03;
    float id = floor(p.x / w);
    float h = hash1(id * 3.1 + layer * 17.0);
    float top = 0.42 + layer * 0.0 + (0.12 + 0.28 * h) * (1.0 - layer * 0.35);
    float lx = p.x - id * w;
    float body = step(p.y, top) * step(0.004, lx) * step(lx, w - 0.004);
    vec2 wg = vec2(lx / (w / 4.0), p.y / 0.025);
    vec2 wi = floor(wg);
    float on = step(0.7 - layer * 0.12, hash(wi + id * 9.0 + layer));
    on *= step(0.9, hash1(floor(t * 0.05) + wi.x * 3.0 + wi.y)) * 0.0 + 1.0;
    float flick = step(0.03, hash1(floor(t * 6.0) + id + wi.y)) * 0.3 + 0.7;
    float win = on * step(0.25, fract(wg.x)) * step(fract(wg.x), 0.75) * step(0.3, fract(wg.y)) * step(fract(wg.y), 0.75) * step(p.y, top - 0.02) * step(lx, w - 0.012) * step(0.012, lx);
    return vec3(body, win * flick, top);
}

vec3 city(vec2 p, float t, float flash, float ar) {
    vec3 col = mix(vec3(0.16, 0.27, 0.33), vec3(0.04, 0.05, 0.12), smoothstep(0.3, 1.0, p.y));
    float cl = fbm2(vec2(p.x * 2.0 - t * 0.02, p.y * 4.0));
    col = mix(col, vec3(0.03, 0.04, 0.09), smoothstep(0.45, 0.8, cl) * smoothstep(0.55, 0.9, p.y) * 0.8);
    col += vec3(0.75, 0.8, 0.95) * flash * (0.4 + 0.6 * smoothstep(0.4, 1.0, p.y));
    col = mix(col, INK, halftone(smoothstep(0.5, 1.0, p.y) * 0.4) * 0.4);

    for (int l = 0; l < 2; l++) {
        float fl = float(l);
        vec3 b = skyline(p + vec2(fl * 0.37, 0.0), fl, t);
        vec3 bc = mix(vec3(0.1, 0.14, 0.22), vec3(0.06, 0.07, 0.13), fl);
        bc += vec3(0.4, 0.45, 0.6) * flash * 0.3;
        col = mix(col, bc, b.x);
        col = mix(col, mix(vec3(0.9, 0.7, 0.3), vec3(1.0, 0.85, 0.5), fl), b.y * b.x * (0.6 + 0.4 * fl));
        if (l == 1) {
            float w = 0.1;
            float id = floor((p.x + 0.37) / w);
            if (hash1(id * 5.5) > 0.6) {
                vec2 tq = vec2(p.x + 0.37 - (id + 0.5) * w, p.y - b.z);
                float tower = sdRBox(tq - vec2(0.0, 0.05), vec2(0.022, 0.025), 0.006);
                tower = min(tower, sdTri(tq, vec2(-0.026, 0.074), vec2(0.026, 0.074), vec2(0.0, 0.095)));
                tower = min(tower, min(sdSeg(tq, vec2(-0.016, 0.0), vec2(-0.018, 0.026), 0.002), sdSeg(tq, vec2(0.016, 0.0), vec2(0.018, 0.026), 0.002)));
                col = mix(col, vec3(0.05, 0.06, 0.1), inside(tower));
            }
        }
    }

    // theater with marquee and RITZ blade sign
    vec2 th = vec2(ar * 0.72, 0.0);
    vec2 tq = p - th;
    float fac = sdBox(tq - vec2(0.0, 0.3), vec2(0.13, 0.3));
    fill(col, fac, vec3(0.2, 0.12, 0.18));
    float mq = sdRBox(tq - vec2(0.0, 0.42), vec2(0.15, 0.035), 0.01);
    fill(col, mq, vec3(0.95, 0.85, 0.6));
    for (int i = 0; i < 24; i++) {
        float fi = float(i);
        float u = fi / 24.0;
        vec2 bp = u < 0.5 ? vec2(-0.145 + u * 4.0 * 0.145, 0.452) : vec2(-0.145 + (u - 0.5) * 4.0 * 0.145, 0.388);
        float on = step(0.5, fract(fi / 3.0 - t * 2.5));
        col = mix(col, mix(vec3(0.5, 0.35, 0.2), vec3(1.0, 0.95, 0.6), on), inside(length(tq - bp) - 0.004));
        col += vec3(1.0, 0.8, 0.4) * on * exp(-length(tq - bp) * 260.0) * 0.6;
    }
    for (int i = 0; i < 3; i++) inkd(col, sdBox(tq - vec2(-0.08 + float(i) * 0.08, 0.42), vec2(0.03, 0.005)));
    vec2 bl = tq - vec2(0.1, 0.79);
    fill(col, sdRBox(bl, vec2(0.035, 0.12), 0.01), vec3(0.12, 0.07, 0.12));
    int word[4] = int[4](4, 5, 2, 6);
    float txt = 1e5;
    for (int i = 0; i < 4; i++) {
        vec2 lp = (bl - vec2(-0.016, 0.06 - float(i) * 0.055)) / 0.045;
        txt = min(txt, letter(word[i], lp) * 0.045);
    }
    float buzz = step(0.06, hash1(floor(t * 12.0))) * 0.35 + 0.65;
    col = mix(col, vec3(1.0, 0.35, 0.3) * buzz, smoothstep(0.0045, 0.0025, txt));
    col += RED * exp(-txt * 110.0) * 0.5 * buzz;
    col += RED * 0.12 * exp(-length(bl) * 6.0) * buzz;

    // elevated train line
    float ty = 0.3;
    float girder = min(sdBox(p - vec2(ar * 0.5, ty), vec2(ar, 0.006)), sdBox(p - vec2(ar * 0.5, ty - 0.035), vec2(ar, 0.005)));
    float tx = fract(p.x / 0.04) * 0.04;
    girder = min(girder, max(abs(p.y - ty + 0.0175) - 0.0175, abs(tx - 0.02 - (p.y - ty + 0.0175) * 1.1) - 0.0025));
    float pillars = max(abs(fract(p.x / 0.32) * 0.32 - 0.16) - 0.008, p.y - ty);
    col = mix(col, vec3(0.03, 0.03, 0.06), inside(min(girder, pillars)));
    float tc = floor(t / 22.0), tph = fract(t / 22.0);
    float trainX = mix(-1.5, ar + 0.2, smoothstep(0.1, 0.45, tph));
    for (int i = 0; i < 3; i++) {
        vec2 cq = p - vec2(trainX + float(i) * 0.42, ty + 0.042);
        float car = sdRBox(cq - vec2(0.2, 0.0), vec2(0.195, 0.033), 0.012);
        fill(col, car, vec3(0.25, 0.4, 0.42));
        vec2 wg = vec2((cq.x - 0.02) / 0.045, cq.y + 0.005);
        float win = step(0.2, fract(wg.x)) * step(fract(wg.x), 0.8) * step(abs(wg.y), 0.012) * step(0.0, cq.x - 0.02) * step(cq.x, 0.38);
        col = mix(col, vec3(1.0, 0.88, 0.5), win * inside(car));
        float spark = step(0.85, hash1(floor(t * 20.0) + float(i))) * step(0.5, hash1(tc));
        col += vec3(0.6, 0.85, 1.0) * spark * exp(-length(cq - vec2(0.3, -0.04)) * 120.0);
    }

    // brick building across the street with a fire escape
    float bx = p.x;
    float bb = sdBox(p - vec2(0.24, 0.12), vec2(0.26, 0.4));
    fill(col, bb, vec3(0.32, 0.14, 0.14));
    dots(col, bb, vec3(0.18, 0.07, 0.09), 0.35);
    float figCyc = floor(t / 40.0), figPh = fract(t / 40.0);
    float figOn = step(0.35, hash1(figCyc * 2.3));
    for (int r = 0; r < 4; r++) {
        for (int c = 0; c < 3; c++) {
            vec2 wc = vec2(0.08 + float(c) * 0.15, 0.1 + float(r) * 0.11);
            float w = sdBox(p - wc, vec2(0.035, 0.035));
            float lit = step(0.45, hash(vec2(float(r), float(c)) + 4.0));
            vec3 wcol = lit > 0.5 ? mix(vec3(0.95, 0.7, 0.35), vec3(1.0, 0.85, 0.55), p.y - wc.y + 0.5) : vec3(0.08, 0.09, 0.14);
            fill(col, w, wcol);
            if (lit > 0.5 && r == 1 && c == 1 && figOn > 0.0) {
                float fx = mix(-0.06, 0.06, smoothstep(0.2, 0.5, figPh));
                vec2 fq = p - wc - vec2(fx, -0.035);
                float fig = min(length(fq - vec2(0.0, 0.052)) - 0.011, sdRBox(fq - vec2(0.0, 0.02), vec2(0.014, 0.025), 0.006));
                fig = min(fig, sdBox(fq - vec2(0.0, 0.064), vec2(0.016, 0.002)));
                fig = min(fig, sdRBox(fq - vec2(0.0, 0.07), vec2(0.01, 0.006), 0.002));
                col = mix(col, INK, inside(max(fig, w)));
            }
            inkd(col, max(abs(p.x - wc.x) - 0.002, w));
        }
    }
    float fe = 1e5;
    for (int r = 0; r < 4; r++) {
        float y = 0.065 + float(r) * 0.11;
        fe = min(fe, sdBox(p - vec2(0.31, y), vec2(0.075, 0.003)));
        fe = min(fe, sdBox(p - vec2(0.31, y + 0.025), vec2(0.075, 0.002)));
        float rx = fract((p.x - 0.235) / 0.025) * 0.025;
        fe = min(fe, max(max(abs(rx - 0.0125) - 0.0015, abs(p.y - y - 0.0125) - 0.0125), abs(p.x - 0.31) - 0.075));
        if (r < 3) fe = min(fe, sdSeg(p, vec2(0.25, y), vec2(0.37, y + 0.11), 0.003));
    }
    col = mix(col, vec3(0.03, 0.03, 0.05), inside(fe));

    vec2 rq = vec2(p.x * 160.0 + p.y * 25.0, p.y * 3.0 + t * 6.0);
    float rain = step(0.9, hash(floor(rq))) * smoothstep(0.5, 0.0, abs(fract(rq.x) - 0.5) * 2.0 - 0.6);
    col += vec3(0.55, 0.65, 0.8) * rain * 0.12;
    return col;
}

void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.0055;
    float st = floor(t * 8.0);
    vec2 pb = p + (vec2(noise(p * 9.0 + st * 3.1), noise(p * 9.0 + st * 3.1 + 17.0)) - 0.5) * 0.003;

    float lc = floor(t / 30.0), lph = fract(t / 30.0);
    float flash = step(0.4, hash1(lc * 7.7)) * (smoothstep(0.5, 0.505, lph) * smoothstep(0.52, 0.51, lph) + 0.6 * smoothstep(0.53, 0.535, lph) * smoothstep(0.56, 0.545, lph));

    // rain on the window: sliding drops with trails, plus beads
    vec2 off = vec2(0.0);
    float clear = 0.0, rim = 0.0, drops = 0.0;
    for (int l = 0; l < 2; l++) {
        float fl = float(l);
        float cols = 20.0 + fl * 13.0;
        vec2 g = vec2(p.x * cols, p.y * 2.5 + fl * 0.37);
        vec2 id = floor(g);
        vec2 f = fract(g) - 0.5;
        float h = hash(id + fl * 3.0);
        float y = 0.5 - fract(t * (0.08 + 0.12 * h) + h);
        float x = (h - 0.5) * 0.5 + 0.12 * sin(y * 9.0 + h * 6.0);
        vec2 dp = (f - vec2(x, y)) * vec2(1.0 / cols, 1.0 / 2.5);
        float r = 0.0045 + 0.003 * h;
        float d = length(dp * vec2(1.0, 0.85)) - r;
        float drop = smoothstep(0.0008, -0.0008, d) * step(0.3, h);
        off += dp / r * 0.012 * drop;
        rim += smoothstep(0.0012, 0.0, abs(d + 0.0008)) * step(0.3, h) * step(dp.y, 0.0);
        float trail = step(0.0, dp.y) * step(dp.y, 0.12) * smoothstep(r * 0.7, 0.0, abs(dp.x)) * step(0.3, h);
        clear = max(clear, trail * (1.0 - dp.y / 0.12));
        float bead = smoothstep(0.0025, 0.001, length(vec2(dp.x, fract(dp.y / 0.02) * 0.02 - 0.01))) * trail * step(0.004, dp.y);
        off += vec2(0.0, 0.004) * bead;
        clear = max(clear, drop);
        drops = max(drops, drop);
    }
    vec2 bg = p * vec2(90.0, 90.0);
    vec2 bi = floor(bg);
    vec2 bf = fract(bg) - 0.5;
    float bh = hash(bi);
    float bd = length(bf - (vec2(hash(bi + 3.0), hash(bi + 5.0)) - 0.5) * 0.5) - 0.12 * bh;
    float bead = smoothstep(0.02, -0.02, bd) * step(0.78, bh) * (1.0 - clear);
    off += (bf * 0.01) * bead;

    vec3 col = city(pb + off, t, flash, ar);
    vec3 fogc = vec3(0.35, 0.4, 0.48);
    col = mix(col, fogc, 0.12 * (1.0 - clear * 0.5));
    col = mix(col, col * 1.25 + vec3(0.05, 0.06, 0.08), drops);
    col += vec3(0.85, 0.9, 1.0) * rim * 0.45;
    col += vec3(0.8, 0.85, 0.95) * bead * 0.08;

    // room: wall, wooden frame, mullions, sill with mug and plant
    vec2 wc = vec2(ar * 0.5, 0.56), wh = vec2(ar * 0.43, 0.41);
    float opening = sdBox(pb - wc, wh);
    vec3 wall = vec3(0.32, 0.14, 0.12) + vec3(0.6, 0.35, 0.15) * 0.35 * exp(-length(pb - vec2(0.0, 0.5)) * 1.5);
    float wallD = -opening;
    fill(col, wallD, wall);
    dots(col, wallD, vec3(0.16, 0.06, 0.07), clamp(length(pb - vec2(0.0, 0.5)) * 0.5, 0.0, 0.8));
    float frameD = max(sdBox(pb - wc, wh + 0.02), -sdBox(pb - wc, wh - 0.012));
    float mull = min(sdBox(pb - vec2(wc.x, wc.y), vec2(0.012, wh.y)), sdBox(pb - vec2(wc.x, wc.y + 0.06), vec2(wh.x, 0.012)));
    vec3 wood = vec3(0.42, 0.24, 0.14);
    fill(col, min(frameD, mull), wood);
    dots(col, min(frameD, mull), vec3(0.25, 0.13, 0.08), 0.3);
    float sill = sdRBox(pb - vec2(wc.x, wc.y - wh.y - 0.02), vec2(wh.x + 0.06, 0.02), 0.006);
    fill(col, sill, vec3(0.5, 0.3, 0.18));

    vec2 mg = pb - vec2(ar * 0.72, wc.y - wh.y + 0.0);
    float mug = sdRBox(mg - vec2(0.0, 0.035), vec2(0.03, 0.035), 0.008);
    float handle = abs(length(mg - vec2(0.035, 0.035)) - 0.016) - 0.005;
    fill(col, min(mug, max(handle, -(mg.x - 0.03))), MUSTARD);
    dots(col, mug, ORANGE, clamp(mg.x / 0.03 * 0.4 + 0.3, 0.0, 0.8));
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float y = fract(t * 0.18 + fi / 4.0);
        vec2 sp = mg - vec2(0.008 * sin(y * 10.0 + fi * 2.0 + t * 0.5), 0.08 + y * 0.12);
        col = mix(col, vec3(0.95, 0.92, 0.85), smoothstep(0.009, 0.004, length(sp)) * (1.0 - y) * 0.6);
    }
    vec2 pt = pb - vec2(ar * 0.2, wc.y - wh.y + 0.0);
    float pot = sdTri(pt, vec2(-0.035, 0.06), vec2(0.035, 0.06), vec2(0.0, -0.04));
    pot = max(pot, -pt.y);
    float leaves = 1e5;
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float a = -0.9 + fi * 0.45 + 0.04 * sin(t * 0.8 + fi);
        vec2 lq = rot(a) * (pt - vec2(0.0, 0.06));
        leaves = min(leaves, sdEll(lq - vec2(0.0, 0.06 + 0.02 * mod(fi, 2.0)), vec2(0.018, 0.06)));
    }
    fill(col, leaves, vec3(0.2, 0.42, 0.3));
    fill(col, pot, vec3(0.75, 0.35, 0.2));

    col *= 0.92 + 0.08 * noise(F * 0.7);
    col += (hash(F + st) - 0.5) * 0.035;
    col *= 1.0 - 0.3 * length(F / iResolution.xy - 0.5);
    O = vec4(col, 1.0);
}
