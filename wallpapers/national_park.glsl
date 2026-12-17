// name: Retro - National Park
// A travel-poster dusk: layered peaks, a mirrored lake and a glowing campsite. Rare event: a shooting star.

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

float peaks(float x, float seed, float amp) {
    float v = 0.6 * (1.0 - abs(fract(x * 0.8 + seed) - 0.5) * 2.0);
    v += 0.3 * (1.0 - abs(fract(x * 2.1 + seed * 1.7) - 0.5) * 2.0);
    v += 0.1 * noise(vec2(x * 12.0, seed));
    return amp * v * v;
}

float pines(vec2 p, float base, float size, float seed) {
    float cell = size * 0.7;
    float id = floor(p.x / cell);
    float h = hash1(id * 3.7 + seed);
    float lx = p.x - (id + 0.5) * cell;
    float th = size * (0.7 + 0.6 * h);
    float y = p.y - base;
    float tree = step(abs(lx), (th - y) * 0.32) * step(0.0, y) * step(y, th);
    tree = max(tree, step(abs(lx), size * 0.05) * step(-0.02, y) * step(y, 0.02));
    float jag = step(fract(y / (th * 0.25)), 0.75);
    tree *= mix(1.0, jag + step(abs(lx), (th - y) * 0.22), 0.6);
    return clamp(tree + step(p.y, base), 0.0, 1.0);
}

