// name: Halloween - Spooky Season
// Vintage comic-print Halloween: dancing skeleton, waving ghost, black cat,
// jack-o'-lanterns and bats under a sunburst moon. Ink outlines, halftone, line boil.

const vec3 INK = vec3(0.09, 0.07, 0.08);
const vec3 CREAM = vec3(0.96, 0.91, 0.78);
const vec3 BONE = vec3(0.97, 0.93, 0.82);
const vec3 ORANGE = vec3(0.94, 0.45, 0.13);
const vec3 RED = vec3(0.80, 0.18, 0.15);
const vec3 TEAL = vec3(0.27, 0.55, 0.52);
const vec3 MUSTARD = vec3(0.93, 0.72, 0.22);
const vec3 PURPLE = vec3(0.30, 0.18, 0.36);

float AA, LW, SC = 1.0; // SC: scale of the current local coordinate frame
vec2 FRAG;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float hash1(float n) { return fract(sin(n) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }

float sdBox(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sdSeg(vec2 p, vec2 a, vec2 b, float r) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}
float sdEll(vec2 p, vec2 r) { float k0 = length(p / r); float k1 = length(p / (r * r)); return k0 * (k0 - 1.0) / max(k1, 1e-5); }
float sdTri(vec2 p, vec2 p0, vec2 p1, vec2 p2) {
    vec2 e0 = p1 - p0, e1 = p2 - p1, e2 = p0 - p2;
    vec2 v0 = p - p0, v1 = p - p1, v2 = p - p2;
    vec2 q0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
    vec2 q1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
    vec2 q2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
    float s = sign(e0.x * e2.y - e0.y * e2.x);
    vec2 d = min(min(vec2(dot(q0, q0), s * (v0.x * e0.y - v0.y * e0.x)),
                     vec2(dot(q1, q1), s * (v1.x * e1.y - v1.y * e1.x))),
                     vec2(dot(q2, q2), s * (v2.x * e2.y - v2.y * e2.x)));
    return -sqrt(d.x) * sign(d.y);
}
float smin(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }

// Print-style dot screen: v = ink coverage 0..1.
float halftone(float v) {
    vec2 q = rot(0.785) * FRAG / (iResolution.y / 140.0);
    float r = sqrt(clamp(v, 0.0, 1.0)) * 0.62;
    return smoothstep(r + 0.12, r - 0.12, length(fract(q) - 0.5));
}
float inside(float d) { return smoothstep(AA, -AA, d * SC); }
void fill(inout vec3 col, float d, vec3 c) { col = mix(col, INK, inside(d - LW / SC)); col = mix(col, c, inside(d)); }
void inkd(inout vec3 col, float d) { col = mix(col, INK, inside(d)); }
void dots(inout vec3 col, float d, vec3 c, float v) { col = mix(col, c, halftone(v) * inside(d)); }

float sdBat(vec2 p, float flap) {
    p.x = abs(p.x);
    float d = sdEll(p, vec2(0.05, 0.075));
    d = min(d, sdTri(p, vec2(0.0, 0.04), vec2(0.035, 0.11), vec2(0.045, 0.035)));
    float wy = flap * 0.12;
    float w = sdTri(p, vec2(0.03, 0.03), vec2(0.33, 0.07 + wy), vec2(0.03, -0.04));
    w = min(w, sdTri(p, vec2(0.03, -0.04), vec2(0.33, 0.07 + wy), vec2(0.2, -0.04 + wy * 0.6)));
    for (int i = 0; i < 3; i++) {
        vec2 c = mix(vec2(0.08, -0.07), vec2(0.28, wy * 0.8), (float(i) + 0.5) / 3.0);
        w = max(w, -(length(p - c) - 0.05));
    }
    return min(d, w);
}

void skeleton(inout vec3 col, vec2 p, float t) {
    float beat = t * 5.0;
    float bob = abs(sin(beat)) * 0.04;
    vec2 hip = vec2(0.0, 0.5 + bob);
    vec2 neck = hip + vec2(0.04 * sin(beat), 0.36);
    vec2 head = neck + vec2(0.01 * sin(beat), 0.13);
    float kick = sin(beat);
    float kl = max(kick, 0.0), kr = max(-kick, 0.0);
    vec2 kneeL = hip + vec2(-0.08 - 0.06 * kl, -0.2 + 0.1 * kl);
    vec2 footL = kneeL + vec2(-0.02 - 0.08 * kl, -0.26 + 0.12 * kl);
    vec2 kneeR = hip + vec2(0.08 + 0.06 * kr, -0.2 + 0.1 * kr);
    vec2 footR = kneeR + vec2(0.02 + 0.08 * kr, -0.26 + 0.12 * kr);
    vec2 shL = neck + vec2(-0.1, -0.05), shR = neck + vec2(0.1, -0.05);
    float wv = sin(beat + 1.5);
    vec2 elL = shL + vec2(-0.13, 0.02 + 0.12 * wv), haL = elL + vec2(-0.03, 0.15 + 0.05 * wv);
    vec2 elR = shR + vec2(0.13, 0.02 - 0.12 * wv), haR = elR + vec2(0.03, 0.15 - 0.05 * wv);

    float bw = 0.022;
    float d = sdSeg(p, hip, kneeL, bw);
    d = min(d, sdSeg(p, kneeL, footL, bw * 0.9));
    d = min(d, sdSeg(p, hip, kneeR, bw));
    d = min(d, sdSeg(p, kneeR, footR, bw * 0.9));
    d = min(d, sdSeg(p, footL, footL + vec2(-0.07, 0.0), bw * 0.8));
    d = min(d, sdSeg(p, footR, footR + vec2(0.07, 0.0), bw * 0.8));
    d = min(d, sdSeg(p, shL, elL, bw * 0.85));
    d = min(d, sdSeg(p, elL, haL, bw * 0.75));
    d = min(d, sdSeg(p, shR, elR, bw * 0.85));
    d = min(d, sdSeg(p, elR, haR, bw * 0.75));
    d = min(d, length(p - haL) - 0.03);
    d = min(d, length(p - haR) - 0.03);
    d = min(d, sdSeg(p, shL, shR, bw * 0.7));
    d = min(d, sdSeg(p, hip, neck, bw * 0.75));
    d = min(d, sdEll(p - hip, vec2(0.09, 0.05)));
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        vec2 c = mix(neck, hip, 0.18 + fi * 0.15);
        float w = 0.11 - fi * 0.012;
        vec2 q = p - c;
        q.y += (q.x * q.x) * 2.5;
        d = min(d, sdSeg(q, vec2(-w, 0.0), vec2(w, 0.0), 0.014));
    }
    fill(col, d, BONE);
    dots(col, d, vec3(0.75, 0.68, 0.55), 0.25);

    float skull = smin(length(p - head) - 0.11, sdBox(p - head - vec2(0.0, -0.085), vec2(0.06, 0.04)) - 0.015, 0.03);
    fill(col, skull, BONE);
    dots(col, skull, vec3(0.78, 0.7, 0.55), clamp((p.x - head.x) / 0.11 * 0.4 + 0.25, 0.0, 0.8));
    vec2 e = vec2(abs(p.x - head.x) - 0.042, p.y - head.y + 0.005);
    inkd(col, sdEll(e, vec2(0.032, 0.036)));
    col = mix(col, RED, inside(length(e) - 0.011) * (0.6 + 0.4 * sin(t * 6.0)));
    inkd(col, sdTri(p - head, vec2(-0.014, -0.05), vec2(0.014, -0.05), vec2(0.0, -0.025)));
    vec2 tq = p - head - vec2(0.0, -0.095);
    inkd(col, max(sdBox(tq, vec2(0.05, 0.003)), 0.0) - 0.0005);
    inkd(col, max(max(abs(fract(tq.x / 0.02 + 0.5) - 0.5) * 0.02 - 0.002, abs(tq.y) - 0.02), abs(tq.x) - 0.05));
}

