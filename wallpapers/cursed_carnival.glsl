// name: Retro - Cursed Carnival
// A pumpkin Ferris wheel, grinning fun house and ghost ticket booth. Rare events: the wheel lights stutter out, a lone red balloon floats away.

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


// Extended letters: 10 P 11 U 12 M 13 K 14 G 15 O 16 L 17 C 18 Y 19 F 20 H; -1 = space
float letterX(int c, vec2 p) {
    if (c < 0) return 1e5;
    if (c < 10) return letter(c, p);
    float d = 1e5;
    if (c == 10) d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0)), min(sdSeg(p, vec2(0.6, 1), vec2(0.6, 0.5), 0.0), sdSeg(p, vec2(0.6, 0.5), vec2(0, 0.5), 0.0)));
    else if (c == 11) d = min(sdSeg(p, vec2(0, 1), vec2(0, 0), 0.0), min(sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0), sdSeg(p, vec2(0.6, 0), vec2(0.6, 1), 0.0)));
    else if (c == 12) d = min(min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0.3, 0.5), 0.0)), min(sdSeg(p, vec2(0.3, 0.5), vec2(0.6, 1), 0.0), sdSeg(p, vec2(0.6, 1), vec2(0.6, 0), 0.0)));
    else if (c == 13) d = min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), min(sdSeg(p, vec2(0.6, 1), vec2(0, 0.45), 0.0), sdSeg(p, vec2(0.2, 0.6), vec2(0.6, 0), 0.0)));
    else if (c == 14) d = min(min(sdSeg(p, vec2(0.6, 1), vec2(0, 1), 0.0), sdSeg(p, vec2(0, 1), vec2(0, 0), 0.0)), min(min(sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0), sdSeg(p, vec2(0.6, 0), vec2(0.6, 0.45), 0.0)), sdSeg(p, vec2(0.6, 0.45), vec2(0.3, 0.45), 0.0)));
    else if (c == 15) d = abs(sdBox(p - vec2(0.3, 0.5), vec2(0.3, 0.5)));
    else if (c == 16) d = min(sdSeg(p, vec2(0, 1), vec2(0, 0), 0.0), sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0));
    else if (c == 17) d = min(sdSeg(p, vec2(0.6, 1), vec2(0, 1), 0.0), min(sdSeg(p, vec2(0, 1), vec2(0, 0), 0.0), sdSeg(p, vec2(0, 0), vec2(0.6, 0), 0.0)));
    else if (c == 18) d = min(sdSeg(p, vec2(0, 1), vec2(0.3, 0.5), 0.0), min(sdSeg(p, vec2(0.6, 1), vec2(0.3, 0.5), 0.0), sdSeg(p, vec2(0.3, 0.5), vec2(0.3, 0), 0.0)));
    else if (c == 19) d = min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), min(sdSeg(p, vec2(0, 1), vec2(0.6, 1), 0.0), sdSeg(p, vec2(0, 0.5), vec2(0.45, 0.5), 0.0)));
    else if (c == 20) d = min(sdSeg(p, vec2(0, 0), vec2(0, 1), 0.0), min(sdSeg(p, vec2(0.6, 0), vec2(0.6, 1), 0.0), sdSeg(p, vec2(0, 0.5), vec2(0.6, 0.5), 0.0)));
    return d;
}

// Distance to a line of text. Letters are `size` tall, advancing 0.95*size; origin = bottom-left.
float textLine(vec2 p, int w[14], int n, float size) {
    float d = 1e5;
    for (int i = 0; i < 14; i++) {
        if (i >= n) break;
        d = min(d, letterX(w[i], (p - vec2(float(i) * size * 0.95, 0.0)) / size) * size);
    }
    return d;
}
float textWidth(int n, float size) { return (float(n) - 0.37) * size * 0.95; }

void neon(inout vec3 col, float d, vec3 c, float on, float w) {
    col = mix(col, mix(c * 0.22, mix(c, vec3(1.0), 0.45), on), smoothstep(w, w * 0.55, d));
    col += c * exp(-d / w * 1.6) * 0.45 * on;
}