void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.0055;
    float st = floor(t * 6.0);
    p += (vec2(noise(p * 9.0 + st * 3.1), noise(p * 9.0 + st * 3.1 + 17.0)) - 0.5) * 0.002;

    // dusk sky in flat poster bands
    float sy = p.y;
    vec3 col = vec3(0.98, 0.78, 0.45);
    col = mix(col, vec3(0.97, 0.6, 0.42), step(0.5, sy));
    col = mix(col, vec3(0.8, 0.45, 0.5), step(0.62, sy));
    col = mix(col, vec3(0.45, 0.35, 0.55), step(0.74, sy));
    col = mix(col, vec3(0.22, 0.2, 0.42), step(0.86, sy));
    float dusk = 0.5 + 0.5 * sin(t * 0.02);
    starfield(col, p, ar, t, 0.75, int(8.0 + 14.0 * dusk));
    vec2 sun = vec2(ar * 0.66, 0.6);
    fill(col, length(p - sun) - 0.1, vec3(1.0, 0.93, 0.7));
    col = mix(col, vec3(0.98, 0.78, 0.45), inside(max(length(p - sun) - 0.1, abs(fract((p.y - sun.y) * 25.0) - 0.5) - 0.12)) * step(p.y, sun.y - 0.02));

    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        vec2 cp = vec2(mod(hash1(fi) * (ar + 0.6) + t * (0.004 + 0.003 * fi), ar + 0.6) - 0.3, 0.68 + 0.18 * hash1(fi * 3.0));
        vec2 q = p - cp;
        float cloud = min(min(sdRBox(q, vec2(0.12, 0.018), 0.018), length(q - vec2(-0.03, 0.02)) - 0.03), length(q - vec2(0.04, 0.025)) - 0.04);
        fill(col, cloud, vec3(1.0, 0.92, 0.8));
    }

    // shooting star (rare)
    float sc = floor(t / 23.0), sph = fract(t / 23.0);
    if (hash1(sc * 2.9) > 0.5 && sph < 0.06) {
        float k = sph / 0.06;
        vec2 a = vec2(ar * (0.2 + 0.5 * hash1(sc)), 0.95) + vec2(0.4, -0.15) * k;
        col = mix(col, CREAM, inside(sdSeg(p, a, a - vec2(0.12, -0.045), 0.0018)) * (1.0 - k));
    }

    // mountain layers with snow caps
    vec3 mcol[4] = vec3[4](vec3(0.55, 0.45, 0.62), vec3(0.4, 0.35, 0.55), vec3(0.28, 0.3, 0.48), vec3(0.18, 0.25, 0.35));
    float lake = 0.26;
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float base = 0.42 - fi * 0.05;
        float y = base + peaks(p.x * (0.7 + fi * 0.3), fi * 7.1, 0.34 - fi * 0.06);
        float m = p.y - y;
        fill(col, m, mcol[i]);
        if (i < 2) col = mix(col, vec3(0.97, 0.95, 0.92), inside(max(m, -(m + 0.035 + 0.01 * sin(p.x * 60.0)))) * step(base + 0.17 - fi * 0.04, p.y));
        dots(col, m, mcol[i] * 0.7, clamp((p.x - ar * 0.5) * 0.4 + 0.3, 0.0, 0.6));
    }
    float forest = pines(p, lake + 0.02, 0.09, 1.0);
    col = mix(col, vec3(0.12, 0.25, 0.22), forest);

    // the lake reflects the scene above with ripples
    if (p.y < lake) {
        float ry = lake + (lake - p.y);
        vec2 rp = vec2(p.x + 0.004 * sin(p.y * 160.0 + t * 1.5), ry);
        vec3 rc = vec3(0.98, 0.78, 0.45);
        rc = mix(rc, vec3(0.97, 0.6, 0.42), step(0.5, ry));
        rc = mix(rc, vec3(0.8, 0.45, 0.5), step(0.62, ry));
        for (int i = 0; i < 4; i++) {
            float fi = float(i);
            float y = 0.42 - fi * 0.05 + peaks(rp.x * (0.7 + fi * 0.3), fi * 7.1, 0.34 - fi * 0.06);
            rc = mix(rc, mcol[i], step(rp.y, y));
        }
        rc = mix(rc, vec3(1.0, 0.93, 0.7), step(length(rp - sun), 0.1));
        rc = mix(rc, vec3(0.12, 0.25, 0.22), pines(rp, lake + 0.02, 0.09, 1.0));
        col = mix(vec3(0.2, 0.45, 0.55), rc, 0.55);
        float rip = smoothstep(0.6, 1.0, sin(p.x * 40.0 + sin(p.y * 90.0) * 2.0 + t) * sin(p.y * 220.0 - t * 2.0));
        col = mix(col, CREAM, rip * 0.35 * smoothstep(0.0, lake, p.y));
        col = mix(col, INK, inside(abs(p.y - lake) - 0.002));
    }

    // shoreline campsite: tent, campfire, smoke
    float shore = p.y - (0.12 + 0.02 * sin(p.x * 4.0 + 1.0));
    fill(col, max(shore, p.x - ar * 0.55 - 0.1 * sin(p.y * 8.0)), vec3(0.3, 0.38, 0.22));
    col = mix(col, vec3(0.08, 0.18, 0.16), pines(p * vec2(1.0, 1.0) - vec2(0.0, 0.0), 0.12, 0.13, 9.0) * step(p.x, ar * 0.25));
    vec2 tc = vec2(ar * 0.32, 0.13);
    float tent = sdTri(p - tc, vec2(-0.07, 0.0), vec2(0.07, 0.0), vec2(0.0, 0.08));
    fill(col, tent, ORANGE);
    fill(col, sdTri(p - tc, vec2(-0.015, 0.0), vec2(0.015, 0.0), vec2(0.0, 0.05)), vec3(1.0, 0.85, 0.5) * (0.85 + 0.15 * noise(vec2(t * 7.0, 1.0))));
    vec2 fire = tc + vec2(0.12, 0.0);
    float flick = 0.7 + 0.3 * noise(vec2(t * 10.0, 3.0));
    col += vec3(1.0, 0.6, 0.2) * exp(-length(p - fire - vec2(0.0, 0.02)) * 18.0) * 0.5 * flick;
    fill(col, sdTri(p - fire, vec2(-0.02, 0.0), vec2(0.02, 0.0), vec2(0.004 * sin(t * 9.0), 0.045 * flick)), MUSTARD);
    col = mix(col, vec3(1.0, 0.95, 0.75), inside(sdTri(p - fire, vec2(-0.008, 0.0), vec2(0.008, 0.0), vec2(0.0, 0.022 * flick))));
    fill(col, sdSeg(p, fire + vec2(-0.025, -0.002), fire + vec2(0.025, 0.004), 0.004), vec3(0.4, 0.25, 0.15));
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float y = fract(t * 0.12 + fi / 5.0);
        vec2 sp = fire + vec2(0.02 * sin(y * 7.0 + t * 0.5) + y * 0.03, 0.06 + y * 0.25);
        col = mix(col, vec3(0.9, 0.85, 0.85), smoothstep(0.012 + y * 0.02, 0.005, length(p - sp)) * (1.0 - y) * 0.5);
    }

    // poster border and title
    float frame = sdBox(p - vec2(ar * 0.5, 0.5), vec2(ar * 0.5 - 0.03, 0.47));
    col = mix(col, vec3(0.96, 0.9, 0.78), step(0.0, frame));
    col = mix(col, INK, inside(abs(frame) - 0.003));
    int title[14] = int[14](9, 1, 2, 5, 15, 9, 1, 16, -1, 10, 1, 4, 13, -1);
    float tw = textWidth(13, 0.06);
    vec2 tp = p - vec2(ar * 0.5 - tw * 0.5, 0.86);
    col = mix(col, vec3(0.15, 0.15, 0.3), smoothstep(0.009, 0.006, textLine(tp + vec2(-0.004, 0.004), title, 13, 0.06)));
    col = mix(col, vec3(0.99, 0.94, 0.82), smoothstep(0.009, 0.006, textLine(tp, title, 13, 0.06)));

    finish(col, F, st);
    O = vec4(col, 1.0);
}