void ghost(inout vec3 col, vec2 p, float t) {
    float head = length(p - vec2(0.0, 0.05)) - 0.11;
    float hem = p.y + 0.15 - 0.02 * sin(p.x * 45.0 - t * 5.0);
    float body = max(sdBox(p - vec2(0.0, -0.06), vec2(0.11 - p.y * 0.12, 0.13)), -hem);
    float d = smin(head, body, 0.03);
    float wave = sin(t * 3.0);
    vec2 la = rot(-0.5 - 0.5 * wave) * (p - vec2(-0.1, -0.03));
    d = smin(d, sdEll(la - vec2(-0.04, 0.0), vec2(0.055, 0.024)), 0.015);
    vec2 ra = rot(0.4) * (p - vec2(0.1, -0.03));
    d = smin(d, sdEll(ra - vec2(0.04, 0.0), vec2(0.055, 0.024)), 0.015);
    fill(col, d, CREAM);
    dots(col, d, vec3(0.55, 0.75, 0.78), clamp((p.x * 0.6 - p.y * 0.5) / 0.12 * 0.45 + 0.3, 0.0, 0.85));
    vec2 e = vec2(abs(p.x) - 0.042, p.y - 0.07);
    inkd(col, sdEll(e, vec2(0.019, 0.03)));
    col = mix(col, CREAM, inside(length(e - vec2(-0.005, 0.01)) - 0.006));
    inkd(col, sdEll(p - vec2(0.0, 0.0), vec2(0.022, 0.028 + 0.01 * sin(t * 2.0))));
}