void starfield(inout vec3 col, vec2 p, float ar, float t, float y0, int n) {
    for (int i = 0; i < 40; i++) {
        if (i >= n) break;
        float fi = float(i);
        vec2 q = p - vec2(hash1(fi * 1.3) * ar, y0 + (1.0 - y0) * hash1(fi * 2.7));
        float s = 0.011 * (0.6 + 0.4 * sin(t * (1.5 + hash1(fi)) + fi));
        col = mix(col, CREAM, inside(min(sdBox(q, vec2(s, s * 0.18)), sdBox(q, vec2(s * 0.18, s)))));
    }
}

void finish(inout vec3 col, vec2 F, float st) {
    col *= 0.92 + 0.08 * noise(F * 0.7);
    col += (hash(F + st) - 0.5) * 0.035;
    col *= 1.0 - 0.25 * length(F / iResolution.xy - 0.5);
}

void minijack(inout vec3 col, vec2 q, float t, float seed) {
    float d = sdEll(q, vec2(0.05, 0.04));
    fill(col, sdSeg(q, vec2(0.0, 0.03), vec2(0.005, 0.055), 0.006), vec3(0.35, 0.45, 0.2));
    fill(col, d, ORANGE);
    float flick = 0.7 + 0.3 * noise(vec2(t * 9.0 + seed * 5.0, seed));
    vec2 e = vec2(abs(q.x) - 0.018, q.y - 0.008);
    float face = min(sdTri(e, vec2(-0.009, -0.005), vec2(0.009, -0.005), vec2(0.0, 0.01)),
                     max(sdEll(q - vec2(0.0, -0.012), vec2(0.028, 0.014)), -sdEll(q - vec2(0.0, -0.004), vec2(0.03, 0.012))));
    col = mix(col, MUSTARD * (0.8 + 0.4 * flick), inside(face));
}

