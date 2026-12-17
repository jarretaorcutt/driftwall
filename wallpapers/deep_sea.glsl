// name: Retro - Deep-Sea Weirdness
// Glowing jellyfish, swaying kelp, a vintage sub and an enormous shadow. Rare event: the shadow opens one eye.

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

void jelly(inout vec3 col, vec2 q, float t, vec3 glowc, float seed) {
    float pulse = 0.5 + 0.5 * sin(t * 1.8 + seed * 4.0);
    vec2 bq = q * vec2(1.0 + 0.12 * pulse, 1.0 - 0.1 * pulse);
    float bell = max(sdEll(bq, vec2(0.12, 0.09)), -(bq.y + 0.0 * bq.x));
    bell = max(bell, -sdEll(bq - vec2(0.0, -0.005), vec2(0.13, 0.02)));
    col += glowc * exp(-max(length(q * vec2(1.0, 1.3)) - 0.08, 0.0) * 14.0) * 0.35;
    float tent = 1e5;
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float x = -0.08 + fi * 0.04;
        float yy = clamp(-q.y, 0.0, 0.32);
        float wx = x + 0.025 * sin(yy * 22.0 - t * 3.0 + fi + seed) * (yy * 4.0);
        tent = min(tent, max(abs(q.x - wx) - 0.004, max(q.y - 0.0, -q.y - 0.28 - 0.04 * sin(fi * 2.0 + seed))));
    }
    col = mix(col, mix(glowc, vec3(1.0), 0.3), inside(tent) * 0.85);
    fill(col, bell, mix(glowc * 0.7, glowc, pulse));
    col = mix(col, mix(glowc, vec3(1.0), 0.6), inside(max(sdEll(bq - vec2(-0.035, 0.045), vec2(0.035, 0.02)), bell)) * 0.6);
}