void cat(inout vec3 col, vec2 p, float t) {
    float d = sdEll(p - vec2(0.0, 0.08), vec2(0.07, 0.09));
    d = smin(d, length(p - vec2(0.0, 0.2)) - 0.055, 0.02);
    d = min(d, sdTri(p, vec2(-0.052, 0.21), vec2(-0.045, 0.3), vec2(-0.012, 0.248)));
    d = min(d, sdTri(p, vec2(0.052, 0.21), vec2(0.045, 0.3), vec2(0.012, 0.248)));
    vec2 a = vec2(0.055, 0.03);
    float sw = sin(t * 1.4);
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float ang = 0.2 + fi * (0.32 + 0.22 * sw);
        vec2 b = a + 0.038 * vec2(cos(ang), sin(ang));
        d = min(d, sdSeg(p, a, b, 0.013 - fi * 0.0012));
        a = b;
    }
    fill(col, d, vec3(0.12, 0.1, 0.13));
    float open = mix(1.0, 0.08, step(0.94, fract(t * 0.3 + 0.2)));
    vec2 e = vec2(abs(p.x) - 0.024, p.y - 0.205);
    col = mix(col, MUSTARD, inside(sdEll(e, vec2(0.017, 0.012 * open + 0.001))));
    inkd(col, sdEll(e, vec2(0.004, 0.01 * open + 0.0005)));
    float wh = min(sdSeg(vec2(abs(p.x), p.y), vec2(0.03, 0.185), vec2(0.09, 0.195), 0.0015),
                   sdSeg(vec2(abs(p.x), p.y), vec2(0.03, 0.18), vec2(0.09, 0.17), 0.0015));
    col = mix(col, CREAM, inside(wh) * 0.8);
}

void pumpkin(inout vec3 col, vec2 p, float t, float seed) {
    float d = sdEll(p, vec2(0.13, 0.1));
    d = smin(d, sdEll(p - vec2(-0.065, 0.0), vec2(0.085, 0.095)), 0.02);
    d = smin(d, sdEll(p - vec2(0.065, 0.0), vec2(0.085, 0.095)), 0.02);
    float flick = 0.7 + 0.3 * noise(vec2(t * 10.0 + seed * 7.0, seed));
    col += ORANGE * 0.45 * flick * exp(-max(d, 0.0) * 22.0) * step(0.0, d);
    fill(col, sdSeg(p, vec2(0.0, 0.07), vec2(0.025, 0.14), 0.015), vec3(0.35, 0.45, 0.2));
    fill(col, d, ORANGE);
    dots(col, d, RED, clamp((p.x * 0.5 - p.y * 0.7) / 0.1 * 0.45 + 0.3, 0.0, 0.85));
    float rib = abs(abs(p.x) - 0.055 * (1.0 - p.y * p.y / 0.014)) - 0.003;
    inkd(col, max(rib, d + 0.012));
    vec3 glow = mix(MUSTARD, vec3(1.0, 0.96, 0.65), flick);
    float eyeL = sdTri(p, vec2(-0.08, 0.012), vec2(-0.025, 0.012), vec2(-0.055, 0.06));
    float eyeR = sdTri(p, vec2(0.025, 0.012), vec2(0.08, 0.012), vec2(0.055, 0.06));
    float nose = sdTri(p, vec2(-0.014, -0.012), vec2(0.014, -0.012), vec2(0.0, 0.012));
    float mouth = max(sdEll(p - vec2(0.0, -0.035), vec2(0.088, 0.042)), -sdEll(p - vec2(0.0, -0.012), vec2(0.095, 0.036)));
    float teeth = min(sdBox(p - vec2(-0.032, -0.05), vec2(0.011, 0.014)), sdBox(p - vec2(0.032, -0.05), vec2(0.011, 0.014)));
    mouth = max(mouth, -teeth);
    fill(col, min(min(eyeL, eyeR), min(nose, mouth)), glow);
}

void tomb(inout vec3 col, vec2 p, float tilt) {
    p = rot(tilt) * p;
    float d = min(sdBox(p - vec2(0.0, 0.06), vec2(0.055, 0.06)), length(p - vec2(0.0, 0.12)) - 0.055);
    fill(col, d, vec3(0.62, 0.68, 0.64));
    dots(col, d, vec3(0.36, 0.42, 0.42), clamp(p.x / 0.055 * 0.4 + 0.35, 0.0, 0.8));
    inkd(col, min(sdBox(p - vec2(0.0, 0.1), vec2(0.006, 0.04)), sdBox(p - vec2(0.0, 0.115), vec2(0.024, 0.006))));
}