void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.0055;
    float st = floor(t * 8.0);
    p += (vec2(noise(p * 9.0 + st * 3.1), noise(p * 9.0 + st * 3.1 + 17.0)) - 0.5) * 0.003;

    vec3 col = mix(vec3(0.42, 0.18, 0.38), vec3(0.08, 0.05, 0.18), smoothstep(0.2, 1.0, p.y));
    col = mix(col, INK, halftone(smoothstep(0.45, 1.0, p.y) * 0.45) * 0.45);
    starfield(col, p, ar, t, 0.55, 22);
    vec2 mc = vec2(ar * 0.52, 0.82);
    col += vec3(0.9, 0.9, 0.6) * exp(-max(length(p - mc) - 0.09, 0.0) * 6.0) * 0.25;
    fill(col, length(p - mc) - 0.09, vec3(0.85, 0.95, 0.7));

    // striped tents in the back
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        vec2 tc = vec2(ar * (0.08 + fi * 0.3), 0.3);
        vec2 tq = p - tc;
        float tent = min(sdTri(tq, vec2(-0.12, 0.0), vec2(0.12, 0.0), vec2(0.0, 0.16)), sdBox(tq - vec2(0.0, -0.05), vec2(0.11, 0.05)));
        float stripes = step(0.5, fract((tq.x + (tq.y < 0.0 ? 0.0 : tq.y * 0.6 * sign(tq.x))) * 18.0));
        fill(col, tent, mix(RED, CREAM, stripes));
        fill(col, sdTri(tq, vec2(-0.015, 0.155), vec2(0.015, 0.155), vec2(0.0, 0.2)), MUSTARD);
    }

    float ground = p.y - (0.22 + 0.01 * sin(p.x * 6.0));
    fill(col, ground, vec3(0.2, 0.12, 0.24));
    dots(col, ground, INK, 0.4);

    // Ferris wheel with pumpkin gondolas
    vec2 wc = vec2(ar * 0.27, 0.56);
    float R = 0.27;
    float spin = t * 0.12;
    fill(col, sdSeg(p, wc, vec2(wc.x - 0.15, 0.22), 0.01), vec3(0.25, 0.2, 0.3));
    fill(col, sdSeg(p, wc, vec2(wc.x + 0.15, 0.22), 0.01), vec3(0.25, 0.2, 0.3));
    vec2 wq = rot(spin) * (p - wc);
    float wa = atan(wq.y, wq.x);
    float wr = length(wq);
    float spokes = abs(fract(wa / 6.2831853 * 12.0 + 0.5) - 0.5) * 6.2831853 / 12.0 * wr - 0.003;
    float wheel = min(abs(wr - R) - 0.008, abs(wr - R * 0.92) - 0.004);
    wheel = min(wheel, max(spokes, wr - R));
    col = mix(col, INK, inside(wheel - LW * 0.4));
    col = mix(col, vec3(0.75, 0.65, 0.8), inside(wheel));
    float lightsOut = step(0.55, hash1(floor(t / 33.0) * 6.1)) * step(0.6, fract(t / 33.0)) * step(fract(t / 33.0), 0.66);
    bool nearWheel = abs(length(p - wc) - R) < 0.03;
    for (int i = 0; i < 24; i++) {
        if (!nearWheel) break;
        float fi = float(i);
        float a = fi / 24.0 * 6.2831853 + spin;
        vec2 bp = wc + vec2(cos(a), sin(a)) * R;
        float on = step(0.5, fract(fi / 3.0 - t * 1.5)) * (1.0 - lightsOut * step(0.3, hash1(floor(t * 20.0) + fi)));
        vec3 bc = mix(RED, MUSTARD, mod(fi, 2.0));
        col = mix(col, mix(bc * 0.35, mix(bc, vec3(1.0), 0.4), on), inside(length(p - bp) - 0.007));
        col += bc * on * exp(-length(p - bp) * 160.0) * 0.5;
    }
    bool nearGondolas = length(p - wc) < R + 0.12 && length(p - wc) > R - 0.12;
    for (int i = 0; i < 8; i++) {
        if (!nearGondolas) break;
        float fi = float(i);
        float a = fi / 8.0 * 6.2831853 + spin;
        vec2 gp = wc + vec2(cos(a), sin(a)) * R;
        float sw = 0.12 * sin(t * 1.3 + fi);
        vec2 hang = gp + vec2(sin(sw), -cos(sw)) * 0.05;
        col = mix(col, INK, inside(sdSeg(p, gp, hang, 0.002)));
        minijack(col, p - hang - vec2(0.0, -0.025), t, fi);
    }
    fill(col, length(p - wc) - 0.02, MUSTARD);

    // string lights across the top
    for (int s = 0; s < 2; s++) {
        float x0 = s == 0 ? -0.05 : ar * 0.5, x1 = s == 0 ? ar * 0.5 : ar + 0.05;
        float u = clamp((p.x - x0) / (x1 - x0), 0.0, 1.0);
        float y = 0.98 - 0.12 * 4.0 * u * (1.0 - u);
        col = mix(col, INK, inside(abs(p.y - y) - 0.0025) * step(x0, p.x) * step(p.x, x1));
        for (int i = 0; i < 14; i++) {
            if (p.y < 0.8) break;
            float fi = float(i);
            float uu = (fi + 0.5) / 14.0;
            vec2 bp = vec2(mix(x0, x1, uu), 0.98 - 0.12 * 4.0 * uu * (1.0 - uu) - 0.012);
            vec3 bc = mod(fi + float(s), 3.0) < 1.0 ? RED : (mod(fi + float(s), 3.0) < 2.0 ? MUSTARD : TEAL);
            float on = 0.6 + 0.4 * sin(t * 2.0 + fi * 1.3);
            fill(col, sdEll(p - bp, vec2(0.008, 0.011)), bc * (0.6 + 0.6 * on));
            col += bc * exp(-length(p - bp) * 90.0) * 0.25 * on;
        }
    }

    // fun house with a grinning mouth entrance
    vec2 fc = vec2(ar * 0.78, 0.22);
    vec2 fq = p - fc;
    float fac = sdBox(fq - vec2(0.0, 0.2), vec2(0.21, 0.2));
    fac = min(fac, sdTri(fq, vec2(-0.23, 0.4), vec2(0.23, 0.4), vec2(0.0, 0.5)));
    fill(col, fac, vec3(0.25, 0.55, 0.5));
    col = mix(col, vec3(0.2, 0.45, 0.42), inside(max(fac, abs(fract(fq.x * 12.0) - 0.5) - 0.25)) * 0.6);
    float mouth = max(sdEll(fq - vec2(0.0, 0.1), vec2(0.13, 0.1)), -(fq.y - 0.12 + 0.0 * fq.x));
    mouth = max(sdEll(fq - vec2(0.0, 0.12), vec2(0.14, 0.11)), -sdEll(fq - vec2(0.0, 0.2), vec2(0.15, 0.06)));
    fill(col, mouth, vec3(0.08, 0.04, 0.1));
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        vec2 tp = fq - vec2(-0.1 + fi * 0.04, 0.165);
        fill(col, sdTri(tp, vec2(-0.016, 0.0), vec2(0.016, 0.0), vec2(0.0, -0.04)), CREAM);
    }
    float look = 0.012 * sin(t * 0.7);
    for (int i = 0; i < 2; i++) {
        float side = float(i) * 2.0 - 1.0;
        vec2 ec = fq - vec2(side * 0.08, 0.3);
        fill(col, sdEll(ec, vec2(0.045, 0.05)), CREAM);
        fill(col, length(ec - vec2(look, -0.01)) - 0.02, INK);
    }
    float sb = sdRBox(fq - vec2(0.0, 0.56), vec2(0.17, 0.045), 0.015);
    fill(col, sb, RED);
    int fh[14] = int[14](19, 11, 9, -1, 20, 15, 11, 3, 0, -1, -1, -1, -1, -1);
    float fw = textWidth(9, 0.045);
    float buzz = step(0.06, hash1(floor(t * 12.0))) * 0.3 + 0.7;
    neon(col, textLine(fq - vec2(-fw * 0.5, 0.537), fh, 9, 0.045), vec3(1.0, 0.95, 0.6), buzz, 0.005);
    for (int i = 0; i < 18; i++) {
        if (abs(fq.y - 0.56) > 0.08 || abs(fq.x) > 0.21) break;
        float fi = float(i);
        float a = fi / 18.0 * 6.2831853;
        vec2 bp = fq - vec2(0.0, 0.56) - vec2(cos(a) * 0.18, sin(a) * 0.056);
        float on = step(0.5, fract(fi / 3.0 + t * 2.0));
        col = mix(col, mix(vec3(0.5, 0.35, 0.2), vec3(1.0, 0.95, 0.65), on), inside(length(bp) - 0.005));
    }

    // ghost ticket booth
    vec2 tb = vec2(ar * 0.53, 0.2);
    vec2 bq = p - tb;
    fill(col, sdBox(bq - vec2(0.0, 0.08), vec2(0.075, 0.08)), RED);
    fill(col, sdTri(bq, vec2(-0.095, 0.16), vec2(0.095, 0.16), vec2(0.0, 0.23)), CREAM);
    col = mix(col, RED, inside(max(sdTri(bq, vec2(-0.095, 0.16), vec2(0.095, 0.16), vec2(0.0, 0.23)), abs(fract(bq.x * 22.0) - 0.5) - 0.25)));
    float win = sdBox(bq - vec2(0.0, 0.1), vec2(0.05, 0.045));
    fill(col, win, vec3(1.0, 0.85, 0.5));
    vec2 gq = bq - vec2(0.0, 0.085 + 0.008 * sin(t * 1.6));
    float ghost = smin(length(gq - vec2(0.0, 0.03)) - 0.025, sdBox(gq - vec2(0.0, 0.0), vec2(0.025, 0.03)), 0.01);
    col = mix(col, CREAM, inside(max(ghost, win)));
    col = mix(col, INK, inside(max(sdEll(vec2(abs(gq.x) - 0.01, gq.y - 0.035), vec2(0.005, 0.008)), win)));
    inkd(col, max(abs(win) - 0.002, -1.0));
    int tk[14] = int[14](2, 5, 17, 13, 0, 2, 3, -1, -1, -1, -1, -1, -1, -1);
    float tkw = textWidth(7, 0.018);
    neon(col, textLine(bq - vec2(-tkw * 0.5, 0.025), tk, 7, 0.018), MUSTARD, 1.0, 0.0025);

    // rare: a lone red balloon floats up into the night
    float bcyc = floor(t / 41.0), bph = fract(t / 41.0);
    if (hash1(bcyc * 8.3) > 0.4) {
        vec2 bp = vec2(tb.x + 0.04 + 0.05 * sin(bph * 9.0), 0.2 + bph * 1.1);
        float bal = sdEll(p - bp, vec2(0.022, 0.028));
        col = mix(col, INK, inside(sdSeg(p, bp - vec2(0.0, 0.028), bp - vec2(0.006 * sin(t * 3.0), 0.09), 0.0012)));
        fill(col, bal, RED);
        col = mix(col, vec3(1.0, 0.6, 0.55), inside(length(p - bp - vec2(-0.008, 0.01)) - 0.005));
    }

    finish(col, F, st);
    O = vec4(col, 1.0);
}