void kelp(inout vec3 col, vec2 p, float x, float h, float t, float seed) {
    vec2 a = vec2(x, -0.02);
    float d = 1e5, leaves = 1e5;
    for (int i = 0; i < 9; i++) {
        float fi = float(i);
        float sway = 0.05 * sin(t * 0.7 + fi * 0.5 + seed) * (fi / 8.0);
        vec2 b = a + vec2(sway * 0.4, h / 9.0);
        d = min(d, sdSeg(p, a, b, 0.008));
        float side = mod(fi, 2.0) * 2.0 - 1.0;
        vec2 lq = rot(side * 0.8 + sway * 2.0) * (p - b);
        leaves = min(leaves, sdEll(lq - vec2(side * 0.03, 0.0), vec2(0.035, 0.012)));
        a = b;
    }
    fill(col, min(d, leaves), mix(vec3(0.25, 0.5, 0.3), vec3(0.45, 0.6, 0.25), hash1(seed)));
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

    vec3 col = mix(vec3(0.02, 0.07, 0.14), vec3(0.12, 0.42, 0.48), smoothstep(0.0, 1.1, p.y));
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float x = ar * (0.1 + fi * 0.21) + 0.3 * (p.y - 1.0) * (0.3 + 0.1 * fi) + 0.03 * sin(t * 0.3 + fi);
        float ray = smoothstep(0.06, 0.0, abs(p.x - x)) * smoothstep(0.1, 1.0, p.y);
        col += vec3(0.5, 0.85, 0.85) * ray * 0.08 * (0.6 + 0.4 * sin(t * 0.5 + fi * 2.0));
    }
    col = mix(col, INK, halftone(smoothstep(0.7, 0.0, p.y) * 0.5) * 0.45);

    // the giant shadow in the deep, and rarely, its eye opens
    float cyc = floor(t / 50.0), ph = fract(t / 50.0);
    float sx = mix(ar + 0.8, -0.8, ph);
    vec2 wq = p - vec2(sx, 0.55 + 0.04 * sin(t * 0.2));
    float whale = sdEll(wq, vec2(0.55, 0.13));
    whale = smin(whale, sdTri(wq, vec2(0.45, 0.0), vec2(0.8, 0.12 + 0.04 * sin(t)), vec2(0.8, -0.12 - 0.04 * sin(t))), 0.06);
    col = mix(col, col * 0.55, smoothstep(0.08, -0.08, whale));
    float eyeOpen = step(0.45, hash1(cyc * 5.9)) * smoothstep(0.42, 0.46, ph) * smoothstep(0.58, 0.54, ph);
    vec2 ep = wq - vec2(-0.38, 0.03);
    float eye = sdEll(ep, vec2(0.035, 0.03 * eyeOpen + 0.001));
    col = mix(col, vec3(1.0, 0.85, 0.3), smoothstep(0.004, -0.004, eye) * step(0.05, eyeOpen));
    col = mix(col, INK, smoothstep(0.004, -0.004, sdEll(ep, vec2(0.008, 0.026 * eyeOpen))) * step(0.05, eyeOpen));
    col += vec3(1.0, 0.8, 0.3) * exp(-length(ep) * 20.0) * 0.3 * eyeOpen;

    // fish schools
    for (int i = 0; i < 18; i++) {
        float fi = float(i);
        float sp = 0.03 + 0.03 * hash1(fi * 2.0);
        vec2 fp = vec2(mod(hash1(fi) * ar + t * sp, ar + 0.2) - 0.1, 0.35 + 0.4 * hash1(fi * 3.0) + 0.02 * sin(t + fi));
        vec2 fq = (p - fp) / 0.025;
        float fish = min(sdEll(fq, vec2(0.6, 0.28)), sdTri(fq, vec2(-0.45, 0.0), vec2(-0.9, 0.3 + 0.1 * sin(t * 6.0 + fi)), vec2(-0.9, -0.3)));
        col = mix(col, vec3(0.12, 0.28, 0.35), inside(fish * 0.025));
    }

    // submarine with searchlight
    float subX = mod(t * 0.025, 1.0) * (ar + 0.8) - 0.4;
    vec2 sc = vec2(subX, 0.62 + 0.02 * sin(t * 0.5));
    vec2 sq = p - sc;
    float beam = sdTri(sq, vec2(0.12, 0.0), vec2(0.6, 0.14), vec2(0.6, -0.2));
    col += vec3(0.9, 0.95, 0.7) * smoothstep(0.03, -0.03, beam) * 0.16 * smoothstep(0.6, 0.12, sq.x);
    float hull = sdEll(sq, vec2(0.13, 0.05));
    hull = min(hull, sdRBox(sq - vec2(0.0, 0.055), vec2(0.035, 0.025), 0.01));
    hull = min(hull, sdSeg(sq, vec2(0.01, 0.08), vec2(0.01, 0.11), 0.004));
    fill(col, hull, MUSTARD);
    dots(col, hull, ORANGE, clamp(-sq.y / 0.05 * 0.4 + 0.3, 0.0, 0.8));
    for (int i = 0; i < 3; i++) {
        vec2 pp = sq - vec2(-0.06 + float(i) * 0.05, 0.0);
        fill(col, length(pp) - 0.013, vec3(1.0, 0.95, 0.65));
    }
    float prop = sdEll(rot(t * 6.0) * (sq - vec2(-0.145, 0.0)), vec2(0.008, 0.03));
    fill(col, prop, vec3(0.6));

    // jellyfish drifting upward
    vec3 jc[3] = vec3[3](vec3(1.0, 0.45, 0.75), vec3(0.4, 0.95, 1.0), vec3(0.8, 0.6, 1.0));
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float y = fract(t * 0.012 + fi * 0.33) * 1.3 - 0.15;
        vec2 jp = vec2(ar * (0.18 + fi * 0.3) + 0.04 * sin(t * 0.3 + fi), y);
        SC = 0.75 + 0.25 * fi;
        jelly(col, (p - jp) / SC, t, jc[i], fi);
        SC = 1.0;
    }

    // sea floor, rocks, kelp, coral and bubbles
    float floorD = p.y - (0.1 + 0.03 * sin(p.x * 3.0) + 0.015 * sin(p.x * 11.0));
    fill(col, floorD, vec3(0.35, 0.28, 0.3));
    dots(col, floorD, INK, 0.4);
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        fill(col, sdEll(p - vec2(ar * (0.1 + fi * 0.21) + 0.05 * hash1(fi), 0.08), vec2(0.06 + 0.03 * hash1(fi * 2.0), 0.04)), vec3(0.25, 0.22, 0.28));
    }
    for (int i = 0; i < 7; i++) {
        float fi = float(i);
        kelp(col, p, ar * (0.04 + fi * 0.15) + 0.04 * hash1(fi * 5.0), 0.25 + 0.25 * hash1(fi * 7.0), t, fi);
    }
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        vec2 cp = p - vec2(ar * (0.3 + fi * 0.27), 0.08);
        float coral = sdSeg(cp, vec2(0.0), vec2(0.0, 0.07), 0.01);
        coral = min(coral, sdSeg(cp, vec2(0.0, 0.03), vec2(-0.04, 0.08), 0.008));
        coral = min(coral, sdSeg(cp, vec2(0.0, 0.04), vec2(0.035, 0.09), 0.008));
        fill(col, coral, vec3(0.95, 0.45, 0.45));
    }
    for (int i = 0; i < 16; i++) {
        float fi = float(i);
        float y = fract(t * (0.05 + 0.04 * hash1(fi)) + hash1(fi * 2.0));
        vec2 bp = vec2(hash1(fi * 3.0) * ar + 0.01 * sin(y * 20.0 + fi), 0.1 + y * 1.0);
        col = mix(col, vec3(0.7, 0.95, 1.0), inside(abs(length(p - bp) - 0.006) - 0.0014) * 0.8);
    }
    for (int i = 0; i < 40; i++) {
        float fi = float(i);
        vec2 sp = vec2(fract(hash1(fi * 4.0) + t * 0.003) * ar, fract(hash1(fi * 6.0) - t * 0.01));
        col += vec3(0.8, 0.9, 0.9) * smoothstep(0.0025, 0.0, length(p - sp)) * 0.35;
    }

    finish(col, F, st);
    O = vec4(col, 1.0);
}