void mainImage(out vec4 O, in vec2 F) {
    FRAG = F;
    float ar = iResolution.x / iResolution.y;
    vec2 p = F / iResolution.y;
    float t = iTime;
    AA = 1.5 / iResolution.y;
    LW = 0.0055;

    // hand-drawn "line boil": the whole drawing wobbles a little, 8 times a second
    float st = floor(t * 8.0);
    p += (vec2(noise(p * 9.0 + st * 3.1), noise(p * 9.0 + st * 3.1 + 17.0)) - 0.5) * 0.004;

    vec2 mc = vec2(ar * 0.5, 0.6);
    vec2 rp = p - mc;
    float ang = atan(rp.y, rp.x) + t * 0.03;
    vec3 col = mix(RED, ORANGE, step(0.5, fract(ang / 6.2831853 * 18.0)));
    float edge = clamp(length(rp) * 0.85 - 0.25, 0.0, 1.0);
    col = mix(col, PURPLE, edge * 0.6);
    col = mix(col, INK, halftone(edge * 0.55) * 0.55);

    for (int i = 0; i < 16; i++) {
        float fi = float(i);
        vec2 sp = vec2(hash1(fi * 1.3) * ar, 0.55 + 0.45 * hash1(fi * 2.7));
        vec2 q = p - sp;
        float tw = 0.6 + 0.4 * sin(t * (1.5 + hash1(fi)) + fi);
        float s = 0.014 * tw;
        float star = min(sdBox(q, vec2(s, s * 0.18)), sdBox(q, vec2(s * 0.18, s)));
        col = mix(col, CREAM, inside(star) * step(0.38, length(p - mc)));
    }

    float md = length(p - mc) - 0.2;
    fill(col, md, CREAM);
    dots(col, md, MUSTARD, clamp(dot(p - mc, vec2(0.7, -0.7)) / 0.2 * 0.45 + 0.3, 0.0, 0.9));
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        vec2 cc = mc + 0.12 * vec2(cos(fi * 2.4 + 0.5), sin(fi * 2.4 + 0.5)) * (0.4 + 0.5 * hash1(fi));
        float cd = length(p - cc) - (0.018 + 0.015 * hash1(fi * 3.0));
        col = mix(col, MUSTARD, inside(cd));
        col = mix(col, INK, inside(abs(cd) - 0.002) * 0.7);
    }

    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float bx = mod(hash1(fi * 1.7) * ar + t * (0.05 + 0.04 * hash1(fi * 2.0)), ar + 0.6) - 0.3;
        float by = 0.62 + 0.3 * hash1(fi * 3.3) + 0.03 * sin(t * 2.0 + fi);
        float sz = 0.16 + 0.1 * hash1(fi * 5.1);
        vec2 q = (p - vec2(bx, by)) / sz;
        float d = sdBat(q, sin(t * 9.0 + fi * 1.7)) * sz;
        fill(col, d, INK);
        col = mix(col, RED, inside(length(vec2(abs(q.x) - 0.02, q.y - 0.02)) * sz - 0.0035));
    }

    float far = p.y - (0.3 + 0.035 * sin(p.x * 2.3 + 3.0) + 0.015 * sin(p.x * 7.0));
    fill(col, far, TEAL * 0.7);
    dots(col, far, INK, 0.3);

    tomb(col, p - vec2(ar * 0.08, 0.27), 0.08);
    tomb(col, p - vec2(ar * 0.2, 0.29), -0.12);
    vec2 tc = vec2(ar * 0.82, 0.27);
    tomb(col, p - tc, 0.04);
    SC = 0.75; cat(col, (p - tc - vec2(0.0, 0.17)) / SC, t); SC = 1.0;

    vec2 gp = vec2(ar * 0.15 + 0.03 * sin(t * 0.4), 0.66 + 0.03 * sin(t * 1.2));
    SC = 0.85; ghost(col, (p - gp) / SC, t); SC = 1.0;

    float near = p.y - (0.16 + 0.03 * sin(p.x * 3.0 + 1.0) + 0.012 * sin(p.x * 11.0));
    fill(col, near, PURPLE * 0.75);
    dots(col, near, INK, 0.45);

    SC = 0.42; skeleton(col, (p - vec2(ar * 0.3, 0.06)) / SC, t);
    SC = 1.25; pumpkin(col, (p - vec2(ar * 0.66, 0.15)) / SC, t, 1.0);
    SC = 0.8;  pumpkin(col, (p - vec2(ar * 0.9, 0.12)) / SC, t, 2.0);
    SC = 0.6;  pumpkin(col, (p - vec2(ar * 0.53, 0.1)) / SC, t, 3.0);
    SC = 1.0;

    float grass = p.y - (0.05 + 0.012 * abs(sin(p.x * 60.0)) + 0.008 * sin(p.x * 13.0));
    fill(col, grass, INK);

    col *= 0.92 + 0.08 * noise(F * 0.7);
    col += (hash(F + st) - 0.5) * 0.035;
    col *= 1.0 - 0.25 * length(F / iResolution.xy - 0.5);
    O = vec4(col, 1.0);
}
