// name: Retro - Midnight Motel
// A lonely roadside motel with buzzing neon. Rare event: room 4 flashes green, and odd silhouettes cross the curtains.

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

void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.0055;
    float st = floor(t * 8.0);
    p += (vec2(noise(p * 9.0 + st * 3.1), noise(p * 9.0 + st * 3.1 + 17.0)) - 0.5) * 0.003;

    vec3 col = mix(vec3(0.15, 0.33, 0.38), vec3(0.05, 0.05, 0.16), smoothstep(0.3, 1.0, p.y));
    col = mix(col, INK, halftone(smoothstep(0.5, 1.0, p.y) * 0.45) * 0.45);
    starfield(col, p, ar, t, 0.5, 26);
    vec2 mc = vec2(ar * 0.9, 0.86);
    fill(col, max(length(p - mc) - 0.055, -(length(p - mc - vec2(0.022, 0.012)) - 0.047)), CREAM);
    float mesa = p.y - (0.34 + 0.08 * smoothstep(0.015, 0.0, abs(fract(p.x * 0.9 + 0.35) - 0.5) - 0.16) + 0.01 * sin(p.x * 13.0));
    fill(col, mesa, vec3(0.12, 0.22, 0.26));

    float lot = p.y - 0.3;
    fill(col, lot, vec3(0.2, 0.15, 0.24));
    dots(col, lot, INK, 0.4);
    float road = p.y - 0.09;
    fill(col, road, vec3(0.12, 0.1, 0.15));
    col = mix(col, MUSTARD, inside(max(abs(p.y - 0.045) - 0.004, abs(fract(p.x * 4.0) - 0.5) - 0.25)) * 0.8);

    // the motel
    float x0 = ar * 0.32, x1 = ar * 0.98;
    float wallD = sdBox(p - vec2((x0 + x1) * 0.5, 0.235), vec2((x1 - x0) * 0.5, 0.115));
    fill(col, wallD, vec3(0.86, 0.62, 0.56));
    dots(col, wallD, vec3(0.65, 0.4, 0.42), clamp((0.35 - p.y) * 2.5, 0.0, 0.7));
    fill(col, sdBox(p - vec2((x0 + x1) * 0.5, 0.365), vec2((x1 - x0) * 0.5 + 0.02, 0.016)), TEAL);
    fill(col, sdBox(p - vec2((x0 + x1) * 0.5, 0.125), vec2((x1 - x0) * 0.5 + 0.01, 0.006)), vec3(0.75, 0.72, 0.68));

    float rw = (x1 - x0) / 6.0;
    float gc = floor(t / 37.0), gph = fract(t / 37.0);
    float green = step(0.45, hash1(gc * 4.3)) * step(0.4, gph) * step(gph, 0.48) * step(0.35, hash1(floor(t * 14.0)));
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float rx = x0 + rw * (fi + 0.5);
        fill(col, sdBox(p - vec2(rx - rw * 0.25, 0.2), vec2(0.026, 0.07)), mix(TEAL, RED, mod(fi, 2.0)));
        col = mix(col, MUSTARD, inside(length(p - vec2(rx - rw * 0.25 + 0.016, 0.2)) - 0.004));
        fill(col, sdRBox(p - vec2(rx - rw * 0.25, 0.3), vec2(0.012, 0.007), 0.003), MUSTARD);
        col += vec3(1.0, 0.85, 0.5) * exp(-length(p - vec2(rx - rw * 0.25, 0.32)) * 40.0) * 0.25;

        vec2 wc = vec2(rx + rw * 0.18, 0.24);
        float w = sdBox(p - wc, vec2(0.04, 0.035));
        bool lit = hash1(fi * 5.7 + floor(t / 60.0)) > 0.25;
        vec3 curtain = vec3(1.0, 0.78, 0.42) * (0.85 + 0.15 * sin((p.x - wc.x) * 260.0));
        if (i == 3 && green > 0.0) curtain = vec3(0.4, 1.0, 0.45) * (0.9 + 0.1 * sin((p.x - wc.x) * 260.0));
        fill(col, w, lit || (i == 3 && green > 0.0) ? curtain : vec3(0.15, 0.12, 0.2));
        if (i == 3 && green > 0.0) col += vec3(0.3, 1.0, 0.4) * exp(-max(w, 0.0) * 25.0) * 0.5 * step(0.0, w);
        if (lit) {
            float sc = floor(t / 13.0 + fi * 0.37);
            float sph = fract(t / 13.0 + fi * 0.37);
            float sx = mix(-0.06, 0.06, sph);
            vec2 sq = p - wc - vec2(sx, -0.035);
            float weird = step(0.7, hash1(sc * 3.1 + fi));
            float shape = min(length(sq - vec2(0.0, 0.05)) - 0.011, sdRBox(sq - vec2(0.0, 0.02), vec2(0.015, 0.026), 0.008));
            if (weird > 0.0) {
                shape = min(length(sq - vec2(0.0, 0.058)) - 0.016, sdRBox(sq - vec2(0.0, 0.02), vec2(0.02, 0.03), 0.01));
                shape = min(shape, sdSeg(vec2(abs(sq.x), sq.y), vec2(0.008, 0.07), vec2(0.02, 0.088), 0.003));
            }
            col = mix(col, vec3(0.35, 0.2, 0.25), inside(max(shape, w)) * step(0.05, sph) * step(sph, 0.95) * 0.85);
        }
        inkd(col, max(abs(p.x - wc.x) - 0.002, w));
    }

    // office, lamp with moths, ice machine
    vec2 oc = vec2(ar * 0.25, 0.23);
    float office = sdBox(p - oc, vec2(ar * 0.07, 0.13));
    fill(col, office, vec3(0.9, 0.82, 0.62));
    fill(col, sdBox(p - oc - vec2(0.0, 0.14), vec2(ar * 0.07 + 0.02, 0.016)), RED);
    fill(col, sdBox(p - oc - vec2(-0.035, 0.0), vec2(0.045, 0.05)), vec3(1.0, 0.88, 0.55));
    fill(col, sdBox(p - oc - vec2(0.06, -0.05), vec2(0.025, 0.075)), TEAL);
    vec2 lamp = oc + vec2(0.06, 0.06);
    col += vec3(1.0, 0.9, 0.6) * exp(-length(p - lamp) * 18.0) * 0.4;
    fill(col, length(p - lamp) - 0.008, vec3(1.0, 0.95, 0.75));
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 mp = lamp + 0.03 * vec2(cos(t * (3.0 + fi) + fi * 2.0), sin(t * (4.0 + fi * 0.7) + fi));
        col = mix(col, CREAM, inside(length(p - mp) - 0.003));
    }
    float ice = sdRBox(p - vec2(x0 + 0.025, 0.17), vec2(0.018, 0.045), 0.005);
    fill(col, ice, vec3(0.6, 0.85, 0.95));
    col += vec3(0.4, 0.8, 1.0) * exp(-max(ice, 0.0) * 30.0) * 0.3 * step(0.0, ice);

    // parked car
    vec2 cq = p - vec2(ar * 0.58, 0.14);
    float car = sdRBox(cq - vec2(0.0, 0.028), vec2(0.1, 0.022), 0.015);
    car = min(car, sdRBox(cq - vec2(-0.01, 0.058), vec2(0.055, 0.02), 0.015));
    car = min(car, sdTri(cq, vec2(0.07, 0.04), vec2(0.115, 0.04), vec2(0.115, 0.07)));
    fill(col, car, TEAL);
    fill(col, sdRBox(cq - vec2(-0.01, 0.058), vec2(0.045, 0.012), 0.008), vec3(0.6, 0.75, 0.75));
    fill(col, length(cq - vec2(-0.06, 0.005)) - 0.016, INK * 1.5);
    fill(col, length(cq - vec2(0.06, 0.005)) - 0.016, INK * 1.5);

    // passing car on the highway
    float pc = fract(t / 25.0);
    float px = mix(ar + 0.4, -0.4, smoothstep(0.2, 0.55, pc));
    vec2 hq = p - vec2(px, 0.055);
    float beam = sdTri(hq, vec2(-0.05, 0.01), vec2(-0.4, 0.06), vec2(-0.4, -0.04));
    col += vec3(1.0, 0.95, 0.7) * smoothstep(0.02, -0.02, beam) * 0.18 * smoothstep(-0.4, -0.05, hq.x);
    fill(col, sdRBox(hq - vec2(0.03, 0.01), vec2(0.08, 0.018), 0.012), RED);
    fill(col, sdRBox(hq - vec2(0.04, 0.035), vec2(0.04, 0.014), 0.01), RED);
    col = mix(col, vec3(1.0, 0.98, 0.8), inside(length(hq - vec2(-0.045, 0.012)) - 0.007));

    // the sign
    vec2 sp = vec2(ar * 0.12, 0.62);
    fill(col, sdBox(p - vec2(sp.x, 0.4), vec2(0.01, 0.24)), vec3(0.2, 0.18, 0.22));
    float board = sdRBox(p - sp, vec2(0.17, 0.065), 0.02);
    fill(col, board, vec3(0.1, 0.25, 0.3));
    float buzz = step(0.05, hash1(floor(t * 13.0))) * 0.3 + 0.7;
    int motel[14] = int[14](12, 15, 2, 0, 16, -1, -1, -1, -1, -1, -1, -1, -1, -1);
    float tw = textWidth(5, 0.07);
    neon(col, textLine(p - sp - vec2(-tw * 0.5, -0.035), motel, 5, 0.07), RED, buzz, 0.006);
    vec2 ap = sp + vec2(0.05, -0.13);
    float arrow = min(sdBox(p - ap - vec2(-0.04, 0.0), vec2(0.07, 0.018)), sdTri(p - ap, vec2(0.03, 0.045), vec2(0.03, -0.045), vec2(0.09, 0.0)));
    fill(col, arrow, MUSTARD);
    for (int i = 0; i < 12; i++) {
        float fi = float(i);
        vec2 bp = ap + vec2(-0.1 + fi * 0.016, 0.0);
        float on = step(0.6, fract(fi / 4.0 - t * 2.0));
        col = mix(col, mix(vec3(0.55, 0.4, 0.2), vec3(1.0, 0.97, 0.75), on), inside(length(p - bp) - 0.004));
        col += vec3(1.0, 0.85, 0.4) * on * exp(-length(p - bp) * 250.0) * 0.6;
    }
    vec2 vp = sp + vec2(-0.02, -0.22);
    fill(col, sdRBox(p - vp, vec2(0.12, 0.028), 0.01), vec3(0.12, 0.1, 0.16));
    int vac[14] = int[14](8, 1, 17, 1, 9, 17, 18, -1, -1, -1, -1, -1, -1, -1);
    int no[14] = int[14](9, 15, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1);
    float noOn = step(0.5, fract(t / 9.0)) * step(0.1, hash1(floor(t * 9.0)));
    neon(col, textLine(p - vp - vec2(-0.105, -0.014), no, 2, 0.03), RED, noOn, 0.004);
    neon(col, textLine(p - vp - vec2(-0.045, -0.014), vac, 7, 0.03), vec3(0.4, 1.0, 0.9), 1.0, 0.004);

    finish(col, F, st);
    O = vec4(col, 1.0);
}
