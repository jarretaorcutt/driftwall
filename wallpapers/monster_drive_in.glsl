// name: Retro - Monster Drive-In
// Creature feature on a giant drive-in screen. Projector beam, fog, neon sign.
// Rare event: every so often something peers out of a car's back window.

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

vec3 movie(vec2 q, float t) {
    float fr = floor(t * 12.0);
    vec3 c = mix(vec3(0.86, 0.8, 0.62), vec3(0.5, 0.6, 0.58), q.y);
    float bx = floor(q.x * 16.0);
    float city = step(q.y, 0.12 + 0.18 * hash1(bx * 3.7));
    float win = city * step(0.6, hash(floor(q * vec2(64.0, 40.0)))) * step(0.3, fract(q.x * 64.0)) * step(0.3, fract(q.y * 40.0));
    float cyc = t * 0.3;
    float rise = 0.5 + 0.5 * sin(cyc);
    vec2 mp = q - vec2(0.45 + 0.1 * sin(cyc * 0.5), -0.2 + 0.5 * rise);
    float roar = 0.5 + 0.5 * sin(t * 1.7);
    float m = sdEll(mp - vec2(0.0, -0.15), vec2(0.17, 0.32));
    m = smin(m, sdEll(mp - vec2(0.07, 0.2), vec2(0.13, 0.08)), 0.04);
    m = min(m, sdEll(rot(-0.4 * roar) * (mp - vec2(0.1, 0.15)) - vec2(0.07, -0.01), vec2(0.1, 0.03)));
    m = min(m, sdSeg(mp, vec2(0.1, -0.02), vec2(0.27, 0.08 + 0.08 * roar), 0.025));
    m = min(m, sdSeg(mp, vec2(-0.1, -0.02), vec2(-0.25, 0.1 + 0.05 * roar), 0.025));
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        vec2 b = vec2(-0.12 + fi * 0.03, 0.1 - fi * 0.12);
        m = min(m, sdTri(mp, b, b + vec2(-0.03, 0.06), b + vec2(-0.08, -0.02)));
    }
    c = mix(c, vec3(0.25, 0.27, 0.25), city);
    c = mix(c, vec3(0.95, 0.9, 0.6), win * 0.7);
    c = mix(c, vec3(0.1, 0.13, 0.11), smoothstep(0.004, -0.004, m));
    c = mix(c, vec3(1.0, 0.95, 0.55), step(length(mp - vec2(0.11, 0.23)), 0.014));
    c += vec3(1.0, 0.9, 0.5) * exp(-length(mp - vec2(0.11, 0.23)) * 40.0) * 0.4;
    float scratch = step(0.993, hash1(floor(q.x * 220.0) + fr * 7.0)) * step(0.4, hash1(fr));
    c = mix(c, vec3(0.97), scratch * 0.6);
    c *= 0.86 + 0.14 * hash1(fr * 1.3);
    c *= 0.85 + 0.15 * hash(floor(q * 300.0) + fr);
    vec2 v = q - 0.5;
    c *= 1.0 - 0.9 * dot(v, v);
    return c;
}

