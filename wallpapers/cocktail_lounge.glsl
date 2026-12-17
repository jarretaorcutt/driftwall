// name: Retro - Haunted Cocktail Lounge
// A skeleton jazz trio, velvet booths, bubbling martinis and a turning disco ball. Rare event: the ghost bartender waves.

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

const vec3 BONE = vec3(0.97, 0.93, 0.82);

// Small seated/standing skeleton musician. pose: arm swing. Local height ~1.
void bones(inout vec3 col, vec2 q, float t, float sway, float armA, float armB) {
    vec2 hip = vec2(0.0, 0.35);
    vec2 neck = hip + vec2(0.04 * sway, 0.33);
    vec2 head = neck + vec2(0.02 * sway, 0.13);
    float bw = 0.022;
    float d = sdSeg(q, hip, neck, bw * 0.8);
    for (int i = 0; i < 3; i++) {
        vec2 c = mix(neck, hip, 0.2 + float(i) * 0.18);
        vec2 r = q - c;
        r.y += r.x * r.x * 2.5;
        d = min(d, sdSeg(r, vec2(-0.09 + float(i) * 0.01, 0.0), vec2(0.09 - float(i) * 0.01, 0.0), 0.013));
    }
    d = min(d, sdEll(q - hip, vec2(0.08, 0.045)));
    d = min(d, sdSeg(q, hip + vec2(-0.05, 0.0), vec2(-0.08, 0.0), bw));
    d = min(d, sdSeg(q, vec2(-0.08, 0.0), vec2(-0.1, 0.02), bw));
    d = min(d, sdSeg(q, hip + vec2(0.05, 0.0), vec2(0.08, 0.0), bw));
    d = min(d, sdSeg(q, vec2(0.08, 0.0), vec2(0.1, 0.02), bw));
    vec2 sl = neck + vec2(-0.09, -0.04), sr = neck + vec2(0.09, -0.04);
    vec2 el = sl + 0.15 * vec2(cos(armA), sin(armA)), er = sr + 0.15 * vec2(cos(armB), sin(armB));
    d = min(d, sdSeg(q, sl, sr, bw * 0.7));
    d = min(d, sdSeg(q, sl, el, bw * 0.8));
    d = min(d, sdSeg(q, sr, er, bw * 0.8));
    d = min(d, sdSeg(q, el, el + vec2(0.1, 0.04), bw * 0.7));
    d = min(d, sdSeg(q, er, er + vec2(-0.1, 0.05), bw * 0.7));
    fill(col, d, BONE);
    float skull = smin(length(q - head) - 0.1, sdBox(q - head - vec2(0.0, -0.075), vec2(0.055, 0.035)) - 0.012, 0.03);
    fill(col, skull, BONE);
    vec2 e = vec2(abs(q.x - head.x) - 0.038, q.y - head.y);
    inkd(col, sdEll(e, vec2(0.028, 0.032)));
    col = mix(col, vec3(0.4, 1.0, 0.6), inside(length(e) - 0.009) * (0.6 + 0.4 * sin(t * 4.0)));
    inkd(col, max(abs(fract((q.x - head.x) / 0.018 + 0.5) - 0.5) * 0.018 - 0.0018, max(abs(q.y - head.y + 0.085) - 0.016, abs(q.x - head.x) - 0.045)));
}