// Rear view of a finned 50s car, local width ~1. glass: 0 = couple, 1 = monster peeking.
void car(inout vec3 col, vec2 q, vec3 paint, float screenLight, float peek, float t) {
    vec2 a = vec2(abs(q.x), q.y);
    float body = sdRBox(q - vec2(0.0, 0.25), vec2(0.5, 0.17), 0.08);
    float roof = sdRBox(q - vec2(0.0, 0.47), vec2(0.33, 0.13), 0.11);
    float fins = sdTri(a, vec2(0.36, 0.36), vec2(0.5, 0.36), vec2(0.5, 0.6));
    float d = min(min(body, roof), fins);
    fill(col, d, paint);
    dots(col, d, paint * 0.55, 0.35);
    float glass = sdRBox(q - vec2(0.0, 0.48), vec2(0.26, 0.085), 0.07);
    vec3 g = mix(vec3(0.18, 0.3, 0.33), vec3(0.75, 0.85, 0.8), screenLight * (0.5 + 0.5 * q.y));
    fill(col, glass, g);
    if (peek > 0.0) {
        vec2 mq = q - vec2(0.05, 0.36 + 0.12 * peek);
        float head = min(length(mq) - 0.09, sdTri(vec2(abs(mq.x), mq.y), vec2(0.04, 0.06), vec2(0.1, 0.14), vec2(0.08, 0.03)));
        col = mix(col, vec3(0.25, 0.45, 0.2), inside(max(head, glass)));
        vec2 e = vec2(abs(mq.x) - 0.035, mq.y - 0.01);
        col = mix(col, vec3(1.0, 0.95, 0.4), inside(max(length(e) - 0.016, glass)));
        col = mix(col, INK, inside(max(length(e) - 0.006, glass)));
    } else {
        float h1 = min(length(q - vec2(-0.1, 0.46)) - 0.05, sdRBox(q - vec2(-0.1, 0.39), vec2(0.08, 0.04), 0.03));
        float h2 = min(length(q - vec2(0.08, 0.47)) - 0.055, sdRBox(q - vec2(0.08, 0.39), vec2(0.085, 0.04), 0.03));
        col = mix(col, INK * 1.6, inside(max(min(h1, h2), glass)));
    }
    float tail = sdEll(a - vec2(0.43, 0.32), vec2(0.035, 0.05));
    col += RED * 0.6 * exp(-max(tail, 0.0) * 30.0 * SC) * step(0.0, tail);
    fill(col, tail, vec3(1.0, 0.3, 0.2));
    fill(col, sdRBox(q - vec2(0.0, 0.07), vec2(0.53, 0.04), 0.03), CREAM);
    fill(col, sdBox(q - vec2(0.0, 0.17), vec2(0.07, 0.035)), MUSTARD);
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

    vec3 col = mix(vec3(0.24, 0.42, 0.45), vec3(0.1, 0.07, 0.2), smoothstep(0.25, 1.0, p.y));
    col = mix(col, INK, halftone(smoothstep(0.4, 1.0, p.y) * 0.5) * 0.5);
    for (int i = 0; i < 18; i++) {
        float fi = float(i);
        vec2 q = p - vec2(hash1(fi * 1.3) * ar, 0.55 + 0.45 * hash1(fi * 2.7));
        float s = 0.011 * (0.6 + 0.4 * sin(t * (1.5 + hash1(fi)) + fi));
        col = mix(col, CREAM, inside(min(sdBox(q, vec2(s, s * 0.18)), sdBox(q, vec2(s * 0.18, s)))));
    }
    vec2 mc = vec2(ar * 0.88, 0.86);
    fill(col, max(length(p - mc) - 0.06, -(length(p - mc - vec2(0.025, 0.015)) - 0.05)), CREAM);

    float hills = p.y - (0.33 + 0.03 * sin(p.x * 4.0 + 1.0) + 0.02 * sin(p.x * 9.0));
    fill(col, hills, vec3(0.12, 0.2, 0.22));

    vec2 sc = vec2(ar * 0.5, 0.62), sh = vec2(0.44, 0.22);
    vec2 booth = vec2(ar * 0.5, 0.3);
    float beamD = sdTri(p, booth, sc + vec2(-sh.x, sh.y), sc + vec2(sh.x, sh.y));
    beamD = min(beamD, sdTri(p, booth, sc - sh, sc + vec2(sh.x, -sh.y)));
    float beam = smoothstep(0.02, -0.03, beamD) * step(p.y, sc.y + sh.y);
    float dust = 0.5 + 0.5 * fbm(p * 14.0 + vec2(t * 0.15, -t * 0.05));
    col += vec3(0.95, 0.92, 0.75) * beam * dust * 0.32 * (0.85 + 0.15 * hash1(floor(t * 12.0)));

    for (int i = 0; i < 2; i++) {
        float x = sc.x + (float(i) * 2.0 - 1.0) * sh.x * 0.7;
        fill(col, sdBox(p - vec2(x, (sc.y - sh.y + 0.3) * 0.5), vec2(0.012, (sc.y - sh.y - 0.3) * 0.5 + 0.01)), vec3(0.2, 0.18, 0.22));
    }
    float frame = sdBox(p - sc, sh + 0.015);
    fill(col, frame, vec3(0.2, 0.18, 0.22));
    float scr = sdBox(p - sc, sh);
    vec2 sq = (p - (sc - sh)) / (2.0 * sh);
    if (scr < 0.0) col = movie(sq, t);
    col += vec3(0.8, 0.85, 0.7) * exp(-max(scr, 0.0) * 9.0) * 0.12 * step(0.0, scr);

    fill(col, sdBox(p - booth - vec2(0.0, -0.02), vec2(0.06, 0.04)), vec3(0.45, 0.25, 0.3));
    col = mix(col, vec3(1.0, 0.95, 0.7), inside(sdBox(p - booth - vec2(0.0, -0.005), vec2(0.015, 0.01))));

    float lot = p.y - 0.28;
    fill(col, lot, vec3(0.16, 0.13, 0.2));
    dots(col, lot, INK, 0.35);

    vec2 sp = vec2(ar * 0.1, 0.55);
    fill(col, sdBox(p - vec2(sp.x, 0.42), vec2(0.008, 0.14)), vec3(0.2, 0.18, 0.22));
    float board = sdRBox(p - sp, vec2(0.13, 0.055), 0.02);
    fill(col, board, RED);
    for (int i = 0; i < 16; i++) {
        float fi = float(i);
        float ang = fi / 16.0 * 6.2831853;
        vec2 bp = sp + vec2(cos(ang) * 0.135, sin(ang) * 0.06);
        float on = step(0.5, fract(fi / 4.0 - t * 1.5));
        col = mix(col, mix(vec3(0.5, 0.35, 0.2), vec3(1.0, 0.92, 0.55), on), inside(length(p - bp) - 0.0055));
        col += vec3(1.0, 0.8, 0.4) * on * exp(-length(p - bp) * 220.0) * 0.5;
    }
    int word[8] = int[8](7, 4, 5, 8, 0, -1, 5, 9);
    float buzz = step(0.08, hash1(floor(t * 15.0))) * 0.25 + 0.75;
    float txt = 1e5;
    for (int i = 0; i < 8; i++) {
        if (word[i] < 0) continue;
        vec2 lp = (p - sp - vec2(-0.112 + float(i) * 0.029, -0.02)) / 0.04;
        txt = min(txt, letter(word[i], lp) * 0.04);
    }
    col = mix(col, vec3(1.0, 0.95, 0.8) * buzz, smoothstep(0.0045, 0.0025, txt));
    col += vec3(1.0, 0.6, 0.4) * exp(-txt * 160.0) * 0.35 * buzz;

    float fog = fbm(vec2(p.x * 2.0 + t * 0.04, p.y * 6.0));
    col = mix(col, vec3(0.6, 0.72, 0.7), smoothstep(0.38, 0.2, p.y) * smoothstep(0.45, 0.8, fog) * 0.35);

    // rare event: something peeks out of a car window
    float cyc = floor(t / 28.0);
    float ph = fract(t / 28.0);
    float isOn = step(0.5, hash1(cyc * 3.7));
    float who = floor(hash1(cyc * 9.1) * 7.0);
    float peek = isOn * smoothstep(0.35, 0.42, ph) * smoothstep(0.62, 0.55, ph);

    vec3 paints[4] = vec3[4](TEAL, RED, MUSTARD, vec3(0.9, 0.55, 0.6));
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        SC = 0.15;
        car(col, (p - vec2(ar * (0.2 + fi * 0.2), 0.17)) / SC, paints[i], 0.7, who == fi ? peek : 0.0, t);
    }
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        SC = 0.27;
        vec2 cp = vec2(ar * (0.17 + fi * 0.33), 0.0);
        fill(col, sdBox((p - cp - vec2(-0.2, 0.0)) / SC - vec2(0.0, 0.25), vec2(0.015, 0.25)), vec3(0.2, 0.18, 0.22));
        car(col, (p - cp) / SC, paints[(i + 1) % 4], 0.9, who == fi + 4.0 ? peek : 0.0, t);
    }
    SC = 1.0;

    col *= 0.92 + 0.08 * noise(F * 0.7);
    col += (hash(F + st) - 0.5) * 0.035;
    col *= 1.0 - 0.25 * length(F / iResolution.xy - 0.5);
    O = vec4(col, 1.0);
}