void martini(inout vec3 col, vec2 q, float t, float seed) {
    float glass = sdTri(q, vec2(-0.06, 0.1), vec2(0.06, 0.1), vec2(0.0, 0.03));
    float drink = max(glass, q.y - 0.085);
    fill(col, sdSeg(q, vec2(0.0, 0.0), vec2(0.0, 0.035), 0.004), vec3(0.8, 0.85, 0.85));
    fill(col, sdEll(q, vec2(0.03, 0.006)), vec3(0.8, 0.85, 0.85));
    fill(col, glass, vec3(0.75, 0.85, 0.85));
    col = mix(col, vec3(0.45, 0.95, 0.4), inside(drink));
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float y = fract(t * 0.6 + fi / 4.0 + seed);
        vec2 bp = vec2(0.02 * sin(fi * 3.0 + seed * 9.0), 0.04 + y * 0.12);
        col = mix(col, vec3(0.8, 1.0, 0.75), inside(abs(length(q - bp) - 0.005) - 0.0015) * (1.0 - y));
    }
    fill(col, length(q - vec2(0.03, 0.09)) - 0.012, vec3(0.5, 0.75, 0.25));
    col += vec3(0.4, 1.0, 0.4) * exp(-length(q - vec2(0.0, 0.07)) * 25.0) * 0.15;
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

    // velvet wallpaper with a damask-ish dot pattern and disco light spots
    vec3 col = vec3(0.42, 0.08, 0.14);
    vec2 dm = vec2(p.x * 14.0, p.y * 9.0);
    vec2 di = fract(dm + vec2(0.5 * mod(floor(dm.y), 2.0), 0.0)) - 0.5;
    col = mix(col, vec3(0.3, 0.05, 0.1), smoothstep(0.32, 0.28, length(di * vec2(1.0, 1.4))) * 0.7);
    col = mix(col, INK, halftone(0.25 + 0.4 * length(p - vec2(ar * 0.5, 0.7)) * 0.6) * 0.35);
    vec2 ball = vec2(ar * 0.5, 0.88);
    for (int i = 0; i < 26; i++) {
        float fi = float(i);
        float a = fi * 2.399 + t * 0.35;
        vec2 sp = ball + vec2(cos(a), sin(a) * 0.6 - 0.35) * (0.25 + 0.8 * hash1(fi * 3.3)) * vec2(ar * 0.55, 0.9);
        col += vec3(1.0, 0.85, 0.95) * smoothstep(0.012, 0.0, length(p - sp)) * 0.7 * (0.5 + 0.5 * sin(t * 3.0 + fi));
    }

    // stage with curtains and the skeleton trio
    vec2 sc = vec2(ar * 0.5, 0.5);
    float stage = sdBox(p - sc, vec2(0.5, 0.27));
    vec3 stageCol = mix(vec3(0.18, 0.06, 0.2), vec3(0.35, 0.14, 0.32), smoothstep(0.25, 0.75, p.y));
    stageCol += vec3(1.0, 0.75, 0.5) * 0.25 * exp(-length((p - vec2(sc.x, 0.3)) * vec2(1.0, 2.0)) * 3.0);
    fill(col, stage, stageCol);
    for (int s = 0; s < 2; s++) {
        float side = float(s) * 2.0 - 1.0;
        float cx = sc.x + side * 0.5;
        float edge = 0.12 + 0.02 * sin(p.y * 10.0 + t * 0.6);
        float cur = max(sdBox(p - vec2(cx - side * edge * 0.5, sc.y), vec2(edge * 0.5 + 0.03, 0.28)), -sdBox(p - sc, vec2(0.5 - edge, 0.3)));
        vec3 cc = RED * (0.65 + 0.35 * sin((p.x - cx) * 90.0 + 1.0 * side));
        fill(col, cur, cc);
    }
    fill(col, sdBox(p - vec2(sc.x, sc.y + 0.25), vec2(0.52, 0.04)), RED * 0.85);
    for (int i = 0; i < 9; i++) col = mix(col, MUSTARD, inside(length(p - vec2(sc.x - 0.48 + float(i) * 0.12, sc.y + 0.22)) - 0.006));
    fill(col, sdBox(p - vec2(sc.x, 0.215), vec2(0.52, 0.012)), vec3(0.45, 0.25, 0.15));

    float beat = t * 4.0;
    // bassist
    SC = 0.24;
    vec2 q1 = (p - vec2(sc.x - 0.27, 0.23)) / SC;
    bones(col, q1, t, sin(beat * 0.5), -0.6 + 0.15 * sin(beat), -2.4 + 0.1 * sin(beat * 2.0));
    float bass = sdEll(q1 - vec2(0.08, 0.35), vec2(0.15, 0.22));
    bass = smin(bass, sdEll(q1 - vec2(0.08, 0.6), vec2(0.11, 0.13)), 0.05);
    fill(col, bass, vec3(0.6, 0.3, 0.15));
    fill(col, sdSeg(q1, vec2(0.08, 0.7), vec2(0.06, 1.15), 0.02), INK * 1.5);
    inkd(col, sdEll(vec2(abs(q1.x - 0.08) - 0.05, q1.y - 0.38), vec2(0.008, 0.05)));
    // saxophonist
    vec2 q2 = (p - vec2(sc.x, 0.23)) / SC;
    float tilt = 0.15 * sin(beat * 0.5);
    bones(col, q2, t, sin(beat * 0.5 + 1.0), -0.3, -2.8);
    vec2 sx = rot(tilt) * (q2 - vec2(0.0, 0.62));
    float sax = sdSeg(sx, vec2(0.0, 0.18), vec2(0.03, -0.18), 0.025);
    sax = min(sax, sdSeg(sx, vec2(0.03, -0.18), vec2(0.12, -0.2), 0.03));
    sax = min(sax, sdTri(sx, vec2(0.1, -0.24), vec2(0.18, -0.08), vec2(0.06, -0.12)));
    fill(col, sax, MUSTARD);
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float y = fract(t * 0.5 + fi / 3.0);
        vec2 np = vec2(sc.x + 0.07 + y * 0.12 + 0.02 * sin(y * 8.0 + fi), 0.42 + y * 0.12 + fi * 0.01);
        float note = min(sdEll(p - np, vec2(0.01, 0.008)), sdSeg(p, np + vec2(0.009, 0.0), np + vec2(0.009, 0.035), 0.002));
        col = mix(col, CREAM, inside(note) * (1.0 - y));
    }
    // drummer
    vec2 q3 = (p - vec2(sc.x + 0.28, 0.23)) / SC;
    float hit = abs(sin(beat));
    bones(col, q3, t, sin(beat * 0.5 + 2.0), -0.3 - 0.5 * hit, -2.8 + 0.5 * hit);
    fill(col, sdRBox(q3 - vec2(0.0, 0.2), vec2(0.17, 0.12), 0.03), vec3(0.9, 0.85, 0.75));
    col = mix(col, RED, inside(max(sdRBox(q3 - vec2(0.0, 0.2), vec2(0.17, 0.12), 0.03), abs(q3.y - 0.2) - 0.03)));
    fill(col, sdEll(q3 - vec2(0.22, 0.48 + 0.02 * hit), vec2(0.12, 0.015)), MUSTARD);
    SC = 1.0;

    // disco ball
    float bd = length(p - ball) - 0.07;
    fill(col, sdBox(p - vec2(ball.x, 0.97), vec2(0.003, 0.04)), vec3(0.5));
    fill(col, bd, vec3(0.7, 0.72, 0.78));
    vec2 bq = (p - ball) / 0.07;
    float lon = atan(bq.x, sqrt(max(1.0 - dot(bq, bq), 0.0))) + t * 0.6;
    vec2 facet = vec2(floor(lon * 5.0), floor(bq.y * 7.0));
    col = mix(col, mix(vec3(0.4, 0.42, 0.5), vec3(1.0), hash(facet)), inside(bd) * 0.8);
    float grid = max(abs(fract(lon * 5.0) - 0.5), abs(fract(bq.y * 7.0) - 0.5));
    col = mix(col, INK, inside(bd) * smoothstep(0.42, 0.47, grid) * 0.7);

    // neon COCKTAILS sign
    int ck[14] = int[14](17, 15, 17, 13, 2, 1, 5, 16, 3, -1, -1, -1, -1, -1);
    float cw = textWidth(9, 0.045);
    float buzz = step(0.06, hash1(floor(t * 11.0))) * 0.3 + 0.7;
    neon(col, textLine(p - vec2(ar * 0.13 - cw * 0.5, 0.78), ck, 9, 0.045), vec3(1.0, 0.4, 0.7), buzz, 0.005);

    // bar with ghost bartender on the right
    vec2 bc = vec2(ar * 0.88, 0.0);
    fill(col, sdBox(p - bc - vec2(0.0, 0.57), vec2(0.17, 0.18)), vec3(0.2, 0.08, 0.1));
    for (int i = 0; i < 7; i++) {
        float fi = float(i);
        vec2 bp = bc + vec2(-0.14 + fi * 0.045, 0.5 + 0.12 * step(3.5, fi));
        float bottle = min(sdRBox(p - bp - vec2(0.0, 0.03), vec2(0.012, 0.03), 0.005), sdBox(p - bp - vec2(0.0, 0.07), vec2(0.004, 0.015)));
        fill(col, bottle, mix(TEAL, mix(MUSTARD, RED, hash1(fi)), step(0.4, hash1(fi * 2.0))));
    }
    float gb = floor(t / 31.0), gph = fract(t / 31.0);
    float wave = step(0.5, hash1(gb * 2.7)) * step(0.3, gph) * step(gph, 0.5);
    vec2 gq = (p - bc - vec2(0.0, 0.42 + 0.012 * sin(t * 1.3))) / 0.9;
    float gh = smin(length(gq - vec2(0.0, 0.05)) - 0.06, sdBox(gq - vec2(0.0, -0.03), vec2(0.06, 0.07)), 0.02);
    float arm = sdSeg(gq, vec2(0.05, -0.0), vec2(0.1, wave > 0.0 ? 0.08 + 0.02 * sin(t * 12.0) : -0.02), 0.014);
    SC = 0.9;
    fill(col, min(gh, arm), CREAM);
    inkd(col, sdEll(vec2(abs(gq.x) - 0.022, gq.y - 0.06), vec2(0.01, 0.016)));
    fill(col, sdTri(gq, vec2(-0.02, 0.0), vec2(0.02, 0.0), vec2(0.0, -0.02)), INK);
    SC = 1.0;
    float counter = sdBox(p - bc - vec2(0.0, 0.2), vec2(0.2, 0.13));
    fill(col, counter, vec3(0.45, 0.22, 0.12));
    dots(col, counter, vec3(0.25, 0.1, 0.06), 0.35);
    fill(col, sdBox(p - bc - vec2(0.0, 0.335), vec2(0.21, 0.012)), MUSTARD);

    // booths in the foreground
    for (int s = 0; s < 2; s++) {
        float bx = s == 0 ? ar * 0.12 : ar * 0.62;
        float booth = sdRBox(p - vec2(bx, 0.12), vec2(0.17, 0.12), 0.06);
        fill(col, booth, vec3(0.55, 0.1, 0.2));
        vec2 tf = fract((p - vec2(bx, 0.12)) * vec2(14.0, 12.0)) - 0.5;
        col = mix(col, vec3(0.32, 0.04, 0.12), inside(max(length(tf) / 14.0 - 0.006, booth)));
        float table = sdRBox(p - vec2(bx, 0.17), vec2(0.13, 0.012), 0.006);
        fill(col, table, vec3(0.5, 0.28, 0.15));
        martini(col, p - vec2(bx - 0.05, 0.18), t, float(s));
        martini(col, p - vec2(bx + 0.06, 0.18), t, float(s) + 0.5);
        fill(col, sdRBox(p - vec2(bx + 0.005, 0.2), vec2(0.008, 0.02), 0.004), CREAM);
        col += vec3(1.0, 0.75, 0.4) * exp(-length(p - vec2(bx + 0.005, 0.23)) * 30.0) * 0.4 * (0.85 + 0.15 * noise(vec2(t * 8.0, float(s))));
    }

    finish(col, F, st);
    O = vec4(col, 1.0);
}
